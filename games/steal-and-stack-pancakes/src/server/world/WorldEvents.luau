--!strict
-- Events for the whole server: restocks, luck, and the guaranteed legendary and mythic.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EventSettings = require(Shared.settings.Events)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakeOdds = require(Shared.logic.PancakeOdds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Server = script.Parent.Parent
local Conveyor = require(Server.pancakes.Conveyor)
local Luck = require(Server.pancakes.Luck)
local Pancakes = require(Server.pancakes.Pancakes)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local WorldEvents = {}
local rng = Random.new()

local WARNING_TIME = 30

local function showLuck()
	workspace:SetAttribute("LuckUntil", os.time() + math.floor(Luck.endsAt - os.clock()))
end

function WorldEvents.restock(byName: string?)
	Pancakes.fillGriddles()
	local now = os.clock()
	Luck.endsAt = math.max(Luck.endsAt, now + EventSettings.RESTOCK_LUCK_DURATION)
	showLuck()
	local who = if byName then (" (thanks %s!)"):format(byName) else ""
	Notify:FireAllClients(
		("RESTOCK! Griddles refilled - x%d mutation luck for %ds%s"):format(
			EventSettings.LUCK_MULT,
			EventSettings.RESTOCK_LUCK_DURATION,
			who
		),
		"event"
	)
	Sfx:FireAllClients("restock")
end

function WorldEvents.serverLuck(seconds: number, byName: string?)
	local now = os.clock()
	Luck.endsAt = math.max(Luck.endsAt, now) + seconds
	showLuck()
	Notify:FireAllClients(
		("✨ SERVER LUCK x%d for %d minutes - thanks %s!"):format(
			EventSettings.LUCK_MULT,
			seconds // 60,
			byName or "someone"
		),
		"event"
	)
	Sfx:FireAllClients("restock")
end

local function openLegendary()
	local kind = "1" .. PancakeOdds.rollLegendary(rng)
	Conveyor.spawnEvent("legendary", kind)
	Notify:FireAllClients(
		("👑 LEGENDARY: the %s just came out of the oven - $%s, first to buy it gets it!"):format(
			PancakeKinds.name(kind),
			Format.short(PancakePrices.price(kind))
		),
		"event"
	)
end

local function closeLegendary()
	if Conveyor.eventOnBelt("legendary") then
		Notify:FireAllClients("The legendary went back into the oven... nobody claimed it.", "info")
	end
	Conveyor.clearEvent("legendary")
end

local function openMythic()
	local kind = PancakeOdds.rollOfRarity(rng, "MYTHIC")
	Conveyor.spawnEvent("mythic", kind)
	Notify:FireAllClients(
		("💜 MYTHIC: a %s is on the belt - buy it before it goes back into the oven!"):format(PancakeKinds.name(kind)),
		"event"
	)
end

local function closeMythic()
	Conveyor.clearEvent("mythic")
end

type TimedSpawn = {
	firstWait: number,
	interval: number,
	openFor: number,
	nextAttr: string,
	openAttr: string,
	warning: string,
	open: () -> (),
	close: () -> (),
}

local function runTimedSpawn(spawn: TimedSpawn)
	local wait = spawn.firstWait
	while true do
		workspace:SetAttribute(spawn.nextAttr, os.time() + wait)
		task.wait(wait - WARNING_TIME)
		Notify:FireAllClients(spawn.warning, "event")
		task.wait(WARNING_TIME)
		spawn.open()
		workspace:SetAttribute(spawn.openAttr, os.time() + spawn.openFor)
		Sfx:FireAllClients("rebirth")
		task.wait(spawn.openFor)
		workspace:SetAttribute(spawn.openAttr, 0)
		spawn.close()
		wait = spawn.interval
	end
end

function WorldEvents.init()
	task.spawn(function()
		while true do
			workspace:SetAttribute("RestockAt", os.time() + EventSettings.RESTOCK_INTERVAL)
			task.wait(EventSettings.RESTOCK_INTERVAL)
			WorldEvents.restock(nil)
		end
	end)
	task.spawn(runTimedSpawn, {
		firstWait = EventSettings.LEGENDARY_INTERVAL / 2,
		interval = EventSettings.LEGENDARY_INTERVAL,
		openFor = EventSettings.LEGENDARY_OPEN,
		nextAttr = "LegendaryAt",
		openAttr = "LegendaryOpenUntil",
		warning = "👑 A guaranteed LEGENDARY comes out of the oven in 30 seconds - get to the belt!",
		open = openLegendary,
		close = closeLegendary,
	})
	task.spawn(runTimedSpawn, {
		firstWait = EventSettings.MYTHIC_INTERVAL,
		interval = EventSettings.MYTHIC_INTERVAL,
		openFor = EventSettings.MYTHIC_OPEN,
		nextAttr = "MythicAt",
		openAttr = "MythicOpenUntil",
		warning = "💜 A guaranteed MYTHIC comes out of the oven in 30 seconds - bring coins!",
		open = openMythic,
		close = closeMythic,
	})
end

return WorldEvents
