--!strict
-- Every tree, its size and the floor it belongs to.

local Trees = {}

-- World / plots (must match Workspace.World)
Trees.MaxPlots = 6
Trees.PlotRingRadius = 200
Trees.PlotSize = 124
Trees.GroundY = 0 -- top of the grass (plot pads are 1 stud higher)
Trees.PadTop = 1

-- Height display: 3 studs = 5 "meters" (trees are big: Apple Lv1 = 120 studs = 200 m)
Trees.MetersPerStud = 5 / 3

-- Tree templates are scaled up by this when the server starts (wider trunk, bigger branches)
Trees.TreeScale = 1.7
-- ...but the pond/base under the tree only grows this much sideways (so it fits the plot)
Trees.TreeBaseScale = 1.35

-- Trees: 10 tiers, 5 height levels each. Level 5 -> Evolve to the next tier.
-- Model = name of the template in ServerStorage.Trees
Trees.Trees = {
	{
		Model = "AppleTree",
		Name = "Apple Tree",
		Fruit = "Apple",
		FruitColor = Color3.fromRGB(210, 40, 35),
		Layer = "Earth",
	},
	{
		Model = "OrangeTree",
		Name = "Orange Tree",
		Fruit = "Orange",
		FruitColor = Color3.fromRGB(255, 140, 30),
		Layer = "Earth",
	},
	{
		Model = "MangoTree",
		Name = "Mango Tree",
		Fruit = "Mango",
		FruitColor = Color3.fromRGB(255, 190, 40),
		Layer = "Earth",
	},
	{
		Model = "CherryBlossomTree",
		Name = "Cherry Blossom",
		Fruit = "Cherry",
		FruitColor = Color3.fromRGB(200, 20, 60),
		Layer = "Earth",
	},
	{
		Model = "CloudTree",
		Name = "Cloud Tree",
		Fruit = "Raindrop Berry",
		FruitColor = Color3.fromRGB(120, 200, 255),
		Layer = "Sky",
	},
	{
		Model = "CottonCandyTree",
		Name = "Cotton Candy Tree",
		Fruit = "Candy Puff",
		FruitColor = Color3.fromRGB(255, 150, 210),
		Layer = "Sky",
	},
	{
		Model = "CrystalTree",
		Name = "Crystal Tree",
		Fruit = "Gem",
		FruitColor = Color3.fromRGB(90, 220, 255),
		Layer = "Sky",
	},
	{
		Model = "MoonTree",
		Name = "Moon Tree",
		Fruit = "Moon Rock",
		FruitColor = Color3.fromRGB(200, 200, 215),
		Layer = "Space",
	},
	{
		Model = "StarTree",
		Name = "Star Tree",
		Fruit = "Star Fruit",
		FruitColor = Color3.fromRGB(255, 220, 60),
		Layer = "Space",
	},
	{
		Model = "GalaxyTree",
		Name = "Galaxy Tree",
		Fruit = "Mini Planet",
		FruitColor = Color3.fromRGB(160, 90, 255),
		Layer = "Space",
	},
}
Trees.MaxLevel = 5
Trees.MaxTier = #Trees.Trees

-- TREE TOPS: from this level on (= the tree is finished, ready to Evolve) the tree gets a
-- themed top: a canopy around the trunk top + a topper (rainbow, crystals, moon, star,
-- galaxy...). FromLevel = 1 would show it on every level. Built by Main.TreeTops.
Trees.TreeTops = {
	FromLevel = Trees.MaxLevel,
}

-- Layers = glass floors stacked above the map (Workspace.World.Layers.<Name>).
-- Each tree's top at its last level stays just under the next floor; the first tree
-- of a new layer pokes through it. Evolving into UnlockTier unlocks that floor.
Trees.Layers = {
	{ Name = "Earth", Display = "🌍 Earth", FloorY = 0 },
	{ Name = "Sky", Display = "☁️ Sky", FloorY = 1000, UnlockTier = 5 }, -- Cloud Tree
	{ Name = "Space", Display = "🚀 Space", FloorY = 1675, UnlockTier = 8 }, -- Moon Tree
}

-- Highest layer a tree tier gives access to
function Trees.LayerOfTier(tier: number): number
	local layer = 1
	for i, l in Trees.Layers do
		if l.UnlockTier and tier >= l.UnlockTier then
			layer = i
		end
	end
	return layer
end

-- The WORLD TREE in the middle of the market (Workspace.World.WorldTree).
-- Height in studs: 400 = 667 m. Player trees pass it at Orange Tree Lv3 (435 studs)
-- -> an early "my tree is bigger than the giant!" moment.
Trees.WorldTree = {
	Height = 400,
	BoardSize = 8, -- rows on the "Tallest Trees" board
}

-- Visible trunk height (studs) for a tier + level.
-- Apple: 120, 165, 210, 255, 300 -> Orange starts at 345 ... Galaxy tops out at 2325.
function Trees.TreeHeight(tier: number, level: number): number
	return 120 + (tier - 1) * 225 + (level - 1) * 45
end

-- The same height in "meters" (what players see), rounded
function Trees.HeightMeters(tier: number, level: number): number
	return math.floor(Trees.TreeHeight(tier, level) * Trees.MetersPerStud + 0.5)
end

return Trees
