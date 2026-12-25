--!strict
-- Reusable, data-driven Challenge Configuration (Phase 5B).
-- Supports: BreakableWall, DestructibleObstacle, StrengthChallenge, TimedChallenge, BossEncounter, SpecialRewardChallenge.
-- Automatically indexes all WorldConfig walls as BreakableWall (zero duplication with WallService).

local WorldConfig = require(script.Parent:WaitForChild("WorldConfig"))

export type ChallengeType =
	"BreakableWall"
	| "DestructibleObstacle"
	| "StrengthChallenge"
	| "TimedChallenge"
	| "BossEncounter"
	| "SpecialRewardChallenge"

export type RewardBundle = {
	Cash: number,
	Wins: number,
	Strength: number?,
}

export type ChallengeDef = {
	Id: string,
	Name: string,
	ChallengeType: ChallengeType,
	WorldId: number,
	RequiredStrength: number,
	MaxHP: number,
	TimeLimitSeconds: number?,
	CooldownSeconds: number,
	Rewards: RewardBundle,
	IsBlueprint: boolean?, -- true for future challenge types not yet physically built
}

local ChallengeConfig = {}

ChallengeConfig.ChallengeTypes = {
	BreakableWall = "BreakableWall",
	DestructibleObstacle = "DestructibleObstacle",
	StrengthChallenge = "StrengthChallenge",
	TimedChallenge = "TimedChallenge",
	BossEncounter = "BossEncounter",
	SpecialRewardChallenge = "SpecialRewardChallenge",
}

local challengesById: { [string]: ChallengeDef } = {}

local function register(def: ChallengeDef)
	assert(challengesById[def.Id] == nil, "[ChallengeConfig] Duplicate ChallengeId: " .. def.Id)
	assert(WorldConfig.GetWorld(def.WorldId) ~= nil, "[ChallengeConfig] Unknown WorldId for " .. def.Id)
	assert(def.MaxHP > 0, "[ChallengeConfig] MaxHP must be > 0 for " .. def.Id)
	assert(def.CooldownSeconds >= 0, "[ChallengeConfig] CooldownSeconds must be >= 0 for " .. def.Id)
	challengesById[def.Id] = def
end

-- 1. Auto-import all World 1 & World 2 breakable walls from WorldConfig
for _, worldId in ipairs(WorldConfig.Order) do
	local wCfg = WorldConfig.GetWorld(worldId)
	if wCfg then
		for _, w in ipairs(wCfg.Walls) do
			register({
				Id = w.Id,
				Name = w.Name,
				ChallengeType = "BreakableWall",
				WorldId = worldId,
				RequiredStrength = w.RequiredStrength,
				MaxHP = w.MaxHP,
				TimeLimitSeconds = nil,
				CooldownSeconds = w.RespawnTime,
				Rewards = {
					Cash = w.CashReward,
					Wins = w.WinsReward,
				},
				IsBlueprint = false,
			})
		end
	end
end

-- 2. Future challenge blueprints (config-only contracts ready for future arenas/bosses)
local FUTURE_CHALLENGES: { ChallengeDef } = {
	{
		Id = "W1_SpeedBreak_Trial",
		Name = "Meadow Speed-Break Trial",
		ChallengeType = "TimedChallenge",
		WorldId = 1,
		RequiredStrength = 250,
		MaxHP = 6000,
		TimeLimitSeconds = 20,
		CooldownSeconds = 60,
		Rewards = { Cash = 600, Wins = 12 },
		IsBlueprint = true,
	},
	{
		Id = "W2_MagmaBoulder",
		Name = "Volcanic Slag Boulder",
		ChallengeType = "DestructibleObstacle",
		WorldId = 2,
		RequiredStrength = 800,
		MaxHP = 18000,
		TimeLimitSeconds = nil,
		CooldownSeconds = 15,
		Rewards = { Cash = 1800, Wins = 22 },
		IsBlueprint = true,
	},
	{
		Id = "W2_FoundryGolem_Boss",
		Name = "Foundry Iron Golem",
		ChallengeType = "BossEncounter",
		WorldId = 2,
		RequiredStrength = 5000,
		MaxHP = 320000,
		TimeLimitSeconds = 45,
		CooldownSeconds = 120,
		Rewards = { Cash = 15000, Wins = 95 },
		IsBlueprint = true,
	},
}

for _, def in ipairs(FUTURE_CHALLENGES) do
	register(def)
end

function ChallengeConfig.GetChallenge(challengeId: string): ChallengeDef?
	return challengesById[challengeId]
end

function ChallengeConfig.GetChallengesForWorld(worldId: number): { ChallengeDef }
	local out: { ChallengeDef } = {}
	for _, def in pairs(challengesById) do
		if def.WorldId == worldId then
			table.insert(out, def)
		end
	end
	return out
end

function ChallengeConfig.GetChallengesByType(challengeType: ChallengeType): { ChallengeDef }
	local out: { ChallengeDef } = {}
	for _, def in pairs(challengesById) do
		if def.ChallengeType == challengeType then
			table.insert(out, def)
		end
	end
	return out
end

return ChallengeConfig
