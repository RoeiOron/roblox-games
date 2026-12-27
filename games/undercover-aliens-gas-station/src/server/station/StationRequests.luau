--!strict
-- What players may ask for: order, upgrade, open the store, drop an item. Everything is checked
-- here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local StationState = require(script.Parent.StationState)
local Carry = require(script.Parent.Parent.crew.Carry)
local Store = require(script.Parent.Parent.store.Store)
local Fuel = require(script.Parent.Parent.fuel.Fuel)
local Tutorial = require(script.Parent.Parent.tutorial.Tutorial)
local Ship = require(script.Parent.Parent.story.ShipRepair)

local StationContext = require(script.Parent.StationContext)
local Saving = require(script.Parent.Saving)
local DayCycle = require(script.Parent.DayCycle)
local StationBoot = require(script.Parent.StationBoot)
local StationPlayers = require(script.Parent.StationPlayers)

local StationRequests = {}

-- Requests

StationContext.ComputerRemote.OnServerEvent:Connect(function(plr, req)
	if StationContext.limited(plr) or not StationContext.state or type(req) ~= "table" then
		return
	end
	if req.op == "order" and type(req.items) == "table" then
		local list = {}
		local cost = 0
		local count = 0
		for _, it in req.items do
			if type(it) ~= "table" then
				return
			end
			local qty = math.floor(tonumber(it.qty) or 0)
			if not StationState.finite(qty) or qty < 1 or qty > Config.MaxOrderQty then
				return
			end
			count += qty
			if count > 12 then
				StationContext.notify(plr, "Order 1–12 items at a time", "warn")
				return
			end
			if it.kind == "Box" and type(it.product) == "string" and Config.Products[it.product] then
				if not StationContext.state:productUnlocked(it.product) then
					StationContext.notify(plr, "That product isn't unlocked yet", "warn")
					return
				end
				cost += Config.Products[it.product].boxCost * qty
				for _ = 1, qty do
					table.insert(list, { kind = "Box", product = it.product })
				end
			elseif it.kind == "Can" and type(it.fuel) == "string" and Config.FuelInfo[it.fuel] then
				cost += Config.FuelInfo[it.fuel].canCost * qty
				for _ = 1, qty do
					table.insert(list, { kind = "Can", fuel = it.fuel })
				end
			else
				return
			end
		end
		if count == 0 or count > 12 then
			StationContext.notify(plr, "Order 1–12 items at a time", "warn")
			return
		end
		local guidedOk, guidedWhy = Tutorial.checkOrder(req.items)
		if not guidedOk then
			StationContext.notify(plr, guidedWhy or "Follow the arrows", "warn")
			return
		end
		if not StationContext.state:spend(cost) then
			StationContext.notify(plr, "Not enough " .. Config.MoneyName .. " (" .. Config.fmt(cost) .. ")", "warn")
			return
		end
		Store.deliver(list)
		StationContext.notify(
			nil,
			string.format("🛸 Order placed (%s). The truck is on its way!", Config.fmt(cost)),
			"ok"
		)
		-- the order went through: close the Alien Screen for whoever ordered, so they head straight out to the
		-- truck (funnel: 41% ordered and then never picked up a box)
		StationContext.ComputerRemote:FireClient(plr, { ordered = true })
	elseif req.op == "endDay" then
		-- the Alien Screen's END DAY button: a crew vote to close early, only once the store has been open a while
		if StationContext.state.phase ~= "Day" then
			return
		end
		local frac = 1 - math.clamp((StationContext.state.phaseEndsAt - StationContext.now()) / Config.DayLength, 0, 1)
		if frac < Config.EndDayMinOpen then
			local h = Config.OpenHour + Config.EndDayMinOpen * (Config.CloseHour - Config.OpenHour)
			StationContext.notify(
				plr,
				string.format("You can close early from %d:%02d", math.floor(h), math.floor((h % 1) * 60)),
				"warn"
			)
			return
		end
		if os.clock() > StationContext.endVoteUntil then
			table.clear(StationContext.endVotes)
		end
		StationContext.endVotes[plr] = if StationContext.endVotes[plr] then nil else true
		StationContext.endVoteUntil = os.clock() + Config.EndDayVoteSecs
		local count, need = 0, math.floor(#Players:GetPlayers() / 2) + 1
		for p in StationContext.endVotes do
			if p.Parent then
				count += 1
			end
		end
		if count >= need then
			StationContext.notify(
				nil,
				if need > 1
					then "🗳 The crew voted to close early."
					else plr.DisplayName .. " closed the store early.",
				"vote"
			)
			DayCycle.endDay()
		elseif StationContext.endVotes[plr] then
			StationContext.notify(
				nil,
				string.format(
					"🗳 %s wants to close early (%d/%d) — vote END DAY on the Alien Screen",
					plr.DisplayName,
					count,
					need
				),
				"vote"
			)
		else
			StationContext.notify(
				nil,
				string.format("🗳 %s took back their vote (%d/%d)", plr.DisplayName, count, need),
				"vote"
			)
		end
	elseif req.op == "upgrade" and type(req.id) == "string" then
		local def = Config.Upgrades[req.id]
		if not def or def.hidden then
			return -- not in this version's tree
		end
		-- Quick Match crews are strangers playing on the host's save: only the host spends on upgrades there
		if StationBoot.quickMatch and plr ~= StationContext.owner then
			StationContext.notify(
				plr,
				"Quick Match: only "
					.. (if StationContext.owner then StationContext.owner.DisplayName else "the station owner")
					.. " can buy upgrades here",
				"warn"
			)
			return
		end
		local ok, why = StationContext.state:buy(req.id)
		if ok then
			Store.refreshAll()
			Fuel.refreshScreens()
			StationContext.notify(
				nil,
				"⭐ " .. plr.DisplayName .. " bought " .. Config.Upgrades[req.id].name,
				"upgrade"
			)
			pcall(Ship.onUpgrade, plr, req.id) -- a ship repair step: the part goes into the saucer
			task.spawn(Saving.save)
		else
			StationContext.notify(plr, why or "Can't buy that", "warn")
		end
	end
end)

StationContext.DropRemote.OnServerEvent:Connect(function(plr)
	if StationContext.state and not StationContext.limitedDrop(plr) then
		Carry.drop(plr)
	end
end)

StationContext.StartDayRemote.OnServerEvent:Connect(function(plr)
	if not StationContext.limitedDay(plr) and StationContext.state and StationContext.state.phase == "Night" then
		DayCycle.startDay()
	end
end)

StationContext.LobbyRemote.OnServerEvent:Connect(function(plr)
	if StationContext.limitedDay(plr) then
		return
	end
	if plr == StationContext.owner then
		Saving.save()
	end
	if not StationPlayers.sendToLobby(plr) then
		StationContext.notify(plr, "Going back to the lobby only works in the published game.", "warn")
	end
end)

return StationRequests
