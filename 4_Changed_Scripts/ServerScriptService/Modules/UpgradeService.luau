--!strict
-- Server-authoritative Upgrade, Equipment, Forge Tempering, Auto-Train & Rebirth Service (Phase 5D).
-- Uses PlayerDataService.RunTransaction for atomic multi-field mutations with zero yields.
-- Enforces world unlocks, strength requirements, exact server costs, and duplicate rejection.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("WorldConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))
local QuestService = require(script.Parent:WaitForChild("QuestService"))
local AchievementService = require(script.Parent:WaitForChild("AchievementService"))

local UpgradeService = {}

function UpgradeService.TryPurchase(player: Player, upgradeId: any, skipRateLimit: boolean?): (boolean, string?)
	if not skipRateLimit then
		if not Remotes.AllowRate(player, "PurchaseUpgrade", GameConfig.Upgrades.RateLimitPerSecond) then
			return false, "Rate limited."
		end
	end
	if type(upgradeId) ~= "string" then
		Remotes.RecordViolation(player)
		return false, "Invalid upgrade id."
	end
	local itemCfg = (GameConfig.Upgrades.Items :: any)[upgradeId]
	if not itemCfg then
		Remotes.RecordViolation(player)
		return false, "Unknown upgrade."
	end
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end

	local deniedReason: string? = nil
	local newLevel = 0
	local perPunchAfter = 1

	local purchased = PlayerDataService.RunTransaction(player, function(data)
		local currentLevel: number
		if upgradeId == "Gloves" then
			currentLevel = data.GlovesLevel
		elseif upgradeId == "Multiplier" then
			currentLevel = data.MultiplierLevel
		elseif upgradeId == "AutoTrain" then
			currentLevel = if data.AutoTrainUnlocked then 1 else 0
		elseif upgradeId == "World2Equip" then
			currentLevel = data.World2EquipLevel
		elseif upgradeId == "ForgeTempering" then
			currentLevel = data.ForgeTemperingLevel
		else
			deniedReason = "Unsupported upgrade."
			return false
		end

		local cost = GameConfig.GetUpgradeCost(upgradeId, currentLevel)
		if not cost then
			deniedReason = "Already at max level!"
			return false
		end

		local nextLevel = currentLevel + 1

		-- Enforce World unlock requirement (e.g., Gloves/Mult Lv6-10, World2Equip, ForgeTempering require World 2)
		local reqWorld = GameConfig.GetUpgradeRequiredWorld(upgradeId, nextLevel)
		if reqWorld > 1 and not WorldService.HasUnlockedWorld(player, reqWorld) then
			local wCfg = WorldConfig.GetWorld(reqWorld)
			local wName = if wCfg then wCfg.Name else ("World " .. tostring(reqWorld))
			deniedReason = "Unlock " .. wName .. " first!"
			return false
		end

		-- Enforce Strength requirement if configured (e.g., World2Equip: 500 / 2500 / 8000 STR)
		if type(itemCfg.RequiredStrength) == "table" then
			local reqStr = itemCfg.RequiredStrength[nextLevel]
			if type(reqStr) == "number" and data.Strength < reqStr then
				deniedReason = "Need " .. GameConfig.FormatNumber(reqStr) .. " Strength!"
				return false
			end
		end

		if data.Cash < cost then
			deniedReason = "Need $" .. GameConfig.FormatNumber(cost) .. " Cash!"
			return false
		end

		-- Atomic commit (zero yields!)
		data.Cash -= cost
		newLevel = nextLevel
		if upgradeId == "Gloves" then
			data.GlovesLevel = newLevel
		elseif upgradeId == "Multiplier" then
			data.MultiplierLevel = newLevel
		elseif upgradeId == "AutoTrain" then
			data.AutoTrainUnlocked = true
		elseif upgradeId == "World2Equip" then
			data.World2EquipLevel = newLevel
		elseif upgradeId == "ForgeTempering" then
			data.ForgeTemperingLevel = newLevel
		end

		local baseStr = WorldService.GetPlayerBaseStrength(player)
		perPunchAfter = GameConfig.ComputeStrengthPerPunch(data.GlovesLevel, data.MultiplierLevel, data.Rebirths, baseStr)
		return true
	end)

	if not purchased then
		if deniedReason then
			Remotes.Get("FeedbackEvent"):FireClient(player, {
				Kind = "UpgradeDenied",
				UpgradeId = upgradeId,
				Reason = deniedReason,
			})
		end
		return false, deniedReason
	end

	if upgradeId == "AutoTrain" then
		player:SetAttribute("AutoTrainEnabled", true)
	end

	-- Phase 6B server-authoritative retention hooks
	QuestService.RecordEvent(player, "UpgradesBought", 1)
	AchievementService.RecordMetric(player, "UpgradesBought", 1, false)

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "UpgradePurchased",
		UpgradeId = upgradeId,
		UpgradeName = itemCfg.Name,
		NewLevel = newLevel,
		StrengthPerPunch = perPunchAfter,
	})
	return true, nil
end

local function handleToggleAutoTrain(player: Player, desiredState: any)
	if not Remotes.AllowRate(player, "ToggleAutoTrain", 4) then
		return
	end
	if not PlayerDataService.IsReady(player) then
		return
	end
	local stats = PlayerDataService.GetStats(player)
	if not stats or not stats.AutoTrainUnlocked then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "UpgradeDenied",
			UpgradeId = "AutoTrain",
			Reason = "Unlock Auto-Train in Upgrades ($" .. GameConfig.FormatNumber(GameConfig.Upgrades.Items.AutoTrain.Prices[1]) .. " Cash)!",
		})
		return
	end

	local current = player:GetAttribute("AutoTrainEnabled") == true
	local nextState = if type(desiredState) == "boolean" then desiredState else (not current)
	player:SetAttribute("AutoTrainEnabled", nextState)
end

local function handleRequestRebirth(player: Player)
	if not Remotes.AllowRate(player, "RequestRebirth", GameConfig.Rebirth.RateLimitPerSecond) then
		return
	end
	if not PlayerDataService.IsReady(player) then
		return
	end

	local ok, reason = PlayerDataService.PerformRebirth(player)
	if not ok then
		Remotes.Get("FeedbackEvent"):FireClient(player, {
			Kind = "RebirthDenied",
			Reason = reason or "Requirements not met!",
		})
		return
	end

	local stats = PlayerDataService.GetStats(player)
	local rebCount = if stats then stats.Rebirths else 1
	-- Phase 6B server-authoritative retention hooks
	QuestService.RecordEvent(player, "RebirthsDone", 1)
	AchievementService.RecordMetric(player, "Rebirths", rebCount, true)
	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "RebirthSuccess",
		Rebirths = rebCount,
		RebirthMultiplier = GameConfig.GetRebirthMultiplier(rebCount),
	})
end

function UpgradeService.Init()
	Remotes.Get("PurchaseUpgrade").OnServerEvent:Connect(function(player, upgradeId)
		UpgradeService.TryPurchase(player, upgradeId, false)
	end)
	Remotes.Get("ToggleAutoTrain").OnServerEvent:Connect(handleToggleAutoTrain)
	Remotes.Get("RequestRebirth").OnServerEvent:Connect(handleRequestRebirth)
end

return UpgradeService
