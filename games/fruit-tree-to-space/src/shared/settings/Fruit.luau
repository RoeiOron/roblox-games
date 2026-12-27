--!strict
-- Fruit values, weights and special kinds.

local Economy = require(script.Parent.Economy)

local Fruit = {}

-- Fruit
-- Value of one fruit = BaseValue(tier, level) * weightKg * mutationMultiplier
-- per kg at Lv1: Apple 100, Orange 1.6K, Mango 25.6K ... Galaxy ~6.9T (Lv5: ~45T)
function Fruit.FruitBaseValue(tier: number, level: number?): number
	return Economy.E.FruitBase * Economy.E.FruitPerTier ^ (tier - 1) * Economy.E.FruitPerLevel ^ ((level or 1) - 1)
end

-- Fruit weight grows with how high up the tree it spawned (0..1)
function Fruit.FruitWeight(heightFraction: number, rng: Random): number
	local kg = 0.4 + heightFraction * 2.4 + rng:NextNumber(-0.15, 0.25)
	return math.floor(kg * 100 + 0.5) / 100
end

-- Mutations: chance goes up the higher the fruit is. Rolled in this order (rarest first).
--   Weather = only during that Sky Weather event (Config.Weather)
--   Luck    = boosted by Golden Hour / Rainbow Storm (weather LuckMult)
-- Server Luck (Robux, everyone in the server) multiplies EVERY chance by Config.ServerLuck.Multiplier.
Fruit.Mutations = {
	{
		Name = "Cosmic",
		Multiplier = 25,
		Chance = 0.08,
		ChancePerHeight = 0.06,
		Color = Color3.fromRGB(150, 90, 255),
		Weather = "CosmicRain",
	},
	{
		Name = "Prismatic",
		Multiplier = 15,
		Chance = 0.08,
		ChancePerHeight = 0.06,
		Color = Color3.fromRGB(120, 255, 230),
		Weather = "RainbowStorm",
	},
	{
		Name = "Starstruck",
		Multiplier = 10,
		Chance = 0.06,
		ChancePerHeight = 0.06,
		Color = Color3.fromRGB(255, 150, 60),
		Weather = "Meteors",
	},
	{
		Name = "Rainbow",
		Multiplier = 10,
		Chance = 0.01,
		ChancePerHeight = 0.03,
		Color = Color3.fromRGB(255, 80, 220),
		Luck = true,
	},
	{
		Name = "Shocked",
		Multiplier = 5,
		Chance = 0.10,
		ChancePerHeight = 0.08,
		Color = Color3.fromRGB(255, 240, 90),
		Weather = "Thunderstorm",
	},
	{
		Name = "Frozen",
		Multiplier = 4,
		Chance = 0.12,
		ChancePerHeight = 0.10,
		Color = Color3.fromRGB(170, 230, 255),
		Weather = "Snow",
	},
	{
		Name = "Golden",
		Multiplier = 3,
		Chance = 0.04,
		ChancePerHeight = 0.08,
		Color = Color3.fromRGB(255, 205, 40),
		Luck = true,
	},
	{
		Name = "Wet",
		Multiplier = 2,
		Chance = 0.20,
		ChancePerHeight = 0.10,
		Color = Color3.fromRGB(90, 160, 255),
		Weather = "Rain",
	},
}
function Fruit.MutationByName(name: string)
	for _, m in Fruit.Mutations do
		if m.Name == name then
			return m
		end
	end
	return nil
end

-- MYSTERY FRUIT (FruitService + MysteryService + Mystery): a rare glowing "?" fruit
-- that grows only near the TOP of your tree. Pick it and it cracks open into a surprise.
-- It's FREE (from climbing, never sold), but the odds are shown anyway (ⓘ on the reveal).
--   Kind: Cash (Mult x your next upgrade price), Drink (a boost drink), Egg (a free hatch of
--   Egg 2 of the highest floor you've been to: Config.FreeEggFor), Jackpot (big cash),
--   Pet (EXCLUSIVE: only from here)
Fruit.MysteryFruit = {
	TopFraction = 0.2, -- grows in the top 20% of your tree
	Cooldown = 180, -- at least this many seconds between two Mystery Fruits on your tree
	Chance = 0.1, -- after the cooldown: chance a new tree fruit is a Mystery Fruit (max 1 on a tree)
	FirstChance = 0.5, -- before you've opened your first one (no cooldown: new players meet it fast)
	Lifetime = 150, -- seconds it stays before it floats away
	PetPower = 1.6, -- exclusive pets' strength (like a floor's Power)
	Rewards = { -- percent, adds up to exactly 100 (shown to players)
		{ Kind = "Cash", Pct = 38, Mult = 0.25, Name = "Cash Pile", Icon = "💵" },
		{ Kind = "Drink", Pct = 26, Name = "Boost Drink", Icon = "🥤" },
		{ Kind = "Egg", Pct = 16, Name = "Free Egg Hatch", Icon = "🥚" },
		{ Kind = "Jackpot", Pct = 10, Mult = 1.0, Name = "JACKPOT", Icon = "💰" },
		{ Kind = "Pet", Pct = 7, Pet = "FruitBat" },
		{ Kind = "Pet", Pct = 2.5, Pet = "SkyFox" },
		{ Kind = "Pet", Pct = 0.5, Pet = "StarMonkey" },
	},
	-- which drink (weights): the Mega ones are rarer
	Drinks = { CashShake = 35, ClimbSoda = 35, MegaCashShake = 15, MegaClimbSoda = 15 },
}

-- Falling fruit (passive income): drops around the pond
Fruit.GroundFruit = {
	Interval = 1.2, -- seconds between drops (lots of fruit!)
	ValueMultiplier = 0.5, -- ground fruit is worth less than fruit you climb for
	MaxOnGround = 30,
	Lifetime = 90,
}

-- Fruit ON the tree (the climbing part)
Fruit.TreeFruit = {
	Interval = 6, -- seconds between spawns
	MaxOnTree = 20,
	Lifetime = 240, -- falls and breaks after this long
	MinHeightFraction = 0.15,
}

-- "Your Fruit" panel on the right of the HUD. Kept small: on a phone it must not cover
-- the tree. Scale = clamp(min(viewY / RefY, viewX / RefX), MinScale, MaxScale).
Fruit.FruitPanel = {
	Width = 220, -- px at scale 1
	RowHeight = 36,
	Rows = 4, -- fruit shown on a normal screen
	RowsSmall = 3, -- ...and on a phone (view height below SmallScreenY)
	SmallScreenY = 520,
	RefY = 900,
	RefX = 1600,
	MinScale = 0.62, -- below this the text gets too small to read on a phone
	MaxScale = 0.95,
}

return Fruit
