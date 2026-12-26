--!strict
-- Centralized, data-driven Multi-World configuration for +1 Arm Strength (Phase 5A).
-- Single source of truth for World 1 (Meadow Plaza) and World 2 (Volcanic Foundry).
-- Shared by Server (WorldService, TrainingService, WallService, PlayerDataService) and Client.

local GameConfig = require(script.Parent:WaitForChild("GameConfig"))

export type DummyDef = {
	Id: string,
	WorldId: number,
	Name: string,
	Position: Vector3,
	FacingYaw: number,
	Color: Color3,
	AccentColor: Color3,
}

export type WallDef = {
	Id: string,
	WorldId: number,
	Name: string,
	Order: number,
	Position: Vector3,
	RequiredStrength: number,
	MaxHP: number,
	CashReward: number,
	WinsReward: number,
	RespawnTime: number,
	Color: Color3,
	TrimColor: Color3,
	AccentColor: Color3,
	Material: Enum.Material,
}

export type WorldDef = {
	Id: number,
	Key: string,
	Name: string,
	RequiredTotalWins: number,
	BaseStrengthPerPunch: number,
	SpawnCFrame: CFrame,
	BoundsCenter: Vector3,
	BoundsRadius: number,
	WorkspaceContainerName: string,
	Dummies: { DummyDef },
	Walls: { WallDef },
}

local WorldConfig = {}

-- Build World 1 dummies & walls directly from existing GameConfig so World 1 stays 100% unchanged
local w1Dummies: { DummyDef } = {}
for _, d in ipairs(GameConfig.Training.Dummies) do
	table.insert(w1Dummies, {
		Id = d.Id,
		WorldId = 1,
		Name = d.Name,
		Position = d.Position,
		FacingYaw = d.FacingYaw,
		Color = d.Color,
		AccentColor = d.AccentColor,
	})
end

local w1Walls: { WallDef } = {}
for _, w in ipairs(GameConfig.Walls) do
	table.insert(w1Walls, {
		Id = w.Id,
		WorldId = 1,
		Name = w.Name,
		Order = w.Order,
		Position = w.Position,
		RequiredStrength = w.RequiredStrength,
		MaxHP = w.MaxHP,
		CashReward = w.CashReward,
		WinsReward = w.WinsReward,
		RespawnTime = w.RespawnTime,
		Color = w.Color,
		TrimColor = w.TrimColor,
		AccentColor = w.AccentColor,
		Material = w.Material,
	})
end

-- World 2 (Volcanic Foundry) — logical destinations & balanced progression data (no decorative map built in Phase 5A)
local W2_ORIGIN = Vector3.new(1400, 0, 0)

local w2Dummies: { DummyDef } = {
	{
		Id = "W2_Dummy_1",
		WorldId = 2,
		Name = "Foundry Station 1",
		Position = W2_ORIGIN + Vector3.new(-28, 0, -14),
		FacingYaw = 70,
		Color = Color3.fromRGB(255, 118, 48),
		AccentColor = Color3.fromRGB(255, 224, 102),
	},
	{
		Id = "W2_Dummy_2",
		WorldId = 2,
		Name = "Foundry Station 2",
		Position = W2_ORIGIN + Vector3.new(-32, 0, 0),
		FacingYaw = 90,
		Color = Color3.fromRGB(235, 76, 52),
		AccentColor = Color3.fromRGB(255, 224, 102),
	},
	{
		Id = "W2_Dummy_3",
		WorldId = 2,
		Name = "Foundry Station 3",
		Position = W2_ORIGIN + Vector3.new(-28, 0, 14),
		FacingYaw = 110,
		Color = Color3.fromRGB(255, 166, 48),
		AccentColor = Color3.fromRGB(255, 224, 102),
	},
}

-- Balanced via world2_sim.py across 5 player archetypes (prevents runaway Win/Rebirth inflation)
local w2Walls: { WallDef } = {
	{
		Id = "W2_Wall_1",
		WorldId = 2,
		Name = "Basalt Wall",
		Order = 1,
		Position = W2_ORIGIN + Vector3.new(24, 0, 0),
		RequiredStrength = 200,
		MaxHP = 2500,
		CashReward = 450,
		WinsReward = 8,
		RespawnTime = 8,
		Color = Color3.fromRGB(72, 72, 82),
		TrimColor = Color3.fromRGB(44, 44, 52),
		AccentColor = Color3.fromRGB(255, 112, 48),
		Material = Enum.Material.Basalt,
	},
	{
		Id = "W2_Wall_2",
		WorldId = 2,
		Name = "Magma Brick Wall",
		Order = 2,
		Position = W2_ORIGIN + Vector3.new(44, 0, 0),
		RequiredStrength = 500,
		MaxHP = 10000,
		CashReward = 1100,
		WinsReward = 16,
		RespawnTime = 10,
		Color = Color3.fromRGB(186, 56, 36),
		TrimColor = Color3.fromRGB(98, 28, 22),
		AccentColor = Color3.fromRGB(255, 164, 52),
		Material = Enum.Material.CrackedLava,
	},
	{
		Id = "W2_Wall_3",
		WorldId = 2,
		Name = "Titanium Alloy Wall",
		Order = 3,
		Position = W2_ORIGIN + Vector3.new(64, 0, 0),
		RequiredStrength = 1200,
		MaxHP = 38000,
		CashReward = 2800,
		WinsReward = 30,
		RespawnTime = 12,
		Color = Color3.fromRGB(142, 160, 178),
		TrimColor = Color3.fromRGB(74, 88, 104),
		AccentColor = Color3.fromRGB(108, 220, 255),
		Material = Enum.Material.DiamondPlate,
	},
	{
		Id = "W2_Wall_4",
		WorldId = 2,
		Name = "Solar Crystal Wall",
		Order = 4,
		Position = W2_ORIGIN + Vector3.new(84, 0, 0),
		RequiredStrength = 3000,
		MaxHP = 140000,
		CashReward = 7000,
		WinsReward = 60,
		RespawnTime = 16,
		Color = Color3.fromRGB(255, 198, 48),
		TrimColor = Color3.fromRGB(188, 118, 18),
		AccentColor = Color3.fromRGB(255, 246, 162),
		Material = Enum.Material.Neon,
	},
	{
		Id = "W2_Wall_5",
		WorldId = 2,
		Name = "Core Reactor Wall",
		Order = 5,
		Position = W2_ORIGIN + Vector3.new(104, 0, 0),
		RequiredStrength = 7500,
		MaxHP = 500000,
		CashReward = 18000,
		WinsReward = 110,
		RespawnTime = 22,
		Color = Color3.fromRGB(255, 72, 112),
		TrimColor = Color3.fromRGB(110, 22, 54),
		AccentColor = Color3.fromRGB(82, 232, 255),
		Material = Enum.Material.ForceField,
	},
}

WorldConfig.Order = { 1, 2 }

WorldConfig.Worlds = {
	[1] = {
		Id = 1,
		Key = "MeadowPlaza",
		Name = "Meadow Plaza",
		RequiredTotalWins = 0,
		BaseStrengthPerPunch = 1,
		SpawnCFrame = CFrame.new(0, 4, 0),
		BoundsCenter = Vector3.new(38, 0, 0),
		BoundsRadius = 135,
		WorkspaceContainerName = "Arena",
		Dummies = w1Dummies,
		Walls = w1Walls,
	},
	[2] = {
		Id = 2,
		Key = "VolcanicFoundry",
		Name = "Volcanic Foundry",
		RequiredTotalWins = 150,
		BaseStrengthPerPunch = 5,
		SpawnCFrame = CFrame.new(W2_ORIGIN + Vector3.new(0, 4, 0)),
		BoundsCenter = W2_ORIGIN + Vector3.new(38, 0, 0),
		BoundsRadius = 135,
		WorkspaceContainerName = "World2_VolcanicFoundry",
		Dummies = w2Dummies,
		Walls = w2Walls,
	},
} :: { [number]: WorldDef }

WorldConfig.Travel = {
	Cooldown = 1.0,
	RateLimitPerSecond = 2,
}

-- Fast lookup tables built once at require time + startup config validation
local dummyById: { [string]: DummyDef } = {}
local wallById: { [string]: WallDef } = {}

for _, worldId in ipairs(WorldConfig.Order) do
	local w = WorldConfig.Worlds[worldId]
	assert(w ~= nil, "[WorldConfig] Missing world definition for id " .. tostring(worldId))
	assert(w.Id == worldId, "[WorldConfig] World.Id mismatch for " .. tostring(worldId))
	assert(w.BaseStrengthPerPunch >= 1, "[WorldConfig] BaseStrengthPerPunch must be >= 1 for world " .. tostring(worldId))
	assert(w.RequiredTotalWins >= 0, "[WorldConfig] RequiredTotalWins must be >= 0 for world " .. tostring(worldId))

	for _, d in ipairs(w.Dummies) do
		assert(dummyById[d.Id] == nil, "[WorldConfig] Duplicate DummyId: " .. d.Id)
		assert(d.WorldId == worldId, "[WorldConfig] Dummy.WorldId mismatch: " .. d.Id)
		dummyById[d.Id] = d
	end

	for _, wall in ipairs(w.Walls) do
		assert(wallById[wall.Id] == nil, "[WorldConfig] Duplicate WallId: " .. wall.Id)
		assert(wall.WorldId == worldId, "[WorldConfig] Wall.WorldId mismatch: " .. wall.Id)
		assert(wall.MaxHP > 0, "[WorldConfig] Wall.MaxHP must be > 0: " .. wall.Id)
		wallById[wall.Id] = wall
	end
end

function WorldConfig.GetWorld(worldId: number): WorldDef?
	return WorldConfig.Worlds[worldId]
end

function WorldConfig.GetDummyConfig(dummyId: string): DummyDef?
	return dummyById[dummyId]
end

function WorldConfig.GetWallConfig(wallId: string): WallDef?
	return wallById[wallId]
end

function WorldConfig.GetAllWalls(): { [string]: WallDef }
	return wallById
end

function WorldConfig.IsPositionInWorld(worldId: number, position: Vector3): boolean
	local w = WorldConfig.Worlds[worldId]
	if not w then
		return false
	end
	local dx = position.X - w.BoundsCenter.X
	local dz = position.Z - w.BoundsCenter.Z
	return (dx * dx + dz * dz) <= (w.BoundsRadius * w.BoundsRadius)
end

return WorldConfig

