--!strict
-- Expandable, data-driven Training Activity Configuration (Phase 5B).
-- Supports: Dummy, Dumbbell, PullUpBar, WeightMachine, SpecialMachine.
-- Automatically imports all WorldConfig dummies for 100% backward compatibility.

local GameConfig = require(script.Parent:WaitForChild("GameConfig"))
local WorldConfig = require(script.Parent:WaitForChild("WorldConfig"))

export type ActivityType = "Dummy" | "Dumbbell" | "PullUpBar" | "WeightMachine" | "SpecialMachine"
export type InteractionMode = "Punch" | "Rep" | "Hold"

export type ActivityDef = {
	Id: string,
	Name: string,
	ActivityType: ActivityType,
	InteractionMode: InteractionMode,
	WorldId: number,
	RequiredStrength: number,
	RequiredEquipLevel: number?,
	BaseStrengthReward: number,
	Cooldown: number,
	MaxRange: number,
	UpgradeBonusScale: number, -- 1.0 = full Gloves bonus; 0.5 = half; etc.
	IsBlueprint: boolean?,     -- true for future equipment not yet physically placed in Workspace
}

local TrainingActivityConfig = {}

TrainingActivityConfig.ActivityTypes = {
	Dummy = "Dummy",
	Dumbbell = "Dumbbell",
	PullUpBar = "PullUpBar",
	WeightMachine = "WeightMachine",
	SpecialMachine = "SpecialMachine",
}

local activitiesById: { [string]: ActivityDef } = {}

local function register(def: ActivityDef)
	assert(activitiesById[def.Id] == nil, "[TrainingActivityConfig] Duplicate ActivityId: " .. def.Id)
	assert(WorldConfig.GetWorld(def.WorldId) ~= nil, "[TrainingActivityConfig] Unknown WorldId for " .. def.Id)
	assert(def.BaseStrengthReward >= 1, "[TrainingActivityConfig] BaseStrengthReward must be >= 1 for " .. def.Id)
	assert(def.Cooldown >= 0.15, "[TrainingActivityConfig] Cooldown must be >= 0.15s for " .. def.Id)
	assert(def.MaxRange >= 4, "[TrainingActivityConfig] MaxRange must be >= 4 for " .. def.Id)
	activitiesById[def.Id] = def
end

-- 1. Auto-import all punching dummies from WorldConfig (World 1 & World 2)
for _, worldId in ipairs(WorldConfig.Order) do
	local wCfg = WorldConfig.GetWorld(worldId)
	if wCfg then
		for _, d in ipairs(wCfg.Dummies) do
			register({
				Id = d.Id,
				Name = d.Name,
				ActivityType = "Dummy",
				InteractionMode = "Punch",
				WorldId = worldId,
				RequiredStrength = 0,
				BaseStrengthReward = wCfg.BaseStrengthPerPunch,
				Cooldown = GameConfig.Training.Cooldown,
				MaxRange = GameConfig.Training.MaxRange,
				UpgradeBonusScale = 1.0,
				IsBlueprint = false,
			})
		end
	end
end

-- 2. Future expandable activity blueprints (data-driven contracts ready for physical models later;
--    compatible with Folk-PullUpBar-Pack rep loops and future gym equipment without rewriting TrainingService)
local FUTURE_ACTIVITIES: { ActivityDef } = {
	{
		Id = "W1_Dumbbell_1",
		Name = "Meadow Iron Dumbbell",
		ActivityType = "Dumbbell",
		InteractionMode = "Rep",
		WorldId = 1,
		RequiredStrength = 25,
		BaseStrengthReward = 2,
		Cooldown = 0.55,
		MaxRange = 10,
		UpgradeBonusScale = 1.0,
		IsBlueprint = true,
	},
	{
		Id = "W1_PullUpBar_1",
		Name = "Plaza Pull-Up Bar",
		ActivityType = "PullUpBar",
		InteractionMode = "Rep",
		WorldId = 1,
		RequiredStrength = 100,
		BaseStrengthReward = 3,
		Cooldown = 0.70,
		MaxRange = 10,
		UpgradeBonusScale = 1.0,
		IsBlueprint = true,
	},
	{
		Id = "W2_VolcanicDumbbell",
		RequiredEquipLevel = 1,
		Name = "Volcanic Dumbbell",
		ActivityType = "Dumbbell",
		InteractionMode = "Rep",
		WorldId = 2,
		RequiredStrength = 500,
		BaseStrengthReward = 8,
		Cooldown = 0.50,
		MaxRange = 10,
		UpgradeBonusScale = 1.0,
		IsBlueprint = true,
	},
	{
		Id = "W2_MagmaPullUpBar",
		RequiredEquipLevel = 2,
		Name = "Magma Pull-Up Bar",
		ActivityType = "PullUpBar",
		InteractionMode = "Rep",
		WorldId = 2,
		RequiredStrength = 2500,
		BaseStrengthReward = 14,
		Cooldown = 0.65,
		MaxRange = 10,
		UpgradeBonusScale = 1.0,
		IsBlueprint = true,
	},
	{
		Id = "W2_CorePressMachine",
		RequiredEquipLevel = 3,
		Name = "Core Press Machine",
		ActivityType = "WeightMachine",
		InteractionMode = "Hold",
		WorldId = 2,
		RequiredStrength = 8000,
		BaseStrengthReward = 24,
		Cooldown = 0.70,
		MaxRange = 12,
		UpgradeBonusScale = 1.0,
		IsBlueprint = true,
	},
}

for _, def in ipairs(FUTURE_ACTIVITIES) do
	register(def)
end

function TrainingActivityConfig.GetActivity(activityId: string): ActivityDef?
	return activitiesById[activityId]
end

function TrainingActivityConfig.GetActivitiesForWorld(worldId: number): { ActivityDef }
	local list: { ActivityDef } = {}
	for _, def in pairs(activitiesById) do
		if def.WorldId == worldId then
			table.insert(list, def)
		end
	end
	return list
end

-- Single-application reward formula using GameConfig.ComputeStrengthPerPunch
function TrainingActivityConfig.ComputeReward(activity: ActivityDef, glovesLevel: number, multLevel: number, rebirthCount: number): number
	if activity.UpgradeBonusScale == 1.0 then
		return GameConfig.ComputeStrengthPerPunch(glovesLevel, multLevel, rebirthCount, activity.BaseStrengthReward)
	end
	local gCfg = GameConfig.Upgrades.Items.Gloves
	local mCfg = GameConfig.Upgrades.Items.Multiplier
	local glovesBonus = if glovesLevel > 0 then (gCfg.BonusPerLevel[math.min(glovesLevel, #gCfg.BonusPerLevel)] or 0) else 0
	local scaledGloves = glovesBonus * math.max(0, activity.UpgradeBonusScale)
	local mult = if multLevel > 0 then (mCfg.Multipliers[math.min(multLevel, #mCfg.Multipliers)] or 1) else 1
	local rebMult = GameConfig.GetRebirthMultiplier(rebirthCount)
	return math.max(1, math.floor((activity.BaseStrengthReward + scaledGloves) * mult * rebMult + 0.5))
end

return TrainingActivityConfig
