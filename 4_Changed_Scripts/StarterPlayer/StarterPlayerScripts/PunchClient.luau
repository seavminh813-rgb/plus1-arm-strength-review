--!strict
-- +1 Arm Strength — PunchClient (Phase 3 Step 1 Overhaul)
-- Uses folk-combat-animation-essentials 5-phase workflow (Coil -> Release -> Hit -> Follow -> Finish),
-- adapted to R15 (Waist + RightShoulder + RightElbow + LeftShoulder + Root) with full R6 fallback.
-- Distinct punch styles per evolution tier (Tier 1 Jab, Tier 2 Heavy Hook, Tier 3 Cybernetic Slam),
-- outward arm clearance to prevent Tier 2/3 torso clipping, hit-pause freeze, and subtle camera shake.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))
local RemotesFolder = ReplicatedStorage:WaitForChild(GameConfig.Remotes.FolderName)
local TrainPunch = RemotesFolder:WaitForChild("TrainPunch") :: RemoteEvent
local TrainActivity = RemotesFolder:WaitForChild("TrainActivity") :: RemoteEvent
local WallPunch = RemotesFolder:WaitForChild("WallPunch") :: RemoteEvent
local FeedbackEvent = RemotesFolder:WaitForChild("FeedbackEvent") :: RemoteEvent

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

-- === FIVE-PHASE TIER-DISTINCT PUNCH PROFILES (folk-combat-animation-essentials) ===
-- Each keyframe: { t = normalized time (0..1), waist = Vector3(pitch, yaw, roll), rSh = Vector3(pitch, yaw, roll),
--                  rEl = pitchDeg, lSh = Vector3(pitch, yaw, roll), leanY = crouchStuds }
-- Convention: rSh.X (+ forward/up), rSh.Y (+ inward left / - outward right for clearance), rSh.Z (- outward roll)
--             waist.Y (+ twist left into punch, - windup right), waist.X (- lean forward)
type PoseKey = {
	t: number,
	waist: Vector3,
	rSh: Vector3,
	rEl: number,
	lSh: Vector3,
	leanY: number,
}

type TierProfile = {
	Name: string,
	Duration: number,
	HitPauseAt: number,
	HitPauseDur: number,
	ShakeAmp: number,
	Keys: { PoseKey },
}

local TIER_PROFILES: { [number]: TierProfile } = {
	-- TIER 1: Fast, snappy jab (compact coil -> explosive straight jab -> crisp hold -> ready)
	[1] = {
		Name = "Jab",
		Duration = 0.30,
		HitPauseAt = 0.42,
		HitPauseDur = 0.03,
		ShakeAmp = 0.14,
		Keys = {
			{ t = 0.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),       rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
			-- 1. Coil: quick back twist + right arm chambered
			{ t = 0.20, waist = Vector3.new(4, -18, 0),    rSh = Vector3.new(-28, -10, -8),  rEl = 58, lSh = Vector3.new(28, 12, 6),   leanY = -0.06 },
			-- 2. Release: chest snaps left BEFORE arm extends
			{ t = 0.32, waist = Vector3.new(-6, 14, 0),    rSh = Vector3.new(36, -6, -6),    rEl = 36, lSh = Vector3.new(-10, -8, 10), leanY = -0.10 },
			-- 3. Hit: peak extension straight forward
			{ t = 0.44, waist = Vector3.new(-10, 24, 0),   rSh = Vector3.new(92, 6, -4),     rEl = 6,  lSh = Vector3.new(-22, -16, 14),leanY = -0.12 },
			-- 4. Follow-through: slight commitment past target
			{ t = 0.60, waist = Vector3.new(-10, 26, 0),   rSh = Vector3.new(96, 10, -4),    rEl = 10, lSh = Vector3.new(-22, -16, 14),leanY = -0.10 },
			-- 5. Finish hold -> return to 0° ready stance
			{ t = 0.74, waist = Vector3.new(-8, 22, 0),    rSh = Vector3.new(86, 8, -4),     rEl = 14, lSh = Vector3.new(-18, -12, 10),leanY = -0.06 },
			{ t = 1.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),       rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
		},
	},

	-- TIER 2: Heavy muscular hook with deep torso windup + wide outward clearance (no torso clip!)
	[2] = {
		Name = "HeavyHook",
		Duration = 0.42,
		HitPauseAt = 0.48,
		HitPauseDur = 0.06,
		ShakeAmp = 0.36,
		Keys = {
			{ t = 0.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),        rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
			-- 1. Coil: deep windup right, muscular arm pulled wide & out (-34 deg yaw, -32 deg outward roll)
			{ t = 0.24, waist = Vector3.new(8, -36, -6),   rSh = Vector3.new(-20, -34, -34),  rEl = 54, lSh = Vector3.new(36, 18, 12),  leanY = -0.12 },
			-- 2. Release: chest whips forward-left first while arm trails wide
			{ t = 0.36, waist = Vector3.new(-8, 12, 4),    rSh = Vector3.new(44, -26, -32),   rEl = 44, lSh = Vector3.new(-12, -14, 16),leanY = -0.18 },
			-- 3. Hit: heavy sweeping hook at peak speed, kept clear of chest via outward elbow bend
			{ t = 0.50, waist = Vector3.new(-14, 34, 8),   rSh = Vector3.new(88, 12, -18),    rEl = 38, lSh = Vector3.new(-32, -22, 22),leanY = -0.22 },
			-- 4. Follow-through: wide commit across front
			{ t = 0.64, waist = Vector3.new(-14, 38, 8),   rSh = Vector3.new(92, 18, -16),    rEl = 34, lSh = Vector3.new(-34, -24, 22),leanY = -0.18 },
			-- 5. Finish hold -> smooth return to ready stance
			{ t = 0.78, waist = Vector3.new(-10, 32, 6),   rSh = Vector3.new(82, 14, -14),    rEl = 28, lSh = Vector3.new(-26, -18, 16),leanY = -0.10 },
			{ t = 1.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),        rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
		},
	},

	-- TIER 3: Powerful cybernetic overhead/forward gauntlet slam (high coil -> explosive downward smash)
	[3] = {
		Name = "CyberSlam",
		Duration = 0.50,
		HitPauseAt = 0.50,
		HitPauseDur = 0.085,
		ShakeAmp = 0.62,
		Keys = {
			{ t = 0.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),        rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
			-- 1. Coil: dramatic high overhead gauntlet raise angled outward (-24 roll) so it clears head & torso
			{ t = 0.28, waist = Vector3.new(16, -26, -8),  rSh = Vector3.new(146, -18, -26),  rEl = 24, lSh = Vector3.new(42, 16, 16),  leanY = -0.06 },
			-- 2. Release: chest crunches forward first, pulling the heavy gauntlet downward
			{ t = 0.39, waist = Vector3.new(-10, 8, 4),    rSh = Vector3.new(112, -12, -22),  rEl = 18, lSh = Vector3.new(-10, -14, 18),leanY = -0.22 },
			-- 3. Hit: explosive forward-downward slam impact
			{ t = 0.52, waist = Vector3.new(-22, 26, 8),   rSh = Vector3.new(68, 6, -16),     rEl = 12, lSh = Vector3.new(-38, -24, 24),leanY = -0.32 },
			-- 4. Follow-through: deep slam weight settled forward
			{ t = 0.66, waist = Vector3.new(-24, 28, 8),   rSh = Vector3.new(58, 8, -16),     rEl = 14, lSh = Vector3.new(-40, -24, 24),leanY = -0.30 },
			-- 5. Finish hold (held pose reads powerful!) -> smooth return to ready
			{ t = 0.80, waist = Vector3.new(-18, 22, 6),   rSh = Vector3.new(56, 6, -14),     rEl = 14, lSh = Vector3.new(-30, -18, 18),leanY = -0.18 },
			{ t = 1.00, waist = Vector3.new(0, 0, 0),      rSh = Vector3.new(0, 0, 0),        rEl = 0,  lSh = Vector3.new(0, 0, 0),     leanY = 0.00 },
		},
	},
}

local function sampleKeys(keys: { PoseKey }, alpha: number): (Vector3, Vector3, number, Vector3, number)
	if alpha <= 0 then
		local k = keys[1]
		return k.waist, k.rSh, k.rEl, k.lSh, k.leanY
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if alpha <= b.t then
			local u = math.clamp((alpha - a.t) / math.max(0.0001, b.t - a.t), 0, 1)
			-- Smoothstep easing between key poses (fast acceleration into hit)
			local s = u * u * (3 - 2 * u)
			return a.waist:Lerp(b.waist, s),
				a.rSh:Lerp(b.rSh, s),
				a.rEl + (b.rEl - a.rEl) * s,
				a.lSh:Lerp(b.lSh, s),
				a.leanY + (b.leanY - a.leanY) * s
		end
	end
	local last = keys[#keys]
	return last.waist, last.rSh, last.rEl, last.lSh, last.leanY
end

local function radCF(v: Vector3): CFrame
	return CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

-- === ACTIVE ANIMATION & CAMERA SHAKE RUNNER (ZERO IDLE COST) ===
type ActiveSwing = {
	Character: Model,
	Profile: TierProfile,
	Elapsed: number,
	PauseRemaining: number,
	DidHitPause: boolean,
	OrigC0: { [Motor6D]: CFrame },
}

local activeSwings: { [Model]: ActiveSwing } = {}
local shakeEnd = 0
local shakeAmp = 0
local preSimConn: RBXScriptConnection? = nil

local function triggerCameraShake(amp: number, dur: number)
	if GuiService.ReducedMotionEnabled then
		return
	end
	shakeAmp = math.max(shakeAmp, amp)
	shakeEnd = math.max(shakeEnd, os.clock() + dur)
end

local function ensurePreSimRunning()
	if preSimConn then
		return
	end
	preSimConn = RunService.PreSimulation:Connect(function(dt)
		local anyActive = false

		for char, swing in pairs(activeSwings) do
			if not char.Parent then
				activeSwings[char] = nil
			else
				local prof = swing.Profile
				local alpha = swing.Elapsed / prof.Duration

				-- Brief hit-pause freeze right on the hit frame (from folk-combat-animation making-moves.md)
				if not swing.DidHitPause and alpha >= prof.HitPauseAt then
					swing.DidHitPause = true
					swing.PauseRemaining = prof.HitPauseDur
				end

				if swing.PauseRemaining > 0 then
					swing.PauseRemaining -= dt
				else
					swing.Elapsed += dt
				end

				alpha = swing.Elapsed / prof.Duration
				if alpha >= 1 then
					for m, c0 in pairs(swing.OrigC0) do
						if m.Parent then m.C0 = c0 end
					end
					activeSwings[char] = nil
				else
					anyActive = true
					local waist, rSh, rEl, lSh, leanY = sampleKeys(prof.Keys, alpha)

					-- Helper: supports BOTH AnimationConstraint (2026 R15) and Motor6D (R15/R6) via Transform in PreSimulation
					local function applyMotor(m: Instance?, offset: CFrame)
						if m and (m:IsA("Motor6D") or m:IsA("AnimationConstraint")) then
							(m :: any).Transform = offset
						end
					end

					-- R15 Joints (Waist, RightShoulder, RightElbow, LeftShoulder)
					local upperTorso = char:FindFirstChild("UpperTorso")
					applyMotor(upperTorso and upperTorso:FindFirstChild("Waist"), CFrame.new(0, leanY, 0) * radCF(waist))

					local rUpper = char:FindFirstChild("RightUpperArm")
					applyMotor(rUpper and rUpper:FindFirstChild("RightShoulder"), radCF(rSh))

					local rLower = char:FindFirstChild("RightLowerArm")
					applyMotor(rLower and rLower:FindFirstChild("RightElbow"), CFrame.Angles(math.rad(rEl), 0, 0))

					local lUpper = char:FindFirstChild("LeftUpperArm")
					applyMotor(lUpper and lUpper:FindFirstChild("LeftShoulder"), radCF(lSh))

					-- R6 Fallback Joints (RootJoint, Right Shoulder, Left Shoulder)
					local hrp = char:FindFirstChild("HumanoidRootPart")
					applyMotor(hrp and hrp:FindFirstChild("RootJoint"), CFrame.new(0, 0, leanY) * CFrame.Angles(math.rad(waist.X), 0, math.rad(waist.Y)))

					local torso = char:FindFirstChild("Torso")
					applyMotor(torso and torso:FindFirstChild("Right Shoulder"), CFrame.Angles(math.rad(rSh.Z), math.rad(rSh.Y), math.rad(rSh.X)))
					applyMotor(torso and torso:FindFirstChild("Left Shoulder"), CFrame.Angles(math.rad(-lSh.Z), math.rad(lSh.Y), math.rad(-lSh.X))) 
				end
			end
		end

		-- Subtle camera shake decay
		local now = os.clock()
		local cam = Workspace.CurrentCamera
		if now < shakeEnd and cam and not GuiService.ReducedMotionEnabled then
			anyActive = true
			local rem = (shakeEnd - now) / 0.18
			local mag = shakeAmp * math.clamp(rem, 0, 1) * 0.45
			cam.CFrame = cam.CFrame * CFrame.new((math.random() - 0.5) * mag, (math.random() - 0.5) * mag, 0)
		else
			shakeAmp = 0
		end

		if not anyActive and preSimConn then
			preSimConn:Disconnect()
			preSimConn = nil
		end
	end)
end

local function getCharacterTier(character: Model): number
	local attr = character:GetAttribute("ArmTier")
	if type(attr) == "number" then
		return math.clamp(math.floor(attr), 1, 3)
	end
	local owner = Players:GetPlayerFromCharacter(character)
	if owner then
		local pAttr = owner:GetAttribute("ArmTier")
		if type(pAttr) == "number" then
			return math.clamp(math.floor(pAttr), 1, 3)
		end
	end
	return 1
end

local function playPunchSwing(character: Model?, explicitTier: number?)
	if not character or not character.Parent then
		return
	end
	local tier = explicitTier or getCharacterTier(character)
	local prev = activeSwings[character]
	if prev then
		for m, c0 in pairs(prev.OrigC0) do
			if m.Parent then m.C0 = c0 end
		end
	end
	local prof = TIER_PROFILES[tier] or TIER_PROFILES[1]
	activeSwings[character] = {
		Character = character,
		Profile = prof,
		Elapsed = 0,
		PauseRemaining = 0,
		DidHitPause = false,
		OrigC0 = {},
	}
	ensurePreSimRunning()
end

-- === AUDIO HELPER ===
local function playSound(soundId: string, volume: number, pitch: number)
	if type(soundId) ~= "string" or #soundId == 0 then
		return
	end
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = soundId
		s.Volume = volume
		s.PlaybackSpeed = pitch + (math.random() - 0.5) * 0.12
		s.Parent = SoundService
		s:Play()
		Debris:AddItem(s, 2.2)
	end)
end

-- === THROTTLED, STAGGERED NON-OVERLAPPING FLOATING POPUPS ===
local activePopups: { Instance } = {}
local popupLaneIndex = 0
local LANE_OFFSETS = {
	Vector3.new(-1.8, 0.2, 0.8),
	Vector3.new(1.8, 0.6, -0.8),
	Vector3.new(0.0, 1.1, 1.4),
	Vector3.new(-1.2, 0.8, -1.4),
}

local function spawnPopup(worldPos: Vector3, text: string, color: Color3)
	while #activePopups >= 4 do
		local oldest = table.remove(activePopups, 1)
		if oldest and oldest.Parent then
			oldest:Destroy()
		end
	end

	popupLaneIndex = (popupLaneIndex % #LANE_OFFSETS) + 1
	local laneOffset = LANE_OFFSETS[popupLaneIndex]

	local anchor = Instance.new("Part")
	anchor.Name = "PopupAnchor"
	anchor.Size = Vector3.new(0.2, 0.2, 0.2)
	anchor.Transparency = 1
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Position = worldPos + laneOffset
	anchor.Parent = Workspace
	table.insert(activePopups, anchor)

	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromScale(4.6, 1.4)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 55
	bb.Adornee = anchor
	bb.Parent = anchor

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.Text = text
	lbl.TextScaled = true
	lbl.TextColor3 = color
	lbl.Parent = bb

	local st = Instance.new("UIStroke")
	st.Thickness = 2.8
	st.Color = Color3.fromRGB(27, 20, 48)
	st.Parent = lbl

	local dur = 0.68
	TweenService:Create(anchor, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = anchor.Position + Vector3.new(0, 3.6, 0),
	}):Play()
	TweenService:Create(lbl, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
	}):Play()
	TweenService:Create(st, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()

	task.delay(dur + 0.05, function()
		local idx = table.find(activePopups, anchor)
		if idx then
			table.remove(activePopups, idx)
		end
		if anchor.Parent then
			anchor:Destroy()
		end
	end)
end

-- === THREE-TONE IMPACT VFX (Scaled by Tier for unmistakable power feel) ===
local function spawnThreeToneImpact(pos: Vector3, bodyColor: Color3, maxSize: number, tier: number?)
	local t = tier or 1
	local mult = if t == 3 then 1.45 elseif t == 2 then 1.18 else 1.0

	local core = Instance.new("Part")
	core.Name = "ImpactCore"
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = Color3.new(1, 1, 1)
	core.Size = Vector3.new(0.7, 0.7, 0.7) * mult
	core.Position = pos
	core.Anchored = true
	core.CanCollide = false
	core.CanQuery = false
	core.CanTouch = false
	core.CastShadow = false
	core.Parent = Workspace
	TweenService:Create(core, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(maxSize * 0.65 * mult, maxSize * 0.65 * mult, maxSize * 0.65 * mult),
		Transparency = 1,
	}):Play()
	Debris:AddItem(core, 0.18)

	local ring = Instance.new("Part")
	ring.Name = "ImpactRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = if t == 3 then Color3.fromRGB(48, 224, 255) else bodyColor
	ring.Size = Vector3.new(0.28, 1.0, 1.0)
	ring.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Transparency = 0.12
	ring.Parent = Workspace
	TweenService:Create(ring, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.12, maxSize * 1.4 * mult, maxSize * 1.4 * mult),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, 0.30)

	-- Tier 3 Cybernetic Slam adds a ground shockwave ring beneath impact
	if t >= 3 then
		local gRing = Instance.new("Part")
		gRing.Name = "SlamGroundRing"
		gRing.Shape = Enum.PartType.Cylinder
		gRing.Material = Enum.Material.Neon
		gRing.Color = Color3.fromRGB(48, 224, 255)
		gRing.Size = Vector3.new(0.22, 1.6, 1.6)
		gRing.CFrame = CFrame.new(pos.X, 0.45, pos.Z) * CFrame.Angles(0, 0, math.rad(90))
		gRing.Anchored = true
		gRing.CanCollide = false
		gRing.CanQuery = false
		gRing.CanTouch = false
		gRing.CastShadow = false
		gRing.Transparency = 0.2
		gRing.Parent = Workspace
		TweenService:Create(gRing, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.1, 13, 13),
			Transparency = 1,
		}):Play()
		Debris:AddItem(gRing, 0.36)
	end
end

-- === DUMMY HIT WOBBLE ===
local dummyOriginCFrame: { [Model]: CFrame } = {}
local function wobbleDummy(dummyId: string, tier: number)
	local arena = Workspace:FindFirstChild("Arena")
	local dummies = arena and arena:FindFirstChild("TrainingDummies")
	local dummy = dummies and dummies:FindFirstChild(dummyId)
	if not dummy or not dummy:IsA("Model") or not dummy.PrimaryPart or GuiService.ReducedMotionEnabled then
		return
	end
	local torso = dummy.PrimaryPart
	if not dummyOriginCFrame[dummy] then
		dummyOriginCFrame[dummy] = torso.CFrame
	end
	local orig = dummyOriginCFrame[dummy]
	local tiltDeg = if tier == 3 then -24 elseif tier == 2 then -18 else -12
	local tilt = orig * CFrame.Angles(math.rad(tiltDeg), 0, math.rad((math.random() - 0.5) * 10))
	TweenService:Create(torso, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { CFrame = tilt }):Play()
	task.delay(0.08, function()
		if torso.Parent then
			TweenService:Create(torso, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = orig }):Play()
		end
	end)
end

-- === BOUNDED CLIENT-SIDE STUD WALL SHATTER DEBRIS ===
local function spawnWallShatter(pos: Vector3, size: Vector3, color: Color3, trimColor: Color3, tier: number)
	spawnThreeToneImpact(pos, Color3.fromRGB(255, 224, 96), 11, tier)
	local pieceCount = 16
	for i = 1, pieceCount do
		local piece = Instance.new("Part")
		piece.Name = "WallDebris"
		piece.Size = Vector3.new(
			math.random(14, 24) / 10,
			math.random(14, 24) / 10,
			math.random(14, 24) / 10
		)
		piece.Color = if i % 3 == 0 then trimColor else color
		piece.Material = Enum.Material.Plastic
		piece.TopSurface = Enum.SurfaceType.Studs
		piece.BottomSurface = Enum.SurfaceType.Inlet
		piece.CanCollide = false
		piece.CanQuery = false
		piece.CanTouch = false
		piece.CastShadow = false
		piece.Position = pos + Vector3.new(
			(math.random() - 0.5) * size.X,
			(math.random() - 0.5) * size.Y * 0.85,
			(math.random() - 0.5) * size.Z * 0.85
		)
		piece.Parent = Workspace

		piece.AssemblyLinearVelocity = Vector3.new(
			math.random(20, 46),
			math.random(18, 38),
			(math.random() - 0.5) * 34
		)
		piece.AssemblyAngularVelocity = Vector3.new(
			(math.random() - 0.5) * 14,
			(math.random() - 0.5) * 14,
			(math.random() - 0.5) * 14
		)

		task.delay(1.25, function()
			if piece.Parent then
				TweenService:Create(piece, TweenInfo.new(0.55), { Transparency = 1 }):Play()
			end
		end)
		Debris:AddItem(piece, 1.95)
	end
end

-- === DRAMATIC ARM EVOLUTION REVEAL SHOCKWAVE ===
local function spawnEvolutionBurst(pos: Vector3, color: Color3)
	for idx, scaleMult in ipairs({ 16, 26 }) do
		local ring = Instance.new("Part")
		ring.Name = "EvoRing_" .. tostring(idx)
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = if idx == 1 then Color3.new(1, 1, 1) else color
		ring.Size = Vector3.new(0.35, 2.4, 2.4)
		ring.CFrame = CFrame.new(pos + Vector3.new(0, idx * 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Transparency = 0.1
		ring.Parent = Workspace

		TweenService:Create(ring, TweenInfo.new(0.45 + idx * 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(0.15, scaleMult, scaleMult),
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.75)
	end
	spawnThreeToneImpact(pos + Vector3.new(0, 1.5, 0), color, 10, 2)
end

-- === DYNAMIC WALL LOCKED / READY BADGE SYNC ===
local function refreshWallBadges()
	local str = (localPlayer:GetAttribute("Strength") :: number?) or 0
	for _, wId in ipairs(WorldConfig.Order) do
		local wCfg = WorldConfig.GetWorld(wId)
		local container = wCfg and Workspace:FindFirstChild(wCfg.WorkspaceContainerName)
		local walls = container and container:FindFirstChild("BreakableWalls")
		if walls then
	for _, wall in ipairs(walls:GetChildren()) do
		if wall:IsA("Model") and wall.PrimaryPart then
			local req = (wall:GetAttribute("RequiredStrength") :: number?) or 0
			local statusGui = wall.PrimaryPart:FindFirstChild("WallStatusGui")
			local badge = statusGui and statusGui:FindFirstChild("StatusBadge")
			if badge and badge:IsA("TextLabel") then
				if str >= req then
					badge.Text = "READY TO SMASH!"
					badge.BackgroundColor3 = Color3.fromRGB(46, 198, 86)
				else
					badge.Text = string.format("LOCKED · Need %d STR", req)
					badge.BackgroundColor3 = Color3.fromRGB(196, 52, 58)
				end
			end
		end
	end
		end
	end
end

localPlayer:GetAttributeChangedSignal("Strength"):Connect(refreshWallBadges)
task.defer(refreshWallBadges)

-- === NEAREST TARGET FINDER & ACTIVE HIGHLIGHT ===
local targetHighlight = Instance.new("Highlight")
targetHighlight.Name = "ActiveTargetHighlight"
targetHighlight.FillTransparency = 0.82
targetHighlight.OutlineTransparency = 0.15
targetHighlight.OutlineColor = Color3.fromRGB(255, 226, 78)
targetHighlight.FillColor = Color3.fromRGB(255, 226, 78)
targetHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
targetHighlight.Parent = Workspace

local function findNearestTarget(): (string?, string?, Model?)
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return nil, nil, nil
	end

	local curWorldId = (localPlayer:GetAttribute("CurrentWorld") :: number?) or 1
	local wCfg = WorldConfig.GetWorld(curWorldId) or WorldConfig.Worlds[1]
	local arena = Workspace:FindFirstChild(wCfg.WorkspaceContainerName)
	if not arena then
		return nil, nil, nil
	end

	local bestKind: string? = nil
	local bestId: string? = nil
	local bestModel: Model? = nil
	local bestDist = math.huge

	local dummies = arena:FindFirstChild("TrainingDummies")
	if dummies then
		for _, dummy in ipairs(dummies:GetChildren()) do
			if dummy:IsA("Model") and dummy.PrimaryPart then
				local d = (hrp.Position - dummy.PrimaryPart.Position).Magnitude
				if d <= GameConfig.Training.MaxRange and d < bestDist then
					bestDist = d
					bestKind = "Dummy"
					bestId = dummy:GetAttribute("DummyId") :: string?
					bestModel = dummy
				end
			end
		end
	end

	local activities = arena:FindFirstChild("TrainingActivities")
	if activities then
		for _, act in ipairs(activities:GetChildren()) do
			if act:IsA("Model") and act.PrimaryPart then
				local d = (hrp.Position - act.PrimaryPart.Position).Magnitude
				if d <= 12 and d < bestDist then
					bestDist = d
					bestKind = "Activity"
					bestId = act:GetAttribute("ActivityId") :: string?
					bestModel = act
				end
			end
		end
	end

	local walls = arena:FindFirstChild("BreakableWalls")
	if walls then
		for _, wall in ipairs(walls:GetChildren()) do
			if wall:IsA("Model") and wall.PrimaryPart and wall:GetAttribute("IsBroken") ~= true then
				local d = (hrp.Position - wall.PrimaryPart.Position).Magnitude
				if d <= GameConfig.WallCombat.MaxRange and d < bestDist then
					bestDist = d
					bestKind = "Wall"
					bestId = wall:GetAttribute("WallId") :: string?
					bestModel = wall
				end
			end
		end
	end

	return bestKind, bestId, bestModel
end

task.spawn(function()
	local hud = playerGui:WaitForChild("ArmStrengthHUD", 10)
	while true do
		task.wait(0.15)
		local kind, _, model = findNearestTarget()
		targetHighlight.Adornee = model
		if kind == "Dummy" or kind == "Activity" then
			targetHighlight.OutlineColor = Color3.fromRGB(255, 224, 72)
			if hud then hud:SetAttribute("ActiveTargetLabel", "TRAIN") end
		elseif kind == "Wall" then
			targetHighlight.OutlineColor = Color3.fromRGB(72, 232, 118)
			if hud then hud:SetAttribute("ActiveTargetLabel", "SMASH WALL!") end
		else
			if hud then hud:SetAttribute("ActiveTargetLabel", "") end
		end
	end
end)

-- === PUNCH INPUT ===
local lastLocalPunch = 0
local function tryPunchNearest()
	local now = os.clock()
	if now - lastLocalPunch < 0.35 then
		return
	end
	local kind, id = findNearestTarget()
	if kind == "Dummy" and id then
		lastLocalPunch = now
		playPunchSwing(localPlayer.Character)
		TrainPunch:FireServer(id)
	elseif kind == "Activity" and id then
		lastLocalPunch = now
		playPunchSwing(localPlayer.Character)
		TrainActivity:FireServer(id)
	elseif kind == "Wall" and id then
		lastLocalPunch = now
		playPunchSwing(localPlayer.Character)
		WallPunch:FireServer(id)
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.ButtonR2
	then
		tryPunchNearest()
	end
end)

task.spawn(function()
	local hud = playerGui:WaitForChild("ArmStrengthHUD", 10)
	if hud then
		hud:GetAttributeChangedSignal("PunchRequestedAt"):Connect(function()
			tryPunchNearest()
		end)
	end
end)

-- === SERVER FEEDBACK HANDLER ===
FeedbackEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then
		return
	end
	local kind = payload.Kind
	local isLocal = (payload.PlayerUserId == localPlayer.UserId)

	local puncherChar: Model? = nil
	if payload.PlayerUserId then
		local owner = Players:GetPlayerByUserId(payload.PlayerUserId)
		puncherChar = owner and owner.Character
	end
	local tier = if puncherChar then getCharacterTier(puncherChar) else ((localPlayer:GetAttribute("ArmTier") :: number?) or 1)
	local prof = TIER_PROFILES[tier] or TIER_PROFILES[1]

	if puncherChar and (kind == "TrainHit" or kind == "ActivityHit" or kind == "WallHit" or kind == "WallBreak") then
		if not isLocal or activeSwings[puncherChar] == nil then
			playPunchSwing(puncherChar, tier)
		end
	end

	if kind == "TrainHit" or kind == "ActivityHit" then
		local pos: Vector3 = payload.HitPosition
		spawnThreeToneImpact(pos, Color3.fromRGB(255, 214, 72), 4.0, tier)
		playSound(GameConfig.Sounds.PunchImpact, 0.52 + tier * 0.08, 1.12 - tier * 0.12)
		if isLocal then
			triggerCameraShake(prof.ShakeAmp * 0.65, 0.14)
			spawnPopup(pos + Vector3.new(0, 1.4, 0), string.format("+%d Strength", payload.Gain or 1), Color3.fromRGB(255, 226, 78))
		end
		if type(payload.DummyId) == "string" then
			wobbleDummy(payload.DummyId, tier)
		end
	elseif kind == "WallHit" then
		local pos: Vector3 = payload.HitPosition
		spawnThreeToneImpact(pos, payload.Color or Color3.fromRGB(255, 148, 64), 5.2, tier)
		playSound(GameConfig.Sounds.WallHit, 0.60 + tier * 0.08, 0.96 - tier * 0.10)
		if isLocal then
			triggerCameraShake(prof.ShakeAmp, 0.16)
			spawnPopup(pos + Vector3.new(0, 1.6, 0), "-" .. GameConfig.FormatNumber(payload.Damage or 1), Color3.fromRGB(255, 112, 96))
		end
	elseif kind == "WallBreak" then
		spawnWallShatter(payload.Position, payload.Size or Vector3.new(3.4, 11.2, 18), payload.Color or Color3.new(1, 0.3, 0.3), payload.TrimColor or Color3.new(0.6, 0.2, 0.2), tier)
		playSound(GameConfig.Sounds.WallBreak, 0.85, 0.95)
		if isLocal then
			triggerCameraShake(math.max(0.65, prof.ShakeAmp * 1.2), 0.22)
		end
	elseif kind == "WallReward" then
		local pos: Vector3 = payload.Position
		spawnPopup(pos + Vector3.new(0, 1.8, 0), "+$" .. GameConfig.FormatNumber(payload.CashReward or 0) .. " Cash", Color3.fromRGB(92, 242, 122))
		task.delay(0.18, function()
			spawnPopup(pos + Vector3.new(0, 0.5, 0), "+" .. tostring(payload.WinsReward or 1) .. " Win", Color3.fromRGB(255, 214, 72))
		end)
	elseif kind == "ArmEvolved" then
		spawnEvolutionBurst(payload.Position, payload.AccentColor or Color3.fromRGB(48, 224, 255))
		playSound(GameConfig.Sounds.ArmEvolve, 0.82, 1.0)
	elseif kind == "WallLocked" then
		playSound(GameConfig.Sounds.WallLocked, 0.5, 0.85)
	end
end)

