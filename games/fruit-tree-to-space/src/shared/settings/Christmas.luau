--!strict
-- The Christmas event.

local Christmas = {}

-- CHRISTMAS. ChristmasService (server) + Christmas (client). On = false puts the normal game
-- back (nothing is saved into the place: it's all done when the server / client starts).
--   • snow: grass, hills, cliffs and plot lawns turn to Snow; tree leaves get frosty (Leaves = how white)
--   • a light snowfall around your camera on the Earth floor only (Snowfall), never in the sky / space
--   • winter sky: whiter, hazier air (Sky)
--   • lights: a spiral of blinking bulbs up the World Tree with a big on top, and up every plot's tree
--   • the gray dummies wear Santa hats, a red sweater and a scarf (the thieves are elves: Config.Bully)
Christmas.Christmas = {
	On = true,
	Snow = Color3.fromRGB(236, 242, 250),
	Leaves = 0.55, -- 0 = green leaves, 1 = all white
	Snowfall = { Rate = 38, RatePhone = 22, Size = 0.35, Speed = 6, Life = 8, MaxY = 900 },
	Sky = { Color = Color3.fromRGB(232, 238, 250), Decay = Color3.fromRGB(150, 165, 195), Haze = 1.4, Density = 0.32 },
	BulbColors = {
		Color3.fromRGB(255, 50, 50),
		Color3.fromRGB(60, 230, 90),
		Color3.fromRGB(255, 210, 60),
		Color3.fromRGB(70, 160, 255),
	},
	WorldTreeLights = { Turns = 7, From = 6, To = 150, Spacing = 4.5, Size = 1.1 },
	PlotTreeLights = { Pitch = 16, Spacing = 5, Size = 0.75, MaxHeight = 240 },
	BlinkEvery = 0.7,
	-- the Earth-floor trees (Apple... Cherry) are pines: rings of drooping snowy boughs every Spacing
	-- studs, wide at the bottom and pointy at the top, baubles in the tree's fruit colour + gold, and a
	-- on top. The normal branches + canopy are left out; the real fruit still grows on the trunk (the
	-- boughs start Gap studs out, so climbers stay in the clear).
	Pine = {
		On = true,
		Spacing = 11, -- studs between rings (taller trees: H / 45 if that's more: ~45 rings max)
		FirstFrac = 0.05,
		MinFirst = 12, -- the lowest ring: this share of the height up (at least MinFirst)
		RadiusFrac = 0.12,
		RadiusMin = 22,
		RadiusMax = 40, -- bough reach at the bottom (x the height)
		Gap = 3.5, -- studs between the bark and the boughs (the climbing lane)
		Droop = 16, -- degrees
		SnowBelow = 260,
		BaublesBelow = 360, -- studs up: snow / baubles only this low (far up nobody sees them)
		Greens = { Color3.fromRGB(30, 95, 45), Color3.fromRGB(38, 110, 52), Color3.fromRGB(25, 82, 40) },
		FruitColors = {
			Color3.fromRGB(225, 45, 40),
			Color3.fromRGB(255, 140, 30),
			Color3.fromRGB(255, 190, 45),
			Color3.fromRGB(235, 70, 130),
		},
	},
}

return Christmas
