--!strict
-- Permanent Achievement Definitions (Phase 6B).
-- Achievements NEVER reset on Rebirth and are permanently persisted in PlayerDataService Schema v5.

export type AchievementCategory = "Strength" | "Walls" | "Upgrades" | "Rebirth" | "Exploration"
export type MetricKey = "MaxStrength" | "WallsBroken" | "UpgradesBought" | "Rebirths" | "World2Unlocked" | "TrainedWorld2"

export type AchievementDef = {
	Id: string,
	Category: AchievementCategory,
	Title: string,
	Description: string,
	Metric: MetricKey,
	Target: number,
	RewardCash: number,
	RewardWins: number,
}

local AchievementConfig = {}

AchievementConfig.List = {
	-- Strength milestones
	{ Id = "A_Str50",    Category = "Strength",    Title = "First Flex",       Description = "Reach 50 Strength.",            Metric = "MaxStrength",    Target = 50,    RewardCash = 100,   RewardWins = 0 },
	{ Id = "A_Str1K",    Category = "Strength",    Title = "Heavy Hitter",     Description = "Reach 1,000 Strength.",         Metric = "MaxStrength",    Target = 1000,  RewardCash = 1000,  RewardWins = 5 },
	{ Id = "A_Str50K",   Category = "Strength",    Title = "Titan Arm",        Description = "Reach 50,000 Strength.",        Metric = "MaxStrength",    Target = 50000, RewardCash = 15000, RewardWins = 30 },
	-- Wall destruction
	{ Id = "A_Wall1",    Category = "Walls",       Title = "First Breach",     Description = "Destroy your first wall.",      Metric = "WallsBroken",    Target = 1,     RewardCash = 75,    RewardWins = 0 },
	{ Id = "A_Wall25",   Category = "Walls",       Title = "Wrecking Ball",    Description = "Destroy 25 walls total.",       Metric = "WallsBroken",    Target = 25,    RewardCash = 1500,  RewardWins = 10 },
	{ Id = "A_Wall100",  Category = "Walls",       Title = "Unstoppable",      Description = "Destroy 100 walls total.",      Metric = "WallsBroken",    Target = 100,   RewardCash = 10000, RewardWins = 40 },
	-- Upgrades
	{ Id = "A_Upg1",     Category = "Upgrades",    Title = "First Upgrade",    Description = "Purchase your first upgrade.",  Metric = "UpgradesBought", Target = 1,     RewardCash = 100,   RewardWins = 0 },
	{ Id = "A_Upg10",    Category = "Upgrades",    Title = "Equipped Pro",     Description = "Purchase 10 upgrades total.",   Metric = "UpgradesBought", Target = 10,    RewardCash = 2000,  RewardWins = 10 },
	-- Rebirth
	{ Id = "A_Reb1",     Category = "Rebirth",     Title = "Born Again",       Description = "Perform your first Rebirth.",   Metric = "Rebirths",       Target = 1,     RewardCash = 2500,  RewardWins = 15 },
	{ Id = "A_Reb5",     Category = "Rebirth",     Title = "Prestige Master",  Description = "Reach 5 Rebirths.",             Metric = "Rebirths",       Target = 5,     RewardCash = 25000, RewardWins = 75 },
	-- Exploration
	{ Id = "A_World2",   Category = "Exploration", Title = "Foundry Explorer", Description = "Unlock World 2 (150 TotalWins).", Metric = "World2Unlocked", Target = 1,     RewardCash = 5000,  RewardWins = 20 },
	{ Id = "A_TrainW2",  Category = "Exploration", Title = "Volcanic Rep",     Description = "Complete a training rep in W2.", Metric = "TrainedWorld2",  Target = 1,     RewardCash = 3000,  RewardWins = 10 },
} :: { AchievementDef }

local byId: { [string]: AchievementDef } = {}
for _, a in ipairs(AchievementConfig.List) do
	assert(byId[a.Id] == nil, "[AchievementConfig] Duplicate AchievementId: " .. a.Id)
	assert(a.Target > 0, "[AchievementConfig] Target must be > 0 for " .. a.Id)
	byId[a.Id] = a
end

function AchievementConfig.GetAchievement(id: string): AchievementDef?
	return byId[id]
end

return AchievementConfig
