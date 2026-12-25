--!strict
-- Single source of truth for player progression & DataStore persistence (Schema v5).
-- Implements fwjelaa-datastore-safety & roblox-datastore-safety:
--   * UpdateAsync with 180s session lease & token fencing (zero SetAsync)
--   * Distinct ready / locked / failed / memory_only outcomes (failed never saves)
--   * Deterministic ordered MIGRATIONS (v1 -> v2 -> v3 -> v4 -> v5: Quests, Achievements, DailyReward)
--   * Per-player transaction guard (RunTransaction) for atomic multi-field mutations
--   * DataStore request budget check before non-urgent autosaves
--   * Staggered dirty-gated autosaves, PlayerRemoving release-save, parallel BindToClose

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local WorldConfig = require(Modules:WaitForChild("WorldConfig"))
local QuestConfig = require(Modules:WaitForChild("QuestConfig"))
local AchievementConfig = require(Modules:WaitForChild("AchievementConfig"))
local DailyRewardConfig = require(Modules:WaitForChild("DailyRewardConfig"))

export type ProfileState = "ready" | "locked" | "failed" | "memory_only"

export type QuestData = {
	DailyPeriod: number,
	WeeklyPeriod: number,
	DailyProgress: { [string]: number },
	DailyClaimed: { [string]: boolean },
	WeeklyProgress: { [string]: number },
	WeeklyClaimed: { [string]: boolean },
}

export type AchievementData = {
	Metrics: { [string]: number },
	Unlocked: { [string]: boolean },
	Claimed: { [string]: boolean },
}

export type DailyRewardData = {
	LastClaimDay: number,
	CycleDay: number,
	TotalClaims: number,
}

export type ProfileData = {
	Schema: number,
	Strength: number,
	Cash: number,
	Wins: number,
	TotalWins: number,
	Rebirths: number,
	GlovesLevel: number,
	MultiplierLevel: number,
	AutoTrainUnlocked: boolean,
	World2EquipLevel: number,
	ForgeTemperingLevel: number,
	UnlockedWorlds: { number },
	Quests: QuestData,
	Achievements: AchievementData,
	DailyReward: DailyRewardData,
}

type SessionEntry = {
	State: ProfileState,
	Data: ProfileData,
	SessionToken: string,
	Dirty: boolean,
	Saving: boolean,
	NextAutosave: number,
}

local PlayerDataService = {}

local sessions: { [Player]: SessionEntry } = {}
local inTransaction: { [Player]: boolean } = {}
local inFlightLeaveSaves: { [number]: boolean } = {}
local statChangedCallbacks: { (Player, string, any) -> () } = {}

local isStudio = RunService:IsStudio()
local storeName = if isStudio then GameConfig.Data.StudioStoreName else GameConfig.Data.LiveStoreName
local dataStore: DataStore? = nil

do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	if ok then
		dataStore = result
	else
		warn("[PlayerDataService] DataStore unavailable; falling back to memory_only:", result)
	end
end

local function deepCopy(val: any): any
	if type(val) ~= "table" then
		return val
	end
	local copy = {}
	for k, v in pairs(val) do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function makeDefaultQuests(): QuestData
	return {
		DailyPeriod = QuestConfig.GetDailyPeriod(),
		WeeklyPeriod = QuestConfig.GetWeeklyPeriod(),
		DailyProgress = {},
		DailyClaimed = {},
		WeeklyProgress = {},
		WeeklyClaimed = {},
	}
end

local function makeDefaultAchievements(): AchievementData
	return {
		Metrics = {},
		Unlocked = {},
		Claimed = {},
	}
end

local function makeDefaultDailyReward(): DailyRewardData
	return {
		LastClaimDay = 0,
		CycleDay = 0,
		TotalClaims = 0,
	}
end

local function makeDefaultData(): ProfileData
	return {
		Schema = GameConfig.Data.SchemaVersion,
		Strength = GameConfig.StartingStats.Strength,
		Cash = GameConfig.StartingStats.Cash,
		Wins = GameConfig.StartingStats.Wins,
		TotalWins = GameConfig.StartingStats.TotalWins,
		Rebirths = GameConfig.StartingStats.Rebirths,
		GlovesLevel = GameConfig.StartingStats.GlovesLevel,
		MultiplierLevel = GameConfig.StartingStats.MultiplierLevel,
		AutoTrainUnlocked = GameConfig.StartingStats.AutoTrainUnlocked,
		World2EquipLevel = GameConfig.StartingStats.World2EquipLevel,
		ForgeTemperingLevel = GameConfig.StartingStats.ForgeTemperingLevel,
		UnlockedWorlds = { 1 },
		Quests = makeDefaultQuests(),
		Achievements = makeDefaultAchievements(),
		DailyReward = makeDefaultDailyReward(),
	}
end

local function validInt(v: any, maxVal: number?): number?
	if type(v) == "number" and v == v and v >= 0 and v < math.huge then
		local n = math.floor(v)
		if maxVal and n > maxVal then
			return maxVal
		end
		return n
	end
	return nil
end

local function ensureWorldInList(list: { number }, worldId: number)
	for _, w in ipairs(list) do
		if w == worldId then
			return
		end
	end
	table.insert(list, worldId)
	table.sort(list)
end

local function sanitizeIntMap(raw: any): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			if type(k) == "string" then
				local n = validInt(v)
				if n and n > 0 then
					out[k] = n
				end
			end
		end
	end
	return out
end

local function sanitizeBoolMap(raw: any): { [string]: boolean }
	local out: { [string]: boolean } = {}
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			if type(k) == "string" and v == true then
				out[k] = true
			end
		end
	end
	return out
end

local function reconcileAchievementUnlocks(ach: AchievementData)
	for _, def in ipairs(AchievementConfig.List) do
		local cur = ach.Metrics[def.Metric] or 0
		if cur >= def.Target then
			ach.Unlocked[def.Id] = true
		end
	end
end

-- Ordered, deterministic, non-yielding migration steps (never edited after release!)
local MIGRATIONS: { [number]: (t: { [string]: any }) -> () } = {
	-- v1 -> v2: add Phase 3 Upgrades & AutoTrainUnlocked
	[1] = function(t)
		if t.GlovesLevel == nil then t.GlovesLevel = 0 end
		if t.MultiplierLevel == nil then t.MultiplierLevel = 0 end
		if t.AutoTrainUnlocked == nil then t.AutoTrainUnlocked = false end
		t.Schema = 2
	end,
	-- v2 -> v3: add TotalWins (migrated cleanly from existing Wins), Rebirths, UnlockedWorlds
	[2] = function(t)
		local existingWins = validInt(t.Wins) or 0
		if t.TotalWins == nil then
			t.TotalWins = existingWins
		else
			t.TotalWins = math.max(validInt(t.TotalWins) or 0, existingWins)
		end
		if t.Rebirths == nil then t.Rebirths = 0 end
		if type(t.UnlockedWorlds) ~= "table" then
			t.UnlockedWorlds = { 1 }
		end
		if t.TotalWins >= GameConfig.Worlds[2].RequiredTotalWins then
			ensureWorldInList(t.UnlockedWorlds, 2)
		end
		t.Schema = 3
	end,
	-- v3 -> v4: add World2EquipLevel (temporary) & ForgeTemperingLevel (permanent)
	[3] = function(t)
		if t.World2EquipLevel == nil then t.World2EquipLevel = 0 end
		if t.ForgeTemperingLevel == nil then t.ForgeTemperingLevel = 0 end
		t.Schema = 4
	end,
	-- v4 -> v5: add Quests, Achievements (with retroactive baseline reconciliation), and DailyReward
	[4] = function(t)
		if type(t.Quests) ~= "table" then
			t.Quests = makeDefaultQuests()
		end
		if type(t.Achievements) ~= "table" then
			t.Achievements = makeDefaultAchievements()
		end
		if type(t.Achievements.Metrics) ~= "table" then
			t.Achievements.Metrics = {}
		end
		if type(t.Achievements.Unlocked) ~= "table" then
			t.Achievements.Unlocked = {}
		end
		if type(t.Achievements.Claimed) ~= "table" then
			t.Achievements.Claimed = {}
		end

		local curStr = validInt(t.Strength) or 0
		local curReb = validInt(t.Rebirths) or 0
		local m = t.Achievements.Metrics
		m.MaxStrength = math.max(validInt(m.MaxStrength) or 0, curStr)
		m.Rebirths = math.max(validInt(m.Rebirths) or 0, curReb)
		if type(t.UnlockedWorlds) == "table" and table.find(t.UnlockedWorlds, 2) ~= nil then
			m.World2Unlocked = 1
		end
		reconcileAchievementUnlocks(t.Achievements)

		if type(t.DailyReward) ~= "table" then
			t.DailyReward = makeDefaultDailyReward()
		end
		t.Schema = 5
	end,
}

-- Exposed for deterministic unit testing of historical profile shapes
function PlayerDataService.MigrateAndReconcile(raw: any): (ProfileData?, string?)
	if raw == nil then
		return makeDefaultData(), nil
	end
	if type(raw) ~= "table" then
		return nil, "Corrupt profile type"
	end

	local schema = validInt(raw.Schema) or 1
	if schema > GameConfig.Data.SchemaVersion then
		return nil, "Profile schema is newer than this server"
	end

	local working: { [string]: any } = deepCopy(raw)
	working.Schema = schema

	while working.Schema < GameConfig.Data.SchemaVersion do
		local step = MIGRATIONS[working.Schema]
		if not step then
			return nil, "Missing migration step for schema " .. tostring(working.Schema)
		end
		step(working)
	end

	local data = makeDefaultData()
	data.Strength = validInt(working.Strength) or 0
	data.Cash = validInt(working.Cash) or 0
	data.Wins = validInt(working.Wins) or 0
	data.TotalWins = math.max(validInt(working.TotalWins) or 0, data.Wins)
	data.Rebirths = validInt(working.Rebirths) or 0
	data.GlovesLevel = validInt(working.GlovesLevel, GameConfig.Upgrades.Items.Gloves.MaxLevel) or 0
	data.MultiplierLevel = validInt(working.MultiplierLevel, GameConfig.Upgrades.Items.Multiplier.MaxLevel) or 0
	if type(working.AutoTrainUnlocked) == "boolean" then
		data.AutoTrainUnlocked = working.AutoTrainUnlocked
	end
	data.World2EquipLevel = validInt(working.World2EquipLevel, GameConfig.Upgrades.Items.World2Equip.MaxLevel) or 0
	data.ForgeTemperingLevel = validInt(working.ForgeTemperingLevel, GameConfig.Upgrades.Items.ForgeTempering.MaxLevel) or 0

	local worlds: { number } = { 1 }
	if type(working.UnlockedWorlds) == "table" then
		for _, wId in ipairs(working.UnlockedWorlds) do
			local wi = validInt(wId)
			if wi and GameConfig.Worlds[wi] then
				ensureWorldInList(worlds, wi)
			end
		end
	end
	if data.TotalWins >= GameConfig.Worlds[2].RequiredTotalWins then
		ensureWorldInList(worlds, 2)
	end
	data.UnlockedWorlds = worlds

	-- Reconcile Schema v5: Quests
	if type(working.Quests) == "table" then
		data.Quests = {
			DailyPeriod = validInt(working.Quests.DailyPeriod) or QuestConfig.GetDailyPeriod(),
			WeeklyPeriod = validInt(working.Quests.WeeklyPeriod) or QuestConfig.GetWeeklyPeriod(),
			DailyProgress = sanitizeIntMap(working.Quests.DailyProgress),
			DailyClaimed = sanitizeBoolMap(working.Quests.DailyClaimed),
			WeeklyProgress = sanitizeIntMap(working.Quests.WeeklyProgress),
			WeeklyClaimed = sanitizeBoolMap(working.Quests.WeeklyClaimed),
		}
	end

	-- Reconcile Schema v5: Achievements (permanent)
	if type(working.Achievements) == "table" then
		data.Achievements = {
			Metrics = sanitizeIntMap(working.Achievements.Metrics),
			Unlocked = sanitizeBoolMap(working.Achievements.Unlocked),
			Claimed = sanitizeBoolMap(working.Achievements.Claimed),
		}
	end
	data.Achievements.Metrics.MaxStrength = math.max(data.Achievements.Metrics.MaxStrength or 0, data.Strength)
	data.Achievements.Metrics.Rebirths = math.max(data.Achievements.Metrics.Rebirths or 0, data.Rebirths)
	if table.find(data.UnlockedWorlds, 2) ~= nil then
		data.Achievements.Metrics.World2Unlocked = 1
	end
	reconcileAchievementUnlocks(data.Achievements)

	-- Reconcile Schema v5: DailyReward
	if type(working.DailyReward) == "table" then
		data.DailyReward = {
			LastClaimDay = validInt(working.DailyReward.LastClaimDay) or 0,
			CycleDay = validInt(working.DailyReward.CycleDay, DailyRewardConfig.CycleLength) or 0,
			TotalClaims = validInt(working.DailyReward.TotalClaims) or 0,
		}
	end

	return data, nil
end

local function computeClaimableCount(data: ProfileData, nowUnix: number?): number
	local count = 0
	local curDaily = QuestConfig.GetDailyPeriod(nowUnix)
	local curWeekly = QuestConfig.GetWeeklyPeriod(nowUnix)
	local utcDay = DailyRewardConfig.GetUtcDayIndex(nowUnix)

	for _, q in ipairs(QuestConfig.Daily) do
		local prog = if data.Quests.DailyPeriod == curDaily then (data.Quests.DailyProgress[q.Id] or 0) else 0
		local claimed = data.Quests.DailyPeriod == curDaily and data.Quests.DailyClaimed[q.Id] == true
		if prog >= q.Target and not claimed then
			count += 1
		end
	end
	for _, q in ipairs(QuestConfig.Weekly) do
		local prog = if data.Quests.WeeklyPeriod == curWeekly then (data.Quests.WeeklyProgress[q.Id] or 0) else 0
		local claimed = data.Quests.WeeklyPeriod == curWeekly and data.Quests.WeeklyClaimed[q.Id] == true
		if prog >= q.Target and not claimed then
			count += 1
		end
	end
	for _, a in ipairs(AchievementConfig.List) do
		if data.Achievements.Unlocked[a.Id] == true and data.Achievements.Claimed[a.Id] ~= true then
			count += 1
		end
	end
	if data.DailyReward.LastClaimDay < utcDay then
		count += 1
	end
	return count
end

local function syncReplicatedState(player: Player, data: ProfileData)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		ls.Parent = player
	end

	local function ensureInt(name: string, value: number)
		local v = ls:FindFirstChild(name)
		if not v or not v:IsA("IntValue") then
			v = Instance.new("IntValue")
			v.Name = name
			v.Parent = ls
		end
		(v :: IntValue).Value = value
	end

	ensureInt("Strength", data.Strength)
	ensureInt("Cash", data.Cash)
	ensureInt("Wins", data.Wins)

	local tier = GameConfig.GetTierForStrength(data.Strength)
	local rebMult = GameConfig.GetRebirthMultiplier(data.Rebirths)
	local curWorldId = player:GetAttribute("CurrentWorld")
	local worldCfg = if type(curWorldId) == "number" then WorldConfig.GetWorld(curWorldId) else WorldConfig.GetWorld(1)
	local baseStr = if worldCfg then worldCfg.BaseStrengthPerPunch else GameConfig.Training.StrengthPerPunch
	local perPunch = GameConfig.ComputeStrengthPerPunch(data.GlovesLevel, data.MultiplierLevel, data.Rebirths, baseStr)
	local w2Unlocked = table.find(data.UnlockedWorlds, 2) ~= nil

	player:SetAttribute("Strength", data.Strength)
	player:SetAttribute("Cash", data.Cash)
	player:SetAttribute("Wins", data.Wins)
	player:SetAttribute("TotalWins", data.TotalWins)
	player:SetAttribute("Rebirths", data.Rebirths)
	player:SetAttribute("RebirthMultiplier", rebMult)
	player:SetAttribute("World2Unlocked", w2Unlocked)
	player:SetAttribute("ArmTier", tier.Id)
	player:SetAttribute("GlovesLevel", data.GlovesLevel)
	player:SetAttribute("MultiplierLevel", data.MultiplierLevel)
	player:SetAttribute("AutoTrainUnlocked", data.AutoTrainUnlocked)
	player:SetAttribute("World2EquipLevel", data.World2EquipLevel)
	player:SetAttribute("ForgeTemperingLevel", data.ForgeTemperingLevel)
	player:SetAttribute("StrengthPerPunch", perPunch)
	if player:GetAttribute("AutoTrainEnabled") == nil then
		player:SetAttribute("AutoTrainEnabled", false)
	end

	-- Replicate Schema v5 Retention state (server-authoritative UTC day & claimable badge count)
	local utcDay = DailyRewardConfig.GetUtcDayIndex()
	local claimable = computeClaimableCount(data)
	player:SetAttribute("RetentionClaimableCount", claimable)

	local okEnc, json = pcall(function()
		return HttpService:JSONEncode({
			dp = data.Quests.DailyPeriod,
			wp = data.Quests.WeeklyPeriod,
			dProg = data.Quests.DailyProgress,
			dClaim = data.Quests.DailyClaimed,
			wProg = data.Quests.WeeklyProgress,
			wClaim = data.Quests.WeeklyClaimed,
			aMet = data.Achievements.Metrics,
			aUnl = data.Achievements.Unlocked,
			aClaim = data.Achievements.Claimed,
			drLast = data.DailyReward.LastClaimDay,
			drCycle = data.DailyReward.CycleDay,
			drTotal = data.DailyReward.TotalClaims,
			utcDay = utcDay,
		})
	end)
	if okEnc and type(json) == "string" then
		player:SetAttribute("RetentionStateJSON", json)
	end
end

local function profileKey(userId: number): string
	return "Player_" .. tostring(userId)
end

local function saveSession(player: Player, releaseLease: boolean, isAutosave: boolean?): boolean
	local entry = sessions[player]
	if not entry or entry.State ~= "ready" or not dataStore then
		return false
	end
	if entry.Saving then
		return false
	end
	if not releaseLease and not entry.Dirty then
		return true
	end

	-- Budget check before non-urgent autosaves (fwjelaa-datastore-safety / roblox-datastore-safety)
	if isAutosave then
		local okB, budget = pcall(function()
			return DataStoreService:GetRequestBudgetForRequestType(Enum.DataStoreRequestType.UpdateAsync)
		end)
		if okB and type(budget) == "number" and budget < GameConfig.Data.MinBudgetForAutosave then
			return false
		end
	end

	entry.Saving = true
	local snapshot: ProfileData = deepCopy(entry.Data)
	local token = entry.SessionToken
	local jobId = if game.JobId ~= "" then game.JobId else "StudioSession"
	local key = profileKey(player.UserId)
	local leaseDur = GameConfig.Data.LeaseDuration
	local lostLease = false

	local ok, err = pcall(function()
		(dataStore :: DataStore):UpdateAsync(key, function(oldValue, keyInfo)
			if type(oldValue) == "table" and type(oldValue.Lease) == "table" then
				if oldValue.Lease.Token ~= nil and oldValue.Lease.Token ~= token then
					lostLease = true
					return nil
				end
			end
			local userIds = if keyInfo then keyInfo:GetUserIds() else { player.UserId }
			local metadata = if keyInfo then keyInfo:GetMetadata() else {}
			local newLease = if releaseLease
				then nil
				else {
					JobId = jobId,
					Token = token,
					ExpiresAt = os.time() + leaseDur,
				}
			return {
				Data = snapshot,
				Lease = newLease,
			}, userIds, metadata
		end)
	end)

	entry.Saving = false

	if lostLease then
		entry.State = "locked"
		warn("[PlayerDataService] Lost session lease for", player.UserId, "- halting further writes")
		return false
	end

	if ok then
		entry.Dirty = false
		return true
	else
		warn("[PlayerDataService] Save error for", player.UserId, err)
		return false
	end
end

function PlayerDataService.SaveNow(player: Player)
	task.spawn(saveSession, player, false, false)
end

function PlayerDataService.OnStatChanged(callback: (Player, string, any) -> ())
	table.insert(statChangedCallbacks, callback)
end

function PlayerDataService.NotifyStatChanged(player: Player, statName: string, value: any)
	for _, cb in ipairs(statChangedCallbacks) do
		task.spawn(cb, player, statName, value)
	end
end

function PlayerDataService.IsReady(player: Player): boolean
	local entry = sessions[player]
	return entry ~= nil and (entry.State == "ready" or entry.State == "memory_only")
end

function PlayerDataService.GetStats(player: Player): ProfileData?
	local entry = sessions[player]
	if not entry then
		return nil
	end
	return entry.Data
end

-- Helper for atomic reward grants inside RunTransaction (guarantees TotalWins increments exactly once!)
function PlayerDataService.GrantRewardsInData(data: ProfileData, cash: number, wins: number, strength: number?): { number }
	local newlyUnlockedWorlds: { number } = {}
	if type(cash) == "number" and cash > 0 and cash == cash and cash < math.huge then
		data.Cash += math.floor(cash)
	end
	if type(strength) == "number" and strength > 0 and strength == strength and strength < math.huge then
		data.Strength += math.floor(strength)
	end
	if type(wins) == "number" and wins > 0 and wins == wins and wins < math.huge then
		local intWins = math.floor(wins)
		data.Wins += intWins
		data.TotalWins += intWins
		for _, wId in ipairs(WorldConfig.Order) do
			local wCfg = WorldConfig.GetWorld(wId)
			if wCfg and data.TotalWins >= wCfg.RequiredTotalWins and table.find(data.UnlockedWorlds, wId) == nil then
				ensureWorldInList(data.UnlockedWorlds, wId)
				table.insert(newlyUnlockedWorlds, wId)
			end
		end
	end
	return newlyUnlockedWorlds
end

-- Per-player atomic transaction guard (prevents concurrent multi-field races)
function PlayerDataService.RunTransaction(player: Player, fn: (ProfileData) -> boolean): boolean
	local entry = sessions[player]
	if not entry or inTransaction[player] then
		return false
	end
	inTransaction[player] = true
	local ok, result = pcall(fn, entry.Data)
	inTransaction[player] = nil
	if not ok then
		warn("[PlayerDataService] Transaction error for", player.Name, result)
		return false
	end
	if result then
		entry.Dirty = true
		syncReplicatedState(player, entry.Data)
	end
	return result == true
end

function PlayerDataService.AddStat(player: Player, statName: "Strength" | "Cash" | "Wins", amount: number): number?
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return nil
	end
	local entry = sessions[player]
	if not entry then
		return nil
	end
	local intAmount = math.floor(amount)
	if intAmount <= 0 then
		return nil
	end

	local newValue = (entry.Data :: any)[statName] + intAmount
	;(entry.Data :: any)[statName] = newValue

	-- Wins also permanently increments TotalWins & checks World 2 unlock (150 TotalWins)
	if statName == "Wins" then
		entry.Data.TotalWins += intAmount
		for _, wId in ipairs(WorldConfig.Order) do
			local wCfg = WorldConfig.GetWorld(wId)
			if wCfg and entry.Data.TotalWins >= wCfg.RequiredTotalWins and table.find(entry.Data.UnlockedWorlds, wId) == nil then
				ensureWorldInList(entry.Data.UnlockedWorlds, wId)
				for _, cb in ipairs(statChangedCallbacks) do
					task.spawn(cb, player, "UnlockedWorlds", wId)
				end
			end
		end
	end

	entry.Dirty = true
	syncReplicatedState(player, entry.Data)

	for _, cb in ipairs(statChangedCallbacks) do
		task.spawn(cb, player, statName, newValue)
	end
	return newValue
end

function PlayerDataService.SpendCash(player: Player, cost: number): boolean
	if type(cost) ~= "number" or cost ~= cost or cost <= 0 or cost == math.huge then
		return false
	end
	local entry = sessions[player]
	if not entry then
		return false
	end
	local intCost = math.floor(cost)
	if entry.Data.Cash < intCost then
		return false
	end
	entry.Data.Cash -= intCost
	entry.Dirty = true
	syncReplicatedState(player, entry.Data)
	for _, cb in ipairs(statChangedCallbacks) do
		task.spawn(cb, player, "Cash", entry.Data.Cash)
	end
	return true
end

function PlayerDataService.SetUpgrade(player: Player, fieldName: "GlovesLevel" | "MultiplierLevel" | "AutoTrainUnlocked", value: any): boolean
	local entry = sessions[player]
	if not entry then
		return false
	end
	;(entry.Data :: any)[fieldName] = value
	entry.Dirty = true
	syncReplicatedState(player, entry.Data)
	for _, cb in ipairs(statChangedCallbacks) do
		task.spawn(cb, player, fieldName, value)
	end
	return true
end

function PlayerDataService.HasUnlockedWorld(player: Player, worldId: number): boolean
	if worldId == 1 then
		return true
	end
	local entry = sessions[player]
	if not entry then
		return false
	end
	return table.find(entry.Data.UnlockedWorlds, worldId) ~= nil
end

function PlayerDataService.UnlockWorld(player: Player, worldId: number): boolean
	local worldCfg = WorldConfig.GetWorld(worldId)
	if not worldCfg then
		return false
	end
	local newlyUnlocked = false
	PlayerDataService.RunTransaction(player, function(data)
		if table.find(data.UnlockedWorlds, worldId) ~= nil then
			return false
		end
		if data.TotalWins < worldCfg.RequiredTotalWins then
			return false
		end
		ensureWorldInList(data.UnlockedWorlds, worldId)
		newlyUnlocked = true
		return true
	end)
	if newlyUnlocked then
		for _, cb in ipairs(statChangedCallbacks) do
			task.spawn(cb, player, "UnlockedWorlds", worldId)
		end
	end
	return newlyUnlocked
end

function PlayerDataService.RefreshReplicatedStats(player: Player)
	local entry = sessions[player]
	if entry then
		syncReplicatedState(player, entry.Data)
	end
end

-- Atomic server-authoritative Rebirth (no yields between check and reset!)
function PlayerDataService.PerformRebirth(player: Player): (boolean, string?)
	local failReason: string? = nil
	local success = PlayerDataService.RunTransaction(player, function(data)
		local reqStr = GameConfig.GetRebirthStrengthCost(data.Rebirths)
		local reqWins = GameConfig.GetRebirthWinsCost(data.Rebirths)
		if data.Strength < reqStr then
			failReason = string.format("Need %s Strength to Rebirth!", GameConfig.FormatNumber(reqStr))
			return false
		end
		if data.Wins < reqWins then
			failReason = string.format("Need %s Wins to Rebirth!", GameConfig.FormatNumber(reqWins))
			return false
		end

		-- Pay spendable Wins (TotalWins is NEVER reduced!)
		data.Wins -= reqWins
		-- Increment permanent Rebirths (1st rebirth -> Rebirths = 1 -> 1.65x multiplier!)
		data.Rebirths += 1
		-- Reset temporary progression
		data.Strength = 0
		data.Cash = 0
		data.GlovesLevel = 0
		data.MultiplierLevel = 0
		data.World2EquipLevel = 0
		-- PRESERVED permanently across Rebirth:
		--   * ForgeTemperingLevel, AutoTrainUnlocked, UnlockedWorlds, TotalWins, remaining Wins
		--   * Achievements (permanent!), DailyReward (7-day login cycle!), and active Quests
		return true
	end)

	if not success then
		return false, failReason or "Cannot Rebirth right now."
	end

	-- Turn Auto-Train OFF after Rebirth (unlock stays permanent!) + immediate SaveNow
	player:SetAttribute("AutoTrainEnabled", false)
	PlayerDataService.SaveNow(player)

	-- Notify listeners (ArmEvolutionService resets arm cleanly back to Tier 1!)
	for _, cb in ipairs(statChangedCallbacks) do
		task.spawn(cb, player, "Strength", 0)
		task.spawn(cb, player, "Rebirths", (sessions[player] and sessions[player].Data.Rebirths) or 1)
	end

	return true, nil
end

function PlayerDataService.Init()
	local function onPlayerAdded(player: Player)
		local token = HttpService:GenerateGUID(false)
		local state: ProfileState = "memory_only"
		local data: ProfileData = makeDefaultData()

		if dataStore then
			local key = profileKey(player.UserId)
			local jobId = if game.JobId ~= "" then game.JobId else "StudioSession"
			local leaseDur = GameConfig.Data.LeaseDuration
			state = "failed"

			for attempt = 1, GameConfig.Data.MaxClaimAttempts do
				local outcome: ProfileState = "failed"
				local loadedData: ProfileData? = nil
				local ok, err = pcall(function()
					(dataStore :: DataStore):UpdateAsync(key, function(oldValue, keyInfo)
						local now = os.time()
						if type(oldValue) == "table" and type(oldValue.Lease) == "table" then
							local lease = oldValue.Lease
							if lease.Token ~= token and type(lease.ExpiresAt) == "number" and lease.ExpiresAt > now then
								outcome = "locked"
								return nil
							end
						end
						local payload = if type(oldValue) == "table" and oldValue.Data ~= nil then oldValue.Data else oldValue
						local clean = PlayerDataService.MigrateAndReconcile(payload)
						if not clean then
							outcome = "failed"
							return nil
						end
						loadedData = clean
						outcome = "ready"
						local userIds = if keyInfo then keyInfo:GetUserIds() else { player.UserId }
						local metadata = if keyInfo then keyInfo:GetMetadata() else {}
						return {
							Data = clean,
							Lease = {
								JobId = jobId,
								Token = token,
								ExpiresAt = now + leaseDur,
							},
						}, userIds, metadata
					end)
				end)

				if ok then
					if outcome == "ready" and loadedData then
						state = "ready"
						data = loadedData
						break
					elseif outcome == "locked" then
						if attempt < GameConfig.Data.MaxClaimAttempts then
							task.wait(GameConfig.Data.ClaimRetryBaseDelay * attempt)
						else
							state = "locked"
							break
						end
					else
						state = "failed"
						break
					end
				else
					local errStr = tostring(err)
					if isStudio and (string.find(errStr, "Studio") or string.find(errStr, "403") or string.find(errStr, "API Services")) then
						state = "memory_only"
						data = makeDefaultData()
						break
					end
					if attempt < GameConfig.Data.MaxClaimAttempts then
						task.wait(GameConfig.Data.ClaimRetryBaseDelay * (2 ^ (attempt - 1)) + math.random() * 0.25)
					else
						state = "failed"
						break
					end
				end
			end
		end

		if not player.Parent then
			return
		end

		if state == "locked" then
			player:Kick("Your save data is active in another server. Please rejoin in a few seconds.")
			return
		end

		if state == "failed" then
			player:SetAttribute("DataLoadFailed", true)
			warn("[PlayerDataService] Playing unsaved for", player.Name, "(load failed; will NOT overwrite DataStore)")
		end

		sessions[player] = {
			State = state,
			Data = data,
			SessionToken = token,
			Dirty = false,
			Saving = false,
			NextAutosave = os.clock() + GameConfig.Data.AutosaveInterval + math.random(0, 15),
		}
		syncReplicatedState(player, data)
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, existingPlayer in ipairs(Players:GetPlayers()) do
		task.spawn(onPlayerAdded, existingPlayer)
	end

	Players.PlayerRemoving:Connect(function(player)
		local uid = player.UserId
		inFlightLeaveSaves[uid] = true
		saveSession(player, true, false)
		sessions[player] = nil
		inTransaction[player] = nil
		inFlightLeaveSaves[uid] = nil
	end)

	task.spawn(function()
		while true do
			task.wait(5)
			local now = os.clock()
			for player, entry in pairs(sessions) do
				if entry.State == "ready" and now >= entry.NextAutosave then
					entry.NextAutosave = now + GameConfig.Data.AutosaveInterval
					if entry.Dirty then
						task.spawn(saveSession, player, false, true)
					end
				end
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() then
			return
		end
		local remaining = 0
		for player, entry in pairs(sessions) do
			if entry.State == "ready" then
				remaining += 1
				task.spawn(function()
					saveSession(player, true, false)
					remaining -= 1
				end)
			end
		end
		local deadline = os.clock() + 25
		while (remaining > 0 or next(inFlightLeaveSaves) ~= nil) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return PlayerDataService

