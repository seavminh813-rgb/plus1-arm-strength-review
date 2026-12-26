--!strict
-- +1 Arm Strength — Phase 7B Blender Volcanic Foundry Staged Importer & Contract Binder
-- Usage (after File -> Import 3D of glb_exports/*.glb into ServerStorage.VolcanicFoundry_Kit):
--   1. require(game.ServerStorage.VolcanicFoundry_ImportSetup).AssembleStaging()
--   2. Visually inspect & test Workspace.World2_VolcanicFoundry_Staging
--   3. require(game.ServerStorage.VolcanicFoundry_ImportSetup).SwapStagingToLive()

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))

local Setup = {}
Setup.YAW_FIX_DEG = 0 -- Set to 180 if Studio 3D Importer flips -Z/+Z on your version

local STATIC_PLACEMENTS = {
	{ Name = "W2_Volcanic_Terrain_Cliffs",    Offset = Vector3.new(30, 0, 0),    Folder = "03_Scenery" },
	{ Name = "W2_Main_Architecture",          Offset = Vector3.new(0, 0, 0),     Folder = "02_Primary" },
	{ Name = "W2_Foundry_Fortress",           Offset = Vector3.new(0, 0, -40),   Folder = "02_Primary" },
	{ Name = "W2_Spawn_Plaza",                Offset = Vector3.new(0, 0, 0),     Folder = "02_Primary" },
	{ Name = "Hero_ForgedFist_AnvilMonument", Offset = Vector3.new(0, 0, -24),   Folder = "02_Primary" },
	{ Name = "W2_Training_Area",              Offset = Vector3.new(-30, 0, 0),   Folder = "02_Primary" },
	{ Name = "W2_Lava_Environment",           Offset = Vector3.new(30, 0, 0),    Folder = "03_Scenery" },
	{ Name = "W2_Industrial_Props",           Offset = Vector3.new(40, 0, -34),  Folder = "04_Detail" },
	{ Name = "W2_Lighting_And_Railings",      Offset = Vector3.new(0, 0, 0),     Folder = "04_Detail" },
}

local EQUIP_SPECS = {
	{ Id = "W2_VolcanicDumbbell", Mesh = "Hero_Volcanic_Dumbbell_Rack", Offset = Vector3.new(-44, 1.5, -20), Name = "Volcanic Dumbbell",  Size = Vector3.new(7, 4.5, 5) },
	{ Id = "W2_MagmaPullUpBar",   Mesh = "Hero_Magma_PullUp_Frame",     Offset = Vector3.new(-50, 1.5, 0),   Name = "Magma Pull-Up Bar",  Size = Vector3.new(7, 9.5, 8) },
	{ Id = "W2_CorePressMachine", Mesh = "Hero_Core_Press_Machine",     Offset = Vector3.new(-44, 1.5, 20),  Name = "Core Press Machine", Size = Vector3.new(8, 8.8, 8) },
}

local WALL_MESHES = {
	W2_Wall_1 = { Frame = "W2_Wall_1_Basalt_Frame",        Breakable = "W2_Wall_1_Basalt_Breakable" },
	W2_Wall_2 = { Frame = "W2_Wall_2_MagmaBrick_Frame",    Breakable = "W2_Wall_2_MagmaBrick_Breakable" },
	W2_Wall_3 = { Frame = "W2_Wall_3_TitaniumAlloy_Frame", Breakable = "W2_Wall_3_TitaniumAlloy_Breakable" },
	W2_Wall_4 = { Frame = "W2_Wall_4_SolarCrystal_Frame",  Breakable = "W2_Wall_4_SolarCrystal_Breakable" },
	W2_Wall_5 = { Frame = "W2_Wall_5_CoreReactor_Frame",   Breakable = "W2_Wall_5_CoreReactor_Breakable" },
}

local function prepVisualMesh(inst: Instance, breakable: boolean)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = breakable
			if breakable then
				d:SetAttribute("BreakablePart", true)
			end
		end
	end
	if inst:IsA("BasePart") then
		inst.Anchored = true
		inst.CanCollide = false
		inst.CanTouch = false
		inst.CanQuery = breakable
		if breakable then
			inst:SetAttribute("BreakablePart", true)
		end
	end
end

local function makeCollider(parent: Instance, name: string, size: Vector3, pos: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = CFrame.new(pos)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = true
	p.CanTouch = true
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

function Setup.AssembleStaging(kitFolderOverride: Instance?): (Folder, number)
	local kit = kitFolderOverride or ServerStorage:FindFirstChild("VolcanicFoundry_Kit")
	assert(kit ~= nil, "[VolcanicFoundry_ImportSetup] Missing ServerStorage.VolcanicFoundry_Kit! Import glb_exports/*.glb via File -> Import 3D first.")

	local w2Cfg = WorldConfig.Worlds[2]
	local ORIGIN = Vector3.new(w2Cfg.SpawnCFrame.Position.X, 0, w2Cfg.SpawnCFrame.Position.Z)
	local yaw = CFrame.Angles(0, math.rad(Setup.YAW_FIX_DEG), 0)

	local oldStage = Workspace:FindFirstChild("World2_VolcanicFoundry_Staging")
	if oldStage then oldStage:Destroy() end

	local root = Instance.new("Folder")
	root.Name = "World2_VolcanicFoundry_Staging"

	local folders: { [string]: Folder } = {}
	for _, fname in ipairs({ "01_Layout", "02_Primary", "03_Scenery", "04_Detail", "TrainingDummies", "TrainingActivities", "BreakableWalls" }) do
		local f = Instance.new("Folder")
		f.Name = fname
		f.Parent = root
		folders[fname] = f
	end

	-- 1. Clean invisible Box collision proxies (zero snagging on decorative voxel geometry!)
	makeCollider(folders["01_Layout"], "Collider_MainFoundryDeck", Vector3.new(184, 4, 68), ORIGIN + Vector3.new(30, -2, 0))
	makeCollider(folders["01_Layout"], "Collider_EquipForgeDeck", Vector3.new(20, 1.5, 56), ORIGIN + Vector3.new(-46, 0.75, 0))
	makeCollider(folders["01_Layout"], "Collider_EquipStep", Vector3.new(2.6, 0.75, 46), ORIGIN + Vector3.new(-34.6, 0.375, 0))
	makeCollider(folders["01_Layout"], "SafetyWall_N", Vector3.new(186, 18, 2), ORIGIN + Vector3.new(30, 9, -34.5))
	makeCollider(folders["01_Layout"], "SafetyWall_S", Vector3.new(186, 18, 2), ORIGIN + Vector3.new(30, 9, 34.5))
	makeCollider(folders["01_Layout"], "SafetyWall_W", Vector3.new(2, 18, 70), ORIGIN + Vector3.new(-62.5, 9, 0))
	makeCollider(folders["01_Layout"], "SafetyWall_E", Vector3.new(2, 18, 70), ORIGIN + Vector3.new(122.5, 9, 0))

	-- 2. Place static Blender environment meshes
	local placed = 0
	for _, sp in ipairs(STATIC_PLACEMENTS) do
		local src = kit:FindFirstChild(sp.Name)
		if src then
			local cl = src:Clone()
			prepVisualMesh(cl, false)
			if cl:IsA("PVInstance") then
				cl:PivotTo(CFrame.new(ORIGIN + sp.Offset) * yaw)
			end
			cl.Parent = folders[sp.Folder]
			placed += 1
		else
			warn("[VolcanicFoundry_ImportSetup] Missing static asset in kit:", sp.Name)
		end
	end

	-- 3. Preserve existing 3 functional R15 Training Dummies from active World2_VolcanicFoundry
	local curW2 = Workspace:FindFirstChild("World2_VolcanicFoundry")
	if curW2 and curW2:FindFirstChild("TrainingDummies") then
		for _, d in ipairs(curW2.TrainingDummies:GetChildren()) do
			d:Clone().Parent = folders["TrainingDummies"]
		end
	end

	-- 4. Bind 3 Blender Hero Equipment Machines to TrainingService contract
	for _, eq in ipairs(EQUIP_SPECS) do
		local m = Instance.new("Model")
		m.Name = eq.Id
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m:SetAttribute("ActivityId", eq.Id)
		m.Parent = folders["TrainingActivities"]

		local anchor = makeCollider(m, "EquipmentAnchor", eq.Size, ORIGIN + eq.Offset + Vector3.new(0, eq.Size.Y / 2, 0))
		anchor.CanQuery = true
		m.PrimaryPart = anchor

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "ActivityPrompt"
		prompt.ActionText = "Train"
		prompt.ObjectText = eq.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = anchor

		local src = kit:FindFirstChild(eq.Mesh)
		if src then
			local cl = src:Clone()
			prepVisualMesh(cl, false)
			if cl:IsA("PVInstance") then
				cl:PivotTo(CFrame.new(ORIGIN + eq.Offset) * yaw)
			end
			cl.Parent = m
			placed += 1
		end
	end

	-- 5. Bind all 5 Modular Blender Volcanic Walls to WallService contract (Frame + BreakablePart=true Core!)
	for _, wDef in ipairs(w2Cfg.Walls) do
		local m = Instance.new("Model")
		m.Name = wDef.Id
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m:SetAttribute("WallId", wDef.Id)
		m:SetAttribute("WallName", wDef.Name)
		m:SetAttribute("MaxHP", wDef.MaxHP)
		m:SetAttribute("CurrentHP", wDef.MaxHP)
		m:SetAttribute("RequiredStrength", wDef.RequiredStrength)
		m:SetAttribute("CashReward", wDef.CashReward)
		m:SetAttribute("WinsReward", wDef.WinsReward)
		m:SetAttribute("IsBroken", false)
		m.Parent = folders["BreakableWalls"]

		-- Clean invisible hitbox proxy as PrimaryPart (BreakablePart = true so WallService toggles CanCollide!)
		local hitbox = makeCollider(m, "WallBody", Vector3.new(3.6, 11.4, 18.2), wDef.Position + Vector3.new(0, 6.4, 0))
		hitbox.CanQuery = true
		hitbox:SetAttribute("BreakablePart", true)
		m.PrimaryPart = hitbox

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "WallPrompt"
		prompt.ActionText = "Smash Wall"
		prompt.ObjectText = wDef.Name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.MaxActivationDistance = GameConfig.WallCombat.MaxRange
		prompt.RequiresLineOfSight = false
		prompt.Parent = hitbox

		-- Copy existing WallStatusGui from Phase 7A wall & tighten MaxDistance = 55
		if curW2 and curW2:FindFirstChild("BreakableWalls") then
			local oldW = curW2.BreakableWalls:FindFirstChild(wDef.Id)
			local oldGui = oldW and oldW.PrimaryPart and oldW.PrimaryPart:FindFirstChild("WallStatusGui")
			if oldGui and oldGui:IsA("BillboardGui") then
				local g = oldGui:Clone()
				g.Adornee = hitbox
				g.MaxDistance = 55
				g.Parent = hitbox
			end
		end

		local wm = WALL_MESHES[wDef.Id]
		if wm then
			local fSrc = kit:FindFirstChild(wm.Frame)
			if fSrc then
				local fCl = fSrc:Clone()
				prepVisualMesh(fCl, false)
				if fCl:IsA("PVInstance") then fCl:PivotTo(CFrame.new(wDef.Position) * yaw) end
				fCl.Parent = m
				placed += 1
			end
			local bSrc = kit:FindFirstChild(wm.Breakable)
			if bSrc then
				local bCl = bSrc:Clone()
				prepVisualMesh(bCl, true) -- BreakablePart=true so WallService hides/respawns mesh cleanly!
				if bCl:IsA("PVInstance") then bCl:PivotTo(CFrame.new(wDef.Position) * yaw) end
				bCl.Parent = m
				placed += 1
			end
		end
	end

	root.Parent = Workspace
	print(string.format("[VolcanicFoundry_ImportSetup] Staged %d Blender meshes into Workspace.World2_VolcanicFoundry_Staging!", placed))
	return root, placed
end

function Setup.SwapStagingToLive()
	local staging = Workspace:FindFirstChild("World2_VolcanicFoundry_Staging")
	assert(staging ~= nil, "Run AssembleStaging() first!")
	local cur = Workspace:FindFirstChild("World2_VolcanicFoundry")
	if cur then
		local rb = ServerStorage:FindFirstChild("Phase7A_Graybox_Rollback")
		if rb then rb:Destroy() end
		cur.Name = "Phase7A_Graybox_Rollback"
		cur.Parent = ServerStorage
	end
	staging.Name = "World2_VolcanicFoundry"
	print("[VolcanicFoundry_ImportSetup] Swapped Blender Volcanic Foundry LIVE (Phase 7A graybox preserved in ServerStorage.Phase7A_Graybox_Rollback).")
end

return Setup
