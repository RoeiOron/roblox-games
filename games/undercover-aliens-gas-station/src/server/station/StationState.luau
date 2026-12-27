--!strict
-- StationState: the crew's shared station — money, alien points, suspicion,
-- reputation, day/night, upgrades, shelf contents and fuel tanks.
-- Pure Luau (no Roblox APIs) so it can be tested headless. Money is in cents.

export type Phase = "Night" | "Day" | "Won"
export type ShelfSlot = { product: string?, units: number }

export type Saved = {
	cash: number,
	ap: number,
	day: number,
	reputation: number,
	upgrades: { [string]: number },
	shelves: { ShelfSlot },
	tanks: { { [string]: number } }, -- per pump: fuel type -> litres
	won: boolean,
	quest: number?,
	shelfVer: number?, -- 2 = shelves are split into sections (5 shelves x ShelfSections slots)
	prices: { [string]: number }?, -- the price tag the crew set per product (cents); missing = market price
	pending: { PendingItem }?, -- paid-for stock that wasn't on a shelf yet (crates, the van, hands)
	earned: number?, -- lifetime money earned (cents): the lobby's top money-makers board
	questVer: number?, -- which version of the Objectives chain `quest` counts in
	shipParts: number?, -- saucer repair story: parts salvaged so far (Ship.luau, Config.ShipParts)
	inspector: number?, -- story chapter 2: best inspection stars (Inspector.luau; 2+ = passed)
	-- story chapter 3 "Operation Earth"
	intel: number?, -- Intel gathered on spy missions (Config.IntelGoal unlocks Invasion Stage 1)
	missionDay: number?, -- the day missionDone belongs to
	missionDone: { string }?, -- mission keys finished that day (a rejoin can't pay one twice)
	missionIntro: boolean?, -- Dad has explained the missions
	stage1: number?, -- 1 = Invasion Stage 1 unlocked (the lab raid), 2 = the raid is done
	labTaken: { number }?, -- which of the lab's 3 secret files the crew has stolen (Lab.luau)
}
export type PendingItem = { kind: string, product: string?, fuel: string?, units: number? }

local StationState = {}
StationState.__index = StationState

local MAX_SHELVES = 5
local MAX_PUMPS = 4

export type StationState = typeof(setmetatable(
	{} :: {
		cfg: any,
		cash: number,
		ap: number,
		incidents: number, -- suspicion spikes (0..SuspicionMax); the meter = baseSuspicion() + incidents
		reputation: number,
		day: number,
		phase: Phase,
		phaseEndsAt: number,
		upgrades: { [string]: number },
		shelves: { ShelfSlot },
		tanks: { { [string]: number } },
		won: boolean,
		quest: number, -- objectives chain step (Objectives.luau)
		prices: { [string]: number },
		pending: { PendingItem },
		earned: number,
		questVer: number?,
		shipParts: number,
		inspector: number,
		stats: {
			sales: number,
			fuel: number,
			spent: number,
			ap: number,
			customers: number,
			notFound: number,
			tooExpensive: number,
		},
		dirty: boolean,
	},
	StationState
))

local function num(v: any, default: number): number
	local n = tonumber(v)
	if n == nil or n ~= n or n == math.huge or n == -math.huge then
		return default
	end
	return n
end

-- a real, finite number (NaN and infinities from a tampered client never reach the wallet)
local function finite(n: any): boolean
	return type(n) == "number" and n == n and n > -1e12 and n < 1e12
end
StationState.finite = finite

local MAX_PENDING = 60

function StationState.new(cfg: any, saved: any?): StationState
	local s = if type(saved) == "table" then saved else {}
	-- v8.6: the Brain Washer Barrier's old level II is its own node now (Automatic Brain Washer)
	if type(s.upgrades) == "table" and num(s.upgrades.MindFog, 0) >= 2 and s.upgrades.AutoBrainWasher == nil then
		s.upgrades.AutoBrainWasher = 1
	end
	local upgrades: { [string]: number } = {}
	for id, def in cfg.Upgrades do
		local lvl = if type(s.upgrades) == "table" then s.upgrades[id] else 0
		upgrades[id] = if def.free then #def.costs else math.clamp(math.floor(num(lvl, 0)), 0, #def.costs)
	end
	-- shelf slots: every shelf has ShelfSections sections, one product each
	local SEC = cfg.ShelfSections
	local cap = cfg.SectionCapacity
	local shelves: { ShelfSlot } = {}
	for k = 1, MAX_SHELVES * SEC do
		shelves[k] = { product = nil, units = 0 }
	end
	local function clean(src: any): (string?, number)
		local product = if type(src) == "table"
				and type(src.product) == "string"
				and cfg.Products[src.product]
			then src.product
			else nil
		local units = if product then math.max(0, math.floor(num(src.units, 0))) else 0
		return product, units
	end
	if type(s.shelves) == "table" then
		if s.shelfVer == 2 then
			for k = 1, MAX_SHELVES * SEC do
				local product, units = clean(s.shelves[k])
				units = math.min(units, cap)
				shelves[k] = { product = if units > 0 then product else nil, units = units }
			end
		else
			-- old save: one product per shelf -> spread it over that shelf's first sections
			for i = 1, MAX_SHELVES do
				local product, units = clean(s.shelves[i])
				local k = (i - 1) * SEC + 1
				while product and units > 0 and k <= i * SEC do
					local n = math.min(units, cap)
					shelves[k] = { product = product, units = n }
					units -= n
					k += 1
				end
			end
		end
	end
	local prices: { [string]: number } = {}
	if type(s.prices) == "table" then
		for id, v in s.prices do
			local p = if type(id) == "string" then cfg.Products[id] else nil
			if p and type(v) == "number" and v == v then
				prices[id] = math.clamp(math.floor(v), 1, p.price * cfg.PriceMaxMult)
			end
		end
	end
	local pending: { PendingItem } = {}
	if type(s.pending) == "table" then
		for _, it in s.pending do
			if #pending >= MAX_PENDING then
				break
			end
			if
				type(it) == "table"
				and it.kind == "Box"
				and type(it.product) == "string"
				and cfg.Products[it.product]
			then
				local per = cfg.Products[it.product].perBox
				table.insert(
					pending,
					{ kind = "Box", product = it.product, units = math.clamp(math.floor(num(it.units, per)), 1, per) }
				)
			elseif type(it) == "table" and it.kind == "Can" and type(it.fuel) == "string" and cfg.FuelInfo[it.fuel] then
				table.insert(pending, { kind = "Can", fuel = it.fuel })
			end
		end
	end
	local tanks = {}
	for p = 1, MAX_PUMPS do
		local src = if type(s.tanks) == "table" then s.tanks[p] else nil
		local t = {}
		for _, ft in cfg.FuelTypes do
			-- a brand-new station starts with half-full tanks on the first pump
			local default = if p == 1 and saved == nil then cfg.CanLitres else 0
			t[ft] = math.clamp(num(if type(src) == "table" then src[ft] else nil, default), 0, cfg.TankCapacity)
		end
		tanks[p] = t
	end
	return setmetatable({
		cfg = cfg,
		cash = math.max(0, math.floor(num(s.cash, cfg.StartCash))),
		ap = math.max(0, math.floor(num(s.ap, 0))),
		incidents = 0,
		reputation = math.clamp(num(s.reputation, cfg.StartReputation), 0, 100),
		day = math.max(1, math.floor(num(s.day, 1))),
		phase = "Night" :: Phase,
		phaseEndsAt = 0,
		upgrades = upgrades,
		shelves = shelves,
		tanks = tanks,
		won = s.won == true,
		quest = math.clamp(math.floor(num(s.quest, 1)), 1, 999),
		pending = pending,
		earned = math.max(0, math.floor(num(s.earned, 0))),
		questVer = if type(s.questVer) == "number" then s.questVer else nil,
		shipParts = math.clamp(math.floor(num(s.shipParts, 0)), 0, 99),
		inspector = math.clamp(math.floor(num(s.inspector, 0)), 0, 3),
		intel = math.clamp(math.floor(num(s.intel, 0)), 0, 1e6),
		missionDay = math.floor(num(s.missionDay, 0)),
		missionDone = (function()
			local out = {}
			if type(s.missionDone) == "table" then
				for _, k in s.missionDone do
					if type(k) == "string" and #out < 10 then
						table.insert(out, k)
					end
				end
			end
			return out
		end)(),
		missionIntro = s.missionIntro == true,
		stage1 = math.clamp(math.floor(num(s.stage1, 0)), 0, 9),
		labTaken = (function()
			local out = {}
			if type(s.labTaken) == "table" then
				for _, i in s.labTaken do
					if type(i) == "number" and i >= 1 and i <= 3 and not table.find(out, i) then
						table.insert(out, math.floor(i))
					end
				end
			end
			return out
		end)(),
		receipts = if type(s.receipts) == "table" then s.receipts else {},
		prices = prices,
		stats = { sales = 0, fuel = 0, spent = 0, ap = 0, customers = 0, notFound = 0, tooExpensive = 0 },
		dirty = false,
	}, StationState)
end

function StationState.toSaved(self: StationState): Saved
	local shelves = {}
	for i, sl in self.shelves do
		shelves[i] = { product = sl.product, units = sl.units }
	end
	local tanks = {}
	for i, t in self.tanks do
		tanks[i] = table.clone(t)
	end
	return {
		cash = self.cash,
		ap = self.ap,
		day = self.day,
		reputation = self.reputation,
		upgrades = table.clone(self.upgrades),
		shelves = shelves,
		tanks = tanks,
		won = self.won,
		quest = self.quest,
		pending = table.clone(self.pending),
		shelfVer = 2,
		prices = table.clone(self.prices),
		earned = self.earned,
		questVer = self.questVer,
		shipParts = self.shipParts,
		inspector = self.inspector,
		intel = (self :: any).intel,
		missionDay = (self :: any).missionDay,
		missionDone = table.clone((self :: any).missionDone or {}),
		missionIntro = (self :: any).missionIntro,
		stage1 = (self :: any).stage1,
		labTaken = table.clone((self :: any).labTaken or {}),
		receipts = (self :: any).receipts, -- Robux pack purchases already granted (Boosts)
	}
end

-- Derived

function StationState.level(self: StationState, id: string): number
	return self.upgrades[id] or 0
end

function StationState.pumpCount(self: StationState): number
	return math.min(self.cfg.StartPumps + self:level("Pump"), MAX_PUMPS)
end

-- shelves 1..n are open; shelf 5 is the fridge and opens with the Fridge upgrade
function StationState.shelfOpen(self: StationState, i: number): boolean
	if i == 5 then
		return self:level("Fridge") > 0
	end
	return i <= 1 + self:level("Shelf")
end

function StationState.productUnlocked(self: StationState, id: string): boolean
	local p = self.cfg.Products[id]
	return p ~= nil and (p.unlock == nil or self:level(p.unlock) >= (p.unlockLevel or 1))
end

-- shelf slots ("sections"): slot k belongs to shelf (k-1)//ShelfSections + 1
function StationState.slotShelf(self: StationState, k: number): number
	return (k - 1) // self.cfg.ShelfSections + 1
end

function StationState.slotOpen(self: StationState, k: number): boolean
	return self.shelves[k] ~= nil and self:shelfOpen(self:slotShelf(k))
end

function StationState.shelfCapacity(self: StationState): number
	return self.cfg.SectionCapacity
end

-- customers spawn faster with good reputation, later days, decorations and the W.E.E. greeter
-- how busy this day is (Config.DayRamp: calm early days that build up)
function StationState.ramp(self: StationState): { spawn: number, mess: number, toilet: number }
	local r = self.cfg.DayRamp and self.cfg.DayRamp[self.day]
	return r or { spawn = 1, mess = 1, toilet = 1 }
end

function StationState.spawnInterval(self: StationState, base: number): number
	local repMul = 0.6 + 0.8 * (self.reputation / 100) -- 0.6 .. 1.4
	local dayMul = 1 + 0.06 * math.min(self.day - 1, 15)
	local upMul = 1
		+ self.cfg.DecorCustomerBonus * self:level("Decor")
		+ self.cfg.GreeterCustomerBonus * self:level("Greeter")
	return math.max(4, base / (repMul * dayMul * upMul)) * self:ramp().spawn
end

-- what one unit sells for: the price tag the crew set, or the market price until they set one
function StationState.priceOf(self: StationState, id: string): number
	local p = self.cfg.Products[id]
	return self.prices[id] or p.price
end

function StationState.setPrice(self: StationState, id: any, cents: any): boolean
	local p = if type(id) == "string" then self.cfg.Products[id] else nil
	if not p or type(cents) ~= "number" or cents ~= cents then
		return false
	end
	self.prices[id] = math.clamp(math.floor(cents + 0.5), 1, p.price * self.cfg.PriceMaxMult)
	self.dirty = true
	return true
end

-- how a customer takes the price of `id`: "cheap", "ok", "expensive" (buys sometimes) or "too" (won't buy).
-- price / market ratio against the tolerance; the Hypno Ad Projector makes humans accept higher prices
function StationState.priceVerdict(self: StationState, id: string): string
	local p = self.cfg.Products[id]
	local r = self:priceOf(id) / p.price
	local tol = self.cfg.PriceTolerance + self.cfg.HypnoPriceBonus * self:level("Hypno")
	if r <= 0.95 then
		return "cheap"
	elseif r <= tol then
		return "ok"
	elseif r <= tol + self.cfg.PriceExpensiveBand then
		return "expensive"
	end
	return "too"
end

-- studs an alien walks between goo leaks (Goo Glands: +40% per level)
function StationState.gooDistance(self: StationState): number
	return self.cfg.GooDistance * (1 + 0.4 * self:level("GooGlands")) / math.max(0.2, self:ramp().mess)
end

function StationState.fuelRate(self: StationState): number
	return self.cfg.FuelRate * (1 + 0.5 * self:level("TurboPump"))
end

-- permanent suspicion from installed alien tech (Upgrade.baseSuspicion). The reducers don't add up:
-- the Automatic Brain Washer (-50) replaces the Barrier (-30)
function StationState.baseSuspicion(self: StationState): number
	local up, off = 0, 0
	for id, def in self.cfg.Upgrades do
		local b = def.baseSuspicion
		if b and self:level(id) > 0 then
			if b > 0 then
				up += b
			else
				off = math.max(off, -b)
			end
		end
	end
	return math.max(0, up - off)
end

-- the meter the HUD shows: base + incidents
function StationState.suspicion(self: StationState): number
	return math.clamp(self:baseSuspicion() + self.incidents, 0, self.cfg.SuspicionMax)
end

-- incidents fade on their own (call once per second of opening hours)
function StationState.calm(self: StationState, dt: number)
	if self.incidents > 0 then
		self.incidents = math.max(0, self.incidents - self.cfg.IncidentDecayPerSec * dt)
	end
end

-- Money

function StationState.earn(self: StationState, cents: number, kind: "sales" | "fuel")
	if not finite(cents) or cents < 0 then
		return
	end
	cents = math.floor(cents * ((self :: any).cashMult or 1)) -- 2x Money pass (Boosts)
	self.cash += cents
	self.earned += cents
	self.stats[kind] += cents
	-- every sale calms the meter a little
	self.incidents = math.max(0, self.incidents - self.cfg.SaleSuspicionDrop)
	self.dirty = true
end

function StationState.spend(self: StationState, cents: number): boolean
	if not finite(cents) then
		return false
	end
	cents = math.floor(cents)
	if cents < 0 or self.cash < cents then
		return false
	end
	self.cash -= cents
	self.stats.spent += cents
	self.dirty = true
	return true
end

function StationState.addAp(self: StationState, n: number)
	if not finite(n) or n < 0 then
		return
	end
	if n > 0 then
		n *= (self :: any).apMult or 1 -- 2x Alien Points pass (Boosts)
	end
	self.ap += math.floor(n)
	self.stats.ap += math.floor(n)
	self.dirty = true
end

function StationState.addRep(self: StationState, delta: number)
	self.reputation = math.clamp(self.reputation + delta, 0, 100)
end

-- an incident a human witnessed; returns true if it maxed the meter (raid)
function StationState.addSuspicion(self: StationState, n: number): boolean
	if self.phase ~= "Day" then
		return false
	end
	self.incidents = math.clamp(self.incidents + n, 0, self.cfg.SuspicionMax)
	return self:suspicion() >= self.cfg.SuspicionMax
end

function StationState.raid(self: StationState): (number, number)
	local apLost = math.floor(self.ap * self.cfg.RaidApLoss)
	local cashLost = math.max(0, math.min(self.cash, self.cfg.RaidCashLoss))
	self.ap -= apLost
	self.cash -= cashLost
	self.incidents = 0 -- the base from installed tech stays
	self.dirty = true
	return apLost, cashLost
end

-- Shelves

-- move units from a carried box into shelf slot k; returns units moved (0 = refused) + reason
function StationState.stock(self: StationState, k: number, product: string, units: number): (number, string?)
	if not self:slotOpen(k) then
		return 0, "That shelf isn't open yet"
	end
	local i = self:slotShelf(k)
	local p = self.cfg.Products[product]
	if not p then
		return 0, "Unknown product"
	end
	if p.fridge ~= (i == 5) then
		return 0, if p.fridge then "That goes in the fridge" else "That doesn't go in the fridge"
	end
	local slot = self.shelves[k]
	if slot.product and slot.product ~= product and slot.units > 0 then
		return 0, "This spot holds " .. self.cfg.Products[slot.product].name
	end
	local room = self:shelfCapacity() - slot.units
	local moved = math.clamp(math.floor(units), 0, room)
	if moved == 0 then
		return 0, "That spot is full"
	end
	slot.product = product
	slot.units += moved
	self.dirty = true
	return moved, nil
end

function StationState.take(self: StationState, k: number): string?
	local slot = self.shelves[k]
	if not slot or not slot.product or slot.units <= 0 then
		return nil
	end
	local product = slot.product
	slot.units -= 1
	if slot.units == 0 then
		slot.product = nil
	end
	self.dirty = true
	return product
end

-- Fuel

function StationState.tank(self: StationState, pump: number, ft: string): number
	local t = self.tanks[pump]
	return if t then t[ft] or 0 else 0
end

-- returns litres actually drawn
function StationState.draw(self: StationState, pump: number, ft: string, litres: number): number
	local t = self.tanks[pump]
	if not t or t[ft] == nil then
		return 0
	end
	local got = math.min(t[ft], math.max(0, litres))
	t[ft] -= got
	self.dirty = true
	return got
end

function StationState.pour(self: StationState, pump: number, ft: string, litres: number): number
	local t = self.tanks[pump]
	if not t or t[ft] == nil then
		return 0
	end
	local room = self.cfg.TankCapacity - t[ft]
	local added = math.clamp(litres, 0, room)
	t[ft] += added
	self.dirty = true
	return added
end

-- Day / night

function StationState.startDay(self: StationState, now: number): boolean
	if self.phase ~= "Night" then
		return false
	end
	self.phase = "Day"
	self.phaseEndsAt = now + self.cfg.DayLength
	self.incidents = 0 -- every day starts with no incidents (the base from installed tech stays)
	return true
end

function StationState.endDay(self: StationState): { [string]: number }
	local report = table.clone(self.stats) :: any
	report.day = self.day
	-- the next day's numbers start now, so orders placed before opening count toward that day
	self.stats = { sales = 0, fuel = 0, spent = 0, ap = 0, customers = 0, notFound = 0, tooExpensive = 0 }
	self.day += 1
	self.phase = "Night"
	self.phaseEndsAt = 0
	self.dirty = true
	return report
end

-- Upgrades

function StationState.buy(self: StationState, id: any): (boolean, string?)
	if type(id) ~= "string" then
		return false, "Unknown upgrade"
	end
	local def = self.cfg.Upgrades[id]
	if not def then
		return false, "Unknown upgrade"
	end
	local lvl = self:level(id)
	if lvl >= #def.costs then
		return false, "Already maxed"
	end
	if self.cfg.isSoon(def, lvl + 1) then
		return false, def.name .. " is coming in a future update"
	end
	if id == "Shelf" and lvl >= 1 and self:level("Expansion") == 0 then
		return false, "Buy the Store Expansion first"
	end
	if def.requires and lvl == 0 then
		local req = self.cfg.Upgrades[def.requires]
		if not req or self:level(def.requires) < #req.costs then
			return false, "Unlock " .. (if req then req.name else def.requires) .. " first"
		end
	end
	local cost = def.costs[lvl + 1]
	if def.currency == "Cash" then
		if not self:spend(cost) then
			return false, "Not enough " .. self.cfg.MoneyName
		end
	else
		if self.ap < cost then
			return false, "Not enough " .. self.cfg.PointsName
		end
		self.ap -= cost
	end
	self.upgrades[id] = lvl + 1
	self.dirty = true
	return true, nil
end

function StationState.snapshot(self: StationState): { [string]: any }
	local tanks = {}
	for i = 1, self:pumpCount() do
		tanks[i] = table.clone(self.tanks[i])
	end
	return {
		cash = self.cash,
		ap = self.ap,
		suspicion = self:suspicion(),
		suspicionBase = self:baseSuspicion(),
		reputation = self.reputation,
		day = self.day,
		phase = self.phase,
		phaseEndsAt = self.phaseEndsAt,
		upgrades = table.clone(self.upgrades),
		tanks = tanks,
		won = self.won,
		prices = table.clone(self.prices),
		shipParts = self.shipParts,
		inspector = self.inspector,
		intel = (self :: any).intel,
		stage1 = (self :: any).stage1,
	}
end

return StationState
