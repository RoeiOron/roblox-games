--!strict
-- Opening and closing the store, the front-door sign, and help when the station is stuck.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local Util = require(script.Parent.Parent.util.Util)
local Store = require(script.Parent.Parent.store.Store)
local Customers = require(script.Parent.Parent.customers.Customers)
local Fuel = require(script.Parent.Parent.fuel.Fuel)
local Alien = require(script.Parent.Parent.alien.GooAndRecycler)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)
local Photo = require(script.Parent.Parent.alien.Photos)
local Tutorial = require(script.Parent.Parent.tutorial.Tutorial)
local CrewProgress = require(script.Parent.Parent.crew.CrewProgress)
local Funnel = require(script.Parent.Parent.analytics.Funnel)
local Inspector = require(script.Parent.Parent.story.Inspector) -- story chapter 2
local Prankster = require(script.Parent.Parent.story.Prankster) -- the snack thief chase

local StationContext = require(script.Parent.StationContext)
local Saving = require(script.Parent.Saving)

local DayCycle = {}

-- the "open / closed" sign hanging on the front door (players flip it to open the store)
function StationContext.doorSign(): BasePart?
	local b = workspace:FindFirstChild("Station") :: any
	return b and b:FindFirstChild("Building") and b.Building:FindFirstChild("DoorSign")
end

function DayCycle.setActive(on: boolean)
	Customers.setActive(on)
	Fuel.setActive(on)
	Alien.setActive(on)
	-- closed = early morning before opening (07:30) the sun runs ~1.5 h ahead of the shop clock so
	-- mornings are bright (07:30 shows golden light)
	Lighting.ClockTime = if on then Config.OpenHour + 1.5 else 9
	local sign = StationContext.doorSign()
	if sign then
		local lbl = sign:FindFirstChild("Label")
		local t = lbl and lbl:FindFirstChild("Text") :: TextLabel?
		if t then
			t.Text = if on then "YES, WE ARE\nOPEN" else "SORRY, WE'RE\nCLOSED"
			t.TextColor3 = if on then Color3.fromRGB(40, 150, 60) else Color3.fromRGB(200, 50, 40)
		end
		local p = sign:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Enabled = not on
		end
	end
end

-- Broke and nothing left to sell (no stock on shelves, in boxes or on the way, empty tanks, and not enough
-- money for the cheapest box): Dad sends a free care package so the station can never get stuck.
local function isStuck(): boolean
	local cheapest = math.huge
	for _, prod in Config.Products do
		if StationContext.state:productUnlocked(prod.id) then
			cheapest = math.min(cheapest, prod.boxCost)
		end
	end
	if StationContext.state.cash >= cheapest then
		return false
	end
	for _, sl in StationContext.state.shelves do
		if sl.product and sl.units > 0 then
			return false
		end
	end
	if #Store.pendingItems() > 0 then
		return false
	end
	for i = 1, StationContext.state:pumpCount() do
		for _, litres in StationContext.state.tanks[i] or {} do
			if litres >= 1 then
				return false
			end
		end
	end
	return true
end

local tidyToday = 0
Util.onTidy(function(plr: Player)
	if not StationContext.state or tidyToday >= Config.TidyDailyCap then
		return
	end
	tidyToday += 1
	StationContext.state.cash += Config.TidyBonus
	StationContext.state.dirty = true
	StationContext.notify(plr, "+" .. Config.fmt(Config.TidyBonus) .. " tidy bonus", "cash")
end)

function DayCycle.startDay()
	if not StationContext.state then
		return
	end
	local canOpen, why = Tutorial.canOpen()
	if not canOpen then
		StationContext.notify(nil, why or "Not yet", "warn")
		return
	end
	if StationContext.state:startDay(StationContext.now()) then
		Funnel.dayStarted(StationContext.state.day)
		Tutorial.onStartDay(StationContext.now())
		tidyToday = 0
		Objectives.newDay()
		Photo.newDay() -- today's 3 photo traits
		DayCycle.setActive(true)
		pcall(Inspector.onStartDay)
		pcall(Prankster.onStartDay)
		StationContext.notify(
			nil,
			string.format("☀ Day %d — the station is OPEN. Act human.", StationContext.state.day),
			"info"
		)
		local okStuck, stuck = pcall(isStuck)
		if okStuck and stuck then
			Store.deliver(Config.CarePackage)
			StationContext.notify(
				nil,
				'👽 Dad: "Out of money AGAIN? Fine, ONE box of cereal is on its way. Sell it, and don\'t tell your mother."',
				"info"
			)
		end
	end
end

-- the end-of-day report's "next goal" line: always one clear thing to come back for
local function nextGoal(): string?
	local max = Config.ShipPartsMax or 5
	if StationContext.state.shipParts < max then
		for id, part in Config.ShipUpgradeParts or {} do
			if part == StationContext.state.shipParts + 1 then
				local def = Config.Upgrades[id]
				if def then
					local cost = def.costs[1]
					local left = math.max(0, cost - StationContext.state.ap)
					return string.format(
						"🛸 Next ship part: %s, %d %s on the Alien Screen%s",
						def.name,
						cost,
						Config.PointsName,
						if left > 0 then string.format(" (%d to go)", left) else " — you can buy it NOW!"
					)
				end
			end
		end
		return "🛸 Fix the ship: parts are on the Alien Screen (Alien app)"
	elseif (StationContext.state.inspector or 0) < 2 then
		return "🕵️ Next: Inspector Zorp visits when you open. Full shelves, clean floor, calm humans!"
	elseif (StationContext.state.stage1 or 0) == 0 then
		return string.format(
			"🛰 Operation Earth: Intel %d/%d. Spy missions top-left unlock Invasion Stage 1!",
			math.min(StationContext.state.intel or 0, Config.IntelGoal),
			Config.IntelGoal
		)
	elseif (StationContext.state.stage1 or 0) == 1 then
		return "🌙 Tonight: raid the lab across the road and steal the TOP SECRET files!"
	end
	return "🚀 The fleet is coming: INVASION Stage 2 arrives in the next update"
end

function DayCycle.endDay()
	table.clear(StationContext.endVotes)
	DayCycle.setActive(false)
	pcall(Inspector.onEndDay)
	pcall(Prankster.onEndDay)
	Tutorial.onEndDay()
	local report = StationContext.state:endDay()
	pcall(function()
		(report :: any).next = nextGoal()
	end)
	Objectives.event("dayEnd")
	Objectives.newDay() -- tomorrow's spy missions show tonight
	CrewProgress.dayEnd()
	StationContext.ReportRemote:FireAllClients(report)
	task.spawn(Saving.save)
end

return DayCycle
