--!strict
-- Decorations for a plot.

local Trees = require(script.Parent.Trees)
local Economy = require(script.Parent.Economy)

local Decorations = {}

-- PLOT DECORATIONS (DecorService). Buy LEGO props with coins at the Styles stall and
-- place them on the free spots of your plot. Pure STATUS (no stats): visitors see them.
-- The stock ROTATES every 10 min for everyone (Config.DecorStock(cycle), like eggs), so
-- rare pieces are a reason to come back. Direct purchase (no randomness) -> no odds needed.
--   PriceMult = x your next upgrade price (stays meaningful at every tree)
--   Chance = how often it's in a restock, Max = how many you can buy in that restock
Decorations.Decorations = {
	Bench = { Name = "Park Bench", Icon = "🪑", Rarity = "Common", PriceMult = 0.3, Chance = 1.0, Max = 3 },
	FlowerPot = { Name = "Flower Pot", Icon = "🌷", Rarity = "Common", PriceMult = 0.25, Chance = 1.0, Max = 3 },
	Lamp = { Name = "Garden Lamp", Icon = "💡", Rarity = "Common", PriceMult = 0.35, Chance = 0.8, Max = 2 },
	Mushroom = { Name = "Giant Mushroom", Icon = "🍄", Rarity = "Uncommon", PriceMult = 0.6, Chance = 0.6, Max = 2 },
	Gnome = { Name = "Garden Gnome", Icon = "🧙", Rarity = "Uncommon", PriceMult = 0.7, Chance = 0.6, Max = 2 },
	Balloons = { Name = "Balloon Bunch", Icon = "🎈", Rarity = "Uncommon", PriceMult = 0.8, Chance = 0.5, Max = 2 },
	Fountain = {
		Name = "Fountain",
		Icon = "⛲",
		Rarity = "Rare",
		PriceMult = 1.5,
		Chance = 0.35,
		Max = 1,
		MinTier = 2,
	},
	Windmill = { Name = "Windmill", Icon = "🌀", Rarity = "Rare", PriceMult = 2, Chance = 0.3, Max = 1, MinTier = 3 },
	RainbowArch = {
		Name = "Rainbow Arch",
		Icon = "🌈",
		Rarity = "Epic",
		PriceMult = 4,
		Chance = 0.15,
		Max = 1,
		MinTier = 4,
	},
	GoldenStatue = {
		Name = "Golden Tree Statue",
		Icon = "🏆",
		Rarity = "Legendary",
		PriceMult = 8,
		Chance = 0.06,
		Max = 1,
		MinTier = 5,
	},
}
Decorations.DecorOrder = {
	"Bench",
	"FlowerPot",
	"Lamp",
	"Mushroom",
	"Gnome",
	"Balloons",
	"Fountain",
	"Windmill",
	"RainbowArch",
	"GoldenStatue",
}
Decorations.DecorRestockSeconds = 600
-- FIRST 5 MINUTES: systems that show up LATER so new players learn one thing at a time.
-- StylesDecor = the tree tier (3 = Mango Tree) that unlocks the Styles stall (base styles +
-- decorations). Before that the stall shows a lock (players who already own a style keep access).
Decorations.Unlocks = { StylesDecor = 3 }
-- Placement spots in PLOT-LOCAL studs (x, z). Plot frame = CFrame.lookAt(center, world origin):
-- -z = entrance (market side), +x = the stall row, +z = elevator. Spots avoid stalls/path/beds.
Decorations.DecorSpots = {
	Vector2.new(-44, -30),
	Vector2.new(-44, -10),
	Vector2.new(-44, 10),
	Vector2.new(-44, 30),
	Vector2.new(-22, -46),
	Vector2.new(22, -46),
	Vector2.new(-20, 42),
	Vector2.new(20, 42),
}

function Decorations.DecorPrice(key: string, tier: number, level: number): number
	local d = Decorations.Decorations[key]
	return Economy.NicePrice(
		math.max(100, Economy.NextUpgradeCost(math.max(tier, 1), level) * (d and d.PriceMult or 1))
	)
end

-- this restock's stock (deterministic from the restock number: same in every server).
-- At least one Common is always in stock so the shop is never empty.
function Decorations.DecorStock(cycle: number): { [string]: number }
	local rng = Random.new(cycle * 104729 + 7)
	local stock = {}
	for _, key in Decorations.DecorOrder do
		local d = Decorations.Decorations[key]
		local roll = rng:NextNumber()
		local amount = rng:NextInteger(1, d.Max)
		stock[key] = roll < d.Chance and amount or 0
	end
	if (stock.Bench or 0) + (stock.FlowerPot or 0) == 0 then
		stock.FlowerPot = 1
	end
	return stock
end

-- world CFrame of decor spot i on the plot whose centre is `center` (faces the tree)
function Decorations.DecorSpotCFrame(center: Vector3, i: number): CFrame?
	local s = Decorations.DecorSpots[i]
	if not s then
		return nil
	end
	local base = Vector3.new(center.X, Trees.PadTop, center.Z)
	local frame = CFrame.lookAt(base, Vector3.new(0, Trees.PadTop, 0))
	local pos = frame:PointToWorldSpace(Vector3.new(s.X, 0, s.Y))
	return CFrame.lookAt(pos, base)
end

return Decorations
