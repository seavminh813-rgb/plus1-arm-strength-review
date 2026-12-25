--!strict
-- Server-authoritative Multi-World Breakable Stud Wall System (Phase 5A):
-- Supports walls from all worlds defined in WorldConfig without duplicating WallService.
-- Validates rate limit, wall state, player world & unlock, world bounds, distance, cooldown, and strength requirement.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local QuestService = require(script.Parent:WaitForChild("QuestService"))
local AchievementService = require(script.Parent:WaitForChild("AchievementService"))

type WallRuntime = {
	Config: WorldConfig.WallDef,
	WorldId: number,
	Model: Model,
	Body: BasePart,
	BreakableParts: { BasePart },
	Prompt: ProximityPrompt?,
	HPFill: Frame?,
	HPText: TextLabel?,
	CurrentHP: number,
	IsBroken: boolean,
	RecentHitters: { [Player]: number },
}

local WallService = {}

local wallsById: { [string]: WallRuntime } = {}
local lastWallPunchAt: { [Player]: number } = {}

local function updateWallVisualHP(rt: WallRuntime)
	rt.Model:SetAttribute("CurrentHP", rt.CurrentHP)
	rt.Model:SetAttribute("IsBroken", rt.IsBroken)

	local maxHP = rt.Config.MaxHP
	local ratio = math.clamp(rt.CurrentHP / math.max(1, maxHP), 0, 1)
	if rt.HPFill then
		rt.HPFill.Size = UDim2.fromScale(ratio, 1)
	end
	if rt.HPText then
		if rt.IsBroken then
			rt.HPText.Text = "BROKEN! Respawning..."
		else
			rt.HPText.Text = string.format("%s / %s", GameConfig.FormatNumber(rt.CurrentHP), GameConfig.FormatNumber(maxHP))
		end
	end
end

local function setWallBrokenState(rt: WallRuntime, broken: boolean)
	rt.IsBroken = broken
	for _, part in ipairs(rt.BreakableParts) do
		part.Transparency = if broken then 1 else 0
		if part == rt.Body then
			part.CanCollide = not broken
			part.CanQuery = not broken
		end
	end
	if rt.Prompt then
		rt.Prompt.Enabled = not broken
	end
	updateWallVisualHP(rt)
end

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

function WallService.RegisterWall(child: Model)
	local id = child:GetAttribute("WallId")
	if type(id) ~= "string" then
		return
	end
	local cfg = WorldConfig.GetWallConfig(id)
	local body = child.PrimaryPart
	if not cfg or not body then
		return
	end

	local breakableParts: { BasePart } = {}
	for _, desc in ipairs(child:GetDescendants()) do
		if desc:IsA("BasePart") and desc:GetAttribute("BreakablePart") == true then
			table.insert(breakableParts, desc)
		end
	end

	local prompt = body:FindFirstChild("WallPrompt")
	local statusGui = body:FindFirstChild("WallStatusGui")
	local hpBg = if statusGui then statusGui:FindFirstChild("HPBarBg") else nil
	local hpFill = if hpBg then hpBg:FindFirstChild("Fill") else nil
	local hpText = if hpBg then hpBg:FindFirstChild("HPText") else nil

	local rt: WallRuntime = {
		Config = cfg,
		WorldId = cfg.WorldId,
		Model = child,
		Body = body,
		BreakableParts = breakableParts,
		Prompt = if prompt and prompt:IsA("ProximityPrompt") then prompt else nil,
		HPFill = if hpFill and hpFill:IsA("Frame") then hpFill else nil,
		HPText = if hpText and hpText:IsA("TextLabel") then hpText else nil,
		CurrentHP = cfg.MaxHP,
		IsBroken = false,
		RecentHitters = {},
	}

	wallsById[cfg.Id] = rt
	updateWallVisualHP(rt)

	if rt.Prompt then
		rt.Prompt.Triggered:Connect(function(player)
			WallService.TryPunchWall(player, cfg.Id)
		end)
	end
end

function WallService.TryPunchWall(player: Player, wallId: any)
	-- 1. Rate limit first
	if not Remotes.AllowRate(player, "WallPunch", GameConfig.WallCombat.RateLimitPerSecond) then
		return
	end

	-- 2. Shape & type
	if type(wallId) ~= "string" or #wallId == 0 or #wallId > 32 then
		Remotes.RecordViolation(player)
		return
	end

	-- 3. Membership & state
	local rt = wallsById[wallId]
	if not rt or not rt.Model.Parent or rt.IsBroken then
		return
	end

	-- 4. Multi-world authorization (player must be in this wall's world AND have unlocked it)
	if not WorldService.IsPlayerAuthorizedInWorld(player, rt.WorldId) then
		return
	end

	-- 5. Context: profile ready, alive, world bounds, distance, cooldown
	if not PlayerDataService.IsReady(player) then
		return
	end
	local stats = PlayerDataService.GetStats(player)
	if not stats then
		return
	end

	local alive, hrp = isPlayerAlive(player)
	if not alive or not hrp then
		return
	end

	if not WorldConfig.IsPositionInWorld(rt.WorldId, hrp.Position) then
		return
	end

	local bodyPos = rt.Body.Position
	if (hrp.Position - bodyPos).Magnitude > GameConfig.WallCombat.MaxRange then
		return
	end

	local now = os.clock()
	local prev = lastWallPunchAt[player] or 0
	if now - prev < GameConfig.WallCombat.Cooldown then
		return
	end

	-- Strength requirement check
	if stats.Strength < rt.Config.RequiredStrength then
		lastWallPunchAt[player] = now
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "WallLocked",
			WallId = wallId,
			WallName = rt.Config.Name,
			RequiredStrength = rt.Config.RequiredStrength,
			CurrentStrength = stats.Strength,
		})
		return
	end

	-- 6. Lock/apply damage atomically
	lastWallPunchAt[player] = now
	local damage = GameConfig.ComputeWallDamage(stats.Strength, stats.ForgeTemperingLevel)
	rt.CurrentHP = math.max(0, rt.CurrentHP - damage)
	rt.RecentHitters[player] = now

	if rt.CurrentHP > 0 then
		updateWallVisualHP(rt)
		Remotes.FireNearby(bodyPos, 85, {
			Kind = "WallHit",
			PlayerUserId = player.UserId,
			WallId = wallId,
			WorldId = rt.WorldId,
			Damage = damage,
			CurrentHP = rt.CurrentHP,
			MaxHP = rt.Config.MaxHP,
			HitPosition = bodyPos + Vector3.new(-rt.Body.Size.X / 2, 0, 0),
			Color = rt.Config.Color,
		}, player)
		return
	end

	-- Wall broken!
	setWallBrokenState(rt, true)

	-- Award finisher + recent contributors (multiplayer fairness)
	local rewardedPlayers: { Player } = {}
	for hitter, hitTime in pairs(rt.RecentHitters) do
		if hitter.Parent and (now - hitTime) <= GameConfig.WallCombat.AssistWindowSeconds then
			table.insert(rewardedPlayers, hitter)
		end
	end
	rt.RecentHitters = {}

	local baseCashReward = rt.Config.CashReward
	local winsReward = rt.Config.WinsReward
	for _, winner in ipairs(rewardedPlayers) do
		local wStats = PlayerDataService.GetStats(winner)
		local temperLvl = if wStats then (wStats.ForgeTemperingLevel or 0) else 0
		local cashReward = GameConfig.ComputeCashReward(baseCashReward, temperLvl)
		PlayerDataService.AddStat(winner, "Cash", cashReward)
		PlayerDataService.AddStat(winner, "Wins", winsReward)
		-- Phase 6B server-authoritative retention hooks
		QuestService.RecordEvent(winner, "WallsBroken", 1)
		QuestService.RecordEvent(winner, "CashEarned", cashReward)
		AchievementService.RecordMetric(winner, "WallsBroken", 1, false)
		Remotes.Get("FeedbackEvent"):FireClient(winner, {
			Kind = "WallReward",
			WallName = rt.Config.Name,
			CashReward = cashReward,
			WinsReward = winsReward,
			Position = bodyPos + Vector3.new(0, 2, 0),
		})
	end

	-- Relay visual shatter effect to nearby players
	Remotes.FireNearby(bodyPos, 110, {
		Kind = "WallBreak",
		PlayerUserId = player.UserId,
		WallId = wallId,
		WorldId = rt.WorldId,
		Position = bodyPos,
		Size = rt.Body.Size,
		Color = rt.Config.Color,
		TrimColor = rt.Config.TrimColor,
	}, player)

	-- Schedule clean respawn
	task.delay(rt.Config.RespawnTime, function()
		if not rt.Model.Parent then
			return
		end
		rt.CurrentHP = rt.Config.MaxHP
		rt.RecentHitters = {}
		setWallBrokenState(rt, false)
	end)
end

local function scanWorldWalls(containerName: string)
	local container = Workspace:FindFirstChild(containerName)
	if not container then
		return
	end
	local wallsFolder = container:FindFirstChild("BreakableWalls")
	if not wallsFolder then
		return
	end
	for _, child in ipairs(wallsFolder:GetChildren()) do
		if child:IsA("Model") then
			WallService.RegisterWall(child)
		end
	end
	wallsFolder.ChildAdded:Connect(function(child)
		if child:IsA("Model") then
			WallService.RegisterWall(child)
		end
	end)
end

function WallService.Init()
	Workspace:WaitForChild(WorldConfig.Worlds[1].WorkspaceContainerName)
	for _, worldId in ipairs(WorldConfig.Order) do
		local wCfg = WorldConfig.GetWorld(worldId)
		if wCfg then
			scanWorldWalls(wCfg.WorkspaceContainerName)
		end
	end
	Workspace.ChildAdded:Connect(function(child)
		for _, worldId in ipairs(WorldConfig.Order) do
			local wCfg = WorldConfig.GetWorld(worldId)
			if wCfg and child.Name == wCfg.WorkspaceContainerName then
				task.defer(function()
					scanWorldWalls(wCfg.WorkspaceContainerName)
				end)
			end
		end
	end)

	local wallRemote = Remotes.Get("WallPunch")
	wallRemote.OnServerEvent:Connect(function(player, wallId)
		WallService.TryPunchWall(player, wallId)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastWallPunchAt[player] = nil
		for _, rt in pairs(wallsById) do
			rt.RecentHitters[player] = nil
		end
	end)
end

return WallService
