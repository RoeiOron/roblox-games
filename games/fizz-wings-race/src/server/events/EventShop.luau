--!strict
-- Buying and wearing event items. The server checks the price and the stock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.Shared.logic.Format)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local EventState = require(script.Parent.EventState)
local Pumpkins = require(script.Parent.Pumpkins)
local Costumes = require(script.Parent.Costumes)

local EventShop = {}

-- Shop
function EventShop.itemOf(id: any): any
	if type(id) ~= "string" then
		return nil
	end
	for _, item in ipairs(EventState.H.Shop) do
		if item.Id == id then
			return item
		end
	end
	return nil
end

function EventShop.owns(p: any, item: any): boolean
	if item.Kind == "Trail" or item.Kind == "Hat" then
		return Costumes.cosmeticsOf(p).owned[item.Id] == true
	elseif item.Kind == "Bottle" then
		return p.bottles[item.Index] == true
	elseif item.Kind == "Wings" then
		return type(p.flight.wingsOwned) == "table" and p.flight.wingsOwned[tostring(item.Index)] == true
	end
	return false
end

function EventShop.equipCosmetic(player: Player, item: any, on: boolean)
	DataService.Update(player, function(p)
		local c = Costumes.cosmeticsOf(p)
		local slot = if item.Kind == "Trail" then "trail" else "hat"
		c[slot] = if on then item.Id else ""
		return "cosmetics"
	end)
	task.spawn(Costumes.applyLooks, player)
end

function EventShop.buy(player: Player, id: any)
	local item = EventShop.itemOf(id)
	local profile = DataService.Get(player)
	if not item or not profile or item.Kind == "Egg" or item.Robux then -- Robux rows (Mega Pack, Vampire Wings) are Developer Products, never Pumpkins
		return
	end
	if EventShop.owns(profile, item) then
		return
	end
	if not EventState.active then
		EventState.notify(player, EventState.UI.Closed, "Error")
		return
	end
	if not Pumpkins.spend(player, item.Cost) then
		EventState.notify(player, EventState.fill(EventState.UI.NotEnough, { need = Format.Comma(item.Cost) }), "Error")
		return
	end
	DataService.Update(player, function(p)
		if item.Kind == "Trail" or item.Kind == "Hat" then
			local c = Costumes.cosmeticsOf(p)
			c.owned[item.Id] = true
			c[if item.Kind == "Trail" then "trail" else "hat"] = item.Id
			return "cosmetics"
		elseif item.Kind == "Bottle" then
			p.bottles[item.Index] = true
			p.equippedBottle = item.Index
			return "bottles"
		elseif item.Kind == "Wings" then
			if type(p.flight.wingsOwned) ~= "table" then
				p.flight.wingsOwned = { ["1"] = true }
			end
			p.flight.wingsOwned[tostring(item.Index)] = true
			p.flight.wings = item.Index
			return "flight"
		end
		return nil
	end)
	if item.Kind == "Trail" or item.Kind == "Hat" then
		task.spawn(Costumes.applyLooks, player)
	end
	EventState.notify(player, EventState.fill(EventState.UI.Bought, { name = item.Name }), "LevelUp")
	EventState.send(player, { kind = "Bought", item = item.Id })
	TelemetryService.LogEconomy(player, "Sink", "Pumpkins", item.Cost, Pumpkins.Pumpkins(player), "EventShop", item.Id)
	task.spawn(DataService.SaveNow, player)
end

return EventShop
