--!strict
-- Coin purchases: plate and balance upgrades, and the pan ladder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local Format = require(Shared.logic.Format)
local GearMath = require(Shared.logic.GearMath)
local ShopMath = require(Shared.logic.ShopMath)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local GearTools = require(Server.gear.GearTools)

local Remotes = ReplicatedStorage.Remotes
local Sfx = Remotes.Sfx :: RemoteEvent
local BuyUpgradeRemote = Remotes.BuyUpgrade :: RemoteFunction
local BuyGearRemote = Remotes.BuyGear :: RemoteFunction

local Shop = {}

local function buyUpgrade(player: Player, key: any): (boolean, string)
	local def = if type(key) == "string" then EconomySettings.Upgrades[key] else nil
	local profile = PlayerData.getProfile(player)
	if not def then
		return false, "Unknown upgrade"
	elseif not profile then
		return false, "Data not loaded yet"
	end
	local levels = profile.Upgrades :: { [string]: number }
	local level = levels[key]
	if level >= def.maxLevel then
		return false, "Max level"
	end
	local cost = ShopMath.upgradeCost(key, level)
	if profile.Coins < cost then
		return false, ("Need $%s"):format(Format.short(cost))
	end
	profile.Coins -= cost
	levels[key] = level + 1
	PlayerData.sync(player)
	Sfx:FireClient(player, "buy")
	return true, ("%s is now level %d"):format(def.name, level + 1)
end

local function buyGear(player: Player, key: any): (boolean, string)
	local gear = if type(key) == "string" then GearMath.byKey(key) else nil
	local profile = PlayerData.getProfile(player)
	if not gear or not profile then
		return false, "Unknown gear"
	elseif gear.passId or gear.consumable then
		return false, "That one is a Robux item"
	elseif profile.Gear[gear.key] or gear.cost == 0 then
		return false, "Already owned"
	elseif profile.Rebirths < gear.rebirth then
		return false, ("Needs rebirth %d"):format(gear.rebirth)
	elseif profile.Coins < gear.cost then
		return false, ("Need $%s"):format(Format.short(gear.cost))
	end
	profile.Coins -= gear.cost
	profile.Gear[gear.key] = true
	PlayerData.sync(player)
	GearTools.refresh(player)
	Sfx:FireClient(player, "buy")
	return true, ("%s %s bought!"):format(gear.icon, gear.name)
end

function Shop.init()
	BuyUpgradeRemote.OnServerInvoke = buyUpgrade
	BuyGearRemote.OnServerInvoke = buyGear
end

return Shop
