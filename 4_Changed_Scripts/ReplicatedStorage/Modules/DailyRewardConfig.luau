--!strict
-- 7-Day Daily Login Reward Schedule (Phase 6B).
-- Policy: Server-authoritative UTC day index (floor(os.time()/86400)).
-- Missed-Day Policy: NO harsh streak-loss penalty — missing a day simply resumes at the next
-- unclaimed day in the 7-day cycle on your next login, wrapping Day 7 -> Day 1 after claiming Day 7.
-- This maximizes casual player retention while strictly preventing same-day or client-clock farming.

export type DailyDayDef = {
	Day: number,
	Title: string,
	RewardCash: number,
	RewardWins: number,
	IsGrandPrize: boolean?,
}

local DailyRewardConfig = {}

DailyRewardConfig.ResetPolicy = "UTC_DAY_NO_STREAK_PENALTY"
DailyRewardConfig.CycleLength = 7

DailyRewardConfig.Days = {
	{ Day = 1, Title = "Day 1", RewardCash = 150,   RewardWins = 0 },
	{ Day = 2, Title = "Day 2", RewardCash = 350,   RewardWins = 2 },
	{ Day = 3, Title = "Day 3", RewardCash = 750,   RewardWins = 4 },
	{ Day = 4, Title = "Day 4", RewardCash = 1500,  RewardWins = 8 },
	{ Day = 5, Title = "Day 5", RewardCash = 3000,  RewardWins = 15 },
	{ Day = 6, Title = "Day 6", RewardCash = 6000,  RewardWins = 25 },
	{ Day = 7, Title = "Day 7", RewardCash = 15000, RewardWins = 50, IsGrandPrize = true },
} :: { DailyDayDef }

function DailyRewardConfig.GetDay(dayIndex: number): DailyDayDef?
	return DailyRewardConfig.Days[dayIndex]
end

function DailyRewardConfig.GetUtcDayIndex(nowUnix: number?): number
	local t = nowUnix or os.time()
	return math.floor(t / 86400)
end

return DailyRewardConfig
