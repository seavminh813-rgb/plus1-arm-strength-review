--!strict
-- Reusable Server-Authoritative Challenge Coordinator (Phase 5C Hardened).
-- Provides pluggable handler registration, shared server validation, per-player challenge cooldowns,
-- re-entrant payout protection, and centralized reward payout routed strictly through PlayerDataService.
-- Explicitly forbids BreakableWall handling/payouts so WallService remains the SOLE wall authority.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("GameConfig"))
local ChallengeConfig = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ChallengeConfig"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local PlayerDataService = require(script.Parent:WaitForChild("PlayerDataService"))
local WorldService = require(script.Parent:WaitForChild("WorldService"))

export type ChallengeHandler = {
	Start: (player: Player, def: ChallengeConfig.ChallengeDef) -> (boolean, string?),
	Cancel: ((player: Player, def: ChallengeConfig.ChallengeDef) -> ())?,
}

local ChallengeService = {}

local handlersByType: { [string]: ChallengeHandler } = {}
local playerCooldowns: { [Player]: { [string]: number } } = {}
local awardingLock: { [Player]: boolean } = {}

function ChallengeService.RegisterHandler(challengeType: ChallengeConfig.ChallengeType, handler: ChallengeHandler)
	assert(challengeType ~= "BreakableWall", "[ChallengeService] BreakableWall is owned exclusively by WallService.")
	assert(handlersByType[challengeType] == nil, "[ChallengeService] Duplicate handler for " .. challengeType)
	handlersByType[challengeType] = handler
end

function ChallengeService.CanAttemptChallenge(player: Player, challengeId: string): (boolean, string?)
	local def = ChallengeConfig.GetChallenge(challengeId)
	if not def then
		return false, "Unknown challenge."
	end
	if def.ChallengeType == "BreakableWall" then
		return false, "BreakableWall challenges are handled exclusively by WallService."
	end
	if not PlayerDataService.IsReady(player) then
		return false, "Profile not ready."
	end
	if not WorldService.IsPlayerAuthorizedInWorld(player, def.WorldId) then
		return false, "Must be in the challenge's world."
	end
	local stats = PlayerDataService.GetStats(player)
	if not stats then
		return false, "Missing profile."
	end
	if stats.Strength < def.RequiredStrength then
		return false, string.format("Need %s Strength!", GameConfig.FormatNumber(def.RequiredStrength))
	end
	local cds = playerCooldowns[player]
	if cds and cds[challengeId] and os.clock() < cds[challengeId] then
		return false, "Challenge on cooldown."
	end
	return true, nil
end

function ChallengeService.TryStartChallenge(player: Player, challengeId: string): (boolean, string?)
	local ok, reason = ChallengeService.CanAttemptChallenge(player, challengeId)
	if not ok then
		return false, reason
	end
	local def = ChallengeConfig.GetChallenge(challengeId)
	if not def then
		return false, "Unknown challenge."
	end
	local handler = handlersByType[def.ChallengeType]
	if not handler then
		return false, "Challenge type not yet active: " .. def.ChallengeType
	end
	return handler.Start(player, def)
end

-- Centralized server-authoritative reward payout (sole DataStore writer remains PlayerDataService).
-- Rejects BreakableWall (WallService sole authority) and blocks duplicate/re-entrant payouts.
function ChallengeService.AwardChallengeRewards(player: Player, challengeId: string, feedbackPos: Vector3?): boolean
	local def = ChallengeConfig.GetChallenge(challengeId)
	if not def or def.ChallengeType == "BreakableWall" then
		return false
	end
	if not PlayerDataService.IsReady(player) or awardingLock[player] then
		return false
	end

	-- Cooldown guard directly on payout prevents duplicate awards even if a handler fires twice
	local now = os.clock()
	local cds = playerCooldowns[player]
	if cds and cds[challengeId] and now < cds[challengeId] then
		return false
	end

	awardingLock[player] = true
	if def.CooldownSeconds > 0 then
		if not cds then
			cds = {}
			playerCooldowns[player] = cds
		end
		cds[challengeId] = now + def.CooldownSeconds
	end

	local r = def.Rewards
	if r.Cash and r.Cash > 0 then
		PlayerDataService.AddStat(player, "Cash", r.Cash)
	end
	if r.Wins and r.Wins > 0 then
		PlayerDataService.AddStat(player, "Wins", r.Wins)
	end
	if r.Strength and r.Strength > 0 then
		PlayerDataService.AddStat(player, "Strength", r.Strength)
	end
	awardingLock[player] = nil

	Remotes.Get("FeedbackEvent"):FireClient(player, {
		Kind = "ChallengeReward",
		ChallengeId = def.Id,
		ChallengeName = def.Name,
		ChallengeType = def.ChallengeType,
		CashReward = r.Cash or 0,
		WinsReward = r.Wins or 0,
		Position = feedbackPos,
	})
	return true
end

function ChallengeService.Init()
	Players.PlayerRemoving:Connect(function(player)
		playerCooldowns[player] = nil
		awardingLock[player] = nil
	end)
end

return ChallengeService
