--!strict
-- Tutorial: the guided first day, on top of the Objectives chain.
--   * a new station starts with shelf 1 stocked (Config.TutorialStartStock, Tutorial.prestock): grab the ship part,
--     flip the OPEN sign, serve Config.TutorialCustomers customers (no random cars). That's the first minute.
--   * once they've left: the Alien Screen shop shows arrows item by item (Config.TutorialOrder, must include fuel);
--     the server only takes that order. Carry the boxes in, stock the shelf, pour the fuel (the store stays open)
--   * then 2 cars come one after the other (Config.TutorialCars), with a step-by-step pump guide; then day 1 ends
--   * at night after day 1: trash appears by the door (taught with arrows), then the goo quest, then day 2
-- Guide arrows: every half second each player gets GuideTarget (Vector3) + GuideText attributes for the client
-- Guide script (a bouncing arrow over the target and a line from you to it). GuideShop = the order list for
-- the Alien Screen shop while the order step is on.

local Players = game:GetService("Players")

local Carry = require(script.Parent.Parent.crew.Carry)

local Tutorial = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local deps: any
local station: any
local running = false -- the guided day 1 is in progress (store open)
local carStage = 0 -- 0 waiting for the customers to go, 1..#cars a car is on the forecourt, then done
local stageAt = 0
local acc = 0

local PRE_OPEN = { wreck = true } -- the store opens right after the ship part; ordering comes later

local function key(): string?
	return deps.Objectives.currentKey()
end

local function shopList(): string
	local parts = {}
	for _, it in cfg.TutorialOrder do
		table.insert(parts, string.format("%s=%d", it.key, it.qty))
	end
	return table.concat(parts, ";")
end

-- Order step: the server only takes the guided order (it must include the fuel)
function Tutorial.checkOrder(items: { any }): (boolean, string?)
	if key() == "wreck" then
		return false, "👽 First grab the glowing part next to the crashed saucer!"
	end
	if key() ~= "order" then
		return true, nil
	end
	local have: { [string]: number } = {}
	for _, it in items do
		local k = if it.kind == "Box" then "Box:" .. tostring(it.product) else "Can:" .. tostring(it.fuel)
		have[k] = (have[k] or 0) + (tonumber(it.qty) or 0)
	end
	for _, want in cfg.TutorialOrder do
		if (have[want.key] or 0) < want.qty then
			return false, "👽 Follow the arrows: order exactly what they show (including the fuel can)"
		end
	end
	return true, nil
end

-- the store can't open while the guided setup isn't done
function Tutorial.canOpen(): (boolean, string?)
	local k = key()
	if k and PRE_OPEN[k] then
		return false, "👽 Not yet! Finish the steps top-left first (the arrows show where)."
	end
	return true, nil
end

local GUIDED_DAY =
	{ open = true, sale = true, order = true, pickup = true, stock = true, refill = true, fuel = true, dayEnd = true }
function Tutorial.isGuidedDay(): boolean
	local k = key()
	return state.day == 1 and k ~= nil and GUIDED_DAY[k] == true
end

-- the first minute is serving, not logistics: a new day-1 station starts with shelf 1 stocked. Only
-- before the store first opens, and only on an empty station (nothing on the shelves or on the way).
-- Returns true if stocked.
function Tutorial.prestock(): boolean
	local k = key()
	if
		state.day ~= 1
		or state.phase ~= "Night"
		or not k
		or deps.Objectives.indexOf(k) > deps.Objectives.indexOf("open")
	then
		return false
	end
	for _, sl in state.shelves do
		if sl.product and sl.units > 0 then
			return false
		end
	end
	if #deps.Store.pendingItems() > 0 then
		return false
	end
	local n = 0
	for _, it in cfg.TutorialStartStock do
		n += state:stock(it.slot, it.product, it.units)
	end
	deps.Store.refreshAll()
	return n > 0
end

-- startDay just ran: day 1 is the guided day
function Tutorial.onStartDay(now: number)
	if not Tutorial.isGuidedDay() then
		return
	end
	running = true
	carStage = 0
	stageAt = os.clock()
	-- the guided customers only while serving is still ahead (a rejoin later in day 1 goes straight on)
	local k = key() :: string
	deps.Customers.setBudget(
		if deps.Objectives.indexOf(k) <= deps.Objectives.indexOf("sale") then cfg.TutorialCustomers else 0
	)
	deps.Fuel.setAutoCars(false)
	-- the guided day ends when its cars are done, not on the clock
	state.phaseEndsAt = now + cfg.TutorialDayMax
end

function Tutorial.onEndDay()
	local wasGuided = running
	if running then
		running = false
		deps.Customers.setBudget(nil)
		deps.Fuel.setAutoCars(true)
	end
	if wasGuided then
		-- day 1 is over whatever happened at the pump: on to the night lessons
		deps.Objectives.skipTo("trash")
		-- the night lesson: trash by the front door
		local mk = station.Markers:FindFirstChild("DoorOutside") :: BasePart?
		if mk then
			for _ = 1, cfg.TutorialTrash do
				deps.Mess.litterAt(mk.Position + Vector3.new(0, 0, 6), 5, true)
			end
		end
	end
end

local function setGuide(plr: Player, at: Vector3?, text: string?)
	if plr:GetAttribute("GuideTarget") ~= at then
		plr:SetAttribute("GuideTarget", at)
	end
	if plr:GetAttribute("GuideText") ~= text then
		plr:SetAttribute("GuideText", text)
	end
end

local function posOf(inst: Instance?): Vector3?
	if not inst then
		return nil
	elseif inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

-- the closest crate on the ground of this kind ("Box"/"Can")
local function nearestCrate(kind: string?, from: Vector3): Vector3?
	local live = station:FindFirstChild("LiveStore")
	local best: Vector3? = nil
	local bd = math.huge
	if live then
		for _, c in live:GetChildren() do
			if c.Name == "Crate" and (kind == nil or c:GetAttribute("Kind") == kind) then
				local p = posOf(c)
				if p and (p - from).Magnitude < bd then
					best, bd = p, (p - from).Magnitude
				end
			end
		end
	end
	return best
end

-- right after the first shelf is stocked: ~10 s pointing at the shelf's price button
local lastKey: string? = nil
local priceTipUntil = 0
local priceTipDone = false

local function guideFor(plr: Player): (Vector3?, string?)
	local k = key()
	if os.clock() < priceTipUntil then
		local sh = station.Shelves:FindFirstChild("Shelf1")
		local b = sh and sh:FindFirstChild("Base")
		if b then
			return posOf(b), "💲 PRICES — press E at the shelf to pick your own price"
		end
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not k and deps.extraGuide then
		-- past the tutorial: other systems may point the way
		return deps.extraGuide(plr)
	end
	if not k or not root then
		return nil, nil
	end
	local from = root.Position
	local carry = plr:GetAttribute("CarryKind")
	local rooms = station.Rooms
	local props = station.Props
	local shelf = station.Shelves:FindFirstChild("Shelf1")
	local shelfBase = shelf and shelf:FindFirstChild("Base")
	if k == "wreck" then
		local site = station:FindFirstChild("CrashSite")
		return posOf(site and site:FindFirstChild("SalvagePart")), "Grab the glowing ship part (E)"
	elseif k == "order" then
		return posOf(rooms:FindFirstChild("AlienComputer")), "Alien Screen — order here"
	elseif k == "pickup" then
		if carry == "Can" then
			return posOf(station.Pumps.Pump1:FindFirstChild("Body")), "Pour it into the pump (E)"
		end
		return nearestCrate("Box", from) or posOf(props:FindFirstChild("DeliveryPad")), "Pick up a box (E)"
	elseif k == "stock" or k == "refill" then
		if carry == "Box" then
			return posOf(shelfBase), "Put it on the shelf (E)"
		elseif carry == "EmptyBox" then
			return posOf(props:FindFirstChild("Dumpster")), "Throw the empty box away (E)"
		elseif carry == "Can" then
			local body = station.Pumps.Pump1:FindFirstChild("Body")
			return posOf(body), "Pour it into the pump (E)"
		elseif k == "refill" then
			return nearestCrate("Can", from), "Pick up the fuel can (E)"
		end
		return nearestCrate("Box", from), "Pick up a box (E)"
	elseif k == "open" or k == "open2" then
		return posOf(deps.doorSign()), "Flip the sign to open (E)"
	elseif (k == "sale" or k == "fuel" or k == "dayEnd") and state.phase ~= "Day" then
		-- the store is closed (a rejoin always starts at night): the next thing to do is open it
		return posOf(deps.doorSign()), "Flip the sign to open (E)"
	elseif k == "sale" then
		-- step by step at the register: scan, take the money, change / keypad
		return deps.Register.guide()
	elseif k == "fuel" then
		local body, holster = deps.Fuel.firstCar()
		if not body then
			return nil, "A car is coming…"
		end
		local step = deps.Fuel.stepFor(plr)
		if step == "take" then
			return posOf(holster), "1. Take the nozzle (E)"
		elseif step == "attach" then
			return posOf(body), "2. Put the nozzle in the car (E)"
		elseif step == "pump" then
			return posOf(body), "3. Pick the fuel the driver wants, HOLD to the line, then DETACH"
		else
			return posOf(holster), "4. Hang the nozzle back on the pump (E)"
		end
	elseif k == "trash" then
		if carry == "Trash" then
			return posOf(rooms:FindFirstChild("Recycler")), "Put the trash in the analyzer, then press its button (E)"
		end
		local l = deps.Mess.nearestLitter(from)
		if l then
			return l, "Pick up the trash (E)"
		end
		return posOf(rooms:FindFirstChild("Recycler")), "Press the analyzer's button (E)"
	elseif k == "goo" then
		if carry ~= "Mop" then
			return posOf(rooms:FindFirstChild("MopRack")), "Grab a sponge boot (E)"
		end
		local g = deps.Alien.nearestGoo(from)
		return posOf(g), "Scrub the goo (E)"
	end
	return nil, nil
end

-- Stuck watchdog. The quest index is saved but what a step needs is not: the night trash is gone after
-- a rejoin, a crew member left holding a box, the trash went in the dumpster, a can was poured
-- early... A step with nothing left to do for STUCK_GRACE seconds moves on, so no station can stay
-- stuck behind a quest (the pre-open steps would even keep the store shut).
local STUCK_GRACE = 4 -- seconds (longer than the 1.6 s the chain takes to switch, and than any carry hand-over)
local stuckKey: string? = nil
local stuckSince = 0
local gooRetried = false
local lastTopUp = 0

-- paid-for stock of this kind anywhere: on the way, on the ground, in someone's hands
local function anyStock(kind: string): boolean
	for _, it in deps.Store.pendingItems() do
		if it.kind == kind then
			return true
		end
	end
	return false
end

-- someone holds one, or one lies on the floor
local function anyHeld(kind: string): boolean
	return Carry.holderOf(kind) ~= nil or Carry.isDropped(kind)
end

-- true = the current step can't be finished any more
local function stuck(k: string): boolean
	if k == "order" then
		-- the crates are already here (ordered early, restored after a rejoin): no second guided order
		return #deps.Store.pendingItems() > 0
	elseif k == "pickup" then
		return not anyStock("Box")
	elseif k == "stock" then
		return not anyStock("Box") and not anyHeld("EmptyBox")
	elseif k == "refill" then
		return not anyStock("Can")
	elseif k == "trash" then
		return deps.Mess.nearestLitter(Vector3.zero) == nil
			and not anyHeld("Trash")
			and deps.Alien.recyclerPieces() <= 0
			and deps.vacuumPieces() <= 0
	elseif k == "goo" then
		return deps.Alien.nearestGoo(Vector3.zero) == nil
	elseif k == "open" or k == "open2" then
		return state.phase == "Day" -- already open: count it
	end
	return false
end

local function watchdog(k: string?)
	if k ~= "goo" then
		gooRetried = false
	end
	-- the order step must stay affordable (cash spent on something else first): top up like on arrival
	if k == "order" and os.clock() - lastTopUp > STUCK_GRACE then
		lastTopUp = os.clock()
		pcall(deps.topUpCash)
	end
	if not k or not stuck(k) then
		stuckKey = nil
		return
	end
	if stuckKey ~= k then
		stuckKey, stuckSince = k, os.clock()
		return
	end
	if os.clock() - stuckSince < STUCK_GRACE then
		return
	end
	stuckSince = os.clock()
	if k == "open" or k == "open2" then
		deps.Objectives.event("open")
		return
	end
	if k == "goo" and not gooRetried then
		-- one more puddle first (the quest is only stuck if even that fails)
		gooRetried = true
		deps.Alien.ensureGoo()
		return
	end
	print("[Tutorial] quest step '" .. k .. "' can't be finished any more: moving on")
	pcall(deps.onAutoSkip, k)
	deps.Objectives.skip()
end

function Tutorial.tick(dt: number, endDay: () -> ())
	acc += dt
	if acc < 0.5 then
		return
	end
	acc = 0
	-- arrows
	local k = key()
	if lastKey == "stock" and k ~= "stock" and not priceTipDone then
		priceTipDone = true
		priceTipUntil = os.clock() + 10
		notify(nil, "💲 Tip: every shelf has a price button — press E at the shelf to set your own prices!", "info")
	end
	lastKey = k
	-- the guided first day stays clean: no trash, dirt or goo until their lessons after day 1
	local beforeTrash = k ~= nil and deps.Objectives.indexOf(k) < deps.Objectives.indexOf("trash")
	deps.Mess.setPaused(beforeTrash)
	deps.Alien.setLeakPaused(beforeTrash or k == "trash")
	for _, plr in Players:GetPlayers() do
		local at, text = guideFor(plr)
		setGuide(plr, at, text)
		local shop = if k == "order" then shopList() else nil
		if plr:GetAttribute("GuideShop") ~= shop then
			plr:SetAttribute("GuideShop", shop)
		end
	end
	local okW, errW = pcall(watchdog, k)
	if not okW then
		warn("[Tutorial] watchdog:", errW)
	end
	-- the guided day's cars
	if not running or state.phase ~= "Day" then
		return
	end
	local cars = cfg.TutorialCars
	if carStage == 0 then
		local settled = os.clock() - stageAt > 5
		if settled and k == "sale" and deps.Customers.remaining() == 0 then
			-- the day-1 customers have all left, served or not: on to restocking
			deps.Objectives.skipTo("order")
		elseif settled and k ~= nil and deps.Objectives.indexOf(k) >= deps.Objectives.indexOf("fuel") then
			-- the cars come once the shelf is restocked and the fuel is poured
			deps.Objectives.skipTo("fuel")
			carStage = 1
			deps.Fuel.spawnGuidedCar(cars[1].want, cars[1].target)
		end
	elseif carStage <= #cars and carStage ~= math.huge then
		-- the next car only once the last one has driven off
		if deps.Fuel.carsPresent() == 0 then
			carStage += 1
			if carStage <= #cars then
				deps.Fuel.spawnGuidedCar(cars[carStage].want, cars[carStage].target)
			else
				stageAt = os.clock()
			end
		end
	elseif os.clock() - stageAt > 3 then
		-- a shorter first day: it ends once the cars are done
		notify(nil, "🌙 Great first day! The store is closed for tonight.", "ok")
		carStage = math.huge -- once
		endDay()
	end
end

function Tutorial.init(c: any, s: any, n: (Player?, string, string?) -> (), d: any)
	cfg, state, notify, deps = c, s, n, d
	station = workspace:WaitForChild("Station")
end

return Tutorial
