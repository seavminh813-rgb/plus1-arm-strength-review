--!strict
-- Server-authoritative Expandable Multi-World Training System (Phase 5B):
-- Supports punching dummies (100% backward compatible) AND future training activities
-- (Dumbbells, Pull-Up Bars, Weight Machines, Special Machines) via TrainingActivityConfig.
-- Validates rate limit, world authorization, world bounds, strength requirement, distance, and per-activity cooldown.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))
local TrainingActivityConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("TrainingActivityConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local QuestService = require(script.Parent:WaitForChild("QuestService"))
local AchievementService = require(script.Parent:WaitForChild("AchievementService"))

type ActivityRuntime = {
	Id: string,
	Config: TrainingActivityConfig.ActivityDef,
	Model: Model,
}

local TrainingService = {}

local activityById: { [string]: ActivityRuntime } = {}
local lastActionAt: { [Player]: number } = {}
local onStrengthGained: ((Player, number) -> ())? = nil

local function isPlayerAlive(player: Player): (boolean, BasePart?)
	local char = player.Character
	if not char then
		return false, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return false, nil
	end
	return true, hrp
end

function TrainingService.SetStrengthGainedHandler(cb: (Player, number) -> ())
	onStrengthGained = cb
end

function TrainingService.RegisterActivity(child: Model, explicitActivityId: string?, fallbackWorldId: number?)
	local rawId = explicitActivityId or child:GetAttribute("ActivityId") or child:GetAttribute("DummyId")
	if type(rawId) ~= "string" then
		return
	end
	local cfg = TrainingActivityConfig.GetActivity(rawId)
	if not cfg then
		-- Fallback for any ad-hoc dummy model not yet listed in TrainingActivityConfig
		local wId = fallbackWorldId or 1
		local wCfg = WorldConfig.GetWorld(wId)
		cfg = {
			Id = rawId,
			Name = child.Name,
			ActivityType = "Dummy",
			InteractionMode = "Punch",
			WorldId = wId,
			RequiredStrength = 0,
			BaseStrengthReward = if wCfg then wCfg.BaseStrengthPerPunch else GameConfig.Training.StrengthPerPunch,
			Cooldown = GameConfig.Training.Cooldown,
			MaxRange = GameConfig.Training.MaxRange,
			UpgradeBonusScale = 1.0,
		}
	end

	activityById[rawId] = {
		Id = rawId,
		Config = cfg,
		Model = child,
	}

	local primary = child.PrimaryPart
	if primary then
		local prompt = primary:FindFirstChild("TrainPrompt") or primary:FindFirstChild("ActivityPrompt")
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Triggered:Connect(function(player)
				TrainingService.TryPerformActivity(player, rawId, false)
			end)
		end
	end
end

-- Backward-compatible alias for existing dummy registration callers
function TrainingService.RegisterDummy(child: Model, fallbackWorldId: number?)
	TrainingService.RegisterActivity(child, nil, fallbackWorldId)
end

function TrainingService.TryPerformActivity(player: Player, activityId: any, skipRateLimit: boolean?): (boolean, string?)
	-- 1. Rate limit first (skipped only for internal server Auto-Train loop)
	if not skipRateLimit then
		if not Remotes.AllowRate(player, "TrainPunch", GameConfig.Training.RateLimitPerSecond) then
			return false, "Rate limited."
		end
	end

	-- 2. Shape & type
	if type(activityId) ~= "string" or #activityId == 0 or #activityId > 40 then
		Remotes.RecordViolation(player)
		return false, "Invalid activity id."
	end

	-- 3. Membership lookup
	local rt = activityById[activityId]
	if not rt or not rt.Model.Parent or not rt.Model.PrimaryPart then
		Remotes.RecordViolation(player)
		return false, "Unknown activity."
	end
	local cfg = rt.Config

	-- 4. Multi-world authorization
	if not WorldService.IsPlayerAuthorizedInWorld(player, cfg.WorldId) then
		return false, "Not authorized in this world."
	end

	-- 5. Profile readiness & Strength requirement
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end
	local stats = PlayerDataService.GetStats(player)
	if not stats then
		return false, "Missing profile."
	end

	if type(cfg.RequiredEquipLevel) == "number" and (stats.World2EquipLevel or 0) < cfg.RequiredEquipLevel then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "ActivityLocked",
			ActivityId = activityId,
			ActivityName = cfg.Name,
			Reason = "Unlock " .. cfg.Name .. " in Upgrades first!",
		})
		return false, "Unlock " .. cfg.Name .. " in Upgrades first!"
	end
	if stats.Strength < cfg.RequiredStrength then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "ActivityLocked",
			ActivityId = activityId,
			ActivityName = cfg.Name,
			RequiredStrength = cfg.RequiredStrength,
			CurrentStrength = stats.Strength,
		})
		return false, string.format("Need %s Strength!", GameConfig.FormatNumber(cfg.RequiredStrength))
	end

	-- 6. Alive, world bounds, distance, and per-activity cooldown
	local alive, hrp = isPlayerAlive(player)
	if not alive or not hrp then
		return false, "Character not alive."
	end

	if not WorldConfig.IsPositionInWorld(cfg.WorldId, hrp.Position) then
		return false, "Outside world bounds."
	end

	local anchorPos = rt.Model.PrimaryPart.Position
	if (hrp.Position - anchorPos).Magnitude > cfg.MaxRange then
		return false, "Out of range."
	end

	local now = os.clock()
	local prev = lastActionAt[player] or 0
	if now - prev < cfg.Cooldown then
		return false, "On cooldown."
	end

	-- 7. Commit Strength gain atomically (single multiplier application via TrainingActivityConfig)
	lastActionAt[player] = now
	local gain = TrainingActivityConfig.ComputeReward(cfg, stats.GlovesLevel, stats.MultiplierLevel, stats.Rebirths)
	local newStrength = PlayerDataService.AddStat(player, "Strength", gain)
	if not newStrength then
		return false, "Stat update failed."
	end

	if onStrengthGained then
		onStrengthGained(player, newStrength)
	end

	-- Phase 6B server-authoritative retention hooks (zero client trust)
	QuestService.RecordEvent(player, "TrainCount", 1)
	QuestService.RecordEvent(player, "StrengthGain", gain)
	AchievementService.RecordMetric(player, "MaxStrength", newStrength, true)
	if cfg.WorldId == 2 then
		AchievementService.RecordMetric(player, "TrainedWorld2", 1, true)
	end

	-- 8. Relay server-built feedback (preserves "TrainHit" for Dummies so PunchClient & HUDClient need zero changes)
	local feedbackKind = if cfg.ActivityType == "Dummy" then "TrainHit" else "ActivityHit"
	Remotes.FireNearby(anchorPos, 70, {
		Kind = feedbackKind,
		PlayerUserId = player.UserId,
		DummyId = if cfg.ActivityType == "Dummy" then activityId else nil,
		ActivityId = activityId,
		ActivityType = cfg.ActivityType,
		WorldId = cfg.WorldId,
		HitPosition = anchorPos + Vector3.new(0, 1.2, 0),
		Gain = gain,
		NewStrength = newStrength,
	}, player)

	return true, nil
end

-- Backward-compatible alias for existing dummy training callers
function TrainingService.TryTrain(player: Player, dummyId: any, skipRateLimit: boolean?)
	TrainingService.TryPerformActivity(player, dummyId, skipRateLimit)
end

local function findNearestEligibleActivityInWorld(hrpPos: Vector3, worldId: number, strength: number, equipLevel: number): string?
	local bestId: string? = nil
	local bestDist = math.huge
	for id, rt in pairs(activityById) do
		local cfg = rt.Config
		local reqEq = cfg.RequiredEquipLevel or 0
		if cfg.WorldId == worldId and strength >= cfg.RequiredStrength and equipLevel >= reqEq and rt.Model.Parent and rt.Model.PrimaryPart then
			local d = (hrpPos - rt.Model.PrimaryPart.Position).Magnitude
			if d <= cfg.MaxRange and d < bestDist then
				bestDist = d
				bestId = id
			end
		end
	end
	return bestId
end

local function scanWorldActivities(worldId: number, containerName: string)
	local container = Workspace:FindFirstChild(containerName)
	if not container then
		return
	end
	for _, folderName in ipairs({ "TrainingDummies", "TrainingActivities" }) do
		local folder = container:FindFirstChild(folderName)
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				if child:IsA("Model") then
					TrainingService.RegisterActivity(child, nil, worldId)
				end
			end
			folder.ChildAdded:Connect(function(child)
				if child:IsA("Model") then
					TrainingService.RegisterActivity(child, nil, worldId)
				end
			end)
		end
	end
end

function TrainingService.Init()
	Workspace:WaitForChild(WorldConfig.Worlds[1].WorkspaceContainerName)
	for _, worldId in ipairs(WorldConfig.Order) do
		local wCfg = WorldConfig.GetWorld(worldId)
		if wCfg then
			scanWorldActivities(worldId, wCfg.WorkspaceContainerName)
		end
	end
	Workspace.ChildAdded:Connect(function(child)
		for _, worldId in ipairs(WorldConfig.Order) do
			local wCfg = WorldConfig.GetWorld(worldId)
			if wCfg and child.Name == wCfg.WorkspaceContainerName then
				task.defer(function()
					scanWorldActivities(worldId, wCfg.WorkspaceContainerName)
				end)
			end
		end
	end)

	Remotes.Get("TrainPunch").OnServerEvent:Connect(function(player, dummyId)
		TrainingService.TryPerformActivity(player, dummyId, false)
	end)
	Remotes.Get("TrainActivity").OnServerEvent:Connect(function(player, activityId)
		TrainingService.TryPerformActivity(player, activityId, false)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastActionAt[player] = nil
	end)

	-- Server-authoritative Auto-Train loop (works across all worlds and eligible training activities)
	task.spawn(function()
		while true do
			task.wait(GameConfig.Training.AutoTrainInterval)
			for _, player in ipairs(Players:GetPlayers()) do
				if player:GetAttribute("AutoTrainEnabled") == true and PlayerDataService.IsReady(player) then
					local stats = PlayerDataService.GetStats(player)
					if stats and stats.AutoTrainUnlocked then
						local alive, hrp = isPlayerAlive(player)
						if alive and hrp then
							local activeWorld = WorldService.GetPlayerWorld(player)
							local nearestId = findNearestEligibleActivityInWorld(hrp.Position, activeWorld, stats.Strength, stats.World2EquipLevel or 0)
							if nearestId then
								TrainingService.TryPerformActivity(player, nearestId, true)
							end
						end
					else
						player:SetAttribute("AutoTrainEnabled", false)
					end
				end
			end
		end
	end)
end

return TrainingService
