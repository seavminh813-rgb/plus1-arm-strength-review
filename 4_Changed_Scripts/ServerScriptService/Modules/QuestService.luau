--!strict
-- Server-authoritative Daily & Weekly Quest Service (Phase 6B).
-- Tracks progress strictly from legitimate server gameplay hooks (never trusts client events).
-- Supports controllable server `nowUnix` parameter for deterministic UTC boundary reset tests.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local QuestConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("QuestConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local QuestService = {}

function QuestService.EnsurePeriodsInData(data: PlayerDataService.ProfileData, nowUnix: number?): boolean
	local changed = false
	local curDaily = QuestConfig.GetDailyPeriod(nowUnix)
	local curWeekly = QuestConfig.GetWeeklyPeriod(nowUnix)

	if data.Quests.DailyPeriod ~= curDaily then
		data.Quests.DailyPeriod = curDaily
		data.Quests.DailyProgress = {}
		data.Quests.DailyClaimed = {}
		changed = true
	end

	if data.Quests.WeeklyPeriod ~= curWeekly then
		data.Quests.WeeklyPeriod = curWeekly
		data.Quests.WeeklyProgress = {}
		data.Quests.WeeklyClaimed = {}
		changed = true
	end

	return changed
end

function QuestService.EnsurePlayerPeriods(player: Player, nowUnix: number?): boolean
	if not PlayerDataService.IsReady(player) then
		return false
	end
	return PlayerDataService.RunTransaction(player, function(data)
		return QuestService.EnsurePeriodsInData(data, nowUnix)
	end)
end

-- Server-only gameplay event hook (NEVER wired to a client RemoteEvent!)
function QuestService.RecordEvent(player: Player, eventType: QuestConfig.QuestEventType, amount: number, nowUnix: number?)
	if type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge then
		return
	end
	if not PlayerDataService.IsReady(player) then
		return
	end
	local intAmount = math.floor(amount)
	if intAmount <= 0 then
		return
	end

	PlayerDataService.RunTransaction(player, function(data)
		local changed = QuestService.EnsurePeriodsInData(data, nowUnix)

		for _, q in ipairs(QuestConfig.Daily) do
			if q.EventType == eventType and data.Quests.DailyClaimed[q.Id] ~= true then
				local prev = data.Quests.DailyProgress[q.Id] or 0
				if prev < q.Target then
					data.Quests.DailyProgress[q.Id] = math.min(q.Target, prev + intAmount)
					changed = true
				end
			end
		end

		for _, q in ipairs(QuestConfig.Weekly) do
			if q.EventType == eventType and data.Quests.WeeklyClaimed[q.Id] ~= true then
				local prev = data.Quests.WeeklyProgress[q.Id] or 0
				if prev < q.Target then
					data.Quests.WeeklyProgress[q.Id] = math.min(q.Target, prev + intAmount)
					changed = true
				end
			end
		end

		return changed
	end)
end

-- Atomic server-authoritative quest reward claim (marks claimed BEFORE crediting rewards)
function QuestService.ClaimQuest(player: Player, questId: any, nowUnix: number?): (boolean, string?)
	if type(questId) ~= "string" or #questId == 0 or #questId > 40 then
		Remotes.RecordViolation(player)
		return false, "Invalid quest id."
	end
	local def = QuestConfig.GetQuest(questId)
	if not def then
		Remotes.RecordViolation(player)
		return false, "Unknown quest."
	end
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end

	local failReason: string? = nil
	local unlockedWorlds: { number } = {}

	local ok = PlayerDataService.RunTransaction(player, function(data)
		QuestService.EnsurePeriodsInData(data, nowUnix)

		local progMap = if def.Cadence == "Daily" then data.Quests.DailyProgress else data.Quests.WeeklyProgress
		local claimMap = if def.Cadence == "Daily" then data.Quests.DailyClaimed else data.Quests.WeeklyClaimed

		if claimMap[def.Id] == true then
			failReason = "Quest already claimed!"
			return false
		end

		local cur = progMap[def.Id] or 0
		if cur < def.Target then
			failReason = "Quest not completed yet!"
			return false
		end

		-- Mark claimed BEFORE crediting rewards (prevents any duplicate payout!)
		claimMap[def.Id] = true
		unlockedWorlds = PlayerDataService.GrantRewardsInData(data, def.RewardCash, def.RewardWins, def.RewardStrength)

		-- Claiming a Daily quest automatically progresses Weekly "DailyQuestsClaimed"
		if def.Cadence == "Daily" then
			for _, wq in ipairs(QuestConfig.Weekly) do
				if wq.EventType == "DailyQuestsClaimed" and data.Quests.WeeklyClaimed[wq.Id] ~= true then
					local wPrev = data.Quests.WeeklyProgress[wq.Id] or 0
					if wPrev < wq.Target then
						data.Quests.WeeklyProgress[wq.Id] = math.min(wq.Target, wPrev + 1)
					end
				end
			end
		end

		return true
	end)

	if not ok then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "RetentionDenied",
			Reason = failReason or "Cannot claim quest.",
		})
		return false, failReason
	end

	for _, wId in ipairs(unlockedWorlds) do
		PlayerDataService.NotifyStatChanged(player, "UnlockedWorlds", wId)
	end
	PlayerDataService.SaveNow(player)

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "QuestClaimed",
		QuestId = def.Id,
		Title = def.Title,
		RewardCash = def.RewardCash,
		RewardWins = def.RewardWins,
	})
	return true, nil
end

function QuestService.Init()
	local function onPlayer(player: Player)
		task.defer(function()
			for _ = 1, 20 do
				if not player.Parent then return end
				if PlayerDataService.IsReady(player) then
					QuestService.EnsurePlayerPeriods(player)
					return
				end
				task.wait(0.25)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
end

return QuestService
