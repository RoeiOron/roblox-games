--!strict
-- The event currency: earning, spending and turning leftovers into Fizz.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local DataService = require(script.Parent.Parent.data.DataService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local EventState = require(script.Parent.EventState)

local Pumpkins = {}

-- Pumpkins
function Pumpkins.IsActive(): boolean
	return EventState.active
end

function Pumpkins.Pumpkins(player: Player): number
	local profile = DataService.Get(player)
	return if profile then Events.Balance(profile.events, EventState.NAME) else 0
end

-- Pays `amount` Pumpkins (x the 2x day / BOO boost unless raw). Only while the event is on. Returns what was paid.
function Pumpkins.Grant(player: Player, amount: number, source: string, raw: boolean?): number
	if not EventState.active or type(amount) ~= "number" or amount <= 0 or amount ~= amount then
		return 0
	end
	local paid, balance = 0, 0
	DataService.Update(player, function(p)
		local w = EventState.wallet(p)
		paid = math.floor(amount * (if raw then 1 else EventState.multiplier(w)) + 0.5)
		w.pumpkins += paid
		w.earned += paid
		balance = w.pumpkins
		return "events"
	end)
	if paid > 0 then
		EventState.setLeaderstat(player, balance)
		TelemetryService.LogEconomy(player, "Source", "Pumpkins", paid, balance, source)
	end
	return paid
end

function Pumpkins.spend(player: Player, cost: number): boolean
	local ok, balance = false, 0
	DataService.Update(player, function(p)
		local w = EventState.wallet(p)
		if w.pumpkins < cost then
			return
		end
		w.pumpkins -= cost
		balance = w.pumpkins
		ok = true
		return "events"
	end)
	if ok then
		EventState.setLeaderstat(player, balance)
	end
	return ok
end

-- After the event: leftover Pumpkins -> Wins (once per player)
function Pumpkins.convert(player: Player)
	local profile = DataService.Get(player)
	if not profile or not EventState.isOver() then
		return
	end
	local pumpkins, wins = 0, 0
	DataService.Update(player, function(p)
		local w = EventState.wallet(p)
		if w.converted then
			return "events"
		end
		w.converted = true
		pumpkins = w.pumpkins
		wins = pumpkins * EventState.H.EndConvert
		w.pumpkins = 0
		if wins > 0 then
			p.wins += wins
			p.totalWinsEarned += wins
		end
		return "events"
	end)
	if wins > 0 then
		EventState.notify(
			player,
			EventState.fill(EventState.UI.Converted, { n = Format.Comma(pumpkins), wins = Format.Comma(wins) }),
			"LevelUp"
		)
		EventState.send(player, { kind = "Converted", pumpkins = pumpkins, wins = wins })
		TelemetryService.LogEconomy(player, "Source", "Wins", wins, profile.wins, "EventConvert")
	end
end

return Pumpkins
