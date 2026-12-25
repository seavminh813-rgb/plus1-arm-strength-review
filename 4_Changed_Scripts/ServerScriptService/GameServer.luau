--!strict
-- Main server entry point for +1 Arm Strength (Phase 5B — Expandable Training & Challenge Architecture)

local Modules = script.Parent:WaitForChild("Modules")

local Remotes = require(Modules:WaitForChild("Remotes"))
local PlayerDataService = require(Modules:WaitForChild("PlayerDataService"))
local WorldService = require(Modules:WaitForChild("WorldService"))
local ArmEvolutionService = require(Modules:WaitForChild("ArmEvolutionService"))
local TrainingService = require(Modules:WaitForChild("TrainingService"))
local WallService = require(Modules:WaitForChild("WallService"))
local ChallengeService = require(Modules:WaitForChild("ChallengeService"))
local UpgradeService = require(Modules:WaitForChild("UpgradeService"))

Remotes.Init()
PlayerDataService.Init()
WorldService.Init()
ArmEvolutionService.Init()
TrainingService.Init()
WallService.Init()
ChallengeService.Init()
UpgradeService.Init()

print("[+1 Arm Strength] Server initialized successfully (Phase 5D Economy Expansion).")
