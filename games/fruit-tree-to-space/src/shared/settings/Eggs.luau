--!strict
-- Eggs, chances and the restock.

local Trees = require(script.Parent.Trees)
local Pets = require(script.Parent.Pets)

local Eggs = {}

-- EGGS: 3 per floor (Slot 1 / 2 / 3), FIXED prices. Odds per RARITY (percent of the whole egg,
-- split evenly between that rarity's pets; every egg adds up to exactly 100, shown before buying).
Eggs.EggRarityOdds = {
	{ Common = 75, Uncommon = 22, Rare = 3 }, -- Egg 1: 25 / 11 / 1.5 % each
	{ Common = 51, Uncommon = 30, Rare = 14, Epic = 5 }, -- Egg 2: 17 / 15 / 7 / 5 %
	{ Common = 36, Uncommon = 30, Rare = 22, Epic = 8, Legendary = 3.5, Secret = 0.5 }, -- Egg 3: 12 / 15 / 11 / 8 / 3.5 / 0.5 %
}
Eggs.Eggs = {
	SproutEgg = {
		Name = "Sprout Egg",
		Icon = "🌱",
		Floor = 1,
		Slot = 1,
		Price = 1e3,
		Color = Color3.fromRGB(120, 210, 90),
	},
	JungleEgg = {
		Name = "Jungle Egg",
		Icon = "🌴",
		Floor = 1,
		Slot = 2,
		Price = 5e5,
		Color = Color3.fromRGB(255, 170, 60),
	},
	RainbowEgg = {
		Name = "Rainbow Egg",
		Icon = "🌈",
		Floor = 1,
		Slot = 3,
		Price = 5e7,
		Color = Color3.fromRGB(255, 120, 200),
	},
	SkyEgg = {
		Name = "Cloud Egg",
		Icon = "☁️",
		Floor = 2,
		Slot = 1,
		Price = 1e9,
		Color = Color3.fromRGB(110, 190, 255),
	},
	StormEgg = {
		Name = "Storm Egg",
		Icon = "⚡",
		Floor = 2,
		Slot = 2,
		Price = 5e10,
		Color = Color3.fromRGB(150, 130, 235),
	},
	SunEgg = {
		Name = "Sun Egg",
		Icon = "☀️",
		Floor = 2,
		Slot = 3,
		Price = 1e12,
		Color = Color3.fromRGB(255, 185, 40),
	},
	MoonEgg = {
		Name = "Moon Egg",
		Icon = "🌙",
		Floor = 3,
		Slot = 1,
		Price = 5e12,
		Color = Color3.fromRGB(200, 205, 235),
	},
	CometEgg = {
		Name = "Comet Egg",
		Icon = "☄️",
		Floor = 3,
		Slot = 2,
		Price = 1e14,
		Color = Color3.fromRGB(255, 140, 60),
	},
	GalaxyEgg = {
		Name = "Galaxy Egg",
		Icon = "🌌",
		Floor = 3,
		Slot = 3,
		Price = 2e15,
		Color = Color3.fromRGB(170, 90, 255),
	},
}
Eggs.EggOrder =
	{ "SproutEgg", "JungleEgg", "RainbowEgg", "SkyEgg", "StormEgg", "SunEgg", "MoonEgg", "CometEgg", "GalaxyEgg" }

-- LUCKY PRIVATE SERVERS: in a private (VIP) server everyone gets
--   • EGGS: x2 chance for each egg's rarest pets (Egg 1: Rare, Egg 2: Epic, Egg 3: Epic +
--     Legendary + Secret). Common (and Uncommon in Egg 2) pay for it; still exactly 100%.
--     The egg window shows these odds while you're in a lucky server.
--   • FRUIT: x2 mutation chances (stacks with Server Luck) + x2 Mystery Fruit chance.
-- Only for players where paid random items are allowed (PolicyService, like Server Luck).
-- The server sets Workspace attribute "LuckyServer" (ServerState). Studio: dev cmd "lucky".
Eggs.LuckyServer = { FruitLuckMult = 2, MysteryMult = 2 }
Eggs.LuckyEggOdds = { -- per RARITY, split evenly between that rarity's pets (like EggRarityOdds)
	{ Common = 72, Uncommon = 22, Rare = 6 }, -- Egg 1: 24 / 11 / 3 % each (Rare x2)
	{ Common = 48, Uncommon = 28, Rare = 14, Epic = 10 }, -- Egg 2: 16 / 14 / 7 / 10 % (Epic x2)
	{ Common = 24, Uncommon = 30, Rare = 22, Epic = 16, Legendary = 7, Secret = 1 }, -- Egg 3: 8 / 15 / 11 / 16 / 7 / 1 %
}
local function fillEgg(egg, golden: boolean?)
	egg.Helpers, egg.Odds, egg.LuckyOdds = {}, {}, {}
	local odds = Eggs.EggRarityOdds[egg.Slot]
	local lucky = Eggs.LuckyEggOdds[egg.Slot]
	local count = {}
	for _, k in Pets.FloorPets[egg.Floor] do
		local r = Pets.Helpers[k].Rarity
		if odds[r] then
			count[r] = (count[r] or 0) + 1
		end
	end
	for _, k in Pets.FloorPets[egg.Floor] do
		local r = Pets.Helpers[k].Rarity
		if odds[r] then
			local key = golden and ("Gold_" .. k) or k
			table.insert(egg.Helpers, key)
			egg.Odds[key] = odds[r] / count[r]
			egg.LuckyOdds[key] = lucky[r] / count[r] -- in a lucky private server
		end
	end
end
for _, key in Eggs.EggOrder do
	fillEgg(Eggs.Eggs[key])
end
-- a floor's eggs in order (Egg 1, Egg 2, Egg 3)
function Eggs.FloorEggs(floor: number): { string }
	local list = {}
	for _, key in Eggs.EggOrder do
		if Eggs.Eggs[key].Floor == floor then
			table.insert(list, key)
		end
	end
	return list
end

-- FLOORS YOU'VE BEEN TO: data key FloorsVisited = "Earth,Sky" (Config.EggFloors names).
-- Earth always counts. LayerService adds a floor the first time you stand on it.
function Eggs.FloorVisited(visited: string?, floor: number): boolean
	if floor <= 1 then
		return true
	end
	local f = Pets.EggFloors[floor]
	if not f then
		return false
	end
	for name in string.gmatch(visited or "", "[^,]+") do
		if name == f.Name then
			return true
		end
	end
	return false
end
-- which floor a height (Y) is on: the highest floor whose glass is under you
function Eggs.FloorAtY(y: number): number
	local floor = 1
	for i, l in Trees.Layers do
		if l.FloorY and y >= l.FloorY - 4 then
			floor = math.max(floor, i)
		end
	end
	return math.min(floor, #Pets.EggFloors)
end

-- GOLDEN EGG EVENT (HelperService + PetsAndEggs): 10-15 min after the last one ends, for 5 REAL minutes
-- (Workspace attribute GoldenEggUntil = the real end time, server clock; announced to everyone),
-- EVERY egg in every Egg stall can be bought GOLDEN: the same pets and odds, but every pet
-- hatches golden (gold skin, x2 power). Price: PriceMult x the normal egg. Stock = golden
-- hatches each player gets per event (saved: GoldenBought). The normal eggs stay on sale.
Eggs.GoldenEgg = {
	-- the WAIT between two Golden Egg events, counted from the END of the last one
	MinGap = 10 * 60,
	MaxGap = 15 * 60,
	FirstAfter = { 5 * 60, 10 * 60 }, -- the first one comes this long after the server starts
	Duration = 60, -- it stays 1 real minute
	Stock = 3, -- golden hatches per player, per event (any eggs)
	PriceMult = 2, -- x the normal egg's price
	Color = Color3.fromRGB(255, 200, 40),
}
-- the golden version of every egg: "Gold_<EggKey>" (NOT in EggOrder: never in the restock)
for _, baseKey in Eggs.EggOrder do
	local base = Eggs.Eggs[baseKey]
	local g = {
		Name = "Golden " .. base.Name,
		Icon = "✨",
		Golden = true,
		Base = baseKey,
		Floor = base.Floor,
		Slot = base.Slot,
		Price = base.Price * Eggs.GoldenEgg.PriceMult,
		Color = Eggs.GoldenEgg.Color,
	}
	fillEgg(g, true)
	Eggs.Eggs["Gold_" .. baseKey] = g
end

-- THE EGG STALLS RESTOCK every 5 min for everyone (same stock in every server: it's picked from the
-- restock number). Stock is per egg SLOT: Egg 1 is always there, Egg 3 only sometimes. NO restock and
-- NO limit: Unlimited = every egg is always there, buy as many as you like (only MaxPerHatch per hatch
-- + your coins). AnyStall = every Egg stall sells the eggs of EVERY floor you've unlocked (no more
-- "buy it at the Sky stall"). The Stock / RestockSeconds below are only used if Unlimited is switched
-- off again.
Eggs.EggShop = {
	Unlimited = true,
	AnyStall = true,
	RestockSeconds = 300,
	Stock = {
		{ Chance = 1.0, Min = 15, Max = 25 }, -- Egg 1
		{ Chance = 0.7, Min = 8, Max = 12 }, -- Egg 2
		{ Chance = 0.45, Min = 3, Max = 6 }, -- Egg 3
	},
	MaxPerHatch = 25, -- most eggs in one multi-hatch (also capped by stock left + your coins)
}
-- The hatch show can't be skipped: you can close it only after the result was on screen this long
Eggs.HatchReveal = {
	MinShowSeconds = 1.5, -- one egg: the helper is shown at least this long
	AutoCloseSeconds = 6, -- ...then it closes by itself if you don't tap
	SummaryMinSeconds = 1.5, -- multi-hatch summary: "Awesome!" works after this (no auto close)
}
Eggs.HelperSlots = 3 -- equipped helpers (the "HelperSlots" game pass adds 2)
-- Helpers stay on your plot and work there (passive income). true = they follow you off the plot.
Eggs.HelpersFollowOwner = false
-- the egg a Mystery Fruit "Free Egg Hatch" gives: Egg 2 of the highest floor you've been to
function Eggs.FreeEggFor(visited: string?): string
	local best = 1
	for f = 1, #Pets.EggFloors do
		if Eggs.FloorVisited(visited, f) then
			best = f
		end
	end
	return Eggs.FloorEggs(best)[2]
end

-- eggs have FIXED prices (tier / level are ignored: kept so old callers still work)
function Eggs.EggPrice(key: string, _tier: number?, _level: number?): number
	local egg = Eggs.Eggs[key]
	return egg and egg.Price or math.huge
end

-- this restock's stock for every egg (deterministic from the restock number)
function Eggs.EggStock(cycle: number): { [string]: number }
	local stock = {}
	if Eggs.EggShop.Unlimited then -- always in stock: one hatch can take MaxPerHatch
		for _, key in Eggs.EggOrder do
			stock[key] = Eggs.EggShop.MaxPerHatch
		end
		return stock
	end
	local rng = Random.new(cycle * 7919 + 13)
	for _, key in Eggs.EggOrder do
		local s = Eggs.EggShop.Stock[Eggs.Eggs[key].Slot]
		local roll = rng:NextNumber()
		local amount = rng:NextInteger(s.Min, s.Max)
		stock[key] = roll < s.Chance and amount or 0
	end
	return stock
end

return Eggs
