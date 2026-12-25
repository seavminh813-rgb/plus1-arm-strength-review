--!strict
-- Server-authoritative Permanent Achievement Service (Phase 6B).
-- Achievements persist across Rebirths and never reset.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AchievementConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("AchievementConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local AchievementService = {}

-- Server-only metric update hook (NEVER wired to a client RemoteEvent!)
function AchievementService.RecordMetric(player: Player, metricKey: AchievementConfig.MetricKey, valueOrDelta: number, isAbsolute: boolean?)
	if type(valueOrDelta) ~= "number" or valueOrDelta ~= valueOrDelta or valueOrDelta <= 0 or valueOrDelta == math.huge then
		return
	end
	if not PlayerDataService.IsReady(player) then
		return
	end
	local intVal = math.floor(valueOrDelta)
	if intVal <= 0 then
		return
	end

	local newlyUnlocked: { AchievementConfig.AchievementDef } = {}

	PlayerDataService.RunTransaction(player, function(data)
		local prev = data.Achievements.Metrics[metricKey] or 0
		local nextVal = if isAbsolute then math.max(prev, intVal) else (prev + intVal)
		local changed = (nextVal ~= prev)
		if changed then
			data.Achievements.Metrics[metricKey] = nextVal
		end

		for _, def in ipairs(AchievementConfig.List) do
			if def.Metric == metricKey and data.Achievements.Unlocked[def.Id] ~= true then
				if nextVal >= def.Target then
					data.Achievements.Unlocked[def.Id] = true
					table.insert(newlyUnlocked, def)
					changed = true
				end
			end
		end

		return changed
	end)

	for _, def in ipairs(newlyUnlocked) do
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "AchievementUnlocked",
			AchievementId = def.Id,
			Title = def.Title,
			RewardCash = def.RewardCash,
			RewardWins = def.RewardWins,
		})
	end
end

-- Atomic server-authoritative achievement reward claim (marks claimed BEFORE crediting rewards)
function AchievementService.ClaimAchievement(player: Player, achId: any): (boolean, string?)
	if type(achId) ~= "string" or #achId == 0 or #achId > 40 then
		Remotes.RecordViolation(player)
		return false, "Invalid achievement id."
	end
	local def = AchievementConfig.GetAchievement(achId)
	if not def then
		Remotes.RecordViolation(player)
		return false, "Unknown achievement."
	end
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end

	local failReason: string? = nil
	local unlockedWorlds: { number } = {}

	local ok = PlayerDataService.RunTransaction(player, function(data)
		if data.Achievements.Claimed[def.Id] == true then
			failReason = "Achievement already claimed!"
			return false
		end
		if data.Achievements.Unlocked[def.Id] ~= true then
			-- Re-verify metric in case of edge reconciliation
			local cur = data.Achievements.Metrics[def.Metric] or 0
			if cur >= def.Target then
				data.Achievements.Unlocked[def.Id] = true
			else
				failReason = "Achievement not unlocked yet!"
				return false
			end
		end

		-- Mark claimed BEFORE crediting rewards
		data.Achievements.Claimed[def.Id] = true
		unlockedWorlds = PlayerDataService.GrantRewardsInData(data, def.RewardCash, def.RewardWins, nil)
		return true
	end)

	if not ok then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "RetentionDenied",
			Reason = failReason or "Cannot claim achievement.",
		})
		return false, failReason
	end

	for _, wId in ipairs(unlockedWorlds) do
		PlayerDataService.NotifyStatChanged(player, "UnlockedWorlds", wId)
	end
	PlayerDataService.SaveNow(player)

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "AchievementClaimed",
		AchievementId = def.Id,
		Title = def.Title,
		RewardCash = def.RewardCash,
		RewardWins = def.RewardWins,
	})
	return true, nil
end

function AchievementService.Init()
	-- Listen to permanent world unlocks from PlayerDataService (covers all unlock paths cleanly)
	PlayerDataService.OnStatChanged(function(player, statName, value)
		if statName == "UnlockedWorlds" and value == 2 then
			AchievementService.RecordMetric(player, "World2Unlocked", 1, true)
		end
	end)
end

return AchievementService
