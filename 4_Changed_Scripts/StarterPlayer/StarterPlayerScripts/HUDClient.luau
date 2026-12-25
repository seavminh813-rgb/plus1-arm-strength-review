--!strict
-- +1 Arm Strength — Phase 6A.2 Responsive Mobile, Tablet & Desktop Simulator UI
-- Dedicated layout families:
--   * PhonePortrait  (390x844): Compact header + top 3-stat strip + right mini-dock + Punch above Jump + vertical scrolling menus
--   * PhoneLandscape (844x390): Compact top header + top-left stat strip + top-right 2x2 action grid + Punch left of Jump + scrolling menus
--   * Tablet         (1024x768): Dedicated balanced tablet proportions + spacious gameplay center
--   * Desktop        (1280x720+): Preserved full desktop simulator HUD & 2-column menus
-- All gameplay actions remain 100% server-authoritative via existing Remotes.

local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Modules = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Modules:WaitForChild("GameConfig"))
local WorldConfig = require(Modules:WaitForChild("WorldConfig"))
local K = require(Modules:WaitForChild("ShopUIKit"))
local QuestConfig = require(Modules:WaitForChild("QuestConfig"))
local AchievementConfig = require(Modules:WaitForChild("AchievementConfig"))
local DailyRewardConfig = require(Modules:WaitForChild("DailyRewardConfig"))

local RemotesFolder = ReplicatedStorage:WaitForChild(GameConfig.Remotes.FolderName)
local FeedbackEvent = RemotesFolder:WaitForChild("FeedbackEvent") :: RemoteEvent
local PurchaseUpgrade = RemotesFolder:WaitForChild("PurchaseUpgrade") :: RemoteEvent
local ToggleAutoTrain = RemotesFolder:WaitForChild("ToggleAutoTrain") :: RemoteEvent
local RequestRebirth = RemotesFolder:WaitForChild("RequestRebirth") :: RemoteEvent
local RequestWorldTravel = RemotesFolder:WaitForChild("RequestWorldTravel") :: RemoteEvent
local ClaimRetentionReward = RemotesFolder:WaitForChild("ClaimRetentionReward") :: RemoteEvent

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local Motion = {
	Pop = TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Bar = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
	BannerIn = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	Press = TweenInfo.new(0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	WinOpen = TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
	TabSlide = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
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

-- Root stage frame: fills 100% of safe area normally; can be sized to exact target WxH during automated QA viewport tests
local stage = Instance.new("Frame")
stage.Name = "ResponsiveStage"
stage.AnchorPoint = Vector2.new(0.5, 0.5)
stage.Position = UDim2.fromScale(0.5, 0.5)
stage.Size = UDim2.fromScale(1, 1)
stage.BackgroundTransparency = 1
stage.ClipsDescendants = true
stage.Active = false
stage.Parent = gui

local rootScale = Instance.new("UIScale")
rootScale.Name = "FitScale"
rootScale.Parent = stage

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

-- === 1. TOP-CENTER PROGRESSION & EVOLUTION HEADER ===
local evoContainer = K.card(stage, "EvolutionProgress", 0, 8, 468, 90, 16, { "3A4878", "262E52", "1A203C" })
evoContainer.AnchorPoint = Vector2.new(0.5, 0)
evoContainer.Position = UDim2.new(0.5, 0, 0, 8)
evoContainer.Active = false
K.new("UIPadding", evoContainer, { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) })

local evoHeader = K.text(evoContainer, "TierHeader", "Tier 1 · Beginner", 0, 0, 0, 22, 16, {
	Size = UDim2.new(0.50, -4, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd,
})
local worldRebMeta = K.text(evoContainer, "WorldRebirthMeta", "W1 · R0 (1.00x)", 0, 0, 0, 22, 14, {
	Position = UDim2.new(0.50, 4, 0, 0), Size = UDim2.new(0.50, -4, 0, 22),
	TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = K.rgb("FFE256"), TextTruncate = Enum.TextTruncate.AtEnd,
})

local barBg = K.frame(evoContainer, "BarBg", 0, 26, 0, 22, K.rgb("161228"), { Size = UDim2.new(1, 0, 0, 22) })
K.corner(barBg, 10)
K.stroke(barBg, 2.5)

local barFill = K.frame(barBg, "Fill", 0, 0, 0, 0, K.WHITE, { Size = UDim2.fromScale(0, 1) })
K.corner(barFill, 8)
K.grad(barFill, { "C67EFF", "944CF6", "6A2CCE" })

local pctText = K.text(barBg, "PercentText", "0%", 0, 0, 0, 0, 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 4 })
local evoSub = K.text(evoContainer, "SubGoal", "Reach 35 STR for Enhanced!", 0, 52, 0, 20, 14, {
	Size = UDim2.new(1, 0, 0, 20), TextColor3 = K.rgb("FFE256"), TextTruncate = Enum.TextTruncate.AtEnd,
})

-- === 2. DECOUPLED STAT PILLS CONTAINER (Horizontal on Phone, Vertical on Desktop/Tablet) ===
local statsStack = Instance.new("Frame")
statsStack.Name = "StatsStack"
statsStack.BackgroundTransparency = 1
statsStack.Active = false
statsStack.Parent = stage

local statsLayout = Instance.new("UIListLayout")
statsLayout.Padding = UDim.new(0, 8)
statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
statsLayout.Parent = statsStack

type StatPillRef = {
	Root: Frame,
	IconBox: Frame,
	TitleLbl: TextLabel,
	ValLbl: TextLabel,
	Pop: UIScale,
}
local statPills: { StatPillRef } = {}

local function createStatPill(name: string, badgeText: string, labelTitle: string, hexes: { string }, order: number): StatPillRef
	local pill = K.card(statsStack, name, 0, 0, 202, 54, 14, hexes)
	pill.LayoutOrder = order
	K.gloss(pill, 14, 0.65, 0.44)
	local popScale = K.new("UIScale", pill, { Name = "PopScale" }) :: UIScale

	local iconBox = K.frame(pill, "IconBox", 8, 8, 38, 38, K.INK, { BackgroundTransparency = 0.35, ZIndex = 2 })
	K.corner(iconBox, 10)
	K.text(iconBox, "Badge", badgeText, 0, 0, 0, 0, 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 3 })

	local titleLbl = K.text(pill, "Title", labelTitle, 54, 4, 140, 16, 14, { TextColor3 = K.rgb("EEF4FF"), ZIndex = 3 })
	local valLbl = K.text(pill, "Value", "0", 54, 20, 140, 28, 22, { ZIndex = 3 })
	local ref = { Root = pill, IconBox = iconBox, TitleLbl = titleLbl, ValLbl = valLbl, Pop = popScale }
	table.insert(statPills, ref)
	return ref
end

local strPill = createStatPill("StrengthPill", "STR", "Strength", { "A866FF", "8042E8", "5C2AB8" }, 1)
local winPill = createStatPill("WinsPill", "WIN", "Wins", { "FFD64E", "F2A820", "CC7C0E" }, 2)
local cashPill = createStatPill("CashPill", "$", "Cash", { "62E87E", "30C454", "1C943A" }, 3)

-- === 3. DECOUPLED NAVIGATION / ACTION DOCK (Adapts cleanly per device without touching thumbstick or jump!) ===
local actionDock = Instance.new("Frame")
actionDock.Name = "ActionDock"
actionDock.BackgroundTransparency = 1
actionDock.Active = false
actionDock.Parent = stage

local actionGrid = Instance.new("UIGridLayout")
actionGrid.SortOrder = Enum.SortOrder.LayoutOrder
actionGrid.CellPadding = UDim2.fromOffset(8, 8)
actionGrid.CellSize = UDim2.fromOffset(202, 48)
actionGrid.Parent = actionDock

local upgradesBtn = K.button(actionDock, "UpgradesButton", "UPGRADES", 0, 0, 202, 48, { "62C6FF", "2B92F5", "1862C8" }, 18)
upgradesBtn.LayoutOrder = 1
local upgradesDot = K.chip(upgradesBtn, "CanBuyBadge", "!", 0, -6, 24, 24, K.LIME, 15, 8, { r = 12 })
upgradesDot.AnchorPoint = Vector2.new(1, 0); upgradesDot.Position = UDim2.new(1, 4, 0, -6); upgradesDot.Visible = false

local worldsBtn = K.button(actionDock, "WorldsButton", "WORLDS (W1)", 0, 0, 202, 48, EMERALD, 17)
worldsBtn.LayoutOrder = 2
local worldsDot = K.chip(worldsBtn, "WorldReadyBadge", "!", 0, -6, 24, 24, K.GOLD, 15, 8, { r = 12 })
worldsDot.AnchorPoint = Vector2.new(1, 0); worldsDot.Position = UDim2.new(1, 4, 0, -6); worldsDot.Visible = false

local rebirthBtn = K.button(actionDock, "RebirthButton", "REBIRTH", 0, 0, 202, 48, K.GOLD, 18)
rebirthBtn.LayoutOrder = 3
local rebirthDot = K.chip(rebirthBtn, "CanRebirthBadge", "!", 0, -6, 24, 24, K.LIME, 15, 8, { r = 12 })
rebirthDot.AnchorPoint = Vector2.new(1, 0); rebirthDot.Position = UDim2.new(1, 4, 0, -6); rebirthDot.Visible = false

local autoBtn = K.button(actionDock, "AutoTrainButton", "AUTO: LOCKED", 0, 0, 202, 46, K.GREY, 16)
autoBtn.LayoutOrder = 4

local rewardsBtn = K.button(actionDock, "RewardsButton", "REWARDS", 0, 0, 202, 48, VIOLET, 18)
rewardsBtn.LayoutOrder = 5
local rewardsDot = K.chip(rewardsBtn, "RewardsReadyBadge", "!", 0, -6, 24, 24, K.LIME, 14, 8, { r = 12 })
rewardsDot.AnchorPoint = Vector2.new(1, 0); rewardsDot.Position = UDim2.new(1, 4, 0, -6); rewardsDot.Visible = false
local rewardsDotLbl = rewardsDot:FindFirstChild("Label") :: TextLabel

local actionButtons = { upgradesBtn, worldsBtn, rebirthBtn, autoBtn, rewardsBtn }

-- === 4. TOAST / NOTIFICATION BANNER ===
local banner = K.card(stage, "ToastBanner", 0, 108, 420, 44, 14, { "4CC6FF", "2896F0", "1862C8" })
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, 108)
banner.Visible = false
banner.Active = false
banner.ZIndex = 45
local bannerScale = K.new("UIScale", banner, { Name = "BannerPop" }) :: UIScale
local bannerLabel = K.text(banner, "BannerText", "", 10, 0, 0, 0, 17, {
	Size = UDim2.new(1, -20, 1, 0), TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 46,
})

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
		bannerScale.Scale = 0.82
		TweenService:Create(bannerScale, Motion.BannerIn, { Scale = 1 }):Play()
	end
	task.delay(duration, function()
		if myToken == bannerToken then
			banner.Visible = false
		end
	end)
end

-- === 5. MOBILE PUNCH ACTION BUTTON (Positioned strictly clear of Roblox Jump button!) ===
local punchBtn = K.button(stage, "PunchActionButton", "PUNCH!", 0, 0, 124, 54, K.LIME, 20)
punchBtn.AnchorPoint = Vector2.new(1, 1)
punchBtn.Position = UDim2.new(1, -16, 1, -162) -- above Jump button on Portrait!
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
end)

-- Shared Dim Backdrop
local dim = K.frame(stage, "Dim", 0, 0, 0, 0, K.rgb("05081A"), {
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.35, Visible = false, Active = true, ZIndex = 20,
})

-- Helper: create scrollable panel container inside a window so phone portrait & landscape NEVER clip!
local function makeScrollBody(parent: Instance, name: string, x: number, y: number, w: number, h: number): ScrollingFrame
	local sf = Instance.new("ScrollingFrame")
	sf.Name = name
	sf.Position = UDim2.fromOffset(x, y)
	sf.Size = UDim2.new(1, -x * 2, 1, -(y + 14))
	sf.BackgroundTransparency = 1
	sf.BorderSizePixel = 0
	sf.ScrollBarThickness = 6
	sf.ScrollBarImageColor3 = K.rgb("A8EE24")
	sf.CanvasSize = UDim2.fromOffset(0, 0)
	sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
	sf.ScrollingDirection = Enum.ScrollingDirection.Y
	sf.ZIndex = 27
	sf.Parent = parent
	return sf
end

-- === 6. RESPONSIVE TABBED UPGRADES WINDOW (Core / World 2 / Equipment / Tempering) ===
local winRoot = K.frame(stage, "Window_Upgrades", 0, 0, 740, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local winFitScale = K.new("UIScale", winRoot, { Name = "WinFit" }) :: UIScale
local winBody = K.frame(winRoot, "Body", 0, 0, 0, 0, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 25,
})
local winPopScale = K.new("UIScale", winBody, { Name = "Pop" }) :: UIScale

local winBack = K.card(winBody, "Back", 0, 0, 0, 0, 24, { "68C6FF", "2B8DF0", "1752B5" }, 90)
winBack.Size = UDim2.fromScale(1, 1)
winBack.ZIndex = 25
local winBackGrad = winBack:FindFirstChildOfClass("UIGradient") :: UIGradient

local winTitleLbl = K.text(winBody, "Title", "UPGRADES", 16, 8, 220, 44, 34, { ZIndex = 28 }, { shadow = true })
local perPunchSubtitle = K.text(winBody, "PerPunchInfo", "+1 STR / Punch", 0, 14, 0, 28, 17, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 14), Size = UDim2.fromOffset(210, 28),
	TextColor3 = K.rgb("FFE256"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local closeBtn = K.button(winBody, "CloseButton", "X", 0, 6, 50, 50, K.RED, 26, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Rotation = 6, ZIndex = 30,
})

local winPanel = K.card(winBody, "Panel", 12, 60, 0, 0, 20, K.NAVY)
winPanel.Size = UDim2.new(1, -24, 1, -72)
winPanel.ZIndex = 26

-- Responsive 4-Tab Rail (percentage-based so it fits 368px Portrait AND 740px Desktop!)
local tabNames = { "Core", "World 2", "Equip", "Temper" }
local tabThemes: { { string } } = {
	{ "68C6FF", "2B8DF0", "1752B5" },
	{ "C996FF", "8E4BFF", "6122D4" },
	LAVA,
	CRIMSON,
}
local tabRail = K.card(winPanel, "TabRail", 10, 10, 0, 46, 12, { "1B384A", "122836", "0B1B26" })
tabRail.Size = UDim2.new(1, -20, 0, 46)
tabRail.ZIndex = 27
local tabPill = K.card(tabRail, "ActiveTabPill", 4, 4, 0, 38, 9, K.LIME)
tabPill.Size = UDim2.new(0.25, -6, 0, 38)
tabPill.Position = UDim2.new(0, 4, 0, 4)
tabPill.ZIndex = 28
K.gloss(tabPill, 9, 0.55, 0.48)

local winScroll = makeScrollBody(winPanel, "TabScroll", 10, 64, 0, 0)
K.new("UIPadding", winScroll, { PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 6) })

local tabLabels: { TextLabel } = {}
local tabPages: { Frame } = {}

local function makeTabPage(name: string): Frame
	local pg = K.frame(winScroll, name, 0, 0, 0, 0, K.WHITE, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Visible = false, ZIndex = 27,
	})
	K.new("UIListLayout", pg, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	return pg
end

for i, tName in ipairs(tabNames) do
	local tb = K.new("TextButton", tabRail, {
		Name = "Tab_" .. tName, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.new((i - 1) * 0.25, 2, 0, 4), Size = UDim2.new(0.25, -4, 0, 38), ZIndex = 29,
	}) :: TextButton
	local lbl = K.text(tb, "Label", tName, 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
	tabLabels[i] = lbl
	tabPages[i] = makeTabPage("Page_" .. tName)

	tb.Activated:Connect(function()
		for idx, pg in ipairs(tabPages) do
			pg.Visible = (idx == i)
			tabLabels[idx].TextColor3 = if idx == i then K.WHITE else K.rgb("C8D8EE")
		end
		setGradHexes(winBackGrad, tabThemes[i])
		winScroll.CanvasPosition = Vector2.new(0, 0)
		local targetPos = UDim2.new((i - 1) * 0.25, 4, 0, 4)
		if GuiService.ReducedMotionEnabled then
			tabPill.Position = targetPos
		else
			TweenService:Create(tabPill, Motion.TabSlide, { Position = targetPos }):Play()
		end
	end)
end
tabPages[1].Visible = true
tabLabels[1].TextColor3 = K.WHITE

-- Responsive Upgrade Row Card (adapts cleanly from 340px mobile width up to 700px desktop width!)
type RowCardRef = {
	Root: Frame,
	IconBox: Frame,
	NameLbl: TextLabel,
	LevelChip: Frame,
	LevelLbl: TextLabel,
	DescLbl: TextLabel,
	BonusLbl: TextLabel,
	BuyBtn: TextButton,
	BuyGrad: UIGradient,
	BuyLabel: TextLabel,
}
local allUpgradeRowCards: { RowCardRef } = {}

local function createUpgradeRow(parent: Instance, name: string, badge: string, title: string, desc: string, hexes: { string }, order: number, onClick: () -> ()): RowCardRef
	local row = K.card(parent, name, 0, 0, 0, 104, 16, hexes)
	row.Size = UDim2.new(1, 0, 0, 104)
	row.LayoutOrder = order
	row.ZIndex = 28

	local iconBox = K.frame(row, "IconBox", 10, 18, 66, 66, K.INK, { BackgroundTransparency = 0.32, ZIndex = 29 })
	K.corner(iconBox, 14)
	K.stroke(iconBox, 2.5)
	K.text(iconBox, "Badge", badge, 0, 0, 0, 0, 20, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Rotation = -6, ZIndex = 30 })

	local nameLbl = K.text(row, "Name", title, 86, 8, 220, 26, 20, { TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 29 })
	local lvlChip = K.chip(row, "LevelChip", "Lv. 0", 308, 9, 94, 24, VIOLET, 14, 0)
	lvlChip.ZIndex = 29
	local lvlLbl = lvlChip:FindFirstChild("Label") :: TextLabel

	local descLbl = K.text(row, "Desc", desc, 86, 36, 0, 22, 14, { Size = UDim2.new(1, -242, 0, 22), TextColor3 = K.rgb("F0F6FF"), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 29 })
	local bonusLbl = K.text(row, "Bonus", "", 86, 62, 0, 32, 15, { Size = UDim2.new(1, -242, 0, 32), TextColor3 = K.rgb("FFE46B"), TextWrapped = true, ZIndex = 29 })

	local buyBtn = K.button(row, "BuyButton", "$0", 0, 0, 136, 52, K.LIME, 19, { ZIndex = 30 })
	buyBtn.AnchorPoint = Vector2.new(1, 0.5)
	buyBtn.Position = UDim2.new(1, -10, 0.5, 0)
	local buyGrad = buyBtn:FindFirstChild("FaceGrad") :: UIGradient
	local buyLabel = buyBtn:FindFirstChild("Label") :: TextLabel

	buyBtn.Activated:Connect(function()
		bounceBtn(buyBtn)
		onClick()
	end)

	local ref: RowCardRef = {
		Root = row, IconBox = iconBox, NameLbl = nameLbl, LevelChip = lvlChip, LevelLbl = lvlLbl,
		DescLbl = descLbl, BonusLbl = bonusLbl, BuyBtn = buyBtn, BuyGrad = buyGrad, BuyLabel = buyLabel,
	}
	table.insert(allUpgradeRowCards, ref)
	return ref
end

-- Tab 1: Core Upgrades (Order: 1=Gloves, 2=Multiplier, 3=Auto-Train)
local coreGlovesRow = createUpgradeRow(tabPages[1], "Row_CoreGloves", "GLV", "Training Gloves", "Boosts base Strength per punch (Lv1-5).", { "64C8FF", "2B92F5", "1862C8" }, 1, function() PurchaseUpgrade:FireServer("Gloves") end)
local coreMultRow = createUpgradeRow(tabPages[1], "Row_CoreMult", "x2+", "Strength Multiplier", "Multiplies all training Strength (Lv1-5).", VIOLET, 2, function() PurchaseUpgrade:FireServer("Multiplier") end)
local coreAutoRow = createUpgradeRow(tabPages[1], "Row_AutoTrain", "AUTO", "Auto-Train", "Automatically trains at nearest eligible station.", K.GOLD, 3, function() PurchaseUpgrade:FireServer("AutoTrain") end)

-- Tab 2: World 2 Upgrades
local w2BannerChip = K.chip(tabPages[2], "W2StatusChip", "WORLD 2 REQUIRED (150 TotalWins)", 0, 0, 0, 34, LAVA, 14, 0)
w2BannerChip.Size = UDim2.new(1, 0, 0, 34); w2BannerChip.LayoutOrder = 1; w2BannerChip.ZIndex = 28
local w2BannerLbl = w2BannerChip:FindFirstChild("Label") :: TextLabel

local w2GlovesRow = createUpgradeRow(tabPages[2], "Row_ForgedGloves", "GLV+", "Forged Gloves", "World 2 Lv6-10 forged gauntlets.", { "64C8FF", "2B92F5", "1862C8" }, 2, function() PurchaseUpgrade:FireServer("Gloves") end)
local w2MultRow = createUpgradeRow(tabPages[2], "Row_FoundryMult", "x19", "Foundry Multiplier", "World 2 Lv6-10 Strength multiplier.", VIOLET, 3, function() PurchaseUpgrade:FireServer("Multiplier") end)

-- Tab 3: Foundry Equipment
local equipRows: { RowCardRef } = {}
local equipMeta = {
	{ Badge = "DB",  Name = "Volcanic Dumbbell",  Desc = "Req: W2 + 500 STR · +8 Base STR",    Hex = LAVA },
	{ Badge = "BAR", Name = "Magma Pull-Up Bar",  Desc = "Req: W2 + 2.5K STR · +14 Base STR",  Hex = { "FF7A56", "D94826", "8C2612" } },
	{ Badge = "MAX", Name = "Core Press Machine", Desc = "Req: W2 + 8K STR · +24 Base STR",    Hex = { "FF6B8B", "C93658", "7A1834" } },
}
for i, em in ipairs(equipMeta) do
	equipRows[i] = createUpgradeRow(tabPages[3], "Row_Equip_" .. tostring(i), em.Badge, em.Name, em.Desc, em.Hex, i, function()
		PurchaseUpgrade:FireServer("World2Equip")
	end)
end

-- Tab 4: Forge Tempering (Permanent Lv1-5)
local tmpPermChip = K.chip(tabPages[4], "PermBadge", "PERMANENT · SURVIVES REBIRTH (W2)", 0, 0, 0, 34, K.GOLD, 14, 0)
tmpPermChip.Size = UDim2.new(1, 0, 0, 34); tmpPermChip.LayoutOrder = 1; tmpPermChip.ZIndex = 28

local pipRow = K.frame(tabPages[4], "PipRow", 0, 0, 0, 40, K.WHITE, { Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 28 })
local pipGrid = Instance.new("UIGridLayout")
pipGrid.CellPadding = UDim2.fromOffset(6, 0)
pipGrid.CellSize = UDim2.new(0.2, -5, 1, 0)
pipGrid.Parent = pipRow

local tmpPips: { { Grad: UIGradient, Lbl: TextLabel } } = {}
for i = 1, 5 do
	local pf = K.card(pipRow, "Pip_" .. tostring(i), 0, 0, 60, 38, 9, DARK_OWNED); pf.ZIndex = 29
	local pg = pf:FindFirstChildOfClass("UIGradient") :: UIGradient
	local pl = K.text(pf, "Lbl", "LV " .. tostring(i), 0, 0, 0, 0, 15, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
	tmpPips[i] = { Grad = pg, Lbl = pl }
end

local tmpCompareRow = K.frame(tabPages[4], "CompareRow", 0, 0, 0, 118, K.WHITE, { Size = UDim2.new(1, 0, 0, 118), BackgroundTransparency = 1, LayoutOrder = 3, ZIndex = 28 })
local tmpCompareLayout = Instance.new("UIListLayout")
tmpCompareLayout.FillDirection = Enum.FillDirection.Horizontal
tmpCompareLayout.Padding = UDim.new(0, 10)
tmpCompareLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
tmpCompareLayout.Parent = tmpCompareRow

local dmgBox = K.card(tmpCompareRow, "DmgBox", 0, 0, 0, 114, 14, CRIMSON); dmgBox.Size = UDim2.new(0.5, -5, 0, 114); dmgBox.ZIndex = 29
K.text(dmgBox, "Hdr", "WALL DAMAGE", 0, 10, 0, 22, 14, { Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 30 })
local tmpDmgVal = K.text(dmgBox, "Val", "+0% → +8%", 0, 38, 0, 40, 24, { Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
K.text(dmgBox, "Cap", "Max Lv.5: +40%", 0, 84, 0, 20, 13, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("F0F6FF"), ZIndex = 30 })

local cashBox = K.card(tmpCompareRow, "CashBox", 0, 0, 0, 114, 14, { "62E87E", "30C454", "1C943A" }); cashBox.Size = UDim2.new(0.5, -5, 0, 114); cashBox.ZIndex = 29
K.text(cashBox, "Hdr", "CASH REWARD", 0, 10, 0, 22, 14, { Size = UDim2.new(1, 0, 0, 22), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 30 })
local tmpCashVal = K.text(cashBox, "Val", "+0% → +5%", 0, 38, 0, 40, 24, { Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
K.text(cashBox, "Cap", "Max Lv.5: +25%", 0, 84, 0, 20, 13, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("F0F6FF"), ZIndex = 30 })

local tmpCtaBtn = K.button(tabPages[4], "TemperBuyBtn", "TEMPER TO LV. 1 — $50K", 0, 0, 0, 56, K.LIME, 20, { Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 4, ZIndex = 30 })
local tmpCtaGrad = tmpCtaBtn:FindFirstChild("FaceGrad") :: UIGradient
local tmpCtaLbl = tmpCtaBtn:FindFirstChild("Label") :: TextLabel
tmpCtaBtn.Activated:Connect(function() bounceBtn(tmpCtaBtn); PurchaseUpgrade:FireServer("ForgeTempering") end)

-- === 7. RESPONSIVE WORLD TRAVEL WINDOW (2-Column Desktop / 1-Column Scrolling Phone Portrait) ===
local worldRoot = K.frame(stage, "Window_WorldTravel", 0, 0, 740, 490, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local worldFitScale = K.new("UIScale", worldRoot, { Name = "WorldFit" }) :: UIScale
local worldBody = K.frame(worldRoot, "Body", 0, 0, 0, 0, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 25,
})
local worldPopScale = K.new("UIScale", worldBody, { Name = "Pop" }) :: UIScale

local worldBack = K.card(worldBody, "Back", 0, 0, 0, 0, 24, EMERALD, 90); worldBack.Size = UDim2.fromScale(1, 1); worldBack.ZIndex = 25
local worldTitleLbl = K.text(worldBody, "Title", "WORLD TRAVEL", 16, 8, 250, 44, 32, { ZIndex = 28 }, { shadow = true })
local worldTotalWinsLbl = K.text(worldBody, "TotalWinsInfo", "TotalWins: 0", 0, 14, 0, 28, 16, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 14), Size = UDim2.fromOffset(200, 28),
	TextColor3 = K.rgb("FFE256"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local worldCloseBtn = K.button(worldBody, "CloseButton", "X", 0, 6, 50, 50, K.RED, 26, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Rotation = 6, ZIndex = 30,
})

local worldPanel = K.card(worldBody, "Panel", 12, 60, 0, 0, 20, K.NAVY); worldPanel.Size = UDim2.new(1, -24, 1, -72); worldPanel.ZIndex = 26
local worldScroll = makeScrollBody(worldPanel, "WorldScroll", 12, 12, 0, 0)
K.new("UIPadding", worldScroll, { PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 6) })
local worldCardsLayout = Instance.new("UIListLayout")
worldCardsLayout.FillDirection = Enum.FillDirection.Horizontal
worldCardsLayout.Padding = UDim.new(0, 12)
worldCardsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
worldCardsLayout.Parent = worldScroll

type WorldCardRef = {
	Root: Frame,
	StatusLbl: TextLabel,
	ReqLbl: TextLabel,
	TravelBtn: TextButton,
	TravelGrad: UIGradient,
	TravelLbl: TextLabel,
}
local worldCards: { [number]: WorldCardRef } = {}

local function buildWorldCard(worldId: number, numText: string, title: string, perks: string, desc: string, hexes: { string })
	local wc = K.card(worldScroll, "Card_World_" .. tostring(worldId), 0, 0, 324, 344, 18, hexes)
	wc.Size = UDim2.new(0.5, -8, 0, 344)
	wc.LayoutOrder = worldId
	wc.ZIndex = 27

	local preview = K.frame(wc, "Preview", 12, 12, 0, 104, K.INK, { Size = UDim2.new(1, -24, 0, 104), BackgroundTransparency = 0.34, ZIndex = 28 })
	K.corner(preview, 12); K.stroke(preview, 2.5)
	K.text(preview, "Num", numText, 0, 8, 0, 20, 14, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFE256"), ZIndex = 29 })
	K.text(preview, "Title", title, 0, 30, 0, 32, 24, { Size = UDim2.new(1, 0, 0, 32), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })
	local stChip = K.chip(preview, "Status", "UNLOCKED", 0, 68, 146, 26, K.NAVY, 13, 0)
	stChip.AnchorPoint = Vector2.new(0.5, 0); stChip.Position = UDim2.new(0.5, 0, 0, 68); stChip.ZIndex = 29
	local stLbl = stChip:FindFirstChild("Label") :: TextLabel

	K.text(wc, "Perks", perks, 12, 126, 0, 24, 16, { Size = UDim2.new(1, -24, 0, 24), TextColor3 = K.rgb("FFE46B"), ZIndex = 28 })
	K.text(wc, "Desc", desc, 12, 152, 0, 44, 14, { Size = UDim2.new(1, -24, 0, 44), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = K.rgb("F0F6FF"), ZIndex = 28 })
	local reqLbl = K.text(wc, "Req", "", 12, 202, 0, 44, 14, { Size = UDim2.new(1, -24, 0, 44), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 28 })

	local tBtn = K.button(wc, "TravelBtn", "TRAVEL", 12, 0, 0, 52, K.LIME, 19, {
		AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -12), Size = UDim2.new(1, -24, 0, 52), ZIndex = 29,
	})
	local tGrad = tBtn:FindFirstChild("FaceGrad") :: UIGradient
	local tLbl = tBtn:FindFirstChild("Label") :: TextLabel
	tBtn.Activated:Connect(function() bounceBtn(tBtn); RequestWorldTravel:FireServer(worldId) end)

	worldCards[worldId] = { Root = wc, StatusLbl = stLbl, ReqLbl = reqLbl, TravelBtn = tBtn, TravelGrad = tGrad, TravelLbl = tLbl }
end

buildWorldCard(1, "WORLD 1", "Meadow Plaza", "+1 Base STR · 5 Stud Walls", "Starter training plaza & 5 breakable stud walls.", { "62E87E", "30C454", "1C943A" })
buildWorldCard(2, "WORLD 2", "Volcanic Foundry", "+5 Base STR · 5 Volcanic Walls", "Lv6-10 upgrades, Equipment & Forge Tempering.", LAVA)

-- === 8. RESPONSIVE REBIRTH WINDOW, CONFIRMATION & SUCCESS DIALOGS ===
local rebRoot = K.frame(stage, "Window_Rebirth", 0, 0, 680, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local rebFitScale = K.new("UIScale", rebRoot, { Name = "RebFit" }) :: UIScale
local rebBody = K.frame(rebRoot, "Body", 0, 0, 0, 0, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 25,
})
local rebPopScale = K.new("UIScale", rebBody, { Name = "Pop" }) :: UIScale

local rebBack = K.card(rebBody, "Back", 0, 0, 0, 0, 24, K.GOLD, 90); rebBack.Size = UDim2.fromScale(1, 1); rebBack.ZIndex = 25
K.text(rebBody, "Title", "REBIRTH", 16, 8, 220, 44, 34, { ZIndex = 28 }, { shadow = true })
local rebCountLbl = K.text(rebBody, "RebirthCount", "Rebirths: 0", 0, 14, 0, 28, 17, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 14), Size = UDim2.fromOffset(180, 28),
	TextColor3 = K.WHITE, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local rebCloseBtn = K.button(rebBody, "CloseButton", "X", 0, 6, 50, 50, K.RED, 26, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Rotation = 6, ZIndex = 30,
})

local rebPanel = K.card(rebBody, "Panel", 12, 60, 0, 0, 20, K.NAVY); rebPanel.Size = UDim2.new(1, -24, 1, -72); rebPanel.ZIndex = 26
local rebScroll = makeScrollBody(rebPanel, "RebirthScroll", 12, 10, 0, 0)
K.new("UIPadding", rebScroll, { PaddingBottom = UDim.new(0, 10), PaddingRight = UDim.new(0, 6) })
K.new("UIListLayout", rebScroll, { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })

local boostRow = K.frame(rebScroll, "BoostRow", 0, 0, 0, 78, K.WHITE, { Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 27 })
local curBoostCard = K.card(boostRow, "CurrentBoostCard", 0, 0, 0, 78, 14, K.GREY); curBoostCard.Size = UDim2.new(0.45, 0, 1, 0); curBoostCard.ZIndex = 28
K.text(curBoostCard, "Hdr", "CURRENT", 0, 6, 0, 20, 13, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("EEF4FF"), ZIndex = 29 })
local curBoostVal = K.text(curBoostCard, "Val", "1.00x", 0, 28, 0, 40, 30, { Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })
K.text(boostRow, "Arrow", "→", 0, 0, 0, 0, 30, { Position = UDim2.fromScale(0.45, 0), Size = UDim2.fromScale(0.10, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 28 })
local nextBoostCard = K.card(boostRow, "NextBoostCard", 0, 0, 0, 78, 14, VIOLET); nextBoostCard.Position = UDim2.fromScale(0.55, 0); nextBoostCard.Size = UDim2.new(0.45, 0, 1, 0); nextBoostCard.ZIndex = 28
local nextBoostHdr = K.text(nextBoostCard, "Hdr", "NEXT (#1)", 0, 6, 0, 20, 13, { Size = UDim2.new(1, 0, 0, 20), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 29 })
local nextBoostVal = K.text(nextBoostCard, "Val", "1.65x", 0, 28, 0, 40, 30, { Size = UDim2.new(1, 0, 0, 40), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })

local reqRow = K.frame(rebScroll, "ReqRow", 0, 0, 0, 44, K.WHITE, { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, LayoutOrder = 2, ZIndex = 27 })
local reqStrCard = K.card(reqRow, "ReqStrength", 0, 0, 0, 44, 12, { "A866FF", "8042E8", "5C2AB8" }); reqStrCard.Size = UDim2.new(0.5, -5, 1, 0); reqStrCard.ZIndex = 28
local reqStrLbl = K.text(reqStrCard, "Val", "STR: 0 / 5,000", 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })
local reqWinsCard = K.card(reqRow, "ReqWins", 0, 0, 0, 44, 12, K.GOLD); reqWinsCard.Position = UDim2.new(0.5, 5, 0, 0); reqWinsCard.Size = UDim2.new(0.5, -5, 1, 0); reqWinsCard.ZIndex = 28
local reqWinsLbl = K.text(reqWinsCard, "Val", "WINS: 0 / 200", 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 29 })

local infoRow = K.frame(rebScroll, "InfoRow", 0, 0, 0, 152, K.WHITE, { Size = UDim2.new(1, 0, 0, 152), BackgroundTransparency = 1, LayoutOrder = 3, ZIndex = 27 })
local infoRowLayout = Instance.new("UIListLayout")
infoRowLayout.FillDirection = Enum.FillDirection.Horizontal
infoRowLayout.Padding = UDim.new(0, 10)
infoRowLayout.Parent = infoRow

local resetBox = K.card(infoRow, "ResetBox", 0, 0, 0, 148, 14, { "4A1D2B", "361520", "240D15" }); resetBox.Size = UDim2.new(0.5, -5, 0, 148); resetBox.ZIndex = 28
K.text(resetBox, "Hdr", "RESETS ON REBIRTH", 10, 8, 0, 22, 15, { Size = UDim2.new(1, -20, 0, 22), TextColor3 = K.rgb("FF9AA4"), ZIndex = 29 })
K.text(resetBox, "Body", "• Strength & Cash\n• Gloves, Multiplier & Equip\n• Arm returns to Tier 1\n• Auto-Train switches OFF", 10, 34, 0, 106, 14, { Size = UDim2.new(1, -20, 0, 106), TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextColor3 = K.rgb("F0F6FF"), ZIndex = 29 })

local keepBox = K.card(infoRow, "KeepBox", 0, 0, 0, 148, 14, { "1A3E2E", "143023", "0E2219" }); keepBox.Size = UDim2.new(0.5, -5, 0, 148); keepBox.ZIndex = 28
K.text(keepBox, "Hdr", "KEPT FOREVER", 10, 8, 0, 22, 15, { Size = UDim2.new(1, -20, 0, 22), TextColor3 = K.rgb("A8EE24"), ZIndex = 29 })
local keepBodyLbl = K.text(keepBox, "Body", "• Permanent 1.65x Boost\n• Forge Tempering Levels\n• TotalWins & Remaining Wins\n• Auto-Train & Unlocked Worlds", 10, 34, 0, 106, 14, { Size = UDim2.new(1, -20, 0, 106), TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, TextColor3 = K.rgb("F0F6FF"), ZIndex = 29 })

local rebCtaBtn = K.button(rebScroll, "RebirthNowBtn", "REBIRTH NOW!", 0, 0, 0, 56, K.LIME, 22, { Size = UDim2.new(1, 0, 0, 56), LayoutOrder = 4, ZIndex = 29 })
local rebCtaGrad = rebCtaBtn:FindFirstChild("FaceGrad") :: UIGradient
local rebCtaLbl = rebCtaBtn:FindFirstChild("Label") :: TextLabel

local confRoot = K.frame(stage, "Window_RebirthConfirm", 0, 0, 440, 310, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 35,
})
local confFitScale = K.new("UIScale", confRoot, { Name = "ConfFit" }) :: UIScale
local confBack = K.card(confRoot, "Back", 0, 0, 0, 0, 22, K.RED); confBack.Size = UDim2.fromScale(1, 1); confBack.ZIndex = 35
K.text(confBack, "Title", "CONFIRM REBIRTH?", 0, 12, 0, 38, 28, { Size = UDim2.new(1, 0, 0, 38), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 36 }, { shadow = true })
local confInner = K.card(confBack, "Panel", 14, 58, 0, 174, 16, K.NAVY); confInner.Size = UDim2.new(1, -28, 0, 174); confInner.ZIndex = 36
local confBodyLbl = K.text(confInner, "Body", "", 12, 10, 0, 0, 16, { Size = UDim2.new(1, -24, 1, -20), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Center, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 37 })
local confCancelBtn = K.button(confBack, "CancelBtn", "CANCEL", 14, 0, 0, 52, K.GREY, 20, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.new(0.46, 0, 0, 52), ZIndex = 37 })
local confYesBtn = K.button(confBack, "ConfirmBtn", "CONFIRM!", 0, 0, 0, 52, K.LIME, 20, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -14), Size = UDim2.new(0.48, 0, 0, 52), ZIndex = 37 })

local sucRoot = K.frame(stage, "Window_RebirthSuccess", 0, 0, 440, 310, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false, ZIndex = 38,
})
local sucFitScale = K.new("UIScale", sucRoot, { Name = "SucFit" }) :: UIScale
local sucBack = K.card(sucRoot, "Back", 0, 0, 0, 0, 22, VIOLET); sucBack.Size = UDim2.fromScale(1, 1); sucBack.ZIndex = 38
local sucTitleLbl = K.text(sucBack, "Title", "REBIRTH #1 COMPLETE!", 0, 18, 0, 38, 26, { Size = UDim2.new(1, 0, 0, 38), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("FFF08A"), ZIndex = 39 }, { shadow = true })
local sucMultLbl = K.text(sucBack, "HeroMult", "1.65x", 0, 74, 0, 88, 68, { Size = UDim2.new(1, 0, 0, 88), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 39 }, { shadow = true })
K.text(sucBack, "Sub", "Permanent Strength Boost Active!", 0, 174, 0, 28, 18, { Size = UDim2.new(1, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = K.rgb("E4FF5C"), ZIndex = 39 })
local sucOkBtn = K.button(sucBack, "AwesomeBtn", "AWESOME!", 0, 0, 240, 54, K.LIME, 22, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), ZIndex = 39 })

-- === 8B. PHASE 6B RESPONSIVE RETENTION WINDOW (Quests / Achievements / Daily Rewards) ===
local retRoot = K.frame(stage, "Window_Retention", 0, 0, 740, 520, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	BackgroundTransparency = 1, Visible = false, ZIndex = 25,
})
local retFitScale = K.new("UIScale", retRoot, { Name = "RetFit" }) :: UIScale
local retBody = K.frame(retRoot, "Body", 0, 0, 0, 0, K.WHITE, {
	AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 25,
})
local retPopScale = K.new("UIScale", retBody, { Name = "Pop" }) :: UIScale

local retBack = K.card(retBody, "Back", 0, 0, 0, 0, 24, VIOLET, 90)
retBack.Size = UDim2.fromScale(1, 1); retBack.ZIndex = 25
local retBackGrad = retBack:FindFirstChildOfClass("UIGradient") :: UIGradient

local retTitleLbl = K.text(retBody, "Title", "REWARDS", 16, 8, 220, 44, 34, { ZIndex = 28 }, { shadow = true })
local retSubLbl = K.text(retBody, "SubInfo", "Quests · Achievements · Daily", 0, 14, 0, 28, 16, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -68, 0, 14), Size = UDim2.fromOffset(250, 28),
	TextColor3 = K.rgb("FFE256"), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 28,
})
local retCloseBtn = K.button(retBody, "CloseButton", "X", 0, 6, 50, 50, K.RED, 26, {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6), Rotation = 6, ZIndex = 30,
})

local retPanel = K.card(retBody, "Panel", 12, 60, 0, 0, 20, K.NAVY)
retPanel.Size = UDim2.new(1, -24, 1, -72); retPanel.ZIndex = 26

local retTabNames = { "Quests", "Achieve", "Daily" }
local retTabThemes: { { string } } = {
	{ "68C6FF", "2B8DF0", "1752B5" },
	VIOLET,
	K.GOLD,
}
local retTabRail = K.card(retPanel, "TabRail", 10, 10, 0, 46, 12, { "1B384A", "122836", "0B1B26" })
retTabRail.Size = UDim2.new(1, -20, 0, 46); retTabRail.ZIndex = 27
local retTabPill = K.card(retTabRail, "ActiveTabPill", 4, 4, 0, 38, 9, K.LIME)
retTabPill.Size = UDim2.new(1 / 3, -6, 0, 38)
retTabPill.Position = UDim2.new(0, 4, 0, 4)
retTabPill.ZIndex = 28
K.gloss(retTabPill, 9, 0.55, 0.48)

local retScroll = makeScrollBody(retPanel, "RetScroll", 10, 64, 0, 0)
K.new("UIPadding", retScroll, { PaddingBottom = UDim.new(0, 12), PaddingRight = UDim.new(0, 6) })

local retTabLabels: { TextLabel } = {}
local retTabPages: { Frame } = {}

local function selectRetTab(idx: number)
	for i, pg in ipairs(retTabPages) do
		pg.Visible = (i == idx)
		retTabLabels[i].TextColor3 = if i == idx then K.WHITE else K.rgb("C8D8EE")
	end
	setGradHexes(retBackGrad, retTabThemes[idx])
	retScroll.CanvasPosition = Vector2.new(0, 0)
	local targetPos = UDim2.new((idx - 1) / 3, 4, 0, 4)
	if GuiService.ReducedMotionEnabled then
		retTabPill.Position = targetPos
	else
		TweenService:Create(retTabPill, Motion.TabSlide, { Position = targetPos }):Play()
	end
end

for i, tName in ipairs(retTabNames) do
	local tb = K.new("TextButton", retTabRail, {
		Name = "RetTab_" .. tName, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.new((i - 1) / 3, 2, 0, 4), Size = UDim2.new(1 / 3, -4, 0, 38), ZIndex = 29,
	}) :: TextButton
	local lbl = K.text(tb, "Label", tName, 0, 0, 0, 0, 16, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 30 })
	retTabLabels[i] = lbl
	local pg = K.frame(retScroll, "RetPage_" .. tName, 0, 0, 0, 0, K.WHITE, {
		Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1, Visible = (i == 1), ZIndex = 27,
	})
	K.new("UIListLayout", pg, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	retTabPages[i] = pg
	tb.Activated:Connect(function() selectRetTab(i) end)
end
retTabLabels[1].TextColor3 = K.WHITE

type RetCardRef = {
	Root: Frame,
	TitleLbl: TextLabel,
	DescLbl: TextLabel,
	ProgFill: Frame?,
	ProgLbl: TextLabel,
	RewardLbl: TextLabel,
	ActionBtn: TextButton,
	ActionGrad: UIGradient,
	ActionLbl: TextLabel,
}

local function formatRewardPair(cash: number, wins: number): string
	local parts = {}
	if cash and cash > 0 then table.insert(parts, "+$" .. GameConfig.FormatNumber(cash)) end
	if wins and wins > 0 then table.insert(parts, "+" .. GameConfig.FormatNumber(wins) .. " Win" .. (if wins == 1 then "" else "s")) end
	return table.concat(parts, "  ")
end

local allRetCards: { RetCardRef } = {}

local function createRetCard(parent: Instance, name: string, title: string, desc: string, rewardText: string, hexes: { string }, order: number, hasBar: boolean, onClick: () -> ()): RetCardRef
	local card = K.card(parent, name, 0, 0, 0, 96, 14, hexes)
	card.Size = UDim2.new(1, 0, 0, 96)
	card.LayoutOrder = order
	card.ZIndex = 28

	local titleLbl = K.text(card, "Title", title, 12, 8, 0, 22, 18, { Size = UDim2.new(1, -148, 0, 22), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 29 })
	local descLbl = K.text(card, "Desc", desc, 12, 31, 0, 18, 13, { Size = UDim2.new(1, -148, 0, 18), TextColor3 = K.rgb("EEF4FF"), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 29 })

	local progFill: Frame? = nil
	local progLbl: TextLabel
	if hasBar then
		local pBg = K.frame(card, "ProgBg", 12, 53, 0, 18, K.rgb("12162A"), { Size = UDim2.new(1, -156, 0, 18), ZIndex = 29 })
		K.corner(pBg, 7); K.stroke(pBg, 2)
		local pf = K.frame(pBg, "Fill", 0, 0, 0, 0, K.WHITE, { Size = UDim2.fromScale(0, 1), ZIndex = 30 })
		K.corner(pf, 6); K.grad(pf, K.LIME)
		progFill = pf
		progLbl = K.text(pBg, "ProgTxt", "0 / 1", 0, 0, 0, 0, 12, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 31 })
	else
		progLbl = K.text(card, "ProgTxt", "", 12, 52, 0, 18, 13, { Size = UDim2.new(1, -148, 0, 18), TextColor3 = K.rgb("A8EE24"), ZIndex = 29 })
	end

	local rewardLbl = K.text(card, "Reward", rewardText, 12, 74, 0, 18, 13, { Size = UDim2.new(1, -148, 0, 18), TextColor3 = K.rgb("FFE46B"), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 29 })

	local btn = K.button(card, "ActionBtn", "IN PROG", 0, 0, 124, 48, K.GREY, 16, {
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), ZIndex = 30,
	})
	local bGrad = btn:FindFirstChild("FaceGrad") :: UIGradient
	local bLbl = btn:FindFirstChild("Label") :: TextLabel
	btn.Activated:Connect(function() bounceBtn(btn); onClick() end)

	local ref: RetCardRef = {
		Root = card, TitleLbl = titleLbl, DescLbl = descLbl, ProgFill = progFill,
		ProgLbl = progLbl, RewardLbl = rewardLbl, ActionBtn = btn, ActionGrad = bGrad, ActionLbl = bLbl,
	}
	table.insert(allRetCards, ref)
	return ref
end

-- Tab 1: Quests (Daily + Weekly)
local dailyHdr = K.chip(retTabPages[1], "DailyHdr", "DAILY QUESTS · RESETS 00:00 UTC", 0, 0, 0, 30, { "2B92F5", "1862C8", "104090" }, 13, 0)
dailyHdr.Size = UDim2.new(1, 0, 0, 30); dailyHdr.LayoutOrder = 1; dailyHdr.ZIndex = 28

local questCards: { [string]: RetCardRef } = {}
local qOrder = 2
for _, q in ipairs(QuestConfig.Daily) do
	questCards[q.Id] = createRetCard(retTabPages[1], "Q_" .. q.Id, q.Title, q.Description, "Reward: " .. formatRewardPair(q.RewardCash, q.RewardWins), { "3A5E9E", "284478", "1C3058" }, qOrder, true, function()
		ClaimRetentionReward:FireServer({ Kind = "Quest", Id = q.Id })
	end)
	qOrder += 1
end

local weeklyHdr = K.chip(retTabPages[1], "WeeklyHdr", "WEEKLY QUESTS · RESETS MON UTC", 0, 0, 0, 30, VIOLET, 13, 0)
weeklyHdr.Size = UDim2.new(1, 0, 0, 30); weeklyHdr.LayoutOrder = qOrder; weeklyHdr.ZIndex = 28
qOrder += 1
for _, q in ipairs(QuestConfig.Weekly) do
	questCards[q.Id] = createRetCard(retTabPages[1], "Q_" .. q.Id, q.Title, q.Description, "Reward: " .. formatRewardPair(q.RewardCash, q.RewardWins), { "583896", "402672", "2C1852" }, qOrder, true, function()
		ClaimRetentionReward:FireServer({ Kind = "Quest", Id = q.Id })
	end)
	qOrder += 1
end

-- Tab 2: Permanent Achievements
local achHdr = K.chip(retTabPages[2], "AchHdr", "PERMANENT ACHIEVEMENTS · SURVIVES REBIRTH", 0, 0, 0, 30, K.GOLD, 13, 0)
achHdr.Size = UDim2.new(1, 0, 0, 30); achHdr.LayoutOrder = 1; achHdr.ZIndex = 28
local achCards: { [string]: RetCardRef } = {}
for idx, a in ipairs(AchievementConfig.List) do
	local titleWithCat = "[" .. a.Category .. "] " .. a.Title
	achCards[a.Id] = createRetCard(retTabPages[2], "A_" .. a.Id, titleWithCat, a.Description, "Reward: " .. formatRewardPair(a.RewardCash, a.RewardWins), { "3B3266", "2B244E", "1D1838" }, idx + 1, true, function()
		ClaimRetentionReward:FireServer({ Kind = "Achievement", Id = a.Id })
	end)
end

-- Tab 3: 7-Day Daily Login Rewards
local dailyRewHdr = K.chip(retTabPages[3], "DailyRewHdr", "7-DAY LOGIN REWARDS · NO STREAK LOSS!", 0, 0, 0, 30, EMERALD, 13, 0)
dailyRewHdr.Size = UDim2.new(1, 0, 0, 30); dailyRewHdr.LayoutOrder = 1; dailyRewHdr.ZIndex = 28
local dailyCards: { [number]: RetCardRef } = {}
for _, dDef in ipairs(DailyRewardConfig.Days) do
	local hexes = if dDef.IsGrandPrize then K.GOLD else { "2A586E", "1E4256", "143040" }
	local subDesc = if dDef.IsGrandPrize then "GRAND PRIZE! Resets to Day 1 after claiming." else "Server UTC daily login reward."
	dailyCards[dDef.Day] = createRetCard(retTabPages[3], "Daily_" .. tostring(dDef.Day), dDef.Title, subDesc, "Reward: " .. formatRewardPair(dDef.RewardCash, dDef.RewardWins), hexes, dDef.Day + 1, false, function()
		ClaimRetentionReward:FireServer({ Kind = "Daily" })
	end)
end

-- === 9. SINGLE-WINDOW COORDINATOR ===
local activeWindow: string? = nil
local function closeAllWindows()
	activeWindow = nil
	dim.Visible = false
	winRoot.Visible = false
	worldRoot.Visible = false
	rebRoot.Visible = false
	confRoot.Visible = false
	sucRoot.Visible = false
	retRoot.Visible = false
end

local function openWindow(key: string)
	if activeWindow == key then closeAllWindows(); return end
	closeAllWindows()
	activeWindow = key
	dim.Visible = true
	local targetRoot, popSc
	if key == "Upgrades" then targetRoot, popSc = winRoot, winPopScale
	elseif key == "Worlds" then targetRoot, popSc = worldRoot, worldPopScale
	elseif key == "Rebirth" then targetRoot, popSc = rebRoot, rebPopScale
	elseif key == "Rewards" then targetRoot, popSc = retRoot, retPopScale
	end
	if targetRoot and popSc then
		targetRoot.Visible = true
		if GuiService.ReducedMotionEnabled then
			popSc.Scale = 1
		else
			popSc.Scale = 0.84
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
rewardsBtn.Activated:Connect(function() bounceBtn(rewardsBtn); openWindow("Rewards") end)
retCloseBtn.Activated:Connect(function() bounceBtn(retCloseBtn); closeAllWindows() end)

UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.Escape and activeWindow ~= nil then closeAllWindows() end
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
	confBodyLbl.Text = string.format("Spend %s Wins and reset Strength, Cash, Gloves, Multiplier & Equipment?\n\nYou permanently unlock %.2fx Strength Boost and keep Forge Tempering, TotalWins, Remaining Wins, Auto-Train & Worlds!", GameConfig.FormatNumber(reqWins), nextMult)
	rebRoot.Visible = false
	confRoot.Visible = true
end)
confCancelBtn.Activated:Connect(function() bounceBtn(confCancelBtn); confRoot.Visible = false; rebRoot.Visible = true end)
confYesBtn.Activated:Connect(function() bounceBtn(confYesBtn); confRoot.Visible = false; RequestRebirth:FireServer() end)
sucOkBtn.Activated:Connect(function() bounceBtn(sucOkBtn); closeAllWindows() end)

-- === 10. TRUE MULTI-DEVICE RESPONSIVE ENGINE (PhonePortrait / PhoneLandscape / Tablet / Desktop) ===
local currentFamily = "Desktop"
local refreshAll: () -> ()

local function applyRowCardDensity(compact: boolean)
	for _, rc in ipairs(allUpgradeRowCards) do
		if compact then
			rc.Root.Size = UDim2.new(1, 0, 0, 114)
			rc.IconBox.Visible = false
			rc.NameLbl.Position = UDim2.fromOffset(10, 8)
			rc.NameLbl.Size = UDim2.new(1, -112, 0, 24)
			rc.NameLbl.TextSize = 18
			rc.LevelChip.Position = UDim2.new(1, -102, 0, 8)
			rc.DescLbl.Position = UDim2.fromOffset(10, 34)
			rc.DescLbl.Size = UDim2.new(1, -138, 0, 20)
			rc.BonusLbl.Position = UDim2.fromOffset(10, 56)
			rc.BonusLbl.Size = UDim2.new(1, -138, 0, 48)
			rc.BuyBtn.Size = UDim2.fromOffset(118, 48)
			rc.BuyBtn.Position = UDim2.new(1, -10, 1, -10)
			rc.BuyBtn.AnchorPoint = Vector2.new(1, 1)
			rc.BuyLabel.TextSize = 17
		else
			rc.Root.Size = UDim2.new(1, 0, 0, 104)
			rc.IconBox.Visible = true
			rc.NameLbl.Position = UDim2.fromOffset(86, 8)
			rc.NameLbl.Size = UDim2.fromOffset(220, 26)
			rc.NameLbl.TextSize = 20
			rc.LevelChip.Position = UDim2.fromOffset(308, 9)
			rc.DescLbl.Position = UDim2.fromOffset(86, 36)
			rc.DescLbl.Size = UDim2.new(1, -242, 0, 22)
			rc.BonusLbl.Position = UDim2.fromOffset(86, 62)
			rc.BonusLbl.Size = UDim2.new(1, -242, 0, 32)
			rc.BuyBtn.Size = UDim2.fromOffset(136, 52)
			rc.BuyBtn.Position = UDim2.new(1, -10, 0.5, 0)
			rc.BuyBtn.AnchorPoint = Vector2.new(1, 0.5)
			rc.BuyLabel.TextSize = 19
		end
	end
end

local function updateResponsiveLayout()
	local cam = workspace.CurrentCamera
	local qaOverride = gui:GetAttribute("QATestViewport")
	local vp: Vector2
	if typeof(qaOverride) == "Vector2" and qaOverride.X > 100 and qaOverride.Y > 100 then
		vp = qaOverride
		stage.Size = UDim2.fromOffset(vp.X, vp.Y)
		stage.BackgroundTransparency = 0.85
		stage.BackgroundColor3 = K.rgb("0A1020")
		local stStroke = stage:FindFirstChild("QAFrameStroke") :: UIStroke?
		if not stStroke then
			stStroke = K.stroke(stage, 3, K.rgb("A8EE24"))
			stStroke.Name = "QAFrameStroke"
		end
	else
		if not cam then return end
		vp = cam.ViewportSize
		stage.Size = UDim2.fromScale(1, 1)
		stage.BackgroundTransparency = 1
		local stStroke = stage:FindFirstChild("QAFrameStroke")
		if stStroke then stStroke:Destroy() end
	end

	local isPortrait = vp.X < vp.Y
	local isPhoneLand = (not isPortrait) and (vp.Y <= 500)
	local isTablet = (not isPortrait) and (vp.Y > 500) and (vp.X <= 1150)
	local isQA = typeof(qaOverride) == "Vector2"

	local scale = 1.0
	if isPortrait then
		currentFamily = "PhonePortrait"
		scale = math.clamp(vp.X / 390, 0.88, 1.08)

		-- 1. Top Compact Header
		evoContainer.Size = UDim2.fromOffset(366, 78)
		evoContainer.Position = UDim2.new(0.5, 0, 0, 8)
		evoSub.Visible = true

		-- 2. Horizontal 3-Stat Bar right under header (clears center + bottom-left joystick!)
		statsLayout.FillDirection = Enum.FillDirection.Horizontal
		statsLayout.Padding = UDim.new(0, 6)
		statsStack.AnchorPoint = Vector2.new(0.5, 0)
		statsStack.Position = UDim2.new(0.5, 0, 0, 92)
		statsStack.Size = UDim2.fromOffset(366, 46)
		for _, sp in ipairs(statPills) do
			sp.Root.Size = UDim2.fromOffset(118, 46)
			sp.IconBox.Size = UDim2.fromOffset(30, 30); sp.IconBox.Position = UDim2.fromOffset(6, 8)
			sp.TitleLbl.Position = UDim2.fromOffset(42, 4); sp.TitleLbl.Size = UDim2.fromOffset(72, 14); sp.TitleLbl.TextSize = 12
			sp.ValLbl.Position = UDim2.fromOffset(42, 18); sp.ValLbl.Size = UDim2.fromOffset(72, 24); sp.ValLbl.TextSize = 17
		end

		-- 3. Right-Edge Mini-Dock (above bottom-right Jump zone!)
		actionDock.AnchorPoint = Vector2.new(1, 0)
		actionDock.Position = UDim2.new(1, -12, 0, 148)
		actionDock.Size = UDim2.fromOffset(116, 254)
		actionGrid.CellSize = UDim2.fromOffset(116, 46)
		actionGrid.CellPadding = UDim2.fromOffset(0, 6)
		for _, b in ipairs(actionButtons) do
			local l = b:FindFirstChild("Label") :: TextLabel?
			if l then l.TextSize = 14 end
		end

		-- 4. Punch Button explicitly ABOVE bottom-right Jump button!
		punchBtn.Size = UDim2.fromOffset(120, 54)
		punchBtn.Position = UDim2.new(1, -14, 1, -162)
		punchBtn.Visible = UserInputService.TouchEnabled or isQA
		banner.Size = UDim2.fromOffset(366, 42); banner.Position = UDim2.new(0.5, 0, 0, 146)

		-- 5. Dedicated Portrait Scrolling Windows (near 1.0 scale, readable text >= 14px, taps >= 48px!)
		winRoot.Size = UDim2.fromOffset(368, 560)
		worldRoot.Size = UDim2.fromOffset(368, 560)
		rebRoot.Size = UDim2.fromOffset(368, 560)
		retRoot.Size = UDim2.fromOffset(368, 560)
		confRoot.Size = UDim2.fromOffset(356, 300)
		sucRoot.Size = UDim2.fromOffset(356, 300)
		applyRowCardDensity(true)
		worldCardsLayout.FillDirection = Enum.FillDirection.Vertical
		for _, wc in pairs(worldCards) do wc.Root.Size = UDim2.new(1, 0, 0, 268) end
		infoRowLayout.FillDirection = Enum.FillDirection.Vertical
		infoRow.Size = UDim2.new(1, 0, 0, 276)
		resetBox.Size = UDim2.new(1, 0, 0, 132); keepBox.Size = UDim2.new(1, 0, 0, 132)
		tmpCompareLayout.FillDirection = Enum.FillDirection.Vertical
		tmpCompareRow.Size = UDim2.new(1, 0, 0, 206)
		dmgBox.Size = UDim2.new(1, 0, 0, 98); cashBox.Size = UDim2.new(1, 0, 0, 98)

	elseif isPhoneLand then
		currentFamily = "PhoneLandscape"
		scale = math.clamp(vp.Y / 390, 0.85, 1.05)

		-- 1. Compact Center Header (no 3rd line so gameplay view stays wide open!)
		evoContainer.Size = UDim2.fromOffset(300, 62)
		evoContainer.Position = UDim2.new(0.5, 0, 0, 6)
		evoSub.Visible = false

		-- 2. Top-Left Horizontal 3-Stat Strip (clears bottom-left thumbstick 100%!)
		statsLayout.FillDirection = Enum.FillDirection.Horizontal
		statsLayout.Padding = UDim.new(0, 5)
		statsStack.AnchorPoint = Vector2.new(0, 0)
		statsStack.Position = UDim2.new(0, 10, 0, 6)
		statsStack.Size = UDim2.fromOffset(252, 42)
		for _, sp in ipairs(statPills) do
			sp.Root.Size = UDim2.fromOffset(80, 42)
			sp.IconBox.Size = UDim2.fromOffset(22, 22); sp.IconBox.Position = UDim2.fromOffset(4, 10)
			sp.TitleLbl.Position = UDim2.fromOffset(29, 3); sp.TitleLbl.Size = UDim2.fromOffset(48, 13); sp.TitleLbl.TextSize = 11
			sp.ValLbl.Position = UDim2.fromOffset(29, 16); sp.ValLbl.Size = UDim2.fromOffset(48, 22); sp.ValLbl.TextSize = 15
		end

		-- 3. Top-Right 2x2 Compact Action Grid (clears bottom-right jump button 100%!)
		actionDock.AnchorPoint = Vector2.new(1, 0)
		actionDock.Position = UDim2.new(1, -10, 0, 6)
		actionDock.Size = UDim2.fromOffset(196, 144)
		actionGrid.CellSize = UDim2.fromOffset(94, 44)
		actionGrid.CellPadding = UDim2.fromOffset(6, 6)
		for _, b in ipairs(actionButtons) do
			local l = b:FindFirstChild("Label") :: TextLabel?
			if l then l.TextSize = 13 end
		end

		-- 4. Punch Button positioned cleanly LEFT of bottom-right Jump button!
		punchBtn.Size = UDim2.fromOffset(116, 48)
		punchBtn.Position = UDim2.new(1, -148, 1, -16)
		punchBtn.Visible = UserInputService.TouchEnabled or isQA
		banner.Size = UDim2.fromOffset(360, 38); banner.Position = UDim2.new(0.5, 0, 0, 74)

		-- 5. Landscape Scrolling Windows
		winRoot.Size = UDim2.fromOffset(660, 344)
		worldRoot.Size = UDim2.fromOffset(660, 344)
		rebRoot.Size = UDim2.fromOffset(640, 344)
		retRoot.Size = UDim2.fromOffset(660, 344)
		confRoot.Size = UDim2.fromOffset(430, 300)
		sucRoot.Size = UDim2.fromOffset(430, 300)
		applyRowCardDensity(false)
		worldCardsLayout.FillDirection = Enum.FillDirection.Horizontal
		for _, wc in pairs(worldCards) do wc.Root.Size = UDim2.new(0.5, -8, 0, 290) end
		infoRowLayout.FillDirection = Enum.FillDirection.Horizontal
		infoRow.Size = UDim2.new(1, 0, 0, 148)
		resetBox.Size = UDim2.new(0.5, -5, 0, 144); keepBox.Size = UDim2.new(0.5, -5, 0, 144)
		tmpCompareLayout.FillDirection = Enum.FillDirection.Horizontal
		tmpCompareRow.Size = UDim2.new(1, 0, 0, 114)
		dmgBox.Size = UDim2.new(0.5, -5, 0, 110); cashBox.Size = UDim2.new(0.5, -5, 0, 110)

	elseif isTablet then
		currentFamily = "Tablet"
		scale = math.clamp(math.min(vp.X / 1024, vp.Y / 768), 0.86, 1.05)

		evoContainer.Size = UDim2.fromOffset(420, 86)
		evoContainer.Position = UDim2.new(0.5, 0, 0, 10)
		evoSub.Visible = true

		statsLayout.FillDirection = Enum.FillDirection.Vertical
		statsLayout.Padding = UDim.new(0, 8)
		statsStack.AnchorPoint = Vector2.new(0, 0)
		statsStack.Position = UDim2.new(0, 14, 0, 116)
		statsStack.Size = UDim2.fromOffset(186, 174)
		for _, sp in ipairs(statPills) do
			sp.Root.Size = UDim2.fromOffset(186, 52)
			sp.IconBox.Size = UDim2.fromOffset(36, 36); sp.IconBox.Position = UDim2.fromOffset(8, 8)
			sp.TitleLbl.Position = UDim2.fromOffset(50, 4); sp.TitleLbl.Size = UDim2.fromOffset(128, 15); sp.TitleLbl.TextSize = 13
			sp.ValLbl.Position = UDim2.fromOffset(50, 20); sp.ValLbl.Size = UDim2.fromOffset(128, 26); sp.ValLbl.TextSize = 21
		end

		actionDock.AnchorPoint = Vector2.new(0, 0)
		actionDock.Position = UDim2.new(0, 14, 0, 298)
		actionDock.Size = UDim2.fromOffset(186, 262)
		actionGrid.CellSize = UDim2.fromOffset(186, 46)
		actionGrid.CellPadding = UDim2.fromOffset(0, 8)
		for _, b in ipairs(actionButtons) do
			local l = b:FindFirstChild("Label") :: TextLabel?
			if l then l.TextSize = 17 end
		end

		punchBtn.Size = UDim2.fromOffset(132, 56)
		punchBtn.Position = UDim2.new(1, -156, 1, -24)
		punchBtn.Visible = UserInputService.TouchEnabled or isQA
		banner.Size = UDim2.fromOffset(420, 44); banner.Position = UDim2.new(0.5, 0, 0, 104)

		winRoot.Size = UDim2.fromOffset(720, 510)
		worldRoot.Size = UDim2.fromOffset(720, 480)
		rebRoot.Size = UDim2.fromOffset(660, 510)
		retRoot.Size = UDim2.fromOffset(720, 510)
		confRoot.Size = UDim2.fromOffset(440, 310)
		sucRoot.Size = UDim2.fromOffset(440, 310)
		applyRowCardDensity(false)
		worldCardsLayout.FillDirection = Enum.FillDirection.Horizontal
		for _, wc in pairs(worldCards) do wc.Root.Size = UDim2.new(0.5, -8, 0, 344) end
		infoRowLayout.FillDirection = Enum.FillDirection.Horizontal
		infoRow.Size = UDim2.new(1, 0, 0, 152)
		resetBox.Size = UDim2.new(0.5, -5, 0, 148); keepBox.Size = UDim2.new(0.5, -5, 0, 148)
		tmpCompareLayout.FillDirection = Enum.FillDirection.Horizontal
		tmpCompareRow.Size = UDim2.new(1, 0, 0, 118)
		dmgBox.Size = UDim2.new(0.5, -5, 0, 114); cashBox.Size = UDim2.new(0.5, -5, 0, 114)

	else
		currentFamily = "Desktop"
		scale = math.clamp(math.min(vp.X / 1280, vp.Y / 780), 0.78, 1.10)

		evoContainer.Size = UDim2.fromOffset(468, 90)
		evoContainer.Position = UDim2.new(0.5, 0, 0, 10)
		evoSub.Visible = true

		statsLayout.FillDirection = Enum.FillDirection.Vertical
		statsLayout.Padding = UDim.new(0, 8)
		statsStack.AnchorPoint = Vector2.new(0, 0)
		statsStack.Position = UDim2.new(0, 14, 0, 140)
		statsStack.Size = UDim2.fromOffset(202, 180)
		for _, sp in ipairs(statPills) do
			sp.Root.Size = UDim2.fromOffset(202, 54)
			sp.IconBox.Size = UDim2.fromOffset(38, 38); sp.IconBox.Position = UDim2.fromOffset(8, 8)
			sp.TitleLbl.Position = UDim2.fromOffset(54, 4); sp.TitleLbl.Size = UDim2.fromOffset(140, 16); sp.TitleLbl.TextSize = 14
			sp.ValLbl.Position = UDim2.fromOffset(54, 20); sp.ValLbl.Size = UDim2.fromOffset(140, 28); sp.ValLbl.TextSize = 22
		end

		actionDock.AnchorPoint = Vector2.new(0, 0)
		actionDock.Position = UDim2.new(0, 14, 0, 328)
		actionDock.Size = UDim2.fromOffset(202, 272)
		actionGrid.CellSize = UDim2.fromOffset(202, 48)
		actionGrid.CellPadding = UDim2.fromOffset(0, 8)
		for _, b in ipairs(actionButtons) do
			local l = b:FindFirstChild("Label") :: TextLabel?
			if l then l.TextSize = 18 end
		end

		punchBtn.Visible = UserInputService.TouchEnabled
		banner.Size = UDim2.fromOffset(440, 44); banner.Position = UDim2.new(0.5, 0, 0, 108)

		winRoot.Size = UDim2.fromOffset(740, 520)
		worldRoot.Size = UDim2.fromOffset(740, 490)
		rebRoot.Size = UDim2.fromOffset(680, 520)
		retRoot.Size = UDim2.fromOffset(740, 520)
		confRoot.Size = UDim2.fromOffset(440, 310)
		sucRoot.Size = UDim2.fromOffset(440, 310)
		applyRowCardDensity(false)
		worldCardsLayout.FillDirection = Enum.FillDirection.Horizontal
		for _, wc in pairs(worldCards) do wc.Root.Size = UDim2.new(0.5, -8, 0, 344) end
		infoRowLayout.FillDirection = Enum.FillDirection.Horizontal
		infoRow.Size = UDim2.new(1, 0, 0, 152)
		resetBox.Size = UDim2.new(0.5, -5, 0, 148); keepBox.Size = UDim2.new(0.5, -5, 0, 148)
		tmpCompareLayout.FillDirection = Enum.FillDirection.Horizontal
		tmpCompareRow.Size = UDim2.new(1, 0, 0, 118)
		dmgBox.Size = UDim2.new(0.5, -5, 0, 114); cashBox.Size = UDim2.new(0.5, -5, 0, 114)
	end

	rootScale.Scale = scale
	if not isQA then
		stage.Size = UDim2.fromScale(1 / scale, 1 / scale)
	else
		stage.Size = UDim2.fromOffset(vp.X / scale, vp.Y / scale)
	end

	-- Portrait World Travel Header: move TotalWins cleanly underneath title (zero overlap!)
	if isPortrait then
		worldTitleLbl.Position = UDim2.fromOffset(16, 4)
		worldTitleLbl.Size = UDim2.fromOffset(270, 32)
		worldTitleLbl.TextSize = 26
		local wSh = worldBody:FindFirstChild("TitleShadow") :: TextLabel?
		if wSh then wSh.Position = UDim2.fromOffset(16, 6); wSh.Size = UDim2.fromOffset(270, 32); wSh.TextSize = 26 end
		worldTotalWinsLbl.AnchorPoint = Vector2.new(0, 0)
		worldTotalWinsLbl.Position = UDim2.fromOffset(16, 36)
		worldTotalWinsLbl.Size = UDim2.fromOffset(270, 22)
		worldTotalWinsLbl.TextXAlignment = Enum.TextXAlignment.Left
		worldTotalWinsLbl.TextSize = 15
		worldPanel.Position = UDim2.fromOffset(12, 64)
		worldPanel.Size = UDim2.new(1, -24, 1, -76)
		retSubLbl.Visible = false
	else
		worldTitleLbl.Position = UDim2.fromOffset(16, 8)
		worldTitleLbl.Size = UDim2.fromOffset(250, 44)
		worldTitleLbl.TextSize = 32
		local wSh = worldBody:FindFirstChild("TitleShadow") :: TextLabel?
		if wSh then wSh.Position = UDim2.fromOffset(16, 10); wSh.Size = UDim2.fromOffset(250, 44); wSh.TextSize = 32 end
		worldTotalWinsLbl.AnchorPoint = Vector2.new(1, 0)
		worldTotalWinsLbl.Position = UDim2.new(1, -68, 0, 14)
		worldTotalWinsLbl.Size = UDim2.fromOffset(200, 28)
		worldTotalWinsLbl.TextXAlignment = Enum.TextXAlignment.Right
		worldTotalWinsLbl.TextSize = 16
		worldPanel.Position = UDim2.fromOffset(12, 60)
		worldPanel.Size = UDim2.new(1, -24, 1, -72)
		retSubLbl.Visible = true
	end

	local availW = (vp.X / scale) * 0.94
	local availH = (vp.Y / scale) * 0.92
	winFitScale.Scale = math.clamp(math.min(availW / winRoot.Size.X.Offset, availH / winRoot.Size.Y.Offset), 0.72, 1.02)
	worldFitScale.Scale = math.clamp(math.min(availW / worldRoot.Size.X.Offset, availH / worldRoot.Size.Y.Offset), 0.72, 1.02)
	rebFitScale.Scale = math.clamp(math.min(availW / rebRoot.Size.X.Offset, availH / rebRoot.Size.Y.Offset), 0.72, 1.02)
	retFitScale.Scale = math.clamp(math.min(availW / retRoot.Size.X.Offset, availH / retRoot.Size.Y.Offset), 0.72, 1.02)
	local modalS = math.clamp(math.min(availW / confRoot.Size.X.Offset, availH / confRoot.Size.Y.Offset), 0.75, 1.02)
	confFitScale.Scale = modalS
	sucFitScale.Scale = modalS

	if refreshAll then refreshAll() end
end

-- === 11. LIVE STATE SYNC ===
local function pop(scaleObj: UIScale)
	if GuiService.ReducedMotionEnabled then return end
	scaleObj.Scale = 1.12
	TweenService:Create(scaleObj, Motion.Pop, { Scale = 1 }):Play()
end

local lastStrength, lastCash, lastWins = -1, -1, -1

local function applyBtnState(btnGrad: UIGradient, btnLbl: TextLabel, text: string, state: "buy" | "locked" | "owned")
	btnLbl.Text = text
	if state == "owned" then
		setGradHexes(btnGrad, DARK_OWNED); btnLbl.TextColor3 = K.rgb("A8EE24")
	elseif state == "buy" then
		setGradHexes(btnGrad, K.LIME); btnLbl.TextColor3 = K.WHITE
	else
		setGradHexes(btnGrad, K.GREY); btnLbl.TextColor3 = K.rgb("E2EEFF")
	end
end

refreshAll = function()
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

	strPill.ValLbl.Text = GameConfig.FormatNumber(str)
	cashPill.ValLbl.Text = "$" .. GameConfig.FormatNumber(cash)
	winPill.ValLbl.Text = GameConfig.FormatNumber(wins)
	perPunchSubtitle.Text = "+" .. GameConfig.FormatNumber(perPunch) .. " STR / Punch"

	if currentFamily == "PhonePortrait" or currentFamily == "PhoneLandscape" then
		worldRebMeta.Text = string.format("W%d · R%d (%.2fx)", wCfg.Id, rebs, curMult)
	else
		worldRebMeta.Text = string.format("W%d: %s · R%d (%.2fx)", wCfg.Id, wCfg.Name, rebs, curMult)
	end

	local wBtnLbl = worldsBtn:FindFirstChild("Label") :: TextLabel?
	if wBtnLbl then
		wBtnLbl.Text = if currentFamily == "PhoneLandscape" then string.format("W%d", wCfg.Id) else string.format("WORLDS (W%d)", wCfg.Id)
	end
	worldsDot.Visible = w2Unlocked and (curWorld == 1)

	local rBtnLbl = rebirthBtn:FindFirstChild("Label") :: TextLabel?
	if rBtnLbl then rBtnLbl.Text = if rebs > 0 then string.format("REBIRTH (R%d)", rebs) else "REBIRTH" end

	if lastStrength >= 0 and str > lastStrength then pop(strPill.Pop) end
	if lastCash >= 0 and cash > lastCash then pop(cashPill.Pop) end
	if lastWins >= 0 and wins > lastWins then pop(winPill.Pop) end
	lastStrength, lastCash, lastWins = str, cash, wins

	local tier = GameConfig.GetTierForStrength(str)
	local nextTier = GameConfig.GetNextTier(tier.Id)
	evoHeader.Text = string.format("Tier %d · %s", tier.Id, tier.Name)
	if nextTier then
		local prog = GameConfig.GetTierProgress(str)
		local pct = math.floor(prog * 100 + 0.5)
		if GuiService.ReducedMotionEnabled then barFill.Size = UDim2.fromScale(prog, 1)
		else TweenService:Create(barFill, Motion.Bar, { Size = UDim2.fromScale(prog, 1) }):Play() end
		pctText.Text = string.format("%d%% (%s/%s)", pct, GameConfig.FormatNumber(str), GameConfig.FormatNumber(nextTier.MinStrength))
		evoSub.Text = string.format("Reach %s STR for %s!", GameConfig.FormatNumber(nextTier.MinStrength), nextTier.Name)
	else
		barFill.Size = UDim2.fromScale(1, 1)
		pctText.Text = "100% · MAX TIER"
		evoSub.Text = "CYBERNETIC GAUNTLET UNLOCKED!"
	end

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
		if autoLbl then autoLbl.Text = if currentFamily == "PhoneLandscape" then "AUTO" else "AUTO: LOCKED" end
		if autoGrad then setGradHexes(autoGrad, K.GREY) end
	end

	-- Core Tab
	local anyAffordable = false
	local gCfg = GameConfig.Upgrades.Items.Gloves
	local mCfg = GameConfig.Upgrades.Items.Multiplier
	local aCfg = GameConfig.Upgrades.Items.AutoTrain

	coreGlovesRow.LevelLbl.Text = string.format("Lv. %d / 5", math.min(gLvl, 5))
	local curGB = if gLvl > 0 then gCfg.BonusPerLevel[gLvl] else 0
	if gLvl < 5 then
		local cost = gCfg.Prices[gLvl + 1]
		coreGlovesRow.BonusLbl.Text = string.format("Base Bonus: +%d → +%d STR", curGB, gCfg.BonusPerLevel[gLvl + 1])
		local ok = cash >= cost; if ok then anyAffordable = true end
		applyBtnState(coreGlovesRow.BuyGrad, coreGlovesRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	else
		coreGlovesRow.BonusLbl.Text = "World 1 Maxed! See World 2 tab"
		applyBtnState(coreGlovesRow.BuyGrad, coreGlovesRow.BuyLabel, "MAX W1", "owned")
	end

	coreMultRow.LevelLbl.Text = string.format("Lv. %d / 5", math.min(mLvl, 5))
	local curMV = if mLvl > 0 then mCfg.Multipliers[mLvl] else 1
	if mLvl < 5 then
		local cost = mCfg.Prices[mLvl + 1]
		coreMultRow.BonusLbl.Text = string.format("Multiplier: %.1fx → %.1fx", curMV, mCfg.Multipliers[mLvl + 1])
		local ok = cash >= cost; if ok then anyAffordable = true end
		applyBtnState(coreMultRow.BuyGrad, coreMultRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	else
		coreMultRow.BonusLbl.Text = "World 1 Maxed! See World 2 tab"
		applyBtnState(coreMultRow.BuyGrad, coreMultRow.BuyLabel, "MAX W1", "owned")
	end

	local cdStr = string.format("%.2fs", GameConfig.Training.AutoTrainInterval)
	coreAutoRow.LevelLbl.Text = if autoUnlocked then "OWNED" else "Lv. 0 / 1"
	if autoUnlocked then
		coreAutoRow.BonusLbl.Text = if autoEnabled then string.format("Status: ENABLED (%s) · Kept forever", cdStr) else string.format("Status: DISABLED (%s) · Tap AUTO", cdStr)
		applyBtnState(coreAutoRow.BuyGrad, coreAutoRow.BuyLabel, "OWNED", "owned")
	else
		coreAutoRow.BonusLbl.Text = string.format("Interval: %s · Kept across Rebirths", cdStr)
		local cost = aCfg.Prices[1]; local ok = cash >= cost; if ok then anyAffordable = true end
		applyBtnState(coreAutoRow.BuyGrad, coreAutoRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	end

	-- World 2 Tab
	w2BannerLbl.Text = if w2Unlocked then "WORLD 2 UNLOCKED · Lv6-10 Active" else string.format("LOCKED — Need 150 TotalWins (%d/150)", totalWins)
	w2GlovesRow.LevelLbl.Text = string.format("Lv. %d / 10", gLvl)
	if gLvl >= 10 then
		w2GlovesRow.BonusLbl.Text = string.format("MAXED: +%d Base STR", gCfg.BonusPerLevel[10])
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "MAXED", "owned")
	elseif not w2Unlocked then
		w2GlovesRow.BonusLbl.Text = "Next W2 Tier: +28 Base STR ($35K)"
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "W2 LOCKED", "locked")
	elseif gLvl < 5 then
		w2GlovesRow.BonusLbl.Text = "Max Core Gloves (Lv.5) first!"
		applyBtnState(w2GlovesRow.BuyGrad, w2GlovesRow.BuyLabel, "NEED LV.5", "locked")
	else
		local cost = gCfg.Prices[gLvl + 1]
		w2GlovesRow.BonusLbl.Text = string.format("Base Bonus: +%d → +%d STR", curGB, gCfg.BonusPerLevel[gLvl + 1])
		local ok = cash >= cost; if ok then anyAffordable = true end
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
		w2MultRow.BonusLbl.Text = "Max Core Multiplier (Lv.5) first!"
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "NEED LV.5", "locked")
	else
		local cost = mCfg.Prices[mLvl + 1]
		w2MultRow.BonusLbl.Text = string.format("Multiplier: %.1fx → %.1fx", curMV, mCfg.Multipliers[mLvl + 1])
		local ok = cash >= cost; if ok then anyAffordable = true end
		applyBtnState(w2MultRow.BuyGrad, w2MultRow.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
	end

	-- Equipment Tab
	local eqCfg = GameConfig.Upgrades.Items.World2Equip
	for i = 1, 3 do
		local row = equipRows[i]
		local cost, reqS, baseS = eqCfg.Prices[i], eqCfg.RequiredStrength[i], eqCfg.BaseStrength[i]
		row.BonusLbl.Text = string.format("+%d Base STR · Req: %s STR", baseS, GameConfig.FormatNumber(reqS))
		if eqLvl >= i then
			row.LevelLbl.Text = "OWNED"; applyBtnState(row.BuyGrad, row.BuyLabel, "OWNED", "owned")
		elseif not w2Unlocked then
			row.LevelLbl.Text = "LOCKED"; applyBtnState(row.BuyGrad, row.BuyLabel, "W2 LOCKED", "locked")
		elseif eqLvl == i - 1 then
			row.LevelLbl.Text = "NEXT"
			local ok = (cash >= cost and str >= reqS); if ok then anyAffordable = true end
			applyBtnState(row.BuyGrad, row.BuyLabel, "$" .. GameConfig.FormatNumber(cost), if ok then "buy" else "locked")
		else
			row.LevelLbl.Text = "LOCKED"; applyBtnState(row.BuyGrad, row.BuyLabel, "PREV REQ", "locked")
		end
	end

	-- Tempering Tab
	local tCfg = GameConfig.Upgrades.Items.ForgeTempering
	for i = 1, 5 do
		local filled = tmpLvl >= i
		setGradHexes(tmpPips[i].Grad, if filled then K.GOLD else DARK_OWNED)
		tmpPips[i].Lbl.TextColor3 = if filled then K.INK else K.rgb("8A93A8")
	end
	if tmpLvl >= 5 then
		tmpDmgVal.Text = "+40% (MAX)"; tmpCashVal.Text = "+25% (MAX)"
		applyBtnState(tmpCtaGrad, tmpCtaLbl, "FORGE TEMPERING MAXED!", "owned")
	else
		local nextCost = tCfg.Prices[tmpLvl + 1]
		tmpDmgVal.Text = string.format("+%d%% → +%d%%", tmpLvl * 8, (tmpLvl + 1) * 8)
		tmpCashVal.Text = string.format("+%d%% → +%d%%", tmpLvl * 5, (tmpLvl + 1) * 5)
		if not w2Unlocked then
			applyBtnState(tmpCtaGrad, tmpCtaLbl, "UNLOCK WORLD 2 FIRST", "locked")
		else
			local ok = cash >= nextCost; if ok then anyAffordable = true end
			applyBtnState(tmpCtaGrad, tmpCtaLbl, string.format("TEMPER LV.%d — $%s", tmpLvl + 1, GameConfig.FormatNumber(nextCost)), if ok then "buy" else "locked")
		end
	end
	upgradesDot.Visible = anyAffordable

	-- World Travel
	worldTotalWinsLbl.Text = string.format("TotalWins: %s", GameConfig.FormatNumber(totalWins))
	local c1 = worldCards[1]
	c1.ReqLbl.Text = "Starter World · Always Unlocked"
	if curWorld == 1 then c1.StatusLbl.Text = "CURRENT WORLD"; applyBtnState(c1.TravelGrad, c1.TravelLbl, "CURRENT WORLD", "owned")
	else c1.StatusLbl.Text = "UNLOCKED"; applyBtnState(c1.TravelGrad, c1.TravelLbl, "TRAVEL TO W1", "buy") end

	local c2 = worldCards[2]
	local w2Req = WorldConfig.Worlds[2].RequiredTotalWins
	c2.ReqLbl.Text = string.format("Unlock: %s / %d Lifetime TotalWins\n(Permanent — does not spend Wins)", GameConfig.FormatNumber(totalWins), w2Req)
	if curWorld == 2 then c2.StatusLbl.Text = "CURRENT WORLD"; applyBtnState(c2.TravelGrad, c2.TravelLbl, "CURRENT WORLD", "owned")
	elseif w2Unlocked then c2.StatusLbl.Text = "UNLOCKED"; applyBtnState(c2.TravelGrad, c2.TravelLbl, "TRAVEL NOW!", "buy")
	else c2.StatusLbl.Text = "LOCKED"; applyBtnState(c2.TravelGrad, c2.TravelLbl, string.format("NEED %d WINS", w2Req), "locked") end

	-- Rebirth
	local reqStr, reqWins = GameConfig.GetRebirthStrengthCost(rebs), GameConfig.GetRebirthWinsCost(rebs)
	local nextM = GameConfig.GetRebirthMultiplier(rebs + 1)
	local canReb = (str >= reqStr and wins >= reqWins)
	rebCountLbl.Text = string.format("Rebirths: %d", rebs)
	curBoostVal.Text = string.format("%.2fx", curMult)
	nextBoostHdr.Text = string.format("NEXT (#%d)", rebs + 1)
	nextBoostVal.Text = string.format("%.2fx", nextM)
	reqStrLbl.Text = string.format("STR: %s / %s", GameConfig.FormatNumber(str), GameConfig.FormatNumber(reqStr))
	reqWinsLbl.Text = string.format("WINS: %s / %s", GameConfig.FormatNumber(wins), GameConfig.FormatNumber(reqWins))
	keepBodyLbl.Text = string.format("• Permanent %.2fx Boost\n• Forge Tempering Levels\n• TotalWins & Remaining Wins\n• Auto-Train & Unlocked Worlds", nextM)
	rebirthDot.Visible = canReb
	applyBtnState(rebCtaGrad, rebCtaLbl, if canReb then "REBIRTH NOW!" else "REQUIREMENTS NOT MET", if canReb then "buy" else "locked")
	-- Phase 6B Retention Sync (Quests, Achievements, Daily Rewards)
	local claimCount = (localPlayer:GetAttribute("RetentionClaimableCount") :: number?) or 0
	rewardsDot.Visible = claimCount > 0
	rewardsDotLbl.Text = if claimCount > 9 then "9+" else tostring(claimCount)

	local rawRet = localPlayer:GetAttribute("RetentionStateJSON")
	if type(rawRet) == "string" and #rawRet > 2 then
		local okDec, rs = pcall(function() return HttpService:JSONDecode(rawRet) end)
		if okDec and type(rs) == "table" then
			local dProg = rs.dProg or {}
			local dClaim = rs.dClaim or {}
			local wProg = rs.wProg or {}
			local wClaim = rs.wClaim or {}
			local aMet = rs.aMet or {}
			local aUnl = rs.aUnl or {}
			local aClaim = rs.aClaim or {}
			local drLast = rs.drLast or 0
			local drCycle = rs.drCycle or 0
			local utcDay = rs.utcDay or 0

			for _, q in ipairs(QuestConfig.Daily) do
				local card = questCards[q.Id]
				if card then
					local cur = math.min(q.Target, dProg[q.Id] or 0)
					local claimed = dClaim[q.Id] == true
					if card.ProgFill then card.ProgFill.Size = UDim2.fromScale(math.clamp(cur / q.Target, 0, 1), 1) end
					card.ProgLbl.Text = string.format("%s / %s", GameConfig.FormatNumber(cur), GameConfig.FormatNumber(q.Target))
					if claimed then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIMED", "owned")
					elseif cur >= q.Target then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIM!", "buy")
					else
						applyBtnState(card.ActionGrad, card.ActionLbl, "IN PROG", "locked")
					end
				end
			end

			for _, q in ipairs(QuestConfig.Weekly) do
				local card = questCards[q.Id]
				if card then
					local cur = math.min(q.Target, wProg[q.Id] or 0)
					local claimed = wClaim[q.Id] == true
					if card.ProgFill then card.ProgFill.Size = UDim2.fromScale(math.clamp(cur / q.Target, 0, 1), 1) end
					card.ProgLbl.Text = string.format("%s / %s", GameConfig.FormatNumber(cur), GameConfig.FormatNumber(q.Target))
					if claimed then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIMED", "owned")
					elseif cur >= q.Target then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIM!", "buy")
					else
						applyBtnState(card.ActionGrad, card.ActionLbl, "IN PROG", "locked")
					end
				end
			end

			for _, a in ipairs(AchievementConfig.List) do
				local card = achCards[a.Id]
				if card then
					local cur = math.min(a.Target, aMet[a.Metric] or 0)
					local unlocked = aUnl[a.Id] == true
					local claimed = aClaim[a.Id] == true
					if card.ProgFill then card.ProgFill.Size = UDim2.fromScale(math.clamp(cur / a.Target, 0, 1), 1) end
					card.ProgLbl.Text = string.format("%s / %s", GameConfig.FormatNumber(cur), GameConfig.FormatNumber(a.Target))
					if claimed then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIMED", "owned")
					elseif unlocked then
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIM!", "buy")
					else
						applyBtnState(card.ActionGrad, card.ActionLbl, "LOCKED", "locked")
					end
				end
			end

			local canClaimDaily = drLast < utcDay
			local nextCycleDay = (drCycle % DailyRewardConfig.CycleLength) + 1
			for _, dDef in ipairs(DailyRewardConfig.Days) do
				local card = dailyCards[dDef.Day]
				if card then
					local isAlreadyDoneInCycle = (dDef.Day <= drCycle) and not (drCycle == DailyRewardConfig.CycleLength and canClaimDaily)
					if isAlreadyDoneInCycle then
						card.ProgLbl.Text = "Completed in current cycle"
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIMED", "owned")
					elseif dDef.Day == nextCycleDay and canClaimDaily then
						card.ProgLbl.Text = "READY TO CLAIM TODAY!"
						applyBtnState(card.ActionGrad, card.ActionLbl, "CLAIM!", "buy")
					elseif dDef.Day == nextCycleDay then
						card.ProgLbl.Text = "Available next UTC day"
						applyBtnState(card.ActionGrad, card.ActionLbl, "TOMORROW", "locked")
					else
						card.ProgLbl.Text = "Unlock on Day " .. tostring(dDef.Day)
						applyBtnState(card.ActionGrad, card.ActionLbl, "DAY " .. tostring(dDef.Day), "locked")
					end
				end
			end
		end
	end
end

updateResponsiveLayout()
gui:GetAttributeChangedSignal("QATestViewport"):Connect(updateResponsiveLayout)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	updateResponsiveLayout()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveLayout)
	end
end)

for _, attr in ipairs({
	"Strength", "Cash", "Wins", "TotalWins", "Rebirths", "CurrentWorld", "World2Unlocked",
	"GlovesLevel", "MultiplierLevel", "World2EquipLevel", "ForgeTemperingLevel",
	"AutoTrainUnlocked", "AutoTrainEnabled", "RetentionStateJSON", "RetentionClaimableCount",
}) do
	localPlayer:GetAttributeChangedSignal(attr):Connect(refreshAll)
end

FeedbackEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then return end
	if payload.Kind == "ArmEvolved" and payload.PlayerUserId == localPlayer.UserId then
		showBanner(string.format("ARM EVOLVED! Tier %d — %s", payload.TierId, payload.TierName), payload.AccentColor or Color3.fromRGB(48, 224, 255), 3.4)
	elseif payload.Kind == "WallLocked" then
		showBanner(string.format("Need %s Strength for %s!", GameConfig.FormatNumber(payload.RequiredStrength), payload.WallName), Color3.fromRGB(224, 62, 68), 2.4)
	elseif payload.Kind == "WallReward" then
		showBanner(string.format("%s Smashed! +$%s Cash +%d Win", payload.WallName, GameConfig.FormatNumber(payload.CashReward), payload.WinsReward), Color3.fromRGB(48, 198, 86), 2.6)
	elseif payload.Kind == "UpgradePurchased" then
		playUiSound(GameConfig.Sounds.UpgradeBuy, 0.75)
		showBanner(string.format("%s Upgraded (Lv.%d)!", payload.UpgradeName, payload.NewLevel), Color3.fromRGB(98, 214, 48), 2.4)
	elseif payload.Kind == "UpgradeDenied" then
		showBanner(tostring(payload.Reason or "Cannot purchase!"), Color3.fromRGB(224, 62, 68), 2.0)
	elseif payload.Kind == "WorldUnlocked" then
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
		showBanner(string.format("WORLD UNLOCKED! %s is now open!", tostring(payload.WorldName)), Color3.fromRGB(255, 166, 48), 3.6)
	elseif payload.Kind == "WorldTraveled" then
		closeAllWindows(); playUiSound(GameConfig.Sounds.UpgradeBuy, 0.75)
		showBanner(string.format("Arrived at %s (+%d Base STR)!", tostring(payload.WorldName), payload.BaseStrengthPerPunch or 1), Color3.fromRGB(48, 206, 132), 2.8)
	elseif payload.Kind == "WorldLocked" then
		showBanner(string.format("Need %d Lifetime TotalWins for %s!", payload.RequiredTotalWins or 150, tostring(payload.WorldName)), Color3.fromRGB(224, 62, 68), 2.4)
	elseif payload.Kind == "RebirthSuccess" then
		closeAllWindows()
		sucTitleLbl.Text = string.format("REBIRTH #%d COMPLETE!", payload.Rebirths or 1)
		sucMultLbl.Text = string.format("%.2fx", payload.RebirthMultiplier or 1.65)
		dim.Visible = true; sucRoot.Visible = true
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
	elseif payload.Kind == "RebirthDenied" then
		showBanner(tostring(payload.Reason or "Cannot Rebirth yet!"), Color3.fromRGB(224, 62, 68), 2.4)
	elseif payload.Kind == "QuestClaimed" then
		playUiSound(GameConfig.Sounds.UpgradeBuy, 0.8)
		showBanner(string.format("QUEST CLAIMED: %s! (%s)", tostring(payload.Title), formatRewardPair(payload.RewardCash or 0, payload.RewardWins or 0)), Color3.fromRGB(48, 206, 132), 2.8)
	elseif payload.Kind == "AchievementUnlocked" then
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
		showBanner(string.format("ACHIEVEMENT UNLOCKED: %s! Open Rewards to claim!", tostring(payload.Title)), Color3.fromRGB(168, 92, 255), 3.2)
	elseif payload.Kind == "AchievementClaimed" then
		playUiSound(GameConfig.Sounds.UpgradeBuy, 0.8)
		showBanner(string.format("ACHIEVEMENT CLAIMED: %s! (%s)", tostring(payload.Title), formatRewardPair(payload.RewardCash or 0, payload.RewardWins or 0)), Color3.fromRGB(168, 92, 255), 2.8)
	elseif payload.Kind == "DailyClaimed" then
		playUiSound(GameConfig.Sounds.ArmEvolve, 0.85)
		showBanner(string.format("DAILY REWARD (%s): %s!", tostring(payload.Title), formatRewardPair(payload.RewardCash or 0, payload.RewardWins or 0)), Color3.fromRGB(255, 196, 48), 3.0)
	elseif payload.Kind == "RetentionDenied" then
		showBanner(tostring(payload.Reason or "Cannot claim yet!"), Color3.fromRGB(224, 62, 68), 2.2)
	end
end)

