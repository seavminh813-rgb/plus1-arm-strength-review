--!strict
-- Server-authoritative Multi-World Unlock & Travel Service (Phase 5A).
-- Validates lifetime TotalWins unlocks, stores permanent unlocks via PlayerDataService,
-- guards all RequestWorldTravel remote calls, manages world-specific player state & respawns,
-- and cleans up state cleanly on PlayerRemoving.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))

local WorldService = {}

local activeWorldByPlayer: { [Player]: number } = {}
local lastTravelAt: { [Player]: number } = {}

local function isPlayerAlive(player: Player): (boolean, Model?, BasePart?)
	local char = player.Character
	if not char then
		return false, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return false, nil, nil
	end
	return true, char, hrp
end

function WorldService.GetPlayerWorld(player: Player): number
	return activeWorldByPlayer[player] or 1
end

function WorldService.HasUnlockedWorld(player: Player, worldId: number): boolean
	return PlayerDataService.HasUnlockedWorld(player, worldId)
end

function WorldService.IsPlayerAuthorizedInWorld(player: Player, worldId: number): boolean
	return WorldService.GetPlayerWorld(player) == worldId and WorldService.HasUnlockedWorld(player, worldId)
end

function WorldService.GetPlayerBaseStrength(player: Player): number
	local worldId = WorldService.GetPlayerWorld(player)
	local wCfg = WorldConfig.GetWorld(worldId)
	return if wCfg then wCfg.BaseStrengthPerPunch else 1
end

function WorldService.CheckAndUnlockWorlds(player: Player)
	if not PlayerDataService.IsReady(player) then
		return
	end
	local stats = PlayerDataService.GetStats(player)
	if not stats then
		return
	end
	for _, wId in ipairs(WorldConfig.Order) do
		local wCfg = WorldConfig.GetWorld(wId)
		if wCfg and stats.TotalWins >= wCfg.RequiredTotalWins and not PlayerDataService.HasUnlockedWorld(player, wId) then
			PlayerDataService.UnlockWorld(player, wId)
		end
	end
end

function WorldService.TryTravel(player: Player, targetWorldId: any, skipRateLimit: boolean?): (boolean, string?)
	-- 1. Rate limit first
	if not skipRateLimit then
		if not Remotes.AllowRate(player, "RequestWorldTravel", WorldConfig.Travel.RateLimitPerSecond) then
			return false, "Too many travel requests."
		end
	end

	-- 2. Type & bounds check
	if type(targetWorldId) ~= "number" or targetWorldId ~= targetWorldId or math.floor(targetWorldId) ~= targetWorldId then
		Remotes.RecordViolation(player)
		return false, "Invalid world id."
	end

	local worldCfg = WorldConfig.GetWorld(targetWorldId)
	if not worldCfg then
		Remotes.RecordViolation(player)
		return false, "Unknown world."
	end

	-- 3. Profile readiness & unlock reconciliation
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end
	WorldService.CheckAndUnlockWorlds(player)

	-- 4. Server-authoritative unlock check (clients can never unlock worlds themselves)
	if not PlayerDataService.HasUnlockedWorld(player, targetWorldId) then
		local stats = PlayerDataService.GetStats(player)
		local totalWins = if stats then stats.TotalWins else 0
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "WorldLocked",
			WorldId = targetWorldId,
			WorldName = worldCfg.Name,
			RequiredTotalWins = worldCfg.RequiredTotalWins,
			CurrentTotalWins = totalWins,
		})
		return false, string.format("Need %d Total Wins to unlock %s!", worldCfg.RequiredTotalWins, worldCfg.Name)
	end

	-- 5. Travel cooldown
	local now = os.clock()
	local prev = lastTravelAt[player] or 0
	if now - prev < WorldConfig.Travel.Cooldown then
		return false, "Travel on cooldown."
	end

	-- 6. Alive character check
	local alive, char, _hrp = isPlayerAlive(player)
	if not alive or not char then
		return false, "Character not alive."
	end

	-- 7. Commit travel & replicate world state
	lastTravelAt[player] = now
	activeWorldByPlayer[player] = targetWorldId
	player:SetAttribute("CurrentWorld", targetWorldId)
	PlayerDataService.RefreshReplicatedStats(player)

	-- StreamingEnabled safety: pre-stream destination chunk before teleporting across 1,400 studs
	pcall(function() player:RequestStreamAroundAsync(worldCfg.SpawnCFrame.Position) end)
	char:PivotTo(worldCfg.SpawnCFrame)

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "WorldTraveled",
		WorldId = targetWorldId,
		WorldName = worldCfg.Name,
		BaseStrengthPerPunch = worldCfg.BaseStrengthPerPunch,
	})

	return true, nil
end

local function onCharacterAdded(player: Player, char: Model)
	local worldId = activeWorldByPlayer[player] or 1
	if worldId ~= 1 and not PlayerDataService.HasUnlockedWorld(player, worldId) then
		worldId = 1
		activeWorldByPlayer[player] = 1
		player:SetAttribute("CurrentWorld", 1)
		PlayerDataService.RefreshReplicatedStats(player)
	end
	local worldCfg = WorldConfig.GetWorld(worldId)
	if not worldCfg then
		return
	end
	-- World 1 uses Workspace.SpawnLocation naturally; non-default worlds pivot after SpawnLocation settles
	if worldId == 1 then
		return
	end
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	if hrp and char.Parent and (activeWorldByPlayer[player] or 1) == worldId then
		task.wait(0.15)
		if char.Parent and (activeWorldByPlayer[player] or 1) == worldId then
			-- StreamingEnabled safety: pre-stream destination chunk before teleporting across 1,400 studs
	pcall(function() player:RequestStreamAroundAsync(worldCfg.SpawnCFrame.Position) end)
	char:PivotTo(worldCfg.SpawnCFrame)
		end
	end
end

local function setupPlayer(player: Player)
	activeWorldByPlayer[player] = 1
	player:SetAttribute("CurrentWorld", 1)
	player.CharacterAdded:Connect(function(char)
		onCharacterAdded(player, char)
	end)
end

function WorldService.Init()
	Players.PlayerAdded:Connect(setupPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		setupPlayer(p)
	end

	Players.PlayerRemoving:Connect(function(player)
		activeWorldByPlayer[player] = nil
		lastTravelAt[player] = nil
	end)

	-- Notify clients whenever a new world is permanently unlocked
	PlayerDataService.OnStatChanged(function(player, statName, value)
		if statName == "UnlockedWorlds" and type(value) == "number" then
			local wCfg = WorldConfig.GetWorld(value)
			if wCfg then
				Remotes.Get("FeedbackEvent"):FireClient(player, {
					Kind = "WorldUnlocked",
					WorldId = wCfg.Id,
					WorldName = wCfg.Name,
					BaseStrengthPerPunch = wCfg.BaseStrengthPerPunch,
				})
			end
		end
	end)

	local travelRemote = Remotes.Get("RequestWorldTravel")
	travelRemote.OnServerEvent:Connect(function(player, targetWorldId)
		WorldService.TryTravel(player, targetWorldId, false)
	end)
end

return WorldService
