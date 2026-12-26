--!nonstrict
-- +1 Arm Strength — Edit-Mode Stud UI Clean Roblox Builder
-- Generates all 8 ScreenGuis into StarterGui once in Edit mode (never rebuilt per spawn).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage:WaitForChild("StudUI"))
local Icons = require(ReplicatedStorage:WaitForChild("CheckUIIcons"))

local Mods = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Mods:WaitForChild("GameConfig"))
local WorldConfig = require(Mods:WaitForChild("WorldConfig"))
local QuestConfig = require(Mods:WaitForChild("QuestConfig"))
local AchievementConfig = require(Mods:WaitForChild("AchievementConfig"))
local DailyRewardConfig = require(Mods:WaitForChild("DailyRewardConfig"))

local Builder = {}
local GUI_NAMES = { "ArmStrengthHUD", "MenuUpgrades", "MenuWorlds", "MenuRebirth", "MenuQuests", "MenuAchievements", "MenuDaily", "Recompenses" }

local function clearOld(parent: Instance)
	for _, n in ipairs(GUI_NAMES) do
		local ex = parent:FindFirstChild(n)
		if ex then ex:Destroy() end
	end
end

local function fmtReward(cash: number?, wins: number?): string
	local parts = {}
	if cash and cash > 0 then table.insert(parts, "$" .. GameConfig.FormatNumber(cash)) end
	if wins and wins > 0 then table.insert(parts, "+" .. GameConfig.FormatNumber(wins) .. " Wins") end
	return if #parts > 0 then table.concat(parts, " & ") else "Reward"
end

-- ============================================================================
-- 1. MAIN HUD (ArmStrengthHUD — preserves PunchClient contract 100%!)
-- ============================================================================
local function buildHUD(parent: Instance)
	local gui = UI.ScreenGui("ArmStrengthHUD", 4, {
		Parent = parent, Menu = false, IgnoreGuiInset = false, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
	})
	UI.new("Folder", { Name = "Sons" }, gui)

	-- Root stage frame (fills safe area normally; supports QATestViewport exact WxH sizing)
	local stage = UI.new("Frame", {
		Name = "ResponsiveStage", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1),
		Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), ClipsDescendants = false, Active = false,
	}, gui)

	-- A. Top-Center Evolution & World Progression Box
	local topEvo = UI.InsetBox(stage, {
		Name = "TopEvo", Size = UDim2.fromOffset(456, 80),
		Position = UDim2.new(0.5, 0, 0, 8), AnchorPoint = Vector2.new(0.5, 0), ZIndex = 4, Transparency = 0.12,
	})
	UI.new("UIScale", { Name = "WindowScale" }, topEvo)
	UI.Text(topEvo, "Tier 1 · Beginner", {
		Name = "TierHeader", Font = "Gotham", Size = UDim2.fromOffset(212, 24), Position = UDim2.fromOffset(14, 18),
		AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 20, Thickness = 2.6, ZIndex = 6,
	})
	UI.Text(topEvo, "W1: Meadow Plaza · R0 (1.00x)", {
		Name = "WorldRebirthMeta", Font = "Gotham", Size = UDim2.fromOffset(218, 22), Position = UDim2.new(1, -14, 0, 18),
		AnchorPoint = Vector2.new(1, 0.5), AlignX = Enum.TextXAlignment.Right, Max = 16, Color = UI.Colors.Highlight, Thickness = 2.4, ZIndex = 6,
	})
	UI.ProgressBar(topEvo, {
		Name = "EvoBar", Size = UDim2.fromOffset(428, 28), Position = UDim2.new(0.5, 0, 1, -22),
		AnchorPoint = Vector2.new(0.5, 0.5), Progress = 0, Text = "0 / 35 STR -> Enhanced", Max = 18, ZIndex = 5,
	})

	-- B. Left Menu (Daily Rewards wide button + 2x3 chunky 3D stud tiles)
	local leftMenu = UI.new("Frame", {
		Name = "MenuGauche", BackgroundTransparency = 1, Size = UDim2.fromOffset(220, 356),
		Position = UDim2.new(0, 14, 0.5, -16), AnchorPoint = Vector2.new(0, 0.5), ZIndex = 4,
	}, stage)
	UI.new("UIScale", { Name = "WindowScale" }, leftMenu)

	local dailyBtn = UI.Button(leftMenu, {
		Name = "DailyRewards", Theme = "meadow", Size = Vector2.new(220, 56), Position = UDim2.fromOffset(110, 28),
		Text = "Daily Rewards", TextSize = 26, Icon = Icons.Get("Item/Calendar/Calendar 1st Outline"), IconSize = 0.72,
	})
	local dailyBadge = UI.NotifBadge(dailyBtn, { Name = "Nouveau", Text = "!" })
	dailyBadge.Visible = false

	local tiles = {
		{ "Upgrades",  "red",    "Main/Upgrade/Golden Upgrade 1st Outline",          53,  112, "Upgrades", false },
		{ "Worlds",    "blue",   "Nature/Planet/Golden Planet 1st Outline",          167, 112, "Worlds",   false },
		{ "Rebirth",   "purple", "Main/Rebirth and Auto Open/Rebirth 1st Outline",   53,  208, "Rebirth",  true  },
		{ "Quests",    "yellow", "Item/Scroll/Golden Scroll 1st Outline",            167, 208, "Quests",   true  },
		{ "Achieve",   "orange", "Item/Trophy/Golden Trophy 1st Outline",            53,  304, "Achieve",  true  },
		{ "AutoTrain", "gray",   "Main/Rebirth and Auto Open/Auto Open 1st Outline", 167, 304, "Auto OFF", false },
	}
	for _, t in ipairs(tiles) do
		local btn = UI.Button(leftMenu, {
			Name = t[1], Theme = t[2], Size = Vector2.new(106, 88), Position = UDim2.fromOffset(t[4], t[5]),
			Text = t[6], IconLayout = "Big", Icon = Icons.Get(t[3]), IconSize = 0.62, TextSize = 22,
		})
		if t[7] then
			local nb = UI.NotifBadge(btn, { Name = "Nouveau", Text = "!" })
			nb.Visible = false
		end
	end

	-- C. Bottom-Left Currency & Stat Readout (Cash + Strength + Spendable Wins + Lifetime TotalWins)
	local statsBox = UI.new("Frame", {
		Name = "HudStats", BackgroundTransparency = 1, Size = UDim2.fromOffset(330, 118),
		Position = UDim2.new(0, 14, 1, -12), AnchorPoint = Vector2.new(0, 1), ZIndex = 4,
	}, stage)
	UI.new("UIScale", { Name = "WindowScale" }, statsBox)

	-- Cash Row
	local cashRow = UI.new("Frame", { Name = "CashRow", BackgroundTransparency = 1, Size = UDim2.fromOffset(320, 42), Position = UDim2.fromOffset(0, 0) }, statsBox)
	UI.Image(cashRow, Icons.Get("Currency/Cash/Green Cash 1st Outline"), { Name = "Icone", Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(19, 21), Rotation = -8, ZIndex = 5 })
	local cashHolder = UI.new("Frame", { Name = "CashHolder", BackgroundTransparency = 1, Size = UDim2.fromOffset(260, 40), Position = UDim2.fromOffset(44, 0) }, cashRow)
	UI.MoneyText(cashHolder, "$0", { TextSize = 34 })

	-- Strength + Spendable Wins Pills
	local strChip = UI.InsetBox(statsBox, { Name = "StrChip", Size = UDim2.fromOffset(156, 38), Position = UDim2.fromOffset(0, 46), Transparency = 0.14 })
	UI.Image(strChip, Icons.Get("Main/Lighting/Lighting 1st Outline"), { Name = "Icone", Size = UDim2.fromOffset(30, 30), Position = UDim2.fromOffset(20, 19), Rotation = -8, ZIndex = 6 })
	UI.Text(strChip, "0 STR", { Name = "Val", Font = "Gotham", Size = UDim2.fromOffset(112, 28), Position = UDim2.fromOffset(40, 19), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 20, Color = UI.Colors.Highlight, ZIndex = 6 })

	local winsChip = UI.InsetBox(statsBox, { Name = "WinsChip", Size = UDim2.fromOffset(156, 38), Position = UDim2.fromOffset(164, 46), Transparency = 0.14 })
	UI.Image(winsChip, Icons.Get("Item/Trophy/Golden Trophy 1st Outline"), { Name = "Icone", Size = UDim2.fromOffset(28, 28), Position = UDim2.fromOffset(20, 19), Rotation = -8, ZIndex = 6 })
	UI.Text(winsChip, "0 Wins", { Name = "Val", Font = "Gotham", Size = UDim2.fromOffset(112, 28), Position = UDim2.fromOffset(40, 19), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 20, Color = Color3.fromRGB(130, 232, 255), ZIndex = 6 })

	-- Lifetime TotalWins line (strictly separate from Spendable Wins!)
	UI.ShadowText(statsBox, "TotalWins: 0  ·  World 2 at 150", {
		Name = "TotalWinsText", Font = "Gotham", TextSize = 17, Stroke = Color3.fromRGB(18, 22, 28), Thickness = 2.6,
		AlignX = Enum.TextXAlignment.Left, Size = UDim2.fromOffset(320, 24), Position = UDim2.fromOffset(4, 92), AnchorPoint = Vector2.zero, ZIndex = 5,
	})

	-- D. Bottom-Right Punch Action Button (repositioned clear of Jump on mobile!)
	local punchDock = UI.new("Frame", {
		Name = "PunchDock", BackgroundTransparency = 1, Size = UDim2.fromOffset(186, 72),
		Position = UDim2.new(1, -18, 1, -18), AnchorPoint = Vector2.new(1, 1), ZIndex = 5,
	}, stage)
	UI.new("UIScale", { Name = "WindowScale" }, punchDock)
	UI.Button(punchDock, {
		Name = "PunchBtn", Theme = "orange", Size = Vector2.new(180, 68), Position = UDim2.fromOffset(93, 36),
		Text = "PUNCH!", TextSize = 30, Icon = Icons.Get("Item/Hammer/Hammer 1st Outline"), IconSize = 0.72,
	})

	return gui
end

-- ============================================================================
-- 2. UPGRADES WINDOW (MenuUpgrades — 4 Tabs: Core, World 2, Equip, Temper)
-- ============================================================================
local function buildUpgrades(parent: Instance)
	local gui = UI.ScreenGui("MenuUpgrades", 10, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(662, 464), Title = "Upgrades", Header = "pink",
		Icon = Icons.Get("Main/Upgrade/Golden Upgrade 1st Outline"),
	})

	-- Right-outside chunky category tabs (Machine Shop archetype)
	local onglets = UI.new("Frame", {
		Name = "Onglets", BackgroundTransparency = 1, Size = UDim2.fromOffset(104, 320),
		Position = UDim2.fromOffset(666, 86), ZIndex = 5,
	}, win.Fenetre)
	local tabDefs = {
		{ "Core",   "red",    "Main/Upgrade/Golden Upgrade 1st Outline", "Core"   },
		{ "World2", "orange", "Main/Fire/Fire 1st Outline",              "W2"     },
		{ "Equip",  "blue",   "Item/Hammer/Hammer 1st Outline",          "Equip"  },
		{ "Temper", "purple", "Main/Star/Golden Star 1st Outline",       "Temper" },
	}
	for i, td in ipairs(tabDefs) do
		local tb = UI.Button(onglets, {
			Name = "Tab_" .. td[1], Style = "Chunky", Theme = td[2], Size = Vector2.new(96, 70),
			Position = UDim2.fromOffset(48, 35 + (i - 1) * 78), IconLayout = "Top",
			Icon = Icons.Get(td[3]), Text = td[4], TextSize = 18, ZIndex = 6,
		})
		tb:SetAttribute("Categorie", td[1])
	end

	local list = UI.ScrollList(win.Corps, {
		Size = UDim2.fromOffset(648, 372), Position = UDim2.fromOffset(4, 4), Padding = 10, PadTop = 12, PadLeft = 12,
	})

	local cards = {
		{ Id = "Gloves",         Cat = "Core",   Title = "Training Gloves",     Rarity = "Uncommon",  Icon = "Main/Upgrade/Golden Upgrade 1st Outline",          Desc = "Adds flat base Strength per punch (Lv1-5)." },
		{ Id = "Multiplier",     Cat = "Core",   Title = "Strength Multiplier", Rarity = "Rare",      Icon = "Main/Upgrade/Green Upgrade 1st Outline",           Desc = "Multiplies all Strength earned (Lv1-5)." },
		{ Id = "AutoTrain",      Cat = "Core",   Title = "Auto-Train",          Rarity = "Legendary", Icon = "Main/Rebirth and Auto Open/Auto Open 1st Outline", Desc = "Interval: 0.75s · Kept permanently across Rebirths." },
		{ Id = "ForgedGloves",   Cat = "World2", Title = "Forged Gloves",       Rarity = "Epic",      Icon = "Main/Fire/Fire 1st Outline",                     Desc = "World 2 Lv6-10 Gloves (+28 to +130 Base STR)." },
		{ Id = "FoundryMult",    Cat = "World2", Title = "Foundry Multiplier",  Rarity = "Mythic",    Icon = "Main/Lighting/Purple Lighting 1st Outline",        Desc = "World 2 Lv6-10 Multiplier (6.5x to 19.0x)." },
		{ Id = "Equip_1",        Cat = "Equip",  Title = "Volcanic Dumbbell",   Rarity = "Rare",      Icon = "Item/Hammer/Hammer 1st Outline",                   Desc = "W2 Station · Req 500 STR · +8 Base STR." },
		{ Id = "Equip_2",        Cat = "Equip",  Title = "Magma Pull-Up Bar",   Rarity = "Epic",      Icon = "Item/Sword/Sword 1st Outline",                     Desc = "W2 Station · Req 2.5K STR · +14 Base STR." },
		{ Id = "Equip_3",        Cat = "Equip",  Title = "Core Press Machine",  Rarity = "Legendary", Icon = "Item/Crown/Crown 1st Outline",                     Desc = "W2 Station · Req 8K STR · +24 Base STR." },
		{ Id = "ForgeTempering", Cat = "Temper", Title = "Forge Tempering",     Rarity = "Divine",    Icon = "Main/Fire/Purple Fire 1st Outline",                Desc = "PERMANENT: +8% Wall Dmg & +5% Cash/Lv (Survives Rebirth)." },
	}
	for i, cd in ipairs(cards) do
		local c = UI.ProductCard(list, {
			Name = "Carte_" .. cd.Id, LayoutOrder = i, Width = 617, Height = 154,
			Title = cd.Title, Rarity = cd.Rarity, Description = cd.Desc,
			Stock = "Lv. 0", Price = "$0", Icon = Icons.Get(cd.Icon), Product = cd.Id,
		})
		c:SetAttribute("Categorie", cd.Cat)
	end
	return gui
end

-- ============================================================================
-- 3. WORLD TRAVEL WINDOW (MenuWorlds)
-- ============================================================================
local function buildWorlds(parent: Instance)
	local gui = UI.ScreenGui("MenuWorlds", 10, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(680, 456), Title = "World Travel", Header = "blue",
		Icon = Icons.Get("Nature/Planet/Golden Planet 1st Outline"),
	})
	UI.Pill(win.Fenetre, 'Lifetime TotalWins: <font color="#FFD23F">0</font>', {
		Name = "TotalWinsPill", Width = 286, Height = 30, Position = UDim2.new(0.5, 0, 0, win.HeaderHeight), ZIndex = 20,
	})

	local specs = {
		{ Id = 1, X = 16,  Grad = "lime",  Icon = "Nature/Planet/Green Planet 1st Outline", Name = "Meadow Plaza",     Sub = "+1 Base STR · 5 Starter Walls",           Req = "Unlocked from start" },
		{ Id = 2, X = 344, Grad = "amber", Icon = "Nature/Planet/Hell Planet 1st Outline",  Name = "Volcanic Foundry", Sub = "+5 Base STR · Forge & 5 Volcanic Walls", Req = "Requires 150 Lifetime TotalWins" },
	}
	for _, ws in ipairs(specs) do
		local panel = UI.StudPanel(win.Corps, {
			Name = "World_" .. ws.Id, Size = UDim2.fromOffset(316, 344), Position = UDim2.fromOffset(ws.X, 22),
			Gradient = ws.Grad, ZIndex = 3,
		})
		UI.Text(panel, "WORLD " .. ws.Id, { Name = "Tag", Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0.5, 0, 0, 22), Max = 20, Color = UI.Colors.Highlight, ZIndex = 7 })
		UI.Text(panel, ws.Name, { Name = "Nom", Size = UDim2.new(1, -16, 0, 34), Position = UDim2.new(0.5, 0, 0, 50), Max = 28, Thickness = 3, ZIndex = 7 })
		UI.Sunburst(panel, 172, { Position = UDim2.new(0.5, 0, 0, 142), ZIndex = 4 })
		UI.Image(panel, Icons.Get(ws.Icon), { Name = "Icone", Size = UDim2.fromOffset(110, 110), Position = UDim2.new(0.5, 0, 0, 142), Rotation = -6, ZIndex = 6 })
		UI.Text(panel, ws.Sub, { Name = "Desc", Font = "Bold", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0.5, 0, 0, 214), Max = 16, ZIndex = 7 })
		UI.Text(panel, ws.Req, { Name = "Status", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0.5, 0, 0, 242), Max = 17, Color = UI.Colors.Highlight, ZIndex = 7 })
		UI.Button(panel, {
			Name = "TravelBtn", Theme = if ws.Id == 1 then "green" else "red", Size = Vector2.new(256, 56),
			Position = UDim2.new(0.5, 0, 1, -40), Text = if ws.Id == 1 then "CURRENT" else "LOCKED", TextSize = 26, ZIndex = 8,
		})
	end
	return gui
end

-- ============================================================================
-- 4. REBIRTH WINDOW (MenuRebirth — matches 07-rebirth.jpg!)
-- ============================================================================
local function buildRebirth(parent: Instance)
	local gui = UI.ScreenGui("MenuRebirth", 11, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(620, 478), Title = "Rebirth", Header = "purple",
		Icon = Icons.Get("Main/Rebirth and Auto Open/Rebirth 1st Outline"),
	})
	local body = win.Corps

	for i, x in ipairs({ 16, 356 }) do
		local p = UI.StudPanel(body, {
			Name = if i == 1 then "Actuel" else "Suivant", Size = UDim2.fromOffset(242, 102),
			Position = UDim2.fromOffset(x, 14), Gradient = "lime", ZIndex = 3,
		})
		UI.Text(p, if i == 1 then "Rebirth 0" else "Rebirth 1", { Name = "Rang", Size = UDim2.new(1, -16, 0, 26), Position = UDim2.new(0.5, 0, 0, 22), Max = 22, ZIndex = 7 })
		UI.Text(p, if i == 1 then "1.00x STR" else "1.65x STR", { Name = "Multi", Size = UDim2.new(1, -16, 0, 50), Position = UDim2.new(0.5, 0, 0, 66), Max = 42, Thickness = 3.2, ZIndex = 7 })
	end
	UI.Image(body, Icons.Get("Main/Upgrade/Green Upgrade 1st Outline"), {
		Name = "Fleche", Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(307, 65), Rotation = 90, Color = Color3.fromRGB(200, 235, 255), ZIndex = 5,
	})

	local req = UI.InsetBox(body, { Name = "Conditions", Size = UDim2.fromOffset(582, 178), Position = UDim2.fromOffset(16, 126) })
	UI.Text(req, "Requirements:", { Name = "Titre", Size = UDim2.new(1, -20, 0, 24), Position = UDim2.new(0.5, 0, 0, 16), Max = 20, ZIndex = 6 })
	UI.ProgressBar(req, { Name = "BarreStr", Size = UDim2.new(1, -28, 0, 26), Position = UDim2.new(0.5, 0, 0, 48), AnchorPoint = Vector2.new(0.5, 0.5), Progress = 0, Text = "STR: 0 / 5,000", Max = 17, ZIndex = 6 })
	UI.ProgressBar(req, { Name = "BarreWins", Size = UDim2.new(1, -28, 0, 26), Position = UDim2.new(0.5, 0, 0, 82), AnchorPoint = Vector2.new(0.5, 0.5), Progress = 0, Text = "Spendable Wins: 0 / 200", Max = 17, ZIndex = 6, Fill = UI.PanelThemes.cyan })
	UI.Text(req, 'RESETS: <font color="#FF7A7A">STR, Cash, Gloves, Mult, W2 Equip</font>', {
		Name = "ResetsLbl", Font = "Bold", Size = UDim2.new(1, -24, 0, 24), Position = UDim2.new(0.5, 0, 0, 118), Max = 15, Rich = true, ZIndex = 6,
	})
	UI.Text(req, 'KEPT: <font color="#60E87A">Permanent Multiplier, Tempering, TotalWins, Worlds, Auto-Train</font>', {
		Name = "KeptLbl", Font = "Bold", Size = UDim2.new(1, -24, 0, 26), Position = UDim2.new(0.5, 0, 0, 148), Max = 15, Rich = true, ZIndex = 6,
	})

	UI.Button(body, { Name = "Renaitre", Theme = "green", Size = Vector2.new(300, 68), Position = UDim2.fromOffset(307, 350), Text = "Rebirth", TextSize = 34 })
	local confRow = UI.new("Frame", { Name = "ConfirmRow", BackgroundTransparency = 1, Size = UDim2.fromOffset(580, 70), Position = UDim2.fromOffset(17, 315), Visible = false, ZIndex = 9 }, body)
	UI.Button(confRow, { Name = "ConfirmYes", Theme = "green", Size = Vector2.new(260, 64), Position = UDim2.fromOffset(145, 35), Text = "CONFIRM REBIRTH!", TextSize = 24 })
	UI.Button(confRow, { Name = "ConfirmNo",  Theme = "red",   Size = Vector2.new(200, 64), Position = UDim2.fromOffset(435, 35), Text = "CANCEL", TextSize = 26 })
	return gui
end

-- ============================================================================
-- 5. QUESTS WINDOW (MenuQuests — Daily & Weekly Tabs)
-- ============================================================================
local function buildQuests(parent: Instance)
	local gui = UI.ScreenGui("MenuQuests", 11, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(662, 464), Title = "Quests", Header = "gold",
		Icon = Icons.Get("Item/Scroll/Golden Scroll 1st Outline"),
	})
	local onglets = UI.new("Frame", { Name = "Onglets", BackgroundTransparency = 1, Size = UDim2.fromOffset(104, 170), Position = UDim2.fromOffset(666, 86), ZIndex = 5 }, win.Fenetre)
	local t1 = UI.Button(onglets, { Name = "Tab_Daily",  Style = "Chunky", Theme = "blue",   Size = Vector2.new(96, 70), Position = UDim2.fromOffset(48, 35),  IconLayout = "Top", Icon = Icons.Get("Item/Clock/Clock 1st Outline"), Text = "Daily",  TextSize = 18, ZIndex = 6 })
	local t2 = UI.Button(onglets, { Name = "Tab_Weekly", Style = "Chunky", Theme = "purple", Size = Vector2.new(96, 70), Position = UDim2.fromOffset(48, 113), IconLayout = "Top", Icon = Icons.Get("Item/Scroll/Diamond Scroll 1st Outline"), Text = "Weekly", TextSize = 18, ZIndex = 6 })
	t1:SetAttribute("Categorie", "Daily"); t2:SetAttribute("Categorie", "Weekly")

	local list = UI.ScrollList(win.Corps, { Size = UDim2.fromOffset(648, 372), Position = UDim2.fromOffset(4, 4), Padding = 10, PadTop = 12, PadLeft = 12 })
	local order = 0
	local function addQuestCards(tbl, cat: string, iconPath: string)
		for _, q in ipairs(tbl) do
			order += 1
			local card = UI.InsetBox(list, { Name = "Quest_" .. q.Id, Size = UDim2.fromOffset(617, 104), Transparency = 0.14, LayoutOrder = order })
			card:SetAttribute("Categorie", cat)
			card:SetAttribute("QuestId", q.Id)
			UI.Image(card, Icons.Get(iconPath), { Name = "Icone", Size = UDim2.fromOffset(62, 62), Position = UDim2.fromOffset(42, 52), Rotation = -8, ZIndex = 5 })
			UI.Text(card, q.Title, { Name = "Nom", Size = UDim2.fromOffset(330, 28), Position = UDim2.fromOffset(84, 24), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 24, ZIndex = 6 })
			UI.Text(card, "Reward: " .. fmtReward(q.RewardCash, q.RewardWins), { Name = "Recompense", Font = "Bold", Size = UDim2.fromOffset(330, 22), Position = UDim2.fromOffset(84, 48), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 17, Color = UI.Colors.Highlight, ZIndex = 6 })
			UI.ProgressBar(card, { Name = "Barre", Size = UDim2.fromOffset(336, 24), Position = UDim2.fromOffset(84, 78), AnchorPoint = Vector2.new(0, 0.5), Progress = 0, Text = "0 / " .. GameConfig.FormatNumber(q.Target), Max = 16, ZIndex = 6 })
			UI.Button(card, { Name = "ClaimBtn", Theme = "red", Size = Vector2.new(164, 52), Position = UDim2.fromOffset(522, 52), Text = "IN PROG", TextSize = 22, ZIndex = 7 })
		end
	end
	addQuestCards(QuestConfig.Daily,  "Daily",  "Item/Scroll/Golden Scroll 1st Outline")
	addQuestCards(QuestConfig.Weekly, "Weekly", "Item/Scroll/Diamond Scroll 1st Outline")
	return gui
end

-- ============================================================================
-- 6. ACHIEVEMENTS WINDOW (MenuAchievements — All 12 Milestones)
-- ============================================================================
local function buildAchievements(parent: Instance)
	local gui = UI.ScreenGui("MenuAchievements", 11, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(680, 470), Title = "Achievements", Header = "blue",
		Icon = Icons.Get("Item/Trophy/Golden Trophy 1st Outline"),
	})
	local list = UI.ScrollList(win.Corps, { Size = UDim2.fromOffset(666, 378), Position = UDim2.fromOffset(4, 4), Padding = 10, PadTop = 12, PadLeft = 12 })
	local catIcons = {
		Strength = "Main/Lighting/Lighting 1st Outline",
		Walls = "Item/Hammer/Hammer 1st Outline",
		Upgrades = "Main/Upgrade/Golden Upgrade 1st Outline",
		Rebirth = "Main/Rebirth and Auto Open/Rebirth 1st Outline",
		Exploration = "Nature/Planet/Golden Planet 1st Outline",
	}
	for i, a in ipairs(AchievementConfig.List) do
		local card = UI.InsetBox(list, { Name = "Ach_" .. a.Id, Size = UDim2.fromOffset(634, 102), Transparency = 0.14, LayoutOrder = i })
		card:SetAttribute("AchId", a.Id)
		UI.Image(card, Icons.Get(catIcons[a.Category] or "Item/Medal/Golden Medal 1st Outline"), { Name = "Icone", Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(42, 51), Rotation = -8, ZIndex = 5 })
		UI.Text(card, a.Title .. "  [" .. tostring(a.Category) .. "]", { Name = "Nom", Size = UDim2.fromOffset(350, 26), Position = UDim2.fromOffset(82, 22), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 22, ZIndex = 6 })
		UI.Text(card, "Reward: " .. fmtReward(a.RewardCash, a.RewardWins), { Name = "Recompense", Font = "Bold", Size = UDim2.fromOffset(350, 22), Position = UDim2.fromOffset(82, 46), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 16, Color = UI.Colors.Highlight, ZIndex = 6 })
		UI.ProgressBar(card, { Name = "Barre", Size = UDim2.fromOffset(354, 24), Position = UDim2.fromOffset(82, 76), AnchorPoint = Vector2.new(0, 0.5), Progress = 0, Text = "0 / " .. GameConfig.FormatNumber(a.Target), Max = 16, ZIndex = 6, Fill = UI.PanelThemes.violet })
		UI.Button(card, { Name = "ClaimBtn", Theme = "red", Size = Vector2.new(164, 52), Position = UDim2.fromOffset(538, 51), Text = "LOCKED", TextSize = 22, ZIndex = 7 })
	end
	return gui
end

-- ============================================================================
-- 7. DAILY REWARDS WINDOW (MenuDaily — matches 06-daily-rewards.jpg!)
-- ============================================================================
local function buildDaily(parent: Instance)
	local gui = UI.ScreenGui("MenuDaily", 11, { Parent = parent })
	local win = UI.Window(gui, {
		Size = Vector2.new(800, 470), Title = "Daily Rewards", Header = "blue",
		Icon = Icons.Get("Item/Calendar/Calendar 1st Outline"),
	})
	local grid = UI.new("Frame", { Name = "Jours", BackgroundTransparency = 1, Size = UDim2.fromOffset(782, 378), Position = UDim2.fromOffset(6, 6), ZIndex = 2 }, win.Corps)
	local colors = { "cyan", "cyan", "cyan", "violet", "violet", "amber" }
	local dayIcons = {
		"Currency/Cash/Green Cash 1st Outline", "Currency/Cash/Golden Cash 1st Outline", "Item/Trophy/Silver Trophy 1st Outline",
		"Item/Box/Box 1st Outline", "Item/Trophy/Golden Trophy 1st Outline", "Item/Gift/Purple Gift 1st Outline", "Item/Box/Golden Box 1st Outline",
	}
	for d = 1, 7 do
		local def = DailyRewardConfig.Days[d]
		local hero = (d == 7)
		local col, row = (d - 1) % 3, (d - 1) // 3
		local tile = UI.StudPanel(grid, {
			Name = "Jour_" .. d, ZIndex = 3,
			Size = if hero then UDim2.fromOffset(198, 378) else UDim2.fromOffset(184, 184),
			Position = if hero then UDim2.fromOffset(584, 0) else UDim2.fromOffset(col * 194, row * 194),
			Gradient = if hero then "rainbow" else colors[d], Rotation = if hero then 45 else 90,
		})
		UI.Text(tile, "DAY " .. d, {
			Name = "Jour", Size = UDim2.new(1, -12, 0, if hero then 52 else 34),
			Position = UDim2.new(0.5, 0, 0, if hero then 34 else 22), Max = if hero then 44 else 28, Thickness = 3, ZIndex = 7,
			Color = if hero then Color3.fromRGB(255, 236, 120) else Color3.new(1, 1, 1),
		})
		UI.Sunburst(tile, if hero then 220 else 142, { Position = UDim2.fromScale(0.5, if hero then 0.41 else 0.45), ZIndex = 4 })
		UI.Image(tile, Icons.Get(dayIcons[d]), {
			Name = "Icone", Size = UDim2.fromOffset(if hero then 128 else 72, if hero then 128 else 72),
			Position = UDim2.fromScale(0.5, if hero then 0.41 else 0.45), Rotation = -6, ZIndex = 6,
		})
		local rewTxt = if def then fmtReward(def.RewardCash, def.RewardWins) else "Reward"
		UI.Text(tile, rewTxt, {
			Name = "Nom", Size = UDim2.new(1, -12, 0, if hero then 46 else 24),
			Position = UDim2.new(0.5, 0, 1, if hero then -96 else -58), Max = if hero then 24 else 17, ZIndex = 7,
		})
		UI.Button(tile, {
			Name = "Bouton", ZIndex = 8, Theme = "red", Text = "LOCKED",
			Size = if hero then Vector2.new(174, 52) else Vector2.new(160, 42),
			Position = UDim2.new(0.5, 0, 1, if hero then -34 else -26), TextSize = if hero then 26 else 20,
		})
		if hero then
			UI.Text(tile, "OP", {
				Name = "OP", Size = UDim2.fromOffset(80, 50), Position = UDim2.new(1, -8, 0, -8), Rotation = 18, Max = 44,
				Color = Color3.fromRGB(255, 120, 150), Thickness = 3.5, ZIndex = 10,
			})
		end
	end
	return gui
end

-- ============================================================================
-- 8. REWARD BANNER & TOAST NOTIFICATIONS (Recompenses — DisplayOrder 40!)
-- ============================================================================
local function buildNotifications(parent: Instance)
	local gui = UI.ScreenGui("Recompenses", 40, { Parent = parent, Menu = false })
	UI.new("Folder", { Name = "Sons" }, gui)

	local banner = UI.StudPanel(gui, {
		Name = "Banner", Size = UDim2.fromOffset(540, 168), Position = UDim2.new(0.5, 0, 0, 96),
		AnchorPoint = Vector2.new(0.5, 0), Gradient = "gold", ZIndex = 50,
	})
	banner.Visible = false
	UI.new("UIScale", { Name = "WindowScale" }, banner)
	UI.Sunburst(banner, 340, { Position = UDim2.fromScale(0.5, 0.5), Transparency = 0.55, ZIndex = 51 })
	UI.Image(banner, Icons.Get("Item/Trophy/Golden Trophy 1st Outline"), { Name = "Icone", Size = UDim2.fromOffset(84, 84), Position = UDim2.fromOffset(66, 84), Rotation = -10, ZIndex = 53 })
	UI.Text(banner, "REWARD!", { Name = "Titre", Size = UDim2.fromOffset(400, 46), Position = UDim2.fromOffset(122, 46), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 38, Thickness = 3.5, ZIndex = 54 })
	UI.Text(banner, "+$150 Cash", { Name = "Detail", Size = UDim2.fromOffset(400, 42), Position = UDim2.fromOffset(122, 102), AnchorPoint = Vector2.new(0, 0.5), AlignX = Enum.TextXAlignment.Left, Max = 26, Color = UI.Colors.Highlight, Thickness = 3, ZIndex = 54 })

	local toast = UI.Pill(gui, "Ready!", { Name = "ToastPill", Width = 440, Height = 40, Position = UDim2.new(0.5, 0, 0, 104), TextSize = 20, ZIndex = 55 })
	toast.Visible = false
	UI.new("UIScale", { Name = "WindowScale" }, toast)
	return gui
end

function Builder.BuildAll(targetParent: Instance)
	clearOld(targetParent)
	local built = {
		buildHUD(targetParent),
		buildUpgrades(targetParent),
		buildWorlds(targetParent),
		buildRebirth(targetParent),
		buildQuests(targetParent),
		buildAchievements(targetParent),
		buildDaily(targetParent),
		buildNotifications(targetParent),
	}
	local totalInst = 0
	for _, g in ipairs(built) do totalInst += #g:GetDescendants() + 1 end
	return #built, totalInst
end

return Builder

