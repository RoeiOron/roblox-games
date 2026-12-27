--!strict
-- Touching a pancake picks it up. Griddle pancakes are free; belt pancakes cost coins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CarryingSettings = require(Shared.settings.Carrying)
local PancakeSettings = require(Shared.settings.Pancakes)
local Characters = require(Shared.logic.Characters)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PlateMath = require(Shared.logic.PlateMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local CarriedStack = require(Server.pancakes.CarriedStack)
local Luck = require(Server.pancakes.Luck)
local PancakeModel = require(Server.pancakes.PancakeModel)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local Pickup = {}

-- Touched fires many times a second, so a pancake repeats its message at most every 2 seconds.
local function warnPlayer(part: BasePart, player: Player, message: string)
	local last = part:GetAttribute("WarnedAt")
	if typeof(last) ~= "number" or os.clock() - last > 2 then
		part:SetAttribute("WarnedAt", os.clock())
		Notify:FireClient(player, message, "bad")
	end
end

-- After being knocked off, a pancake is closed to its old owner for a moment, so the attacker gets a chance.
local function isLockedOut(part: BasePart, player: Player): boolean
	local untilT = part:GetAttribute("NoPickupUntil")
	return part:GetAttribute("NoPickupBy") == player.UserId and typeof(untilT) == "number" and os.clock() < untilT
end

local function remove(part: BasePart)
	part:SetAttribute("Taken", true)
	part:Destroy()
end

local function takeFromBelt(part: BasePart, player: Player, kind: string)
	local profile = PlayerData.getProfile(player)
	local session = PlayerData.getSession(player)
	if not profile or not session then
		return
	end
	local slots = PlateMath.slotsFor(profile)
	local owned = #profile.Slots + #session.Carry
	if #session.Carry >= CarryingSettings.MAX_ITEMS or owned >= slots then
		warnPlayer(part, player, ("Plate full (%d/%d) - sell a pancake at your plate first"):format(owned, slots))
		return
	end
	local price = tonumber(part:GetAttribute("Price")) or 0 -- a dropped pancake has no price
	if profile.Coins < price then
		warnPlayer(
			part,
			player,
			("%s costs $%s - you need $%s more"):format(
				PancakeKinds.name(kind),
				Format.short(price),
				Format.short(price - profile.Coins)
			)
		)
		return
	end
	profile.Coins -= price
	if not CarriedStack.giveCarry(player, kind) then
		return
	end
	remove(part)
	CarriedStack.refresh(player)
	Sfx:FireClient(player, if price > 0 then "buy" else "pickup")
	if price > 0 then
		Notify:FireClient(
			player,
			("Bought %s for $%s - carry it to your plate!"):format(PancakeKinds.name(kind), Format.short(price)),
			"good"
		)
	end
	if PancakeKinds.isLegendary(kind) then
		Notify:FireAllClients(
			("👑 %s grabbed the %s! Slap them before they bank it!"):format(
				player.DisplayName,
				PancakeKinds.name(kind)
			),
			"event"
		)
		Sfx:FireAllClients("rebirth")
	end
end

local function takeFromGriddle(part: BasePart, player: Player, kind: string)
	local tier = PancakeSettings.Tiers[PancakeKinds.parse(kind)]
	local profile = PlayerData.getProfile(player)
	if tier and profile and profile.Rebirths < tier.needRebirth then
		warnPlayer(part, player, ("%s pancakes need Rebirth %d"):format(tier.name, tier.needRebirth))
		return
	end
	-- Lucky Griddle pass: a plain pancake gets a second roll.
	local _, code = PancakeKinds.parse(kind)
	if not code and PlayerData.hasPass(player, "Luck") then
		local extra = Luck.rollMutation()
		if extra then
			kind ..= extra
			Notify:FireClient(player, ("🍀 Lucky!  %s"):format(PancakeKinds.name(kind)), "good")
		end
	end
	if not CarriedStack.give(player, kind) then
		return
	end
	remove(part)
	CarriedStack.refresh(player)
	Sfx:FireClient(player, "pickup")
end

-- Creates a pancake that players can pick up.
function Pickup.create(kind: string, position: Vector3): BasePart
	local part = PancakeModel.build(kind, position)
	part.Touched:Connect(function(hit)
		if part:GetAttribute("Taken") then
			return
		end
		local player = Characters.fromTouch(hit)
		if not player or isLockedOut(part, player) then
			return
		end
		if part:GetAttribute("Carry") == true then
			takeFromBelt(part, player, kind)
		else
			takeFromGriddle(part, player, kind)
		end
	end)
	return part
end

return Pickup
