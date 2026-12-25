--!strict
-- Main server entry point for +1 Arm Strength (Phase 6B — Quests, Achievements & Daily Rewards)

local Modules = script.Parent:WaitForChild("Modules")

local Remotes = require(Modules:WaitForChild("Remotes"))
local PlayerDataService = require(Modules:WaitForChild("PlayerDataService"))
local WorldService = require(Modules:WaitForChild("WorldService"))
local ArmEvolutionService = require(Modules:WaitForChild("ArmEvolutionService"))
local QuestService = require(Modules:WaitForChild("QuestService"))
local AchievementService = require(Modules:WaitForChild("AchievementService"))
local DailyRewardService = require(Modules:WaitForChild("DailyRewardService"))
local TrainingService = require(Modules:WaitForChild("TrainingService"))
local WallService = require(Modules:WaitForChild("WallService"))
local ChallengeService = require(Modules:WaitForChild("ChallengeService"))
local UpgradeService = require(Modules:WaitForChild("UpgradeService"))

Remotes.Init()
PlayerDataService.Init()
WorldService.Init()
ArmEvolutionService.Init()
QuestService.Init()
AchievementService.Init()
DailyRewardService.Init()
TrainingService.Init()
WallService.Init()
ChallengeService.Init()
UpgradeService.Init()

-- Single rate-limited, server-authoritative retention claim router (zero client clock or reward trust)
Remotes.Get("ClaimRetentionReward").OnServerEvent:Connect(function(player: Player, payload: any)
	if not Remotes.AllowRate(player, "ClaimRetentionReward", 4) then
		return
	end
	if type(payload) ~= "table" then
		Remotes.RecordViolation(player)
		return
	end
	local kind = payload.Kind
	if kind == "Quest" then
		QuestService.ClaimQuest(player, payload.Id)
	elseif kind == "Achievement" then
		AchievementService.ClaimAchievement(player, payload.Id)
	elseif kind == "Daily" then
		DailyRewardService.ClaimDaily(player)
	else
		Remotes.RecordViolation(player)
	end
end)

print("[+1 Arm Strength] Server initialized successfully (Phase 6B Quests, Achievements & Daily Rewards).")
