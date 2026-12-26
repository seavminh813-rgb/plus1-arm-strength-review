--!nonstrict
-- +1 Arm Strength — Stud UI Clean Roblox Runtime Controller
-- Drives all 8 Edit-mode ScreenGuis using StudUI + StudMotion, wired 100% to server-authoritative remotes & attributes.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UI = require(ReplicatedStorage:WaitForChild("StudUI"))
local Motion = require(ReplicatedStorage:WaitForChild("StudMotion"))
local Icons = require(ReplicatedStorage:WaitForChild("CheckUIIcons"))

local Mods = ReplicatedStorage:WaitForChild("Modules")
local GameConfig = require(Mods:WaitForChild("GameConfig"))
local WorldConfig = require(Mods:WaitForChild("WorldConfig"))
local QuestConfig = require(Mods:WaitForChild("QuestConfig"))
local AchievementConfig = require(Mods:WaitForChild("AchievementConfig"))
local DailyRewardConfig = require(Mods:WaitForChild("DailyRewardConfig"))

local Remotes = ReplicatedStorage:WaitForChild(GameConfig.Remotes.FolderName)
local FeedbackEvent = Remotes:WaitForChild("FeedbackEvent") :: RemoteEvent
local PurchaseUpgrade = Remotes:WaitForChild("PurchaseUpgrade") :: RemoteEvent
local ToggleAutoTrain = Remotes:WaitForChild("ToggleAutoTrain") :: RemoteEvent
local RequestRebirth = Remotes:WaitForChild("RequestRebirth") :: RemoteEvent
local RequestWorldTravel = Remotes:WaitForChild("RequestWorldTravel") :: RemoteEvent
local ClaimRetentionReward = Remotes:WaitForChild("ClaimRetentionReward") :: RemoteEvent

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Wait for all 8 Edit-mode ScreenGuis
local hudGui = playerGui:WaitForChild("ArmStrengthHUD") :: ScreenGui
local upgGui = playerGui:WaitForChild("MenuUpgrades") :: ScreenGui
local wldGui = playerGui:WaitForChild("MenuWorlds") :: ScreenGui
local rebGui = playerGui:WaitForChild("MenuRebirth") :: ScreenGui
local qstGui = playerGui:WaitForChild("MenuQuests") :: ScreenGui
local achGui = playerGui:WaitForChild("MenuAchievements") :: ScreenGui
local dayGui = playerGui:WaitForChild("MenuDaily") :: ScreenGui
local recGui = playerGui:WaitForChild("Recompenses") :: ScreenGui

local hudSounds = Motion.CreateSounds(hudGui:WaitForChild("Sons"))
local recSounds = Motion.CreateSounds(recGui:WaitForChild("Sons"))

-- Register all 6 Menu Windows via StudMotion.Window (bounce, blur 18, FOV +8, hide other GUIs, keep Recompenses)
local menuObjs = {}
local menuGuis = { upgGui, wldGui, rebGui, qstGui, achGui, dayGui }
local KEEP_SET = { TransitionUsine = true, Recompenses = true }
for _, g in ipairs(menuGuis) do
	local sons = Motion.CreateSounds(g:WaitForChild("Sons"))
	local fen = g:WaitForChild("Fenetre") :: Frame
	menuObjs[g.Name] = Motion.Window(g, fen, { Keep = KEEP_SET })
	Motion.SpinSunbursts(fen, 20)
	local panier = fen.Entete:FindFirstChild("Panier")
	if panier and panier:IsA("GuiObject") then Motion.Sway(panier, 3, 1.6) end
	for _, d in ipairs(fen:GetDescendants()) do
		if d:IsA("ImageButton") and d:FindFirstChild("ButtonScale") and d.Name ~= "Fermer" then
			Motion.BindButton(d, if d:FindFirstChild("Face") then 1.05 else 1.06, sons)
		end
	end
end

-- ============================================================================
-- HUD REFERENCES & BUTTON WIRING
-- ============================================================================
local stage = hudGui:WaitForChild("ResponsiveStage") :: Frame
local topEvo = stage:WaitForChild("TopEvo") :: Frame
local leftMenu = stage:WaitForChild("MenuGauche") :: Frame
local statsBox = stage:WaitForChild("HudStats") :: Frame
local punchDock = stage:WaitForChild("PunchDock") :: Frame

local tierHeader = topEvo:WaitForChild("TierHeader") :: TextLabel
local worldRebMeta = topEvo:WaitForChild("WorldRebirthMeta") :: TextLabel
local evoBar = topEvo:WaitForChild("EvoBar") :: Frame
local evoFill = evoBar:WaitForChild("Remplissage") :: Frame
local evoVal = evoBar:WaitForChild("Valeur") :: TextLabel

local cashHolder = statsBox:WaitForChild("CashRow"):WaitForChild("CashHolder")
local cashText = cashHolder:WaitForChild("Texte") :: TextLabel
local cashShadow = cashHolder:WaitForChild("Ombre") :: TextLabel
local strVal = statsBox:WaitForChild("StrChip"):WaitForChild("Val") :: TextLabel
local winsVal = statsBox:WaitForChild("WinsChip"):WaitForChild("Val") :: TextLabel
local totalWinsText = statsBox:WaitForChild("TotalWinsText") :: TextLabel
local totalWinsShadow = statsBox:WaitForChild("Ombre") :: TextLabel

local punchBtn = punchDock:WaitForChild("PunchBtn") :: ImageButton
local dailyBtn = leftMenu:WaitForChild("DailyRewards") :: ImageButton
local upgBtn = leftMenu:WaitForChild("Upgrades") :: ImageButton
local wldBtn = leftMenu:WaitForChild("Worlds") :: ImageButton
local rebBtn = leftMenu:WaitForChild("Rebirth") :: ImageButton
local qstBtn = leftMenu:WaitForChild("Quests") :: ImageButton
local achBtn = leftMenu:WaitForChild("Achieve") :: ImageButton
local autoBtn = leftMenu:WaitForChild("AutoTrain") :: ImageButton

-- Pulse notification badges
for _, b in ipairs({ dailyBtn, rebBtn, qstBtn, achBtn }) do
	local nb = b:FindFirstChild("Nouveau")
	if nb and nb:FindFirstChild("Pulse") then
		Motion.PulseScale(nb.Pulse :: UIScale, 0.08, 4)
	end
end

Motion.BindButton(dailyBtn, 1.04, hudSounds, function() dayGui.Basculer:Fire() end)
Motion.BindButton(upgBtn,   1.05, hudSounds, function() upgGui.Basculer:Fire() end)
Motion.BindButton(wldBtn,   1.05, hudSounds, function() wldGui.Basculer:Fire() end)
Motion.BindButton(rebBtn,   1.05, hudSounds, function() rebGui.Basculer:Fire() end)
Motion.BindButton(qstBtn,   1.05, hudSounds, function() qstGui.Basculer:Fire() end)
Motion.BindButton(achBtn,   1.05, hudSounds, function() achGui.Basculer:Fire() end)
Motion.BindButton(autoBtn,  1.05, hudSounds, function()
	if player:GetAttribute("AutoTrainUnlocked") == true then
		ToggleAutoTrain:FireServer()
	else
		Motion.Play(hudSounds, "Refus")
		Motion.Shake(autoBtn)
		Motion.Float(autoBtn, "Unlock in Upgrades ($500)!", UI.Colors.FloatWarn)
	end
end)
Motion.BindButton(punchBtn, 1.06, hudSounds, function()
	hudGui:SetAttribute("PunchRequestedAt", os.clock())
end)

-- Sync PunchButton text with PunchClient's ActiveTargetLabel attribute
local function syncTargetLabel()
	local lbl = hudGui:GetAttribute("ActiveTargetLabel")
	if type(lbl) == "string" and lbl ~= "" then
		UI.SetButtonText(punchBtn, lbl)
		UI.Recolor(punchBtn, if lbl == "SMASH WALL!" then "green" else "orange")
	else
		UI.SetButtonText(punchBtn, "PUNCH!")
		UI.Recolor(punchBtn, "orange")
	end
end
hudGui:GetAttributeChangedSignal("ActiveTargetLabel"):Connect(syncTargetLabel)
syncTargetLabel()

-- ============================================================================
-- TABS WIRING (Upgrades & Quests)
-- ============================================================================
local function wireTabs(fen: Frame)
	local onglets = fen:FindFirstChild("Onglets")
	if not onglets then return end
	local tabs, base = {}, {}
	for _, b in ipairs(onglets:GetChildren()) do
		if b:IsA("ImageButton") then table.insert(tabs, b); table.insert(base, b.Position) end
	end
	local function choose(tab: ImageButton)
		Motion.SelectTab(tabs, tab, 6, base)
		local cat = tab:GetAttribute("Categorie")
		for _, c in ipairs(fen.Corps:GetDescendants()) do
			if c:IsA("GuiObject") and c:GetAttribute("Categorie") then
				c.Visible = (c:GetAttribute("Categorie") == cat)
			end
		end
	end
	for _, b in ipairs(tabs) do b.Activated:Connect(function() choose(b) end) end
	if tabs[1] then choose(tabs[1]) end
end
wireTabs(upgGui.Fenetre)
wireTabs(qstGui.Fenetre)

-- ============================================================================
-- MENU ACTION WIRING (Server-Authoritative Remotes)
-- ============================================================================
-- 1. Upgrades
local upgList = upgGui.Fenetre.Corps:WaitForChild("Liste")
local upgBuyMap = {
	Carte_Gloves = "Gloves",
	Carte_Multiplier = "Multiplier",
	Carte_AutoTrain = "AutoTrain",
	Carte_ForgedGloves = "Gloves",
	Carte_FoundryMult = "Multiplier",
	Carte_Equip_1 = "World2Equip",
	Carte_Equip_2 = "World2Equip",
	Carte_Equip_3 = "World2Equip",
	Carte_ForgeTempering = "ForgeTempering",
}
local lastBuyBtn: GuiObject? = nil
for cardName, remoteKey in pairs(upgBuyMap) do
	local card = upgList:FindFirstChild(cardName)
	local btn = card and card:FindFirstChild("AchatArgent")
	if btn and btn:IsA("ImageButton") then
		btn.Activated:Connect(function()
			lastBuyBtn = btn
			PurchaseUpgrade:FireServer(remoteKey)
		end)
	end
end

-- 2. World Travel
for wId = 1, 2 do
	local wp = wldGui.Fenetre.Corps:FindFirstChild("World_" .. wId)
	local tb = wp and wp:FindFirstChild("TravelBtn")
	if tb and tb:IsA("ImageButton") then
		tb.Activated:Connect(function()
			RequestWorldTravel:FireServer(wId)
		end)
	end
end

-- 3. Rebirth + Inline Confirm
local rebBody = rebGui.Fenetre.Corps
local rebMainBtn = rebBody:WaitForChild("Renaitre") :: ImageButton
local rebConfRow = rebBody:WaitForChild("ConfirmRow") :: Frame
local rebConfYes = rebConfRow:WaitForChild("ConfirmYes") :: ImageButton
local rebConfNo  = rebConfRow:WaitForChild("ConfirmNo") :: ImageButton

rebMainBtn.Activated:Connect(function()
	local str = (player:GetAttribute("Strength") :: number?) or 0
	local wins = (player:GetAttribute("Wins") :: number?) or 0
	local rebs = (player:GetAttribute("Rebirths") :: number?) or 0
	if str >= GameConfig.GetRebirthStrengthCost(rebs) and wins >= GameConfig.GetRebirthWinsCost(rebs) then
		rebMainBtn.Visible = false
		rebConfRow.Visible = true
	else
		Motion.Play(rebGui.Sons, "Refus")
		Motion.Shake(rebMainBtn)
		Motion.Float(rebMainBtn, "Requirements not met!", UI.Colors.FloatError)
	end
end)
rebConfNo.Activated:Connect(function()
	rebConfRow.Visible = false
	rebMainBtn.Visible = true
end)
rebConfYes.Activated:Connect(function()
	rebConfRow.Visible = false
	rebMainBtn.Visible = true
	RequestRebirth:FireServer()
end)

-- 4. Quests
for _, c in ipairs(qstGui.Fenetre.Corps.Liste:GetChildren()) do
	local qId = c:GetAttribute("QuestId")
	local btn = c:FindFirstChild("ClaimBtn")
	if qId and btn and btn:IsA("ImageButton") then
		btn.Activated:Connect(function()
			ClaimRetentionReward:FireServer({ Kind = "Quest", Id = qId })
		end)
	end
end

-- 5. Achievements
for _, c in ipairs(achGui.Fenetre.Corps.Liste:GetChildren()) do
	local aId = c:GetAttribute("AchId")
	local btn = c:FindFirstChild("ClaimBtn")
	if aId and btn and btn:IsA("ImageButton") then
		btn.Activated:Connect(function()
			ClaimRetentionReward:FireServer({ Kind = "Achievement", Id = aId })
		end)
	end
end

-- 6. Daily Rewards
for d = 1, 7 do
	local tile = dayGui.Fenetre.Corps.Jours:FindFirstChild("Jour_" .. d)
	local btn = tile and tile:FindFirstChild("Bouton")
	if btn and btn:IsA("ImageButton") then
		btn.Activated:Connect(function()
			ClaimRetentionReward:FireServer({ Kind = "Daily", Id = d })
		end)
	end
end

-- ============================================================================
-- NOTIFICATIONS (Gold Reward Banner + Toast Pill)
-- ============================================================================
local banner = recGui:WaitForChild("Banner") :: Frame
local toastPill = recGui:WaitForChild("ToastPill") :: Frame
local bannerBusy = false
local bannerQueue = {}

local function showRewardBanner(title: string, detail: string, iconPath: string?)
	table.insert(bannerQueue, { Title = title, Detail = detail, Icon = iconPath })
	if bannerBusy then return end
	bannerBusy = true
	task.spawn(function()
		while #bannerQueue > 0 do
			local item = table.remove(bannerQueue, 1)
			banner.Titre.Text = item.Title
			banner.Detail.Text = item.Detail
			if item.Icon then banner.Icone.Image = Icons.Get(item.Icon) end
			Motion.ShowBanner(banner, 2.8, recSounds)
		end
		bannerBusy = false
	end)
end

local toastToken = 0
local function showToast(msg: string, isError: boolean?)
	toastToken += 1
	local tok = toastToken
	toastPill.Texte.Text = msg
	toastPill.Texte.TextColor3 = if isError then UI.Colors.FloatError else Color3.new(1, 1, 1)
	toastPill.Visible = true
	local sc = toastPill:FindFirstChild("WindowScale") :: UIScale?
	if sc then sc.Scale = Motion.ScreenScale() * 0.9 end
	if isError then Motion.Play(recSounds, "Refus") else Motion.Play(recSounds, "Clic") end
	task.delay(2.6, function()
		if toastToken == tok then toastPill.Visible = false end
	end)
end

local function fmtRewardPair(cash: number?, wins: number?): string
	local parts = {}
	if cash and cash > 0 then table.insert(parts, "+$" .. GameConfig.FormatNumber(cash)) end
	if wins and wins > 0 then table.insert(parts, "+" .. GameConfig.FormatNumber(wins) .. " Wins") end
	return table.concat(parts, "  ")
end

FeedbackEvent.OnClientEvent:Connect(function(payload)
	if type(payload) ~= "table" then return end
	local k = payload.Kind
	if k == "ArmEvolved" and payload.PlayerUserId == player.UserId then
		showRewardBanner("ARM EVOLVED!", string.format("Tier %d — %s", payload.TierId or 2, tostring(payload.TierName)), "Main/Lighting/Lighting 1st Outline")
	elseif k == "RebirthSuccess" then
		if menuObjs.MenuRebirth then menuObjs.MenuRebirth.Close() end
		showRewardBanner(string.format("REBIRTH #%d!", payload.Rebirths or 1), string.format("Permanent %.2fx STR Boost!", payload.RebirthMultiplier or 1.65), "Main/Rebirth and Auto Open/Rebirth 1st Outline")
	elseif k == "WorldUnlocked" then
		showRewardBanner("WORLD UNLOCKED!", tostring(payload.WorldName) .. " is now open!", "Nature/Planet/Hell Planet 1st Outline")
	elseif k == "WorldTraveled" then
		if menuObjs.MenuWorlds then menuObjs.MenuWorlds.Close() end
		showToast(string.format("Arrived at %s (+%d Base STR)!", tostring(payload.WorldName), payload.BaseStrengthPerPunch or 1), false)
	elseif k == "WallReward" then
		showToast(string.format("%s Smashed! %s", tostring(payload.WallName), fmtRewardPair(payload.CashReward, payload.WinsReward)), false)
	elseif k == "UpgradePurchased" then
		Motion.Play(recSounds, "Achat")
		if lastBuyBtn and lastBuyBtn.Parent then
			Motion.Float(lastBuyBtn, string.format("%s Lv.%d!", tostring(payload.UpgradeName), payload.NewLevel or 1), UI.Colors.FloatSuccess)
		end
		showToast(string.format("%s Upgraded (Lv.%d)!", tostring(payload.UpgradeName), payload.NewLevel or 1), false)
	elseif k == "UpgradeDenied" then
		if lastBuyBtn and lastBuyBtn.Parent then
			Motion.Shake(lastBuyBtn)
			Motion.Float(lastBuyBtn, tostring(payload.Reason or "Cannot buy!"), UI.Colors.FloatError)
		end
		showToast(tostring(payload.Reason or "Cannot purchase!"), true)
	elseif k == "WallLocked" then
		showToast(string.format("Need %s STR for %s!", GameConfig.FormatNumber(payload.RequiredStrength or 0), tostring(payload.WallName)), true)
	elseif k == "WorldLocked" then
		showToast(string.format("Need %d Lifetime TotalWins for %s!", payload.RequiredTotalWins or 150, tostring(payload.WorldName)), true)
	elseif k == "RebirthDenied" or k == "RetentionDenied" then
		showToast(tostring(payload.Reason or "Not ready yet!"), true)
	elseif k == "QuestClaimed" then
		showRewardBanner("QUEST CLAIMED!", tostring(payload.Title) .. " · " .. fmtRewardPair(payload.RewardCash, payload.RewardWins), "Item/Scroll/Golden Scroll 1st Outline")
	elseif k == "AchievementUnlocked" then
		showRewardBanner("ACHIEVEMENT!", tostring(payload.Title) .. " — Claim in Achieve!", "Item/Trophy/Golden Trophy 1st Outline")
	elseif k == "AchievementClaimed" then
		showRewardBanner("ACHIEVEMENT CLAIMED!", tostring(payload.Title) .. " · " .. fmtRewardPair(payload.RewardCash, payload.RewardWins), "Item/Medal/Golden Medal 1st Outline")
	elseif k == "DailyClaimed" then
		showRewardBanner("DAILY REWARD!", tostring(payload.Title) .. " · " .. fmtRewardPair(payload.RewardCash, payload.RewardWins), "Item/Calendar/Calendar 1st Outline")
	end
end)

-- ============================================================================
-- DATA SYNC (Reads ONLY Server-Authoritative Attributes)
-- ============================================================================
local function formatWithCommas(n: number): string
	local s = tostring(math.floor(n))
	local rev = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (rev:gsub("^,", ""))
end

local function setCardState(card: Frame, stockTxt: string, btnTxt: string, theme: string, disabled: boolean)
	local st = card:FindFirstChild("Stock")
	if st and st:IsA("TextLabel") then st.Text = stockTxt end
	local btn = card:FindFirstChild("AchatArgent")
	if btn and btn:IsA("ImageButton") then
		UI.SetButtonText(btn, btnTxt)
		UI.Recolor(btn, theme)
		UI.SetDisabled(btn, disabled)
	end
end

local function refreshAll()
	local str = (player:GetAttribute("Strength") :: number?) or 0
	local cash = (player:GetAttribute("Cash") :: number?) or 0
	local wins = (player:GetAttribute("Wins") :: number?) or 0
	local totalWins = (player:GetAttribute("TotalWins") :: number?) or 0
	local rebs = (player:GetAttribute("Rebirths") :: number?) or 0
	local curWorld = (player:GetAttribute("CurrentWorld") :: number?) or 1
	local w2Unl = player:GetAttribute("World2Unlocked") == true
	local glv = (player:GetAttribute("GlovesLevel") :: number?) or 0
	local mlt = (player:GetAttribute("MultiplierLevel") :: number?) or 0
	local eqp = (player:GetAttribute("World2EquipLevel") :: number?) or 0
	local tmp = (player:GetAttribute("ForgeTemperingLevel") :: number?) or 0
	local autoUnl = player:GetAttribute("AutoTrainUnlocked") == true
	local autoOn = player:GetAttribute("AutoTrainEnabled") == true

	-- 1. Top Evolution & World Header
	local tier = GameConfig.GetTierForStrength(str)
	local nextTier = GameConfig.ArmTiers[tier.Id + 1]
	local rebMult = GameConfig.GetRebirthMultiplier(rebs)
	local wName = (WorldConfig.Worlds[curWorld] and WorldConfig.Worlds[curWorld].Name) or "Meadow Plaza"
	tierHeader.Text = string.format("Tier %d · %s", tier.Id, tier.Name)
	worldRebMeta.Text = string.format("W%d: %s · R%d (%.2fx)", curWorld, wName, rebs, rebMult)
	if nextTier then
		local prevMin = tier.MinStrength or 0
		local frac = math.clamp((str - prevMin) / math.max(1, nextTier.MinStrength - prevMin), 0, 1)
		evoFill.Size = UDim2.fromScale(frac, 1)
		evoVal.Text = string.format("%s / %s STR -> %s", GameConfig.FormatNumber(str), GameConfig.FormatNumber(nextTier.MinStrength), nextTier.Name)
	else
		evoFill.Size = UDim2.fromScale(1, 1)
		evoVal.Text = string.format("%s STR · MAX TIER!", GameConfig.FormatNumber(str))
	end

	-- 2. Bottom-Left Stats
	local cashStr = "$" .. formatWithCommas(cash)
	cashText.Text = cashStr; cashShadow.Text = cashStr
	strVal.Text = GameConfig.FormatNumber(str) .. " STR"
	winsVal.Text = GameConfig.FormatNumber(wins) .. " Wins"
	local twLine = if w2Unl then string.format("TotalWins: %s  ·  World 2 UNLOCKED", GameConfig.FormatNumber(totalWins))
		else string.format("TotalWins: %s / 150  (World 2)", GameConfig.FormatNumber(totalWins))
	totalWinsText.Text = twLine; totalWinsShadow.Text = twLine

	-- 3. Auto-Train HUD Tile
	if not autoUnl then
		UI.SetButtonText(autoBtn, "Auto 🔒")
		UI.Recolor(autoBtn, "gray")
	elseif autoOn then
		UI.SetButtonText(autoBtn, "Auto ON")
		UI.Recolor(autoBtn, "green")
	else
		UI.SetButtonText(autoBtn, "Auto OFF")
		UI.Recolor(autoBtn, "red")
	end

	-- 4. Upgrades Menu Cards
	local gCfg = GameConfig.Upgrades.Items.Gloves
	local mCfg = GameConfig.Upgrades.Items.Multiplier
	local aCfg = GameConfig.Upgrades.Items.AutoTrain
	local eCfg = GameConfig.Upgrades.Items.World2Equip
	local tCfg = GameConfig.Upgrades.Items.ForgeTempering

	-- Core Gloves (Lv 0..5)
	local cGlv = upgList:FindFirstChild("Carte_Gloves") :: Frame?
	if cGlv then
		if glv >= 5 then setCardState(cGlv, "Core Max (Lv." .. glv .. ")", "MAXED", "gray", true)
		else
			local p = gCfg.Prices[glv + 1]
			setCardState(cGlv, string.format("Lv.%d/5 (+%d -> +%d)", glv, glv > 0 and gCfg.BonusPerLevel[glv] or 0, gCfg.BonusPerLevel[glv + 1]),
				"$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end
	-- Core Multiplier (Lv 0..5)
	local cMlt = upgList:FindFirstChild("Carte_Multiplier") :: Frame?
	if cMlt then
		if mlt >= 5 then setCardState(cMlt, "Core Max (Lv." .. mlt .. ")", "MAXED", "gray", true)
		else
			local p = mCfg.Prices[mlt + 1]
			setCardState(cMlt, string.format("Lv.%d/5 (%.1fx -> %.1fx)", mlt, mlt > 0 and mCfg.Multipliers[mlt] or 1.0, mCfg.Multipliers[mlt + 1]),
				"$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end
	-- Auto-Train
	local cAuto = upgList:FindFirstChild("Carte_AutoTrain") :: Frame?
	if cAuto then
		if autoUnl then
			setCardState(cAuto, if autoOn then "Owned · Status: ENABLED" else "Owned · Status: DISABLED", "OWNED", "gray", true)
		else
			local p = aCfg.Prices[1]
			setCardState(cAuto, "Interval: 0.75s", "$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end
	-- World 2 Forged Gloves (Lv 6..10)
	local cFGlv = upgList:FindFirstChild("Carte_ForgedGloves") :: Frame?
	if cFGlv then
		if not w2Unl then setCardState(cFGlv, "Unlock World 2 (150 TotalWins)", "LOCKED", "red", true)
		elseif glv < 5 then setCardState(cFGlv, "Max Core Gloves Lv.5 First", "REQ LV.5", "gray", true)
		elseif glv >= 10 then setCardState(cFGlv, "Lv.10/10 MAX (+130)", "MAXED", "gray", true)
		else
			local p = gCfg.Prices[glv + 1]
			setCardState(cFGlv, string.format("Lv.%d/10 (+%d -> +%d)", glv, gCfg.BonusPerLevel[glv], gCfg.BonusPerLevel[glv + 1]),
				"$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end
	-- World 2 Foundry Multiplier (Lv 6..10)
	local cFMlt = upgList:FindFirstChild("Carte_FoundryMult") :: Frame?
	if cFMlt then
		if not w2Unl then setCardState(cFMlt, "Unlock World 2 (150 TotalWins)", "LOCKED", "red", true)
		elseif mlt < 5 then setCardState(cFMlt, "Max Core Mult Lv.5 First", "REQ LV.5", "gray", true)
		elseif mlt >= 10 then setCardState(cFMlt, "Lv.10/10 MAX (19.0x)", "MAXED", "gray", true)
		else
			local p = mCfg.Prices[mlt + 1]
			setCardState(cFMlt, string.format("Lv.%d/10 (%.1fx -> %.1fx)", mlt, mCfg.Multipliers[mlt], mCfg.Multipliers[mlt + 1]),
				"$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end
	-- World 2 Equipment (1..3)
	for i = 1, 3 do
		local ce = upgList:FindFirstChild("Carte_Equip_" .. i) :: Frame?
		if ce then
			local p = eCfg.Prices[i]
			if eqp >= i then setCardState(ce, "Owned (+ " .. eCfg.BaseStrength[i] .. " Base STR)", "OWNED", "gray", true)
			elseif not w2Unl then setCardState(ce, "Unlock World 2 First", "LOCKED", "red", true)
			elseif eqp < i - 1 then setCardState(ce, "Buy Previous Station First", "LOCKED", "gray", true)
			else setCardState(ce, "Available · Req " .. GameConfig.FormatNumber(eCfg.RequiredStrength[i]) .. " STR", "$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
			end
		end
	end
	-- Forge Tempering (Permanent Lv 1..5)
	local cTmp = upgList:FindFirstChild("Carte_ForgeTempering") :: Frame?
	if cTmp then
		local curDmg, curCash = tmp * 8, tmp * 5
		if not w2Unl then setCardState(cTmp, "Unlock World 2 First", "LOCKED", "red", true)
		elseif tmp >= 5 then setCardState(cTmp, "MAX (+40% Dmg / +25% Cash)", "MAXED", "gray", true)
		else
			local p = tCfg.Prices[tmp + 1]
			setCardState(cTmp, string.format("Lv.%d/5 (+%d%%->+%d%% Dmg, +%d%%->+%d%% $)", tmp, curDmg, curDmg + 8, curCash, curCash + 5),
				"$" .. GameConfig.FormatNumber(p), if cash >= p then "cash" else "red", false)
		end
	end

	-- 5. World Travel Menu
	local twPill = wldGui.Fenetre:FindFirstChild("TotalWinsPill")
	if twPill and twPill:FindFirstChild("Texte") then
		twPill.Texte.Text = string.format('Lifetime TotalWins: <font color="#FFD23F">%s</font>', GameConfig.FormatNumber(totalWins))
	end
	local w1Card = wldGui.Fenetre.Corps:FindFirstChild("World_1")
	local w2Card = wldGui.Fenetre.Corps:FindFirstChild("World_2")
	if w1Card then
		local b1 = w1Card:FindFirstChild("TravelBtn") :: ImageButton
		if curWorld == 1 then w1Card.Status.Text = "CURRENT WORLD"; UI.SetButtonText(b1, "CURRENT"); UI.Recolor(b1, "gray"); UI.SetDisabled(b1, true)
		else w1Card.Status.Text = "UNLOCKED"; UI.SetButtonText(b1, "TRAVEL"); UI.Recolor(b1, "green"); UI.SetDisabled(b1, false) end
	end
	if w2Card then
		local b2 = w2Card:FindFirstChild("TravelBtn") :: ImageButton
		if curWorld == 2 then w2Card.Status.Text = "CURRENT WORLD"; UI.SetButtonText(b2, "CURRENT"); UI.Recolor(b2, "gray"); UI.SetDisabled(b2, true)
		elseif w2Unl then w2Card.Status.Text = "UNLOCKED"; UI.SetButtonText(b2, "TRAVEL"); UI.Recolor(b2, "green"); UI.SetDisabled(b2, false)
		else w2Card.Status.Text = string.format("LOCKED (%s / 150 TotalWins)", GameConfig.FormatNumber(totalWins)); UI.SetButtonText(b2, "LOCKED"); UI.Recolor(b2, "red"); UI.SetDisabled(b2, true) end
	end

	-- 6. Rebirth Menu
	local reqStr = GameConfig.GetRebirthStrengthCost(rebs)
	local reqWins = GameConfig.GetRebirthWinsCost(rebs)
	local nextMult = GameConfig.GetRebirthMultiplier(rebs + 1)
	local canReb = (str >= reqStr and wins >= reqWins)
	rebBody.Actuel.Rang.Text = "Rebirth " .. rebs
	rebBody.Actuel.Multi.Text = string.format("%.2fx STR", rebMult)
	rebBody.Suivant.Rang.Text = "Rebirth " .. (rebs + 1)
	rebBody.Suivant.Multi.Text = string.format("%.2fx STR", nextMult)
	rebBody.Conditions.BarreStr.Remplissage.Size = UDim2.fromScale(math.clamp(str / math.max(1, reqStr), 0, 1), 1)
	rebBody.Conditions.BarreStr.Valeur.Text = string.format("STR: %s / %s", GameConfig.FormatNumber(str), GameConfig.FormatNumber(reqStr))
	rebBody.Conditions.BarreWins.Remplissage.Size = UDim2.fromScale(math.clamp(wins / math.max(1, reqWins), 0, 1), 1)
	rebBody.Conditions.BarreWins.Valeur.Text = string.format("Spendable Wins: %s / %s", GameConfig.FormatNumber(wins), GameConfig.FormatNumber(reqWins))
	UI.Recolor(rebMainBtn, if canReb then "green" else "red")
	UI.SetButtonText(rebMainBtn, if canReb then "Rebirth" else "Need Requirements")
	local rbNb = rebBtn:FindFirstChild("Nouveau")
	if rbNb then rbNb.Visible = canReb end

	-- 7. Quests, Achievements & Daily Rewards
	local rawRet = player:GetAttribute("RetentionStateJSON")
	local qClaimable, aClaimable, dClaimable = 0, 0, 0
	if type(rawRet) == "string" and #rawRet > 2 then
		local okDec, rs = pcall(function() return HttpService:JSONDecode(rawRet) end)
		if okDec and type(rs) == "table" then
			local dProg, dClaim = rs.dProg or {}, rs.dClaim or {}
			local wProg, wClaim = rs.wProg or {}, rs.wClaim or {}
			local aMet, aUnl, aClaim = rs.aMet or {}, rs.aUnl or {}, rs.aClaim or {}
			local drLast, drCycle, utcDay = rs.drLast or 0, rs.drCycle or 0, rs.utcDay or 0

			local function syncQ(tbl, prog, clm)
				for _, q in ipairs(tbl) do
					local card = qstGui.Fenetre.Corps.Liste:FindFirstChild("Quest_" .. q.Id)
					if card then
						local cur = math.min(q.Target, prog[q.Id] or 0)
						local isClm = clm[q.Id] == true
						card.Barre.Remplissage.Size = UDim2.fromScale(math.clamp(cur / math.max(1, q.Target), 0, 1), 1)
						card.Barre.Valeur.Text = string.format("%s / %s", GameConfig.FormatNumber(cur), GameConfig.FormatNumber(q.Target))
						local btn = card.ClaimBtn :: ImageButton
						if isClm then UI.SetButtonText(btn, "CLAIMED"); UI.Recolor(btn, "gray"); UI.SetDisabled(btn, true)
						elseif cur >= q.Target then qClaimable += 1; UI.SetButtonText(btn, "CLAIM!"); UI.Recolor(btn, "green"); UI.SetDisabled(btn, false)
						else UI.SetButtonText(btn, "IN PROG"); UI.Recolor(btn, "red"); UI.SetDisabled(btn, true) end
					end
				end
			end
			syncQ(QuestConfig.Daily, dProg, dClaim)
			syncQ(QuestConfig.Weekly, wProg, wClaim)

			for _, a in ipairs(AchievementConfig.List) do
				local card = achGui.Fenetre.Corps.Liste:FindFirstChild("Ach_" .. a.Id)
				if card then
					local cur = math.min(a.Target, aMet[a.Metric] or 0)
					local unl = aUnl[a.Id] == true
					local isClm = aClaim[a.Id] == true
					card.Barre.Remplissage.Size = UDim2.fromScale(math.clamp(cur / math.max(1, a.Target), 0, 1), 1)
					card.Barre.Valeur.Text = string.format("%s / %s", GameConfig.FormatNumber(cur), GameConfig.FormatNumber(a.Target))
					local btn = card.ClaimBtn :: ImageButton
					if isClm then UI.SetButtonText(btn, "CLAIMED"); UI.Recolor(btn, "gray"); UI.SetDisabled(btn, true)
					elseif unl then aClaimable += 1; UI.SetButtonText(btn, "CLAIM!"); UI.Recolor(btn, "green"); UI.SetDisabled(btn, false)
					else UI.SetButtonText(btn, "LOCKED"); UI.Recolor(btn, "red"); UI.SetDisabled(btn, true) end
				end
			end

			local canClaimDaily = drLast < utcDay
			local nextCycleDay = (drCycle % DailyRewardConfig.CycleLength) + 1
			for d = 1, 7 do
				local tile = dayGui.Fenetre.Corps.Jours:FindFirstChild("Jour_" .. d)
				if tile then
					local btn = tile.Bouton :: ImageButton
					local done = (d <= drCycle) and not (drCycle == DailyRewardConfig.CycleLength and canClaimDaily)
					if done then UI.SetButtonText(btn, "CLAIMED"); UI.Recolor(btn, "gray"); UI.SetDisabled(btn, true)
					elseif d == nextCycleDay and canClaimDaily then dClaimable += 1; UI.SetButtonText(btn, "CLAIM"); UI.Recolor(btn, "green"); UI.SetDisabled(btn, false)
					else UI.SetButtonText(btn, "LOCKED"); UI.Recolor(btn, "red"); UI.SetDisabled(btn, true) end
				end
			end
		end
	end

	local function setBadge(btn: ImageButton, cnt: number)
		local nb = btn:FindFirstChild("Nouveau")
		if nb then
			nb.Visible = cnt > 0
			local tl = nb:FindFirstChild("TextLabel")
			if tl and tl:IsA("TextLabel") then tl.Text = if cnt > 1 then tostring(math.min(9, cnt)) else "!" end
		end
	end
	setBadge(dailyBtn, dClaimable)
	setBadge(qstBtn, qClaimable)
	setBadge(achBtn, aClaimable)
end

-- ============================================================================
-- DEDICATED 4-VIEWPORT RESPONSIVE LAYOUT (Desktop / Tablet / Landscape / Portrait)
-- ============================================================================
local function applyResponsiveLayout()
	local qa = hudGui:GetAttribute("QATestViewport")
	local vp = if typeof(qa) == "Vector2" and qa.X > 100 and qa.Y > 100 then qa
		else (workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720))

	if typeof(qa) == "Vector2" and qa.X > 100 then
		stage.Size = UDim2.fromOffset(qa.X, qa.Y)
		stage.ClipsDescendants = true
	else
		stage.Size = UDim2.fromScale(1, 1)
		stage.ClipsDescendants = false
	end

	local w, h = vp.X, vp.Y
	local isPortrait = (h > w and w <= 600)
	local isLandscapePhone = (w > h and h <= 520)
	local isTablet = (not isPortrait and not isLandscapePhone and w <= 1100)

	local topSc = topEvo:FindFirstChild("WindowScale") :: UIScale
	local leftSc = leftMenu:FindFirstChild("WindowScale") :: UIScale
	local statSc = statsBox:FindFirstChild("WindowScale") :: UIScale
	local punchSc = punchDock:FindFirstChild("WindowScale") :: UIScale

	if isPortrait then
		-- Phone Portrait (390x844): Compact header + stats directly below header (joystick 100% clear!) + right mini-dock + Punch above Jump!
		topSc.Scale = math.clamp((w - 16) / 456, 0.68, 0.84)
		topEvo.Position = UDim2.new(0.5, 0, 0, 6)

		statSc.Scale = math.clamp((w - 24) / 330, 0.72, 0.84)
		statsBox.AnchorPoint = Vector2.new(0.5, 0)
		statsBox.Position = UDim2.new(0.5, 0, 0, math.floor(80 * topSc.Scale) + 12)

		leftSc.Scale = 0.62
		leftMenu.AnchorPoint = Vector2.new(1, 0.5)
		leftMenu.Position = UDim2.new(1, -8, 0.5, 16)

		punchSc.Scale = 0.80
		punchDock.AnchorPoint = Vector2.new(1, 1)
		punchDock.Position = UDim2.new(1, -14, 1, -162) -- Strictly ABOVE mobile Jump button!
	elseif isLandscapePhone then
		-- Phone Landscape (844x390): Top-left stats (joystick clear!) + compact top header + top-right menu + Punch LEFT of Jump!
		topSc.Scale = 0.64
		topEvo.Position = UDim2.new(0.5, -18, 0, 4)

		statSc.Scale = 0.60
		statsBox.AnchorPoint = Vector2.new(0, 0)
		statsBox.Position = UDim2.new(0, 10, 0, 6)

		leftSc.Scale = 0.54
		leftMenu.AnchorPoint = Vector2.new(1, 0)
		leftMenu.Position = UDim2.new(1, -10, 0, 6)

		punchSc.Scale = 0.76
		punchDock.AnchorPoint = Vector2.new(1, 1)
		punchDock.Position = UDim2.new(1, -142, 1, -14) -- Strictly LEFT of mobile Jump button!
	elseif isTablet then
		-- Tablet (1024x768)
		topSc.Scale = 0.90
		topEvo.Position = UDim2.new(0.5, 0, 0, 8)

		leftSc.Scale = 0.78
		leftMenu.AnchorPoint = Vector2.new(0, 0.5)
		leftMenu.Position = UDim2.new(0, 12, 0.5, -14)

		statSc.Scale = 0.84
		statsBox.AnchorPoint = Vector2.new(0, 1)
		statsBox.Position = UDim2.new(0, 12, 1, -12)

		punchSc.Scale = 0.92
		punchDock.AnchorPoint = Vector2.new(1, 1)
		punchDock.Position = UDim2.new(1, -18, 1, -20)
	else
		-- Desktop (1280x720+)
		local s = math.clamp(math.min(w / 1150, h / 680), 0.78, 1.10)
		topSc.Scale = s
		topEvo.Position = UDim2.new(0.5, 0, 0, 8)

		leftSc.Scale = s * 0.88
		leftMenu.AnchorPoint = Vector2.new(0, 0.5)
		leftMenu.Position = UDim2.new(0, 14, 0.5, -14)

		statSc.Scale = s * 0.94
		statsBox.AnchorPoint = Vector2.new(0, 1)
		statsBox.Position = UDim2.new(0, 14, 1, -12)

		punchSc.Scale = s * 0.96
		punchDock.AnchorPoint = Vector2.new(1, 1)
		punchDock.Position = UDim2.new(1, -18, 1, -18)
	end

	-- Clamp every menu Fenetre WindowScale so windows + tabs + X never clip on narrow viewports!
	for _, g in ipairs(menuGuis) do
		local fen = g:FindFirstChild("Fenetre") :: Frame?
		local wsc = fen and fen:FindFirstChild("WindowScale") :: UIScale?
		if fen and wsc then
			local extraW = if fen:FindFirstChild("Onglets") then 112 else 0
			local fitW = (w - 20) / (fen.Size.X.Offset + extraW)
			local fitH = (h - 28) / fen.Size.Y.Offset
			wsc.Scale = math.clamp(math.min(fitW, fitH), 0.44, 1.12)
			fen.Position = if extraW > 0 then UDim2.new(0.5, -math.floor(extraW * wsc.Scale * 0.45), 0.5, 0) else UDim2.fromScale(0.5, 0.5)
		end
	end
end

applyResponsiveLayout()
hudGui:GetAttributeChangedSignal("QATestViewport"):Connect(applyResponsiveLayout)
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveLayout)
end

for _, attr in ipairs({
	"Strength", "Cash", "Wins", "TotalWins", "Rebirths", "CurrentWorld", "World2Unlocked",
	"GlovesLevel", "MultiplierLevel", "World2EquipLevel", "ForgeTemperingLevel",
	"AutoTrainUnlocked", "AutoTrainEnabled", "RetentionStateJSON", "RetentionClaimableCount",
}) do
	player:GetAttributeChangedSignal(attr):Connect(refreshAll)
end
refreshAll()
print("[+1 Arm Strength] StudHUDController initialized (8 Stud UI ScreenGuis active).")

