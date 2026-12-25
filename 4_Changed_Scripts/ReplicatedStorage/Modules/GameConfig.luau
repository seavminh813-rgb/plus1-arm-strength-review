--!strict
-- Centralized configuration for +1 Arm Strength (Phase 5D/6A.1 — Approved Economy, World 2 Sinks, Rebirth & Schema v4)
-- Single source of truth shared by Server and Client (never duplicate formulas in GUI!).

local GameConfig = {}

GameConfig.StartingStats = {
	Strength = 0,
	Cash = 0,
	Wins = 0,
	TotalWins = 0,
	Rebirths = 0,
	GlovesLevel = 0,
	MultiplierLevel = 0,
	AutoTrainUnlocked = false,
	World2EquipLevel = 0,
	ForgeTemperingLevel = 0,
	UnlockedWorlds = { 1 },
}

GameConfig.Data = {
	LiveStoreName = "ArmStrength_MVP_v1",
	StudioStoreName = "ArmStrength_MVP_Studio_v1",
	IsolatedTestStoreName = "ArmStrength_PersistenceTest_Isolated_v1",
	SchemaVersion = 5,
	LeaseDuration = 180,
	AutosaveInterval = 60,
	MinBudgetForAutosave = 10,
	MaxClaimAttempts = 5,
	ClaimRetryBaseDelay = 0.75,
}

GameConfig.Remotes = {
	FolderName = "Remotes",
	Events = {
		"TrainPunch",
		"WallPunch",
		"FeedbackEvent",
		"PurchaseUpgrade",
		"ToggleAutoTrain",
		"RequestRebirth",
		"RequestWorldTravel",
		"TrainActivity",
		"ClaimRetentionReward",
	},
}

GameConfig.Training = {
	StrengthPerPunch = 1,
	Cooldown = 0.40,
	AutoTrainInterval = 0.75, -- meaningfully slower than manual 0.40s
	MaxRange = 13,
	RateLimitPerSecond = 5,
	Dummies = {
		{
			Id = "Dummy_1",
			Name = "Station 1",
			Position = Vector3.new(-28, 0, -14),
			FacingYaw = 70,
			Color = Color3.fromRGB(88, 178, 255),
			AccentColor = Color3.fromRGB(255, 209, 64),
		},
		{
			Id = "Dummy_2",
			Name = "Station 2",
			Position = Vector3.new(-32, 0, 0),
			FacingYaw = 90,
			Color = Color3.fromRGB(76, 214, 138),
			AccentColor = Color3.fromRGB(255, 209, 64),
		},
		{
			Id = "Dummy_3",
			Name = "Station 3",
			Position = Vector3.new(-28, 0, 14),
			FacingYaw = 110,
			Color = Color3.fromRGB(255, 154, 86),
			AccentColor = Color3.fromRGB(255, 209, 64),
		},
	},
}

GameConfig.Upgrades = {
	Order = { "Gloves", "Multiplier", "AutoTrain", "World2Equip", "ForgeTempering" },
	Items = {
		Gloves = {
			Id = "Gloves",
			Name = "Training Gloves",
			Description = "Boosts base Strength gained per punch (Lv6-10 Forged Gloves require World 2).",
			MaxLevel = 10,
			World1MaxLevel = 5,
			Prices = { 60, 240, 900, 3200, 11000, 35000, 110000, 340000, 1050000, 3200000 },
			BonusPerLevel = { 1, 3, 6, 11, 18, 28, 42, 62, 90, 130 },
			CardHexes = { "64C8FF", "2B92F5", "1862C8" },
			Badge = "GLV",
		},
		Multiplier = {
			Id = "Multiplier",
			Name = "Strength Multiplier",
			Description = "Multiplies all Strength earned from training (Lv6-10 Foundry Multipliers require World 2).",
			MaxLevel = 10,
			World1MaxLevel = 5,
			Prices = { 200, 800, 3000, 10500, 35000, 95000, 290000, 880000, 2600000, 7800000 },
			Multipliers = { 1.4, 1.9, 2.6, 3.6, 5.0, 6.5, 8.5, 11.0, 14.5, 19.0 },
			CardHexes = { "C996FF", "8E4BFF", "6122D4" },
			Badge = "x2+",
		},
		AutoTrain = {
			Id = "AutoTrain",
			Name = "Auto-Train",
			Description = "Auto-punches the nearest eligible training station in range.",
			MaxLevel = 1,
			Prices = { 500 },
			CardHexes = { "FFE46E", "F7AE24", "D47C08" },
			Badge = "AUTO",
		},
		World2Equip = {
			Id = "World2Equip",
			Name = "Foundry Equipment",
			Description = "Unlocks Volcanic Dumbbell (+8), Magma Pull-Up Bar (+14), and Core Press Machine (+24).",
			MaxLevel = 3,
			RequiresWorld = 2,
			Prices = { 25000, 120000, 600000 },
			RequiredStrength = { 500, 2500, 8000 },
			ActivityIds = { "W2_VolcanicDumbbell", "W2_MagmaPullUpBar", "W2_CorePressMachine" },
			BaseStrength = { 8, 14, 24 },
			CardHexes = { "FF9A56", "E65C2E", "9E2E14" },
			Badge = "EQP",
		},
		ForgeTempering = {
			Id = "ForgeTempering",
			Name = "Forge Tempering",
			Description = "Permanent: +8% Wall Damage & +5% Cash per level (max +40% / +25%, survives Rebirth).",
			MaxLevel = 5,
			RequiresWorld = 2,
			IsPermanent = true,
			Prices = { 50000, 250000, 1250000, 6000000, 30000000 },
			WallDamageBonusPerLevel = 0.08,
			CashBonusPerLevel = 0.05,
			CardHexes = { "FF6B8B", "D92B5B", "8A1238" },
			Badge = "TMP",
		},
	},
	RateLimitPerSecond = 4,
}

GameConfig.Rebirth = {
	BaseStrength = 5000,
	StrengthGrowth = 2.2,
	BaseWins = 200,
	WinsGrowth = 1.8,
	MultiplierBase = 1.65, -- 1st rebirth (RebirthCount=1) grants 1.65x
	RateLimitPerSecond = 2,
}

GameConfig.Worlds = {
	[1] = { Id = 1, Name = "Meadow Plaza", RequiredTotalWins = 0 },
	[2] = { Id = 2, Name = "Volcanic Foundry", RequiredTotalWins = 150 },
}

GameConfig.ArmTiers = {
	{
		Id = 1,
		Name = "Beginner",
		Subtitle = "Normal Arm",
		MinStrength = 0,
		DamageMultiplier = 1.0,
		AccentColor = Color3.fromRGB(116, 188, 255),
	},
	{
		Id = 2,
		Name = "Enhanced",
		Subtitle = "Muscular Arm",
		MinStrength = 35,
		DamageMultiplier = 2.2,
		AccentColor = Color3.fromRGB(255, 184, 56),
	},
	{
		Id = 3,
		Name = "Cybernetic",
		Subtitle = "Giant Gauntlet",
		MinStrength = 500,
		DamageMultiplier = 5.0,
		AccentColor = Color3.fromRGB(48, 224, 255),
	},
}

GameConfig.WallCombat = {
	Cooldown = 0.45,
	MaxRange = 16,
	RateLimitPerSecond = 5,
	BaseDamage = 2,
	StrengthDamageScale = 0.5,
	AssistWindowSeconds = 8,
}

GameConfig.Walls = {
	{
		Id = "Wall_1",
		Name = "Wood Stud Wall",
		Order = 1,
		Position = Vector3.new(24, 0, 0),
		RequiredStrength = 0,
		MaxHP = 20,
		CashReward = 25,
		WinsReward = 1,
		RespawnTime = 6,
		Color = Color3.fromRGB(196, 134, 72),
		TrimColor = Color3.fromRGB(134, 84, 40),
		AccentColor = Color3.fromRGB(232, 178, 112),
		Material = Enum.Material.WoodPlanks,
	},
	{
		Id = "Wall_2",
		Name = "Red Brick Wall",
		Order = 2,
		Position = Vector3.new(44, 0, 0),
		RequiredStrength = 35,
		MaxHP = 150,
		CashReward = 80,
		WinsReward = 2,
		RespawnTime = 8,
		Color = Color3.fromRGB(224, 62, 62),
		TrimColor = Color3.fromRGB(154, 34, 34),
		AccentColor = Color3.fromRGB(255, 116, 98),
		Material = Enum.Material.Plastic,
	},
	{
		Id = "Wall_3",
		Name = "Steel Stud Wall",
		Order = 3,
		Position = Vector3.new(64, 0, 0),
		RequiredStrength = 150,
		MaxHP = 850,
		CashReward = 250,
		WinsReward = 5,
		RespawnTime = 10,
		Color = Color3.fromRGB(154, 168, 188),
		TrimColor = Color3.fromRGB(88, 102, 122),
		AccentColor = Color3.fromRGB(255, 206, 54),
		Material = Enum.Material.Metal,
	},
	{
		Id = "Wall_4",
		Name = "Emerald Stud Wall",
		Order = 4,
		Position = Vector3.new(84, 0, 0),
		RequiredStrength = 500,
		MaxHP = 4500,
		CashReward = 850,
		WinsReward = 15,
		RespawnTime = 12,
		Color = Color3.fromRGB(42, 206, 112),
		TrimColor = Color3.fromRGB(22, 138, 72),
		AccentColor = Color3.fromRGB(116, 255, 184),
		Material = Enum.Material.Plastic,
	},
	{
		Id = "Wall_5",
		Name = "Obsidian Stud Wall",
		Order = 5,
		Position = Vector3.new(104, 0, 0),
		RequiredStrength = 2000,
		MaxHP = 24000,
		CashReward = 3000,
		WinsReward = 40,
		RespawnTime = 15,
		Color = Color3.fromRGB(64, 40, 108),
		TrimColor = Color3.fromRGB(36, 20, 68),
		AccentColor = Color3.fromRGB(186, 92, 255),
		Material = Enum.Material.SmoothPlastic,
	},
}

GameConfig.Sounds = {
	PunchImpact = "rbxasset://sounds/button.wav",
	WallHit = "rbxasset://sounds/button.wav",
	WallBreak = "rbxasset://sounds/bass.wav",
	ArmEvolve = "rbxasset://sounds/electronicpingshort.wav",
	WallLocked = "rbxasset://sounds/button.wav",
	UpgradeBuy = "rbxasset://sounds/electronicpingshort.wav",
}

-- === SHARED PROGRESSION & REBIRTH MATH (Single source of truth for Server & Client) ===

function GameConfig.GetTierForStrength(strength: number)
	local chosen = GameConfig.ArmTiers[1]
	for _, tier in ipairs(GameConfig.ArmTiers) do
		if strength >= tier.MinStrength then
			chosen = tier
		end
	end
	return chosen
end

function GameConfig.GetNextTier(currentTierId: number)
	for _, tier in ipairs(GameConfig.ArmTiers) do
		if tier.Id == currentTierId + 1 then
			return tier
		end
	end
	return nil
end

function GameConfig.GetTierProgress(strength: number): number
	local tier = GameConfig.GetTierForStrength(strength)
	local nextTier = GameConfig.GetNextTier(tier.Id)
	if nextTier then
		local span = math.max(1, nextTier.MinStrength - tier.MinStrength)
		return math.clamp((strength - tier.MinStrength) / span, 0, 1)
	end
	return math.clamp((strength - tier.MinStrength) / 1500, 0, 1)
end

-- r = current RebirthCount (r = 0 is the 1st Rebirth)
function GameConfig.GetRebirthStrengthCost(rebirthCount: number): number
	local r = math.max(0, math.floor(rebirthCount))
	return math.floor(GameConfig.Rebirth.BaseStrength * (GameConfig.Rebirth.StrengthGrowth ^ r))
end

function GameConfig.GetRebirthWinsCost(rebirthCount: number): number
	local r = math.max(0, math.floor(rebirthCount))
	return math.floor(GameConfig.Rebirth.BaseWins * (GameConfig.Rebirth.WinsGrowth ^ r))
end

-- RebirthCount = 0 -> 1.00x; RebirthCount = 1 -> 1.65x; RebirthCount = 2 -> 2.72x ...
function GameConfig.GetRebirthMultiplier(rebirthCount: number): number
	local r = math.max(0, math.floor(rebirthCount))
	return GameConfig.Rebirth.MultiplierBase ^ r
end

function GameConfig.ComputeStrengthPerPunch(glovesLevel: number, multLevel: number, rebirthCount: number?, baseStrength: number?): number
	local gCfg = GameConfig.Upgrades.Items.Gloves
	local mCfg = GameConfig.Upgrades.Items.Multiplier
	local base = if type(baseStrength) == "number" and baseStrength >= 1 then baseStrength else GameConfig.Training.StrengthPerPunch
	local glovesBonus = if glovesLevel > 0 then (gCfg.BonusPerLevel[math.min(glovesLevel, #gCfg.BonusPerLevel)] or 0) else 0
	local mult = if multLevel > 0 then (mCfg.Multipliers[math.min(multLevel, #mCfg.Multipliers)] or 1) else 1
	local rebMult = GameConfig.GetRebirthMultiplier(rebirthCount or 0)
	return math.max(1, math.floor((base + glovesBonus) * mult * rebMult + 0.5))
end

function GameConfig.GetUpgradeCost(upgradeId: string, currentLevel: number): number?
	local item = (GameConfig.Upgrades.Items :: any)[upgradeId]
	if not item then
		return nil
	end
	if currentLevel >= item.MaxLevel then
		return nil
	end
	return item.Prices[currentLevel + 1]
end

function GameConfig.GetUpgradeRequiredWorld(upgradeId: string, nextLevel: number): number
	local item = (GameConfig.Upgrades.Items :: any)[upgradeId]
	if not item then
		return 1
	end
	if type(item.RequiresWorld) == "number" then
		return item.RequiresWorld
	end
	if type(item.World1MaxLevel) == "number" and nextLevel > item.World1MaxLevel then
		return 2
	end
	return 1
end

function GameConfig.ComputeWallDamage(strength: number, forgeTemperingLevel: number?): number
	local tier = GameConfig.GetTierForStrength(strength)
	local tCfg = GameConfig.Upgrades.Items.ForgeTempering
	local tLvl = math.clamp(math.floor(forgeTemperingLevel or 0), 0, tCfg.MaxLevel)
	local dmgMult = 1 + (tLvl * tCfg.WallDamageBonusPerLevel)
	local raw = (GameConfig.WallCombat.BaseDamage + (strength * GameConfig.WallCombat.StrengthDamageScale * tier.DamageMultiplier)) * dmgMult
	return math.max(1, math.floor(raw + 0.5))
end

function GameConfig.ComputeCashReward(baseCash: number, forgeTemperingLevel: number?): number
	local tCfg = GameConfig.Upgrades.Items.ForgeTempering
	local tLvl = math.clamp(math.floor(forgeTemperingLevel or 0), 0, tCfg.MaxLevel)
	local cashMult = 1 + (tLvl * tCfg.CashBonusPerLevel)
	return math.max(1, math.floor(baseCash * cashMult + 0.5))
end

-- Truncates DOWNWARD (never rounds up!) so 99,990 displays "99.9K", never "100.0K"
function GameConfig.FormatNumber(n: number): string
	if n ~= n or n == math.huge or n == -math.huge then
		return "0"
	end
	local sign = if n < 0 then "-" else ""
	local absN = math.abs(n)
	if absN >= 1e9 then
		local v = math.floor(absN / 1e7) / 100
		return string.format("%s%.2fB", sign, v)
	elseif absN >= 1e6 then
		local v = math.floor(absN / 1e4) / 100
		return string.format("%s%.2fM", sign, v)
	elseif absN >= 1e4 then
		local v = math.floor(absN / 1e2) / 10
		return string.format("%s%.1fK", sign, v)
	else
		return sign .. tostring(math.floor(absN))
	end
end

return GameConfig
