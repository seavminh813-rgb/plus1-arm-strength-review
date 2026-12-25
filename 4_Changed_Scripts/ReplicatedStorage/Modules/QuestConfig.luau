--!strict
-- Data-driven Daily & Weekly Quest Definitions (Phase 6B).
-- Uses server-side UTC period keys (Daily = floor(now/86400), Weekly = Monday UTC boundary).

export type QuestCadence = "Daily" | "Weekly"
export type QuestEventType = "TrainCount" | "StrengthGain" | "WallsBroken" | "CashEarned" | "UpgradesBought" | "DailyQuestsClaimed" | "RebirthsDone"

export type QuestDef = {
	Id: string,
	Cadence: QuestCadence,
	Title: string,
	Description: string,
	EventType: QuestEventType,
	Target: number,
	RewardCash: number,
	RewardWins: number,
	RewardStrength: number?,
}

local QuestConfig = {}

QuestConfig.Daily = {
	{
		Id = "D_Train20",
		Cadence = "Daily",
		Title = "Warm-Up Punches",
		Description = "Complete 20 training actions.",
		EventType = "TrainCount",
		Target = 20,
		RewardCash = 150,
		RewardWins = 0,
	},
	{
		Id = "D_Strength100",
		Cadence = "Daily",
		Title = "Power Surge",
		Description = "Gain 100 Strength from training.",
		EventType = "StrengthGain",
		Target = 100,
		RewardCash = 250,
		RewardWins = 2,
	},
	{
		Id = "D_Walls3",
		Cadence = "Daily",
		Title = "Wall Breaker",
		Description = "Destroy 3 breakable walls.",
		EventType = "WallsBroken",
		Target = 3,
		RewardCash = 400,
		RewardWins = 3,
	},
	{
		Id = "D_Upgrades2",
		Cadence = "Daily",
		Title = "Gear Up",
		Description = "Purchase 2 upgrades.",
		EventType = "UpgradesBought",
		Target = 2,
		RewardCash = 350,
		RewardWins = 2,
	},
} :: { QuestDef }

QuestConfig.Weekly = {
	{
		Id = "W_Train150",
		Cadence = "Weekly",
		Title = "Gym Regular",
		Description = "Complete 150 training actions this week.",
		EventType = "TrainCount",
		Target = 150,
		RewardCash = 2500,
		RewardWins = 15,
	},
	{
		Id = "W_Walls25",
		Cadence = "Weekly",
		Title = "Demolition Crew",
		Description = "Destroy 25 breakable walls this week.",
		EventType = "WallsBroken",
		Target = 25,
		RewardCash = 6000,
		RewardWins = 35,
	},
	{
		Id = "W_DailyClaim5",
		Cadence = "Weekly",
		Title = "Consistent Lifter",
		Description = "Claim 5 Daily Quests this week.",
		EventType = "DailyQuestsClaimed",
		Target = 5,
		RewardCash = 4000,
		RewardWins = 25,
	},
	{
		Id = "W_Rebirth1",
		Cadence = "Weekly",
		Title = "Reborn Stronger",
		Description = "Perform 1 Rebirth this week.",
		EventType = "RebirthsDone",
		Target = 1,
		RewardCash = 8000,
		RewardWins = 50,
	},
} :: { QuestDef }

local byId: { [string]: QuestDef } = {}
for _, list in ipairs({ QuestConfig.Daily, QuestConfig.Weekly }) do
	for _, q in ipairs(list) do
		assert(byId[q.Id] == nil, "[QuestConfig] Duplicate QuestId: " .. q.Id)
		assert(q.Target > 0, "[QuestConfig] Target must be > 0 for " .. q.Id)
		byId[q.Id] = q
	end
end

function QuestConfig.GetQuest(id: string): QuestDef?
	return byId[id]
end

-- Server UTC period keys (controllable `now` for deterministic boundary testing)
function QuestConfig.GetDailyPeriod(nowUnix: number?): number
	local t = nowUnix or os.time()
	return math.floor(t / 86400)
end

-- 1970-01-01 was Thursday (+345600s aligns week boundary cleanly to Monday 00:00 UTC)
function QuestConfig.GetWeeklyPeriod(nowUnix: number?): number
	local t = nowUnix or os.time()
	return math.floor((t + 345600) / 604800)
end

return QuestConfig
