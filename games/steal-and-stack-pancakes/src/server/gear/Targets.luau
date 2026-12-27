--!strict
-- Finds who a hit reaches: players and bots, but nobody who was just hit.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Characters = require(Shared.logic.Characters)

local Server = script.Parent.Parent
local Bots = require(Server.bots.Bots)
local PlayerData = require(Server.data.PlayerData)
local Knockdown = require(Server.gear.Knockdown)
local LoosePancakes = require(Server.pancakes.LoosePancakes)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local Targets = {}

export type Target = { character: Model, root: BasePart, player: Player? } -- player is nil for a bot

local function isImmune(player: Player): boolean
	local session = PlayerData.getSession(player)
	return not session or session.ImmuneUntil > os.clock()
end

local function allTargets(attacker: Player): { Target }
	local targets: { Target } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = Characters.livingRoot(player)
		if
			player ~= attacker
			and character
			and root
			and not isImmune(player)
			and not Knockdown.isProtected(character)
		then
			table.insert(targets, { character = character, root = root, player = player })
		end
	end
	for _, bot in ipairs(Bots.targets()) do
		if not Knockdown.isProtected(bot.model) then
			table.insert(targets, { character = bot.model, root = bot.root, player = nil })
		end
	end
	return targets
end

local FACING = 0.3 -- how directly in front a target must be (1 = straight ahead, 0 = beside)

-- The closest target in front of a player.
function Targets.inFront(attacker: Player, range: number): Target?
	local root = Characters.livingRoot(attacker)
	if not root then
		return nil
	end
	local best: Target? = nil
	local bestDistance = math.huge
	for _, target in ipairs(allTargets(attacker)) do
		local offset = target.root.Position - root.Position
		local distance = offset.Magnitude
		local isAhead = distance <= 1 or root.CFrame.LookVector:Dot(offset.Unit) >= FACING
		if distance <= range and distance < bestDistance and isAhead then
			best, bestDistance = target, distance
		end
	end
	return best
end

function Targets.around(attacker: Player, center: Vector3, range: number): { Target }
	local found = {}
	for _, target in ipairs(allTargets(attacker)) do
		if (target.root.Position - center).Magnitude <= range then
			table.insert(found, target)
		end
	end
	return found
end

-- A hit that does nothing feels like a bug, so tell the attacker when someone was protected.
function Targets.explainMiss(attacker: Player, range: number)
	local root = Characters.livingRoot(attacker)
	if not root then
		return
	end
	local now = os.clock()
	for _, other in ipairs(Players:GetPlayers()) do
		local session = PlayerData.getSession(other)
		local otherRoot = Characters.livingRoot(other)
		if
			other ~= attacker
			and session
			and otherRoot
			and session.ImmuneUntil > now
			and (otherRoot.Position - root.Position).Magnitude <= range
		then
			Notify:FireClient(
				attacker,
				("🛡 %s is protected for %ds"):format(other.DisplayName, math.ceil(session.ImmuneUntil - now)),
				"info"
			)
			return
		end
	end
end

function Targets.nameOf(target: Target): string
	return if target.player then target.player.DisplayName else target.character.Name
end

-- Knocks pancakes off a target. Returns how many fell.
function Targets.knockPancakes(target: Target, count: number, attacker: Player): number
	if target.player then
		return LoosePancakes.dropFromStack(target.player, count, 1.5)
	end
	return Bots.knockPancakes(target.character, count, attacker)
end

return Targets
