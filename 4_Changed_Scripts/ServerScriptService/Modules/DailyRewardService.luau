--!strict
-- Server-authoritative 7-Day Daily Login Reward Service (Phase 6B).
-- Uses server UTC day index floor(os.time()/86400); ignores client clock completely.
-- Policy: UTC_DAY_NO_STREAK_PENALTY (missing a day resumes at next unclaimed day; wraps 7 -> 1).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DailyRewardConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("DailyRewardConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local DailyRewardService = {}

function DailyRewardService.CanClaimToday(data: PlayerDataService.ProfileData, nowUnix: number?): boolean
	return data.DailyReward.LastClaimDay < DailyRewardConfig.GetUtcDayIndex(nowUnix)
end

function DailyRewardService.GetNextCycleDay(data: PlayerDataService.ProfileData): number
	return (data.DailyReward.CycleDay % DailyRewardConfig.CycleLength) + 1
end

-- Atomic server-authoritative daily claim (zero client arguments trusted!)
function DailyRewardService.ClaimDaily(player: Player, nowUnix: number?): (boolean, string?)
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end

	local failReason: string? = nil
	local claimedDef: DailyRewardConfig.DailyDayDef? = nil
	local unlockedWorlds: { number } = {}

	local ok = PlayerDataService.RunTransaction(player, function(data)
		local today = DailyRewardConfig.GetUtcDayIndex(nowUnix)
		if data.DailyReward.LastClaimDay >= today then
			failReason = "Already claimed today! Come back tomorrow."
			return false
		end

		local nextDay = DailyRewardService.GetNextCycleDay(data)
		local dayDef = DailyRewardConfig.GetDay(nextDay)
		if not dayDef then
			failReason = "Invalid daily reward schedule."
			return false
		end

		-- Mark claimed BEFORE crediting rewards (strictly prevents same-day/reconnect/restart double claim!)
		data.DailyReward.LastClaimDay = today
		data.DailyReward.CycleDay = nextDay
		data.DailyReward.TotalClaims += 1

		claimedDef = dayDef
		unlockedWorlds = PlayerDataService.GrantRewardsInData(data, dayDef.RewardCash, dayDef.RewardWins, nil)
		return true
	end)

	if not ok or not claimedDef then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "RetentionDenied",
			Reason = failReason or "Cannot claim daily reward.",
		})
		return false, failReason
	end

	for _, wId in ipairs(unlockedWorlds) do
		PlayerDataService.NotifyStatChanged(player, "UnlockedWorlds", wId)
	end
	PlayerDataService.SaveNow(player)

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "DailyClaimed",
		Day = claimedDef.Day,
		Title = claimedDef.Title,
		RewardCash = claimedDef.RewardCash,
		RewardWins = claimedDef.RewardWins,
	})
	return true, nil
end

function DailyRewardService.Init()
	-- Purely server-driven; remote routing is handled centrally in GameServer on ClaimRetentionReward.
end

return DailyRewardService
