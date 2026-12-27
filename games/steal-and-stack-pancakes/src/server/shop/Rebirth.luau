--!strict
-- Rebirth: trade coins and the required pancakes for a permanent slot, new pans and new griddles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local RebirthMath = require(Shared.logic.RebirthMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local GearTools = require(Server.gear.GearTools)
local CarriedStack = require(Server.pancakes.CarriedStack)
local Plates = require(Server.plates.Plates)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent
local RebirthRemote = Remotes.Rebirth :: RemoteFunction

local Rebirth = {}

-- Takes one of each required pancake off the plate. If any is missing, nothing is taken and its kind is returned.
local function takeRequired(profile: any, required: { string }): string?
	local remaining = table.clone(profile.Slots)
	for _, kind in ipairs(required) do
		local index = table.find(remaining, kind)
		if not index then
			return kind
		end
		table.remove(remaining, index)
	end
	profile.Slots = remaining
	return nil
end

function Rebirth.apply(player: Player)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return
	end
	profile.Rebirths += 1
	PlayerData.sync(player)
	CarriedStack.refresh(player)
	Plates.render(player)
	GearTools.refresh(player) -- some gear was waiting for this rebirth
	Sfx:FireClient(player, "rebirth")
	Notify:FireClient(
		player,
		("REBIRTH %d!  +1 plate slot, new pans and griddles unlocked."):format(profile.Rebirths),
		"event"
	)
end

local function buyRebirth(player: Player): (boolean, string)
	local profile = PlayerData.getProfile(player)
	if not profile then
		return false, "Data not loaded yet"
	end
	local cost = RebirthMath.cost(profile.Rebirths)
	if profile.Coins < cost then
		return false, ("Need $%s"):format(Format.short(cost))
	end
	local missing = takeRequired(profile, RebirthMath.requirements(profile.Rebirths + 1))
	if missing then
		return false, ("Put a %s on your plate first"):format(PancakeKinds.name(missing))
	end
	profile.Coins = 0
	Rebirth.apply(player)
	return true, "Reborn"
end

function Rebirth.init()
	RebirthRemote.OnServerInvoke = buyRebirth
end

return Rebirth
