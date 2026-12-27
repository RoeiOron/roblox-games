--!strict
-- Wings shop (Gear window, Wings tab). The wings are the glide tiers of Config.Flight.Wings (8 tiers, many to buy): bought with
-- WINS (the trophies a level clear pays), kept forever, one equipped. Glide is the only thing wings change (fuel-only progression).
--   profile.flight.wings       = equipped tier (index into Config.Flight.Wings)
--   profile.flight.wingsOwned  = { ["3"] = true, ... } STRING keys (sparse numeric maps don't survive DataStores / remotes); tier 1 is free
-- On load the equipped tier is always counted as owned (old saves / admin / test hooks).
--
-- Remotes: BuyWings(index), EquipWings(index)
-- API
--   WingService.Owns(profile, index) -> boolean
--   WingService.Buy(player, index) -> boolean      buys (and equips) a tier you don't own yet
--   WingService.Equip(player, index) -> boolean    equips a tier you own
-- FlightService reads profile.flight.wings (GetGear) and rebuilds the wing models when profile.flight changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local WingService = { Priority = 12 }

local WINGS = Config.Flight.Wings

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function validIndex(index: any): boolean
	return RemoteService.Is.Integer(index, 1, #WINGS)
end

function WingService.Owns(profile: any, index: number): boolean
	if index == 1 then
		return true -- Cardboard Wings are free
	end
	local owned = profile.flight and profile.flight.wingsOwned
	return type(owned) == "table" and owned[tostring(index)] == true
end

function WingService.Equip(player: Player, index: number): boolean
	local profile = DataService.Get(player)
	if not profile or not validIndex(index) or not WingService.Owns(profile, index) then
		return false
	end
	if profile.flight.wings == index then
		return true
	end
	DataService.Update(player, function(p)
		p.flight.wings = index
		return "flight"
	end)
	notify(player, fill(Config.Toasts.WingsEquipped, { name = WINGS[index].Name }), "Good")
	return true
end

function WingService.Buy(player: Player, index: number): boolean
	local profile = DataService.Get(player)
	if not profile or not validIndex(index) or WingService.Owns(profile, index) then
		return false
	end
	local wing = WINGS[index]
	if wing.Event or wing.RobuxOnly then
		return false -- event wings: the event currency (EventService); Robux-only wings (Vampire): Products.GearWings<i>. Never with Wins
	end
	local bought, balance = false, 0
	DataService.Update(player, function(p)
		local owned = p.flight.wingsOwned
		if type(owned) ~= "table" then
			owned = {}
			p.flight.wingsOwned = owned
		end
		-- checked again inside the update so two quick requests can't both spend the same Wins
		if owned[tostring(index)] or p.wins < wing.Price then
			return
		end
		p.wins -= wing.Price
		owned[tostring(index)] = true
		p.flight.wings = index
		bought, balance = true, p.wins
		return "flight"
	end)
	if not bought then
		notify(player, Config.Toasts.NotEnoughWins, "Error")
		MonetizationService.OfferWinsFor(player, wing.Price) -- smart prompt (rate-limited inside)
		return false
	end
	notify(player, fill(Config.Toasts.WingsBought, { name = wing.Name }), "Good")
	TelemetryService.LogEconomy(player, "Sink", "Wins", wing.Price, balance, "Wings", "Wings" .. tostring(index))
	TelemetryService.Milestone(player, "FirstWingsBought")
	TelemetryService.Milestone(player, "FirstGearBought")
	return true
end

function WingService:Init() end

function WingService:Start()
	RemoteService.Connect("BuyWings", function(player, index: any)
		if validIndex(index) then
			WingService.Buy(player, index)
		end
	end)
	RemoteService.Connect("EquipWings", function(player, index: any)
		if validIndex(index) then
			WingService.Equip(player, index)
		end
	end)

	-- the equipped tier is always owned; a tier past the list (the list shrank) falls back to tier 1
	DataService.OnLoaded(function(player, profile)
		local flight = profile.flight
		local equipped = tonumber(flight.wings) or 1
		local owned = flight.wingsOwned
		local fine = equipped >= 1
			and equipped <= #WINGS
			and equipped % 1 == 0
			and type(owned) == "table"
			and (equipped == 1 or owned[tostring(equipped)] == true)
		if fine then
			return
		end
		DataService.Update(player, function(p)
			if type(p.flight.wingsOwned) ~= "table" then
				p.flight.wingsOwned = { ["1"] = true }
			end
			local tier = math.clamp(math.floor(tonumber(p.flight.wings) or 1), 1, #WINGS)
			p.flight.wingsOwned[tostring(tier)] = true
			p.flight.wings = tier
			return "flight"
		end)
	end)
end

return WingService
