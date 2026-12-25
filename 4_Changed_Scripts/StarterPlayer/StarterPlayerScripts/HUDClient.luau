--!strict
-- +1 Arm Strength — Phase 6A Responsive Simulator HUD, Tabbed World 2 Upgrades,
-- Foundry Equipment, Forge Tempering, World Travel & Rebirth UI (ShopUIKit + Figma Phase 6A).
-- All purchases, world travel & rebirths are 100% server-authoritative via existing remotes.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local WorldConfig = require(Modules:WaitForChild("WorldConfig"))
local K = require(Modules:WaitForChild("ShopUIKit"))

local RemotesFolder = ReplicatedStorage:WaitForChild(GameConfig.Remotes.FolderName)
local FeedbackEvent = RemotesFolder:WaitForChild("FeedbackEvent") :: RemoteEvent
local PurchaseUpgrade = RemotesFolder:WaitForChild("PurchaseUpgrade") :: RemoteEvent
local ToggleAutoTrain = RemotesFolder:WaitForChild("ToggleAutoTrain") :: RemoteEvent
local RequestRebirth = RemotesFolder:WaitForChild("RequestRebirth") :: RemoteEvent
local RequestWorldTravel = RemotesFolder:WaitForChild("RequestWorldTravel") :: RemoteEvent

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Motion = {
	Pop = TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Bar = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	BannerIn = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Press = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	WinOpen = TweenInfo.new(0.26, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	WinClose = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
	TabSlide = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
}

local DARK_OWNED = { "1A2430", "141C26", "0E141C" }
local VIOLET = { "C9A2FF", "9356FF", "6A2BE0" }
local LAVA = { "FF9A56", "E65C2E", "9E2E14" }
local CRIMSON = { "FF6B8B", "D92B5B", "8A1238" }
local EMERALD = { "4AE0A0", "1DB87A", "0F7A50" }

local gui = Instance.new("ScreenGui")
gui.Name = "ArmStrengthHUD"
gui.DisplayOrder = 10
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.SafeAreaCompatibility = Enum.SafeAreaCompatibility.None
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local rootScale = Instance.new("UIScale")
rootScale.Name = "FitScale"
rootScale.Parent = gui

local function setGradHexes(g: UIGradient, hexes: { string })
	local kp = {}
	for i, h in ipairs(hexes) do
		kp[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #hexes - 1), K.rgb(h))
	end
	g.Color = ColorSequence.new(kp)
end

local function bounceBtn(btn: GuiObject)
	if GuiService.ReducedMotionEnabled then return end
	local sc = btn:FindFirstChild("PressScale") :: UIScale?
	if not sc then
		sc = Instance.new("UIScale")
		sc.Name = "PressScale"
		sc.Parent = btn
	end
	sc.Scale = 0.92
	TweenService:Create(sc, Motion.Press, { Scale = 1 }):Play()
end

local function playUiSound(soundId: string, vol: number?)
	pcall(function()
		local s = Instance.new("Sound")
		s.SoundId = soundId
		s.Volume = vol or 0.75
		s.Parent = SoundService
		s:Play()
		Debris:AddItem(s, 2.5)
	end)
end

-- === 1. TOP-CENTER PROGRESSION & EVOLUTION BAR (includes World & Rebirth context) ===
local evoContainer = K.card(gui, "EvolutionProgress", 0, 8, 468, 94, 16, { "3A4878", "262E52", "1A203C" })
evoContainer.AnchorPoint = Vector2.new(0.5, 0)
evoContainer.Position = UDim2.new(0.5, 0, 0, 8)
evoContainer.Active = false
K.new("UIPadding", evoContainer, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) })

local evoHeader = K.text(evoContainer, "TierHeader", "Tier 1 · Beginner", 0, 0, 0, 22, 16, {
	Size = UDim2.new(0.48, -4, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd,
})
local worldRebMeta = K.text(evoContainer, "WorldRebirthMeta", "W1 · R0 (1.00x)", 0, 0, 0, 22, 14, {
	Position = UDim2.new(0.48, 4, 0, 0), Size = UDim2.new(0.52, -4, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.rgb("FFE256"), TextTruncate = Enum.TextTruncate.AtEnd,
})

local barBg = K.frame(evoContainer, "BarBg", 0, 26, 0, 24, K.rgb("161228"), { Size = UDim2.new(1, 0, 0, 24) })
K.corner(barBg, 11)
K.stroke(barBg, 3)

local barFill = K.frame(barBg, "Fill", 0, 0, 0, 0, K.WHITE, { Size = UDim2.fromScale(0, 1) })
K.corner(barFill, 9)
K.grad(barFill, { "C67EFF", "944CF6", "6A2CCE" })

local pctText = K.text(barBg, "PercentText", "0%", 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
local evoSub = K.text(evoContainer, "SubGoal", "Reach 35 Strength for Enhanced!", 0, 54, 0, 20, 15, { Size = UDim2.new(1, 0, 0, 20), TextColor3 = K.rgb("FFE256") })

-- === 2. LEFT-SIDE COMPACT STAT PILLS & ACTION RAIL ===
local statsStack = Instance.new("Frame")
statsStack.Name = "StatsStack"
statsStack.AnchorPoint = Vector2.new(0, 0.5)
statsStack.Position = UDim2.new(0, 14, 0.52, 0)
statsStack.Size = UDim2.fromOffset(206, 420)
statsStack.BackgroundTransparency = 1
statsStack.Active = false
statsStack.Parent = gui

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
listLayout.Parent = statsStack

local function createStatPill(name: string, badgeText: string, labelTitle: string, hexes: { string }, order: number)
	local pill = K.card(statsStack, name, 0, 0, 202, 54, 14, hexes)
	pill.LayoutOrder = order
	K.gloss(pill, 14, 0.65, 0.44)
	local popScale = K.new("UIScale", pill, { Name = "PopScale" }) :: UIScale

	local iconBox = K.frame(pill, "IconBox", 8, 8, 38, 38, K.INK, { BackgroundTransparency = 0.35, ZIndex = 2 })
	K.corner(iconBox, 10)
	K.text(iconBox, "Badge", badgeText, 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })

	K.text(pill, "Title", labelTitle, 54, 4, 140, 16, 14, { TextColor3 = K.rgb("EEF4FF"), ZIndex = 3 })
	local valLbl = K.text(pill, "Value", "0", 54, 20, 140, 28, 23, { ZIndex = 3 })
	return pill, valLbl, popScale
end

local _, strengthValLbl, strengthPop = createStatPill("StrengthPill", "STR", "Strength", { "A866FF", "8042E8", "5C2AB8" }, 1)
local _, winsValLbl, winsPop = createStatPill("WinsPill", "WIN", "Spendable Wins", { "FFD64E", "F2A820", "CC7C0E" }, 2)
local _, cashValLbl, cashPop = createStatPill("CashPill", "$", "Cash", { "62E87E", "30C454", "1C943A" }, 3)

local upgradesBtn = K.button(statsStack, "UpgradesButton", "UPGRADES", 0, 0, 202, 48, { "62C6FF", "2B92F5", "1862C8" }, 20)
upgradesBtn.LayoutOrder = 4
local upgradesDot = K.chip(upgradesBtn, "CanBuyBadge", "!", 174, -6, 26, 26, K.LIME, 16, 8, { r = 13 })
upgradesDot.Visible = false

local worldsBtn = K.button(statsStack, "WorldsButton", "WORLDS (W1)", 0, 0, 202, 48, EMERALD, 19)
worldsBtn.LayoutOrder = 5
local worldsDot = K.chip(worldsBtn, "WorldReadyBadge", "!", 174, -6, 26, 26, K.GOLD, 16, 8, { r = 13 })
worldsDot.Visible = false

local rebirthBtn = K.button(statsStack, "RebirthButton", "REBIRTH", 0, 0, 202, 48, K.GOLD, 20)
rebirthBtn.LayoutOrder = 6
local rebirthDot = K.chip(rebirthBtn, "CanRebirthBadge", "!", 174, -6, 26, 26, K.LIME, 16, 8, { r = 13 })
rebirthDot.Visible = false

local autoBtn = K.button(statsStack, "AutoTrainButton", "AUTO: LOCKED", 0, 0, 202, 46, K.GREY, 18)
autoBtn.LayoutOrder = 7

-- === 3. TOAST / NOTIFICATION BANNER ===
local banner = K.card(gui, "ToastBanner", 0, 110, 448, 46, 14, { "4CC6FF", "2896F0", "1862C8" })
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 110)
banner.Visible = false
banner.Active = false
local bannerScale = K.new("UIScale", banner, { Name = "BannerPop" }) :: UIScale
local bannerLabel = K.text(banner, "BannerText", "", 12, 0, 424, 46, 19, { TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center })

local bannerToken = 0
local function showBanner(msg: string, bgColor: Color3, duration: number)
	bannerToken += 1
	local myToken = bannerToken
	local grad = banner:FindFirstChildOfClass("UIGradient")
	if grad then
		local top = bgColor:Lerp(Color3.new(1, 1, 1), 0.2)
		local bot = bgColor:Lerp(Color3.new(0, 0, 0), 0.25)
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, top),
			ColorSequenceKeypoint.new(0.5, bgColor),
			ColorSequenceKeypoint.new(1, bot),
		})
	end
	bannerLabel.Text = msg
	banner.Visible = true
	if GuiService.ReducedMotionEnabled then
		bannerScale.Scale = 1
	else
		bannerScale.Scale = 0.80
		TweenService:Create(bannerScale, Motion.BannerIn, { Scale = 1 }):Play()
	end
	task.delay(duration, function()
		if myToken == bannerToken then
			banner.Visible = false
		end
	end)
end

-- === 4. CONTEXTUAL MOBILE PUNCH BUTTON ===
local punchBtn = K.button(gui, "PunchActionButton", "PUNCH!", 0, 0, 160, 64, K.LIME, 22)
punchBtn.AnchorPoint = Vector2.new(1, 1)
punchBtn.Position = UDim2.new(1, -20, 1, -24)
punchBtn.Visible = UserInputService.TouchEnabled

punchBtn.Activated:Connect(function()
	bounceBtn(punchBtn)
	gui:SetAttribute("PunchRequestedAt", os.clock())
end)

gui:GetAttributeChangedSignal("ActiveTargetLabel"):Connect(function()
	local lbl = gui:GetAttribute("ActiveTargetLabel")
	local txt = punchBtn:FindFirstChild("Label") :: TextLabel?
	if txt then
		txt.Text = if type(lbl) == "string" and #lbl > 0 then lbl else "PUNCH!"
	end
	punchBtn.Visible = UserInputService.TouchEnabled
end)

-- Shared Dim Backdrop
local dim = K.frame(gui, "Dim", 0, 0, 0, 0, K.rgb("05081A"), {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.35, Visible = false, Active = true, ZIndex = 20,
})

-- === 5. TABBED UPGRADES WINDOW (Core / World 2 / Equipment / Tempering) ===
local winRoot = K.frame(gui, "Window_Upgrades", 0, 0, 740, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local winFitScale = K.new("UIScale", winRoot, { Name = "WinFit" }) :: UIScale
local winBody = K.frame(winRoot, "Body", 0, 0, 740, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, ZIndex = 25,
})
local winPopScale = K.new("UIScale", winBody, { Name = "Pop" }) :: UIScale

local winBack = K.card(winBody, "Back", -6, -4, 752, 528, 28, { "68C6FF", "2B8DF0", "1752B5" }, 90)
winBack.Rotation = -1.2
winBack.ZIndex = 25
local winBackGrad = winBack:FindFirstChildOfClass("UIGradient") :: UIGradient

K.text(winBody, "Title", "UPGRADES", 18, 6, 320, 54, 42, { ZIndex = 28 }, { shadow = true })
local perPunchSubtitle = K.text(winBody, "PerPunchInfo", "+1 STR / Punch", 310, 20, 310, 30, 19, {
	TextColor3 = K.rgb("FFE256"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local closeBtn = K.button(winBody, "CloseButton", "X", 678, -8, 64, 64, K.RED, 32, { Rotation = 8, ZIndex = 30 })

local winPanel = K.card(winBody, "Panel", 16, 70, 708, 434, 22, K.NAVY)
winPanel.ZIndex = 26

-- 4-Tab Rail with Sliding Lime Pill
local tabNames = { "Core", "World 2", "Equipment", "Tempering" }
local tabThemes: { { string } } = {
	{ "68C6FF", "2B8DF0", "1752B5" },
	{ "C996FF", "8E4BFF", "6122D4" },
	LAVA,
	CRIMSON,
}
local tabRail = K.card(winPanel, "TabRail", 14, 12, 680, 50, 14, { "1B384A", "122836", "0B1B26" })
tabRail.ZIndex = 27
local tabPill = K.card(tabRail, "ActiveTabPill", 6, 5, 162, 40, 10, K.LIME)
tabPill.ZIndex = 28
K.gloss(tabPill, 10, 0.55, 0.48)

local activeTabIndex = 1
local tabLabels: { TextLabel } = {}
local tabPages: { Frame } = {}

local function makeTabPage(name: string): Frame
	local pg = K.frame(winPanel, name, 14, 72, 680, 348, K.WHITE, { BackgroundTransparency = 1, Visible = false, ZIndex = 27 })
	K.new("UIListLayout", pg, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	return pg
end

for i, tName in ipairs(tabNames) do
	local tb = K.new("TextButton", tabRail, {
		Name = "Tab_" .. tName, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(6 + (i - 1) * 168, 5), Size = UDim2.fromOffset(162, 40), ZIndex = 29,
	}) :: TextButton
	local lbl = K.text(tb, "Label", tName, 0, 0, 162, 40, 18, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
	tabLabels[i] = lbl
	tabPages[i] = makeTabPage("Page_" .. tName)

	tb.Activated:Connect(function()
		activeTabIndex = i
		for idx, pg in ipairs(tabPages) do
			pg.Visible = (idx == i)
			tabLabels[idx].TextColor3 = if idx == i then K.WHITE else K.rgb("C8D8EE")
		end
		setGradHexes(winBackGrad, tabThemes[i])
		local targetPos = UDim2.fromOffset(6 + (i - 1) * 168, 5)
		if GuiService.ReducedMotionEnabled then
			tabPill.Position = targetPos
		else
			TweenService:Create(tabPill, Motion.TabSlide, { Position = targetPos }):Play()
		end
	end)
end
tabPages[1].Visible = true
tabLabels[1].TextColor3 = K.WHITE

-- Helper to build clean Figma-matched upgrade row cards
type RowCardRef = {
	LevelLbl: TextLabel,
	BonusLbl: TextLabel,
	DescLbl: TextLabel,
	BuyBtn: TextButton,
	BuyGrad: UIGradient,
	BuyLabel: TextLabel,
}
local function createUpgradeRow(parent: Instance, name: string, badge: string, title: string, desc: string, hexes: { string }, height: number, onClick: () -> ()): RowCardRef
	local row = K.card(parent, name, 0, 0, 680, height, 18, hexes)
	row.Size = UDim2.new(1, 0, 0, height)
	row.ZIndex = 28

	local iconBox = K.frame(row, "IconBox", 12, math.floor((height - 70) / 2), 70, 70, K.INK, { BackgroundTransparency = 0.32, ZIndex = 29 })
	K.corner(iconBox, 16)
	K.stroke(iconBox, 3)
	K.text(iconBox, "Badge", badge, 0, 0, 0, 0, 22, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Rotation = -8, ZIndex = 30 })

	K.text(row, "Name", title, 94, 10, 260, 28, 23, { ZIndex = 29 })
	local lvlChip = K.chip(row, "LevelChip", "Lv. 0", 342, 11, 114, 26, VIOLET, 15, 0)
	lvlChip.ZIndex = 29
	local lvlLbl = lvlChip:FindFirstChild("Label") :: TextLabel

	local descLbl = K.text(row, "Desc", desc, 94, 40, 410, 22, 15, { TextColor3 = K.rgb("F0F6FF"), ZIndex = 29 })
	local bonusLbl = K.text(row, "Bonus", "", 94, 65, 410, 26, 17, { TextColor3 = K.rgb("FFE46B"), ZIndex = 29 })

	local buyBtn = K.button(row, "BuyButton", "$0", 0, 0, 146, 56, K.LIME, 21, { ZIndex = 30 })
	buyBtn.AnchorPoint = Vector2.new(1, 0.5)
	buyBtn.Position = UDim2.new(1, -12, 0.5, 0)
	local buyGrad = buyBtn:FindFirstChild("FaceGrad") :: UIGradient
	local buyLabel = buyBtn:FindFirstChild("Label") :: TextLabel

	buyBtn.Activated:Connect(function()
		bounceBtn(buyBtn)
		onClick()
	end)

	return { LevelLbl = lvlLbl, BonusLbl = bonusLbl, DescLbl = descLbl, BuyBtn = buyBtn, BuyGrad = buyGrad, BuyLabel = buyLabel }
end

-- Tab 1: Core Upgrades (World 1 Lv1-5 + AutoTrain)
local coreGlovesRow = createUpgradeRow(tabPages[1], "Row_CoreGloves", "GLV", "Training Gloves", "Boosts base Strength per punch (Lv1-5).", { "64C8FF", "2B92F5", "1862C8" }, 104, function() PurchaseUpgrade:FireServer("Gloves") end)
local coreMultRow = createUpgradeRow(tabPages[1], "Row_CoreMult", "x2+", "Strength Multiplier", "Multiplies all training Strength (Lv1-5).", VIOLET, 104, function() PurchaseUpgrade:FireServer("Multiplier") end)
local coreAutoRow = createUpgradeRow(tabPages[1], "Row_AutoTrain", "AUTO", "Auto-Train", "Automatically trains at the nearest eligible station.", K.GOLD, 104, function() PurchaseUpgrade:FireServer("AutoTrain") end)
;(tabPages[1]:FindFirstChild("Row_CoreGloves") :: GuiObject).LayoutOrder = 1
;(tabPages[1]:FindFirstChild("Row_CoreMult") :: GuiObject).LayoutOrder = 2
;(tabPages[1]:FindFirstChild("Row_AutoTrain") :: GuiObject).LayoutOrder = 3

-- Tab 2: World 2 Upgrades (Forged Gloves Lv6-10 + Foundry Multipliers Lv6-10)
local w2BannerChip = K.chip(tabPages[2], "W2StatusChip", "WORLD 2 REQUIRED (150 TotalWins)", 0, 0, 680, 34, LAVA, 16, 0)
w2BannerChip.Size = UDim2.new(1, 0, 0, 34)
w2BannerChip.ZIndex = 28
local w2BannerLbl = w2BannerChip:FindFirstChild("Label") :: TextLabel

local w2GlovesRow = createUpgradeRow(tabPages[2], "Row_ForgedGloves", "GLV+", "Forged Gloves", "World 2 Lv6-10 forged gauntlets (resets on Rebirth).", { "64C8FF", "2B92F5", "1862C8" }, 112, function() PurchaseUpgrade:FireServer("Gloves") end)
local w2MultRow = createUpgradeRow(tabPages[2], "Row_FoundryMult", "x19", "Foundry Multiplier", "World 2 Lv6-10 multiplier (resets on Rebirth).", VIOLET, 112, function() PurchaseUpgrade:FireServer("Multiplier") end)

-- Tab 3: Foundry Equipment (Volcanic Dumbbell, Magma Pull-Up Bar, Core Press Machine)
local equipRows: { RowCardRef } = {}
local equipMeta = {
	{ Badge = "DB",  Name = "Volcanic Dumbbell",  Desc = "Req: World 2 + 500 Strength · Base +8 STR / Rep",     Hex = LAVA },
	{ Badge = "BAR", Name = "Magma Pull-Up Bar",  Desc = "Req: World 2 + 2,500 Strength · Base +14 STR / Rep",  Hex = { "FF7A56", "D94826", "8C2612" } },
	{ Badge = "MAX", Name = "Core Press Machine", Desc = "Req: World 2 + 8,000 Strength · Base +24 STR / Rep",  Hex = { "FF6B8B", "C93658", "7A1834" } },
}
for i, em in ipairs(equipMeta) do
	equipRows[i] = createUpgradeRow(tabPages[3], "Row_Equip_" .. tostring(i), em.Badge, em.Name, em.Desc, em.Hex, 104, function()
		PurchaseUpgrade:FireServer("World2Equip")
	end)
end

-- Tab 4: Forge Tempering (Permanent Lv1-5)
local tmpPermChip = K.chip(tabPages[4], "PermBadge", "PERMANENT UPGRADE · SURVIVES REBIRTH (WORLD 2)", 0, 0, 680, 34, K.GOLD, 16, 0)
tmpPermChip.Size = UDim2.new(1, 0, 0, 34)
tmpPermChip.ZIndex = 28

local pipRow = K.frame(tabPages[4], "PipRow", 0, 0, 680, 44, K.WHITE, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 28 })
K.new("UIListLayout", pipRow, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center })
local tmpPips: { { Frame: Frame, Grad: UIGradient, Lbl: TextLabel } } = {}
for i = 1, 5 do
	local pf = K.card(pipRow, "Pip_" .. tostring(i), 0, 0, 128, 42, 10, DARK_OWNED)
	pf.ZIndex = 29
	local pg = pf:FindFirstChildOfClass("UIGradient") :: UIGradient
	local pl = K.text(pf, "Lbl", "LV " .. tostring(i), 0, 0, 128, 42, 17, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
	tmpPips[i] = { Frame = pf, Grad = pg, Lbl = pl }
end

local tmpCompareRow = K.frame(tabPages[4], "CompareRow", 0, 0, 680, 134, K.WHITE, { Size = UDim2.new(1, 0, 0, 134), BackgroundTransparency = 1, ZIndex = 28 })
K.new("UIListLayout", tmpCompareRow, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 14), HorizontalAlignment = Enum.HorizontalAlignment.Center })

local dmgBox = K.card(tmpCompareRow, "DmgBox", 0, 0, 333, 130, 16, CRIMSON)
dmgBox.ZIndex = 29
K.text(dmgBox, "Hdr", "PERMANENT WALL DAMAGE", 0, 12, 333, 24, 16, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 30 })
local tmpDmgVal = K.text(dmgBox, "Val", "+0% → +8%", 0, 44, 333, 44, 32, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
K.text(dmgBox, "Cap", "Max Lv.5: +40% Wall Damage", 0, 96, 333, 22, 14, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("F0F6FF"), ZIndex = 30 })

local cashBox = K.card(tmpCompareRow, "CashBox", 0, 0, 333, 130, 16, { "62E87E", "30C454", "1C943A" })
cashBox.ZIndex = 29
K.text(cashBox, "Hdr", "PERMANENT CASH REWARD", 0, 12, 333, 24, 16, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 30 })
local tmpCashVal = K.text(cashBox, "Val", "+0% → +5%", 0, 44, 333, 44, 32, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
K.text(cashBox, "Cap", "Max Lv.5: +25% Cash Rewards", 0, 96, 333, 22, 14, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("F0F6FF"), ZIndex = 30 })

local tmpCtaBtn = K.button(tabPages[4], "TemperBuyBtn", "TEMPER TO LV. 1 — $50K", 0, 0, 680, 62, K.LIME, 24, { Size = UDim2.new(1, 0, 0, 62), ZIndex = 30 })
local tmpCtaGrad = tmpCtaBtn:FindFirstChild("FaceGrad") :: UIGradient
local tmpCtaLbl = tmpCtaBtn:FindFirstChild("Label") :: TextLabel
tmpCtaBtn.Activated:Connect(function()
	bounceBtn(tmpCtaBtn)
	PurchaseUpgrade:FireServer("ForgeTempering")
end)

-- === 6. WORLD TRAVEL WINDOW (World 1 Meadow Plaza + World 2 Volcanic Foundry) ===
local worldRoot = K.frame(gui, "Window_WorldTravel", 0, 0, 740, 490, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local worldFitScale = K.new("UIScale", worldRoot, { Name = "WorldFit" }) :: UIScale
local worldBody = K.frame(worldRoot, "Body", 0, 0, 740, 490, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, ZIndex = 25,
})
local worldPopScale = K.new("UIScale", worldBody, { Name = "Pop" }) :: UIScale

local worldBack = K.card(worldBody, "Back", -6, -4, 752, 498, 28, EMERALD, 90)
worldBack.Rotation = -1.2
worldBack.ZIndex = 25
K.text(worldBody, "Title", "WORLD TRAVEL", 18, 6, 360, 54, 42, { ZIndex = 28 }, { shadow = true })
local worldTotalWinsLbl = K.text(worldBody, "TotalWinsInfo", "Lifetime TotalWins: 0", 340, 20, 280, 30, 19, {
	TextColor3 = K.rgb("FFE256"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local worldCloseBtn = K.button(worldBody, "CloseButton", "X", 678, -8, 64, 64, K.RED, 32, { Rotation = 8, ZIndex = 30 })

local worldPanel = K.card(worldBody, "Panel", 16, 70, 708, 404, 22, K.NAVY)
worldPanel.ZIndex = 26

type WorldCardRef = {
	StatusLbl: TextLabel,
	ReqLbl: TextLabel,
	TravelBtn: TextButton,
	TravelGrad: UIGradient,
	TravelLbl: TextLabel,
}
local worldCards: { [number]: WorldCardRef } = {}

local function buildWorldCard(worldId: number, xPos: number, numText: string, title: string, perks: string, desc: string, hexes: { string })
	local wc = K.card(worldPanel, "Card_World_" .. tostring(worldId), xPos, 16, 330, 372, 20, hexes)
	wc.ZIndex = 27

	local preview = K.frame(wc, "Preview", 14, 14, 302, 118, K.INK, { BackgroundTransparency = 0.34, ZIndex = 28 })
	K.corner(preview, 14)
	K.stroke(preview, 2.5)
	K.text(preview, "Num", numText, 0, 12, 302, 22, 16, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 29 })
	K.text(preview, "Title", title, 0, 36, 302, 36, 28, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })
	local stChip = K.chip(preview, "Status", "UNLOCKED", 76, 80, 150, 26, K.NAVY, 14, 0)
	stChip.ZIndex = 29
	local stLbl = stChip:FindFirstChild("Label") :: TextLabel

	K.text(wc, "Perks", perks, 16, 146, 298, 26, 18, { TextColor3 = K.rgb("FFE46B"), ZIndex = 28 })
	K.text(wc, "Desc", desc, 16, 176, 298, 46, 15, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = K.rgb("F0F6FF"), ZIndex = 28 })
	local reqLbl = K.text(wc, "Req", "", 16, 232, 298, 42, 16, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 28 })

	local tBtn = K.button(wc, "TravelBtn", "TRAVEL", 16, 298, 298, 58, K.LIME, 22, { ZIndex = 29 })
	local tGrad = tBtn:FindFirstChild("FaceGrad") :: UIGradient
	local tLbl = tBtn:FindFirstChild("Label") :: TextLabel
	tBtn.Activated:Connect(function()
		bounceBtn(tBtn)
		RequestWorldTravel:FireServer(worldId)
	end)

	worldCards[worldId] = { StatusLbl = stLbl, ReqLbl = reqLbl, TravelBtn = tBtn, TravelGrad = tGrad, TravelLbl = tLbl }
end

buildWorldCard(1, 16, "WORLD 1", "Meadow Plaza", "+1 Base STR · 5 Stud Walls", "Starter strength plaza, training dummies & 5 breakable stud walls.", { "62E87E", "30C454", "1C943A" })
buildWorldCard(2, 362, "WORLD 2", "Volcanic Foundry", "+5 Base STR · 5 Volcanic Walls", "High-power foundry with Lv6-10 upgrades, Equipment & Forge Tempering.", LAVA)

-- === 7. REBIRTH MENU, CONFIRMATION DIALOG & SUCCESS CELEBRATION (Preserved from Phase 4B) ===
local rebRoot = K.frame(gui, "Window_Rebirth", 0, 0, 680, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local rebFitScale = K.new("UIScale", rebRoot, { Name = "RebFit" }) :: UIScale
local rebBody = K.frame(rebRoot, "Body", 0, 0, 680, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, ZIndex = 25,
})
local rebPopScale = K.new("UIScale", rebBody, { Name = "Pop" }) :: UIScale

local rebBack = K.card(rebBody, "Back", -6, -4, 692, 528, 28, K.GOLD, 90)
rebBack.Rotation = -1.5
rebBack.ZIndex = 25
K.text(rebBody, "Title", "REBIRTH", 18, 6, 320, 56, 44, { ZIndex = 28 }, { shadow = true })
local rebCountLbl = K.text(rebBody, "RebirthCount", "Rebirths: 0", 340, 22, 220, 30, 20, { TextColor3 = K.WHITE, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28 })
local rebCloseBtn = K.button(rebBody, "CloseButton", "X", 616, -8, 66, 66, K.RED, 34, { Rotation = 8, ZIndex = 30 })

local rebPanel = K.card(rebBody, "Panel", 16, 72, 648, 432, 22, K.NAVY)
rebPanel.ZIndex = 26

local curBoostCard = K.card(rebPanel, "CurrentBoostCard", 16, 14, 272, 84, 14, K.GREY)
curBoostCard.ZIndex = 27
K.text(curBoostCard, "Hdr", "CURRENT BOOST", 0, 8, 272, 22, 15, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("EEF4FF"), ZIndex = 28 })
local curBoostVal = K.text(curBoostCard, "Val", "1.00x", 0, 32, 272, 44, 36, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 28 })

K.text(rebPanel, "Arrow", "→", 292, 30, 64, 48, 38, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 28 })

local nextBoostCard = K.card(rebPanel, "NextBoostCard", 360, 14, 272, 84, 14, VIOLET)
nextBoostCard.ZIndex = 27
local nextBoostHdr = K.text(nextBoostCard, "Hdr", "NEXT REBIRTH (#1)", 0, 8, 272, 22, 15, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 28 })
local nextBoostVal = K.text(nextBoostCard, "Val", "1.65x", 0, 32, 272, 44, 36, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 28 })

local reqStrCard = K.card(rebPanel, "ReqStrength", 16, 110, 302, 48, 12, { "A866FF", "8042E8", "5C2AB8" })
reqStrCard.ZIndex = 27
local reqStrLbl = K.text(reqStrCard, "Val", "STR: 0 / 5,000", 0, 0, 302, 48, 18, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 28 })

local reqWinsCard = K.card(rebPanel, "ReqWins", 330, 110, 302, 48, 12, K.GOLD)
reqWinsCard.ZIndex = 27
local reqWinsLbl = K.text(reqWinsCard, "Val", "WINS: 0 / 200", 0, 0, 302, 48, 18, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 28 })

local resetBox = K.card(rebPanel, "ResetBox", 16, 170, 302, 174, 14, { "4A1D2B", "361520", "240D15" })
resetBox.ZIndex = 27
K.text(resetBox, "Hdr", "RESETS ON REBIRTH", 12, 10, 278, 24, 17, { TextColor3 = K.rgb("FF9AA4"), ZIndex = 28 })
K.text(resetBox, "Body", "• Strength & Cash\n• Gloves, Multiplier & Equipment\n• Arm returns to Tier 1\n• Auto-Train switches OFF", 12, 38, 278, 128, 16, {
	TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextColor3 = K.rgb("F0F6FF"), ZIndex = 28,
})

local keepBox = K.card(rebPanel, "KeepBox", 330, 170, 302, 174, 14, { "1A3E2E", "143023", "0E2219" })
keepBox.ZIndex = 27
K.text(keepBox, "Hdr", "KEPT FOREVER", 12, 10, 278, 24, 17, { TextColor3 = K.rgb("A8EE24"), ZIndex = 28 })
local keepBodyLbl = K.text(keepBox, "Body", "• Permanent 1.65x Boost\n• Forge Tempering Levels\n• TotalWins & Remaining Wins\n• Auto-Train & Unlocked Worlds", 12, 38, 278, 128, 16, {
	TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextColor3 = K.rgb("F0F6FF"), ZIndex = 28,
})

local rebCtaBtn = K.button(rebPanel, "RebirthNowBtn", "REBIRTH NOW!", 16, 358, 616, 58, K.LIME, 25, { ZIndex = 29 })
local rebCtaGrad = rebCtaBtn:FindFirstChild("FaceGrad") :: UIGradient
local rebCtaLbl = rebCtaBtn:FindFirstChild("Label") :: TextLabel

local confRoot = K.frame(gui, "Window_RebirthConfirm", 0, 0, 480, 330, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 35,
})
local confFitScale = K.new("UIScale", confRoot, { Name = "ConfFit" }) :: UIScale
local confBack = K.card(confRoot, "Back", 0, 0, 480, 330, 24, K.RED); confBack.ZIndex = 35
K.text(confBack, "Title", "CONFIRM REBIRTH?", 0, 14, 480, 42, 32, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 36 }, { shadow = true })
local confInner = K.card(confBack, "Panel", 18, 66, 444, 178, 18, K.NAVY); confInner.ZIndex = 36
local confBodyLbl = K.text(confInner, "Body", "", 16, 12, 412, 154, 17, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 37 })
local confCancelBtn = K.button(confBack, "CancelBtn", "CANCEL", 24, 258, 200, 54, K.GREY, 22, { ZIndex = 37 })
local confYesBtn = K.button(confBack, "ConfirmBtn", "CONFIRM!", 244, 258, 212, 54, K.LIME, 22, { ZIndex = 37 })

local sucRoot = K.frame(gui, "Window_RebirthSuccess", 0, 0, 480, 330, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 38,
})
local sucFitScale = K.new("UIScale", sucRoot, { Name = "SucFit" }) :: UIScale
local sucBack = K.card(sucRoot, "Back", 0, 0, 480, 330, 24, VIOLET); sucBack.ZIndex = 38
local sucTitleLbl = K.text(sucBack, "Title", "REBIRTH #1 COMPLETE!", 0, 22, 480, 42, 30, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 39 }, { shadow = true })
local sucMultLbl = K.text(sucBack, "HeroMult", "1.65x", 0, 82, 480, 96, 74, { TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 39 }, { shadow = true })
K.text(sucBack, "Sub", "Permanent Strength Boost Active!", 0, 188, 480, 30, 20, { TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("E4FF5C"), ZIndex = 39 })
local sucOkBtn = K.button(sucBack, "AwesomeBtn", "AWESOME!", 110, 244, 260, 58, K.LIME, 24, { ZIndex = 39 })

-- === 8. SINGLE-WINDOW COORDINATOR (Only 1 modal open at a time + ESC close) ===
local activeWindow: string? = nil

local function closeAllWindows()
	activeWindow = nil
	dim.Visible = false
	winRoot.Visible = false
	worldRoot.Visible = false
	rebRoot.Visible = false
	confRoot.Visible = false
	sucRoot.Visible = false
end

local function openWindow(key: string)
	if activeWindow == key then
		closeAllWindows()
		return
	end
	closeAllWindows()
	activeWindow = key
	dim.Visible = true
	local targetRoot, popSc
	if key == "Upgrades" then targetRoot, popSc = winRoot, winPopScale
	elseif key == "Worlds" then targetRoot, popSc = worldRoot, worldPopScale
	elseif key == "Rebirth" then targetRoot, popSc = rebRoot, rebPopScale
	end
	if targetRoot and popSc then
		targetRoot.Visible = true
		if GuiService.ReducedMotionEnabled then
			popSc.Scale = 1
		else
			popSc.Scale = 0.80
			TweenService:Create(popSc, Motion.WinOpen, { Scale = 1 }):Play()
		end
	end
end

upgradesBtn.Activated:Connect(function() bounceBtn(upgradesBtn); openWindow("Upgrades") end)
worldsBtn.Activated:Connect(function() bounceBtn(worldsBtn); openWindow("Worlds") end)
rebirthBtn.Activated:Connect(function() bounceBtn(rebirthBtn); openWindow("Rebirth") end)
closeBtn.Activated:Connect(function() bounceBtn(closeBtn); closeAllWindows() end)
worldCloseBtn.Activated:Connect(function() bounceBtn(worldCloseBtn); closeAllWindows() end)
rebCloseBtn.Activated:Connect(function() bounceBtn(rebCloseBtn); closeAllWindows() end)

UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.Escape and activeWindow ~= nil then
		closeAllWindows()
	end
end)

autoBtn.Activated:Connect(function()
	bounceBtn(autoBtn)
	if localPlayer:GetAttribute("AutoTrainUnlocked") ~= true then
		openWindow("Upgrades")
		showBanner("Unlock Auto-Train in Core Upgrades ($" .. GameConfig.FormatNumber(GameConfig.Upgrades.Items.AutoTrain.Prices[1]) .. " Cash)!", K.rgb("F2A820"), 2.4)
		return
	end
	ToggleAutoTrain:FireServer()
end)

rebCtaBtn.Activated:Connect(function()
	bounceBtn(rebCtaBtn)
	local str = (localPlayer:GetAttribute("Strength") :: number?) or 0
	local wins = (localPlayer:GetAttribute("Wins") :: number?) or 0
	local rebs = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	local reqStr = GameConfig.GetRebirthStrengthCost(rebs)
	local reqWins = GameConfig.GetRebirthWinsCost(rebs)
	if str < reqStr or wins < reqWins then
		showBanner(string.format("Need %s STR & %s Wins to Rebirth!", GameConfig.FormatNumber(reqStr), GameConfig.FormatNumber(reqWins)), Color3.fromRGB(224, 62, 68), 2.4)
		return
	end
	local nextMult = GameConfig.GetRebirthMultiplier(rebs + 1)
	confBodyLbl.Text = string.format(
		"Spend %s Wins and reset Strength, Cash, Gloves, Multiplier & Equipment?\n\nYou permanently unlock %.2fx Strength Boost and keep Forge Tempering, TotalWins, Remaining Wins, Auto-Train & Worlds!",
		GameConfig.FormatNumber(reqWins), nextMult
	)
	rebRoot.Visible = false
	confRoot.Visible = true
end)
confCancelBtn.Activated:Connect(function() bounceBtn(confCancelBtn); confRoot.Visible = false; rebRoot.Visible = true end)
confYesBtn.Activated:Connect(function() bounceBtn(confYesBtn); confRoot.Visible = false; RequestRebirth:FireServer() end)
sucOkBtn.Activated:Connect(function() bounceBtn(sucOkBtn); closeAllWindows() end)

-- === 9. RESPONSIVE LAYOUT HANDLER (Desktop / Tablet / Phone Portrait / Phone Landscape) ===
local function updateResponsiveLayout()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local isPortrait = vp.X < vp.Y
	local isPhoneLand = (not isPortrait) and (vp.Y <= 500)

	local scale = math.clamp(math.min(vp.X / 1280, vp.Y / 780), 0.72, 1.10)
	if isPortrait then
		scale = math.clamp(vp.X / 480, 0.74, 0.94)
		evoContainer.Size = UDim2.fromOffset(420, 92)
		statsStack.AnchorPoint = Vector2.new(0, 0)
		statsStack.Position = UDim2.new(0, 12, 0, 110)
		banner.Position = UDim2.new(0.5, 0, 0, 520)
	elseif isPhoneLand then
		scale = math.clamp(vp.Y / 540, 0.66, 0.88)
		evoContainer.Size = UDim2.fromOffset(420, 88)
		statsStack.AnchorPoint = Vector2.new(0, 0.5)
		statsStack.Position = UDim2.new(0, 12, 0.54, 0)
		banner.Position = UDim2.new(0.5, 0, 0, 102)
	else
		evoContainer.Size = UDim2.fromOffset(468, 94)
		statsStack.AnchorPoint = Vector2.new(0, 0.5)
		statsStack.Position = UDim2.new(0, 14, 0.52, 0)
		banner.Position = UDim2.new(0.5, 0, 0, 110)
	end
	rootScale.Scale = scale

	local availW = (vp.X / scale) * 0.92
	local availH = (vp.Y / scale) * 0.88
	winFitScale.Scale = math.clamp(math.min(availW / 760, availH / 540), 0.50, 1.05)
	worldFitScale.Scale = math.clamp(math.min(availW / 760, availH / 510), 0.50, 1.05)
	rebFitScale.Scale = math.clamp(math.min(availW / 700, availH / 540), 0.50, 1.05)
	local modalS = math.clamp(math.min(availW / 500, availH / 350), 0.58, 1.05)
	confFitScale.Scale = modalS
	sucFitScale.Scale = modalS
end

updateResponsiveLayout()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	updateResponsiveLayout()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
	end
end)

-- === 10. LIVE STATE SYNC (Reads ONLY replicated server attributes + GameConfig/WorldConfig) ===
local function pop(scaleObj: UIScale)
	if GuiService.ReducedMotionEnabled then return end
	scaleObj.Scale = 1.12
	TweenService:Create(scaleObj, Motion.Pop, { Scale = 1 }):Play()
end

local lastStrength, lastCash, lastWins = -1, -1, -1

local function applyBtnState(btnGrad: UIGradient, btnLbl: TextLabel, text: string, state: "buy" | "locked" | "owned")
	btnLbl.Text = text
	if state == "owned" then
		setGradHexes(btnGrad, DARK_OWNED)
		btnLbl.TextColor3 = K.rgb("A8EE24")
	elseif state == "buy" then
		setGradHexes(btnGrad, K.LIME)
		btnLbl.TextColor3 = K.WHITE
	else
		setGradHexes(btnGrad, K.GREY)
		btnLbl.TextColor3 = K.rgb("E2EEFF")
	end
end

local function refreshAll()
	local str = (localPlayer:GetAttribute("Strength") :: number?) or 0
	local cash = (localPlayer:GetAttribute("Cash") :: number?) or 0
	local wins = (localPlayer:GetAttribute("Wins") :: number?) or 0
	local totalWins = (localPlayer:GetAttribute("TotalWins") :: number?) or wins
	local gLvl = (localPlayer:GetAttribute("GlovesLevel") :: number?) or 0
	local mLvl = (localPlayer:GetAttribute("MultiplierLevel") :: number?) or 0
	local eqLvl = (localPlayer:GetAttribute("World2EquipLevel") :: number?) or 0
	local tmpLvl = (localPlayer:GetAttribute("ForgeTemperingLevel") :: number?) or 0
	local autoUnlocked = (localPlayer:GetAttribute("AutoTrainUnlocked") == true)
	local autoEnabled = (localPlayer:GetAttribute("AutoTrainEnabled") == true)
	local rebs = (localPlayer:GetAttribute("Rebirths") :: number?) or 0
	local curWorld = (localPlayer:GetAttribute("CurrentWorld") :: number?) or 1
	local w2Unlocked = (localPlayer:GetAttribute("World2Unlocked") == true) or (totalWins >= WorldConfig.Worlds[2].RequiredTotalWins)

	local wCfg = WorldConfig.GetWorld(curWorld) or WorldConfig.Worlds[1]
	local perPunch = GameConfig.ComputeStrengthPerPunch(gLvl, mLvl, rebs, wCfg.BaseStrengthPerPunch)
	local curMult = GameConfig.GetRebirthMultiplier(rebs)

	-- HUD Pills & Top Meta
	strengthValLbl.Text = GameConfig.FormatNumber(str)
	cashValLbl.Text = "$" .. GameConfig.FormatNumber(cash)
	winsValLbl.Text = GameConfig.FormatNumber(wins)
	perPunchSubtitle.Text = "+" .. GameConfig.FormatNumber(perPunch) .. " STR / Punch"
	local camNow = workspace.CurrentCamera
	local isCompactHdr = camNow ~= nil and (camNow.ViewportSize.X < 900 or camNow.ViewportSize.Y <= 520)
	if isCompactHdr then
		worldRebMeta.Text = string.format("W%d · R%d (%.2fx)", wCfg.Id, rebs, curMult)
	else
		worldRebMeta.Text = string.format("W%d: %s · R%d (%.2fx)", wCfg.Id, wCfg.Name, rebs, curMult)
	end

	local wBtnLbl = worldsBtn:FindFirstChild("Label") :: TextLabel?
	if wBtnLbl then wBtnLbl.Text = string.format("WORLDS (W%d)", wCfg.Id) end
	worldsDot.Visible = w2Unlocked and (curWorld == 1)

	local rBtnLbl = rebirthBtn:FindFirstChild("Label") :: TextLabel?
	if rBtnLbl then rBtnLbl.Text = if rebs > 0 then string.format("REBIRTH (R%d)", rebs) else "REBIRTH" end

	if lastStrength >= 0 and str > lastStrength then pop(strengthPop) end
	if lastCash >= 0 and cash > lastCash then pop(cashPop) end
	if lastWins >= 0 and wins > lastWins then pop(winsPop) end
	lastStrength, lastCash, lastWins = str, cash, wins

	-- Evolution Bar
	local tier = GameConfig.GetTierForStrength(str)
	local nextTier = GameConfig.GetNextTier(tier.Id)
	evoHeader.Text = string.format("Tier %d · %s", tier.Id, tier.Name)
	if nextTier then
		local prog = GameConfig.GetTierProgress(str)
		local pct = math.floor(prog * 100 + 0.5)
		if GuiService.ReducedMotionEnabled then
			barFill.Size = UDim2.fromScale(prog, 1)
		else
			TweenService:Create(barFill, Motion.Bar, { Size = UDim2.fromScale(prog, 1) }):Play()
		end
		pctText.Text = string.format("%d%%  (%s / %s)", pct, GameConfig.FormatNumber(str), GameConfig.FormatNumber(nextTier.MinStrength))
		evoSub.Text = string.format("Reach %s Strength for %s!", GameConfig.FormatNumber(nextTier.MinStrength), nextTier.Name)
	else
		barFill.Size = UDim2.fromScale(1, 1)
		pctText.Text = "100%  ·  MAX TIER"
		evoSub.Text = "CYBERNETIC GAUNTLET UNLOCKED!"
	end

	-- Auto-Train Button
	local autoGrad = autoBtn:FindFirstChild("FaceGrad") :: UIGradient?
	local autoLbl = autoBtn:FindFirstChild("Label") :: TextLabel?
	if autoUnlocked then
		if autoEnabled then
			if autoLbl then autoLbl.Text = "AUTO: ON" end
			if autoGrad then setGradHexes(autoGrad, K.LIME) end
		else
			if autoLbl then autoLbl.Text = "AUTO: OFF" end
			if autoGrad then setGradHexes(autoGrad, K.RED) end
		end
	else
		if autoLbl then autoLbl.Text = "AUTO: LOCKED" end
		if autoGrad then setGradHexes(autoGrad, K.GREY) end
	end

	-- === TAB 1: CORE UPGRADES (Lv1-5) ===
	local anyAffordable = false
	local gCfg = GameConfig.Upgrades.Items.Gloves
	local mCfg = GameConfig.Upgrades.Items.Multiplier
	local aCfg = GameConfig.Upgrades.Items.AutoTrain

	local gCoreLvl = math.min(gLvl, 5)
	coreGlovesRow.LevelLbl.Text = string.format("Lv. %d / 5", gCoreLvl)
	local curGB = if gLvl > 0 then gCfg.BonusPerLevel[gLvl] else 0
	if gLvl < 5 then
		local cost = gCfg.Prices[gLvl + 1]
		coreGlovesRow.BonusLbl.Text = string.format("Base Bonus: +%d → +%d STR", curGB, gCfg.BonusPerLevel[gLvl + 1])
		local ok = cash >= cost
		if ok then anyAffordable = true end
		applyBtnState(coreGlovesRow.BuyGrad, coreGlovesRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	else
		coreGlovesRow.BonusLbl.Text = "World 1 Maxed! See World 2 tab for Lv6-10"
		applyBtnState(coreGlovesRow.BuyGrad, coreGlovesRow.BuyLabel, "MAX W1", "owned")
	end

	local mCoreLvl = math.min(mLvl, 5)
	coreMultRow.LevelLbl.Text = string.format("Lv. %d / 5", mCoreLvl)
	local curMV = if mLvl > 0 then mCfg.Multipliers[mLvl] else 1
	if mLvl < 5 then
		local cost = mCfg.Prices[mLvl + 1]
		coreMultRow.BonusLbl.Text = string.format("Multiplier: %.1fx → %.1fx", curMV, mCfg.Multipliers[mLvl + 1])
		local ok = cash >= cost
		if ok then anyAffordable = true end
		applyBtnState(coreMultRow.BuyGrad, coreMultRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	else
		coreMultRow.BonusLbl.Text = "World 1 Maxed! See World 2 tab for Lv6-10"
		applyBtnState(coreMultRow.BuyGrad, coreMultRow.BuyLabel, "MAX W1", "owned")
	end

	coreAutoRow.LevelLbl.Text = if autoUnlocked then "OWNED" else "Lv. 0 / 1"
	local cdStr = string.format("%.2fs", GameConfig.Training.AutoTrainInterval)
	if autoUnlocked then
		coreAutoRow.BonusLbl.Text = if autoEnabled
			then string.format("Status: ENABLED (%s interval) · Kept across Rebirths", cdStr)
			else string.format("Status: DISABLED (%s interval) · Tap AUTO on HUD", cdStr)
	else
		coreAutoRow.BonusLbl.Text = string.format("Interval: %s · Permanent unlock (kept across Rebirths)", cdStr)
	end
	if autoUnlocked then
		applyBtnState(coreAutoRow.BuyGrad, coreAutoRow.BuyLabel, "OWNED", "owned")
	else
		local cost = aCfg.Prices[1]
		local ok = cash >= cost
		if ok then anyAffordable = true end
		applyBtnState(coreAutoRow.BuyGrad, coreAutoRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	end

	-- === TAB 2: WORLD 2 UPGRADES (Forged Gloves Lv6-10 & Foundry Multipliers Lv6-10) ===
	w2BannerLbl.Text = if w2Unlocked then "WORLD 2 UNLOCKED · Forged Gloves & Foundry Multipliers Active" else string.format("LOCKED — Reach 150 TotalWins to unlock World 2 (%d / 150)", totalWins)
	w2GlovesRow.LevelLbl.Text = string.format("Lv. %d / 10", gLvl)
	if gLvl >= 10 then
		w2GlovesRow.BonusLbl.Text = string.format("MAXED: +%d Base STR", gCfg.BonusPerLevel[10])
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "MAXED", "owned")
	elseif not w2Unlocked then
		w2GlovesRow.BonusLbl.Text = "Next W2 Tier: +28 Base STR ($35K)"
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "W2 LOCKED", "locked")
	elseif gLvl < 5 then
		w2GlovesRow.BonusLbl.Text = "Max Core Gloves (Lv.5) first to forge Lv.6!"
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "NEED LV.5", "locked")
	else
		local cost = gCfg.Prices[gLvl + 1]
		w2GlovesRow.BonusLbl.Text = string.format("Base Bonus: +%d → +%d STR", curGB, gCfg.BonusPerLevel[gLvl + 1])
		local ok = cash >= cost
		if ok then anyAffordable = true end
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	end

	w2MultRow.LevelLbl.Text = string.format("Lv. %d / 10", mLvl)
	if mLvl >= 10 then
		w2MultRow.BonusLbl.Text = string.format("MAXED: %.1fx Multiplier", mCfg.Multipliers[10])
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "MAXED", "owned")
	elseif not w2Unlocked then
		w2MultRow.BonusLbl.Text = "Next W2 Tier: 6.5x Multiplier ($95K)"
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "W2 LOCKED", "locked")
	elseif mLvl < 5 then
		w2MultRow.BonusLbl.Text = "Max Core Multiplier (Lv.5) first for Lv.6!"
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "NEED LV.5", "locked")
	else
		local cost = mCfg.Prices[mLvl + 1]
		w2MultRow.BonusLbl.Text = string.format("Multiplier: %.1fx → %.1fx", curMV, mCfg.Multipliers[mLvl + 1])
		local ok = cash >= cost
		if ok then anyAffordable = true end
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	end

	-- === TAB 3: FOUNDRY EQUIPMENT (3 stations) ===
	local eqCfg = GameConfig.Upgrades.Items.World2Equip
	for i = 1, 3 do
		local row = equipRows[i]
		local cost = eqCfg.Prices[i]
		local reqS = eqCfg.RequiredStrength[i]
		local baseS = eqCfg.BaseStrength[i]
		row.BonusLbl.Text = string.format("Training Reward: +%d Base STR · Req: %s STR", baseS, GameConfig.FormatNumber(reqS))
		if eqLvl >= i then
			row.LevelLbl.Text = "OWNED"
			applyBtnState(row.BuyGrad, row.BuyLabel, "OWNED", "owned")
		elseif not w2Unlocked then
			row.LevelLbl.Text = "W2 LOCKED"
			applyBtnState(row.BuyGrad, row.BuyLabel, "W2 LOCKED", "locked")
		elseif eqLvl == i - 1 then
			row.LevelLbl.Text = "NEXT"
			local ok = (cash >= cost and str >= reqS)
			if ok then anyAffordable = true end
			applyBtnState(row.BuyGrad, row.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
		else
			row.LevelLbl.Text = "LOCKED"
			applyBtnState(row.BuyGrad, row.BuyLabel, "PREV REQ", "locked")
		end
	end

	-- === TAB 4: FORGE TEMPERING (Permanent Lv1-5) ===
	local tCfg = GameConfig.Upgrades.Items.ForgeTempering
	for i = 1, 5 do
		local filled = tmpLvl >= i
		setGradHexes(tmpPips[i].Grad, if filled then K.GOLD else DARK_OWNED)
		tmpPips[i].Lbl.TextColor3 = if filled then K.INK else K.rgb("8A93A8")
	end
	local curDmgPct = tmpLvl * 8
	local curCashPct = tmpLvl * 5
	if tmpLvl >= 5 then
		tmpDmgVal.Text = string.format("+%d%% (MAX)", curDmgPct)
		tmpCashVal.Text = string.format("+%d%% (MAX)", curCashPct)
		applyBtnState(tmpCtaGrad, tmpCtaLbl, "FORGE TEMPERING MAXED!", "owned")
	else
		local nextCost = tCfg.Prices[tmpLvl + 1]
		tmpDmgVal.Text = string.format("+%d%% → +%d%%", curDmgPct, (tmpLvl + 1) * 8)
		tmpCashVal.Text = string.format("+%d%% → +%d%%", curCashPct, (tmpLvl + 1) * 5)
		if not w2Unlocked then
			applyBtnState(tmpCtaGrad, tmpCtaLbl, "UNLOCK WORLD 2 FIRST", "locked")
		else
			local ok = cash >= nextCost
			if ok then anyAffordable = true end
			applyBtnState(tmpCtaGrad, tmpCtaLbl, string.format("TEMPER TO LV. %d — $%s", tmpLvl + 1, GameConfig.FormatNumber(nextCost)), if ok then "buy" else "locked")
		end
	end
	upgradesDot.Visible = anyAffordable

	-- === WORLD TRAVEL WINDOW ===
	worldTotalWinsLbl.Text = string.format("Lifetime TotalWins: %s", GameConfig.FormatNumber(totalWins))
	-- World 1
	local c1 = worldCards[1]
	c1.ReqLbl.Text = "Starter World · Always Unlocked"
	if curWorld == 1 then
		c1.StatusLbl.Text = "CURRENT WORLD"
		applyBtnState(c1.TravelGrad, c1.TravelLbl, "CURRENT WORLD", "owned")
	else
		c1.StatusLbl.Text = "UNLOCKED"
		applyBtnState(c1.TravelGrad, c1.TravelLbl, "TRAVEL TO W1", "buy")
	end
	-- World 2
	local c2 = worldCards[2]
	local w2Req = WorldConfig.Worlds[2].RequiredTotalWins
	c2.ReqLbl.Text = string.format("Unlock: %s / %d Lifetime TotalWins\n(Permanent — does not spend Wins)", GameConfig.FormatNumber(totalWins), w2Req)
	if curWorld == 2 then
		c2.StatusLbl.Text = "CURRENT WORLD"
		applyBtnState(c2.TravelGrad, c2.TravelLbl, "CURRENT WORLD", "owned")
	elseif w2Unlocked then
		c2.StatusLbl.Text = "UNLOCKED"
		applyBtnState(c2.TravelGrad, c2.TravelLbl, "TRAVEL NOW!", "buy")
	else
		c2.StatusLbl.Text = "LOCKED"
		applyBtnState(c2.TravelGrad, c2.TravelLbl, string.format("NEED %d TOTALWINS", w2Req), "locked")
	end

	-- === REBIRTH WINDOW ===
	local reqStr = GameConfig.GetRebirthStrengthCost(rebs)
	local reqWins = GameConfig.GetRebirthWinsCost(rebs)
	local nextM = GameConfig.GetRebirthMultiplier(rebs + 1)
	local canReb = (str >= reqStr and wins >= reqWins)

	rebCountLbl.Text = string.format("Rebirths: %d", rebs)
	curBoostVal.Text = string.format("%.2fx", curMult)
	nextBoostHdr.Text = string.format("NEXT REBIRTH (#%d)", rebs + 1)
	nextBoostVal.Text = string.format("%.2fx", nextM)
	reqStrLbl.Text = string.format("STR: %s / %s", GameConfig.FormatNumber(str), GameConfig.FormatNumber(reqStr))
	reqWinsLbl.Text = string.format("WINS: %s / %s", GameConfig.FormatNumber(wins), GameConfig.FormatNumber(reqWins))
	keepBodyLbl.Text = string.format("• Permanent %.2fx Boost\n• Forge Tempering Levels\n• TotalWins & Remaining Wins\n• Auto-Train & Unlocked Worlds", nextM)
	rebirthDot.Visible = canReb
	applyBtnState(rebCtaGrad, rebCtaLbl, if canReb then "REBIRTH NOW!" else "REQUIREMENTS NOT MET", if canReb then "buy" else "locked")
end

for _, attr in ipairs({
	"Strength", "Cash", "Wins", "TotalWins", "Rebirths", "CurrentWorld", "World2Unlocked",
	"GlovesLevel", "MultiplierLevel", "World2EquipLevel", "ForgeTemperingLevel",
	"AutoTrainUnlocked", "AutoTrainEnabled",
}) do
	localPlayer:GetAttributeChangedSignal(attr):Connect(refreshAll)
end
refreshAll()

-- === 11. SERVER FEEDBACK HANDLER ===
FeedbackEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then return end
	if payload.Kind == "ArmEvolved" and payload.PlayerUserId == localPlayer.UserId then
		showBanner(string.format("ARM EVOLVED! Tier %d — %s (%s)", payload.TierId, payload.TierName, payload.Subtitle), payload.AccentColor or Color3.fromRGB(48, 224, 255), 3.6)
	elseif payload.Kind == "WallLocked" then
		showBanner(string.format("Need %s Strength to smash %s!", GameConfig.FormatNumber(payload.RequiredStrength), payload.WallName), Color3.fromRGB(224, 62, 68), 2.4)
	elseif payload.Kind == "WallReward" then
		showBanner(string.format("%s Smashed! +$%s Cash  +%d Win", payload.WallName, GameConfig.FormatNumber(payload.CashReward), payload.WinsReward), Color3.fromRGB(48, 198, 86), 2.6)
	elseif payload.Kind == "UpgradePurchased" then
		playUiSound(GameConfig.Sounds.UpgradeBuy, 0.75)
		showBanner(string.format("%s Upgraded (Lv.%d)!", payload.UpgradeName, payload.NewLevel), Color3.fromRGB(98, 214, 48), 2.4)
	elseif payload.Kind == "UpgradeDenied" then
		showBanner(tostring(payload.Reason or "Cannot purchase!"), Color3.fromRGB(224, 62, 68), 2.0)
	elseif payload.Kind == "WorldUnlocked" then
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
		showBanner(string.format("WORLD UNLOCKED! %s is now open in WORLDS!", tostring(payload.WorldName)), Color3.fromRGB(255, 166, 48), 3.6)
	elseif payload.Kind == "WorldTraveled" then
		closeAllWindows()
		playUiSound(GameConfig.Sounds.UpgradeBuy, 0.75)
		showBanner(string.format("Arrived at %s (+%d Base STR)!", tostring(payload.WorldName), payload.BaseStrengthPerPunch or 1), Color3.fromRGB(48, 206, 132), 2.8)
	elseif payload.Kind == "WorldLocked" then
		showBanner(string.format("Need %d Lifetime TotalWins for %s!", payload.RequiredTotalWins or 150, tostring(payload.WorldName)), Color3.fromRGB(224, 62, 68), 2.4)
	elseif payload.Kind == "RebirthSuccess" then
		closeAllWindows()
		sucTitleLbl.Text = string.format("REBIRTH #%d COMPLETE!", payload.Rebirths or 1)
		sucMultLbl.Text = string.format("%.2fx", payload.RebirthMultiplier or 1.65)
		dim.Visible = true
		sucRoot.Visible = true
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
	elseif payload.Kind == "RebirthDenied" then
		showBanner(tostring(payload.Reason or "Cannot Rebirth yet!"), Color3.fromRGB(224, 62, 68), 2.4)
	end
end)
