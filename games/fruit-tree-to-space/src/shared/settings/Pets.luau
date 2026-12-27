--!strict
-- Every pet and rarity.

local Pets = {}

-- HELPERS + EGGS. Eggs hatch helpers (pets); equipped helpers collect fruit for you into the CRATE
-- on your plot (tap it to cash out). Passive income stays well below active climbing; the crate caps
-- how much piles up while away.
--   EVERY FLOOR (Earth, Sky, Space) HAS ITS OWN 10 PETS (Config.FloorPets) and its own 3 EGGS
--   with FIXED prices (they never follow your tree):
--     Egg 1 = Common / Uncommon / Rare, Egg 2 = + Epic, Egg 3 = + Legendary + Secret.
--   Floor power: Earth x1, Sky x2, Space x4 (Config.EggFloors). A floor you've never been to is
--   locked (data key FloorsVisited). Your plot's Egg stall sells the Earth eggs; the Egg stalls
--   in the Sky and Space markets sell their own floor's eggs.
--   GOLDEN pets ("Gold_<Key>") = the same pet with a gold skin and x2 power. ONLY from the
--   Golden Egg event: for 5 minutes every egg can be bought golden (Config.GoldenEgg).
--   LEVELS: use duplicate copies to level a helper up. Max level depends on rarity.
--   Move = how it moves around (Helpers): Walk / Glide / Hop / Climb / Fly
--   Reach = how high up the tree it goes when it climbs or flies (0 = stays on the ground)
--   Model = its template in ReplicatedStorage.SkyTree.HelperModels (golden pets use their Base's)
Pets.Rarities = {
	Common = { Order = 1, Color = Color3.fromRGB(200, 205, 215), Power = 1.0, MaxLevel = 2 },
	Uncommon = { Order = 2, Color = Color3.fromRGB(110, 220, 110), Power = 1.3, MaxLevel = 3 },
	Rare = { Order = 3, Color = Color3.fromRGB(80, 160, 255), Power = 1.8, MaxLevel = 4 },
	Epic = { Order = 4, Color = Color3.fromRGB(190, 100, 255), Power = 2.5, MaxLevel = 5 },
	Legendary = { Order = 5, Color = Color3.fromRGB(255, 200, 40), Power = 3.5, MaxLevel = 6 },
	-- SECRET: one super monkey per floor, 0.5% in Egg 3. Shown as a dark silhouette until you find
	-- it (its name and % are ALWAYS shown before buying: Roblox paid-random-items rules).
	Secret = { Order = 6, Color = Color3.fromRGB(255, 90, 220), Power = 5.0, MaxLevel = 7 },
}
Pets.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Secret" }

-- the floors that have eggs (same index as Config.Layers). Power multiplies its pets' strength.
Pets.EggFloors = {
	{ Name = "Earth", Display = "🌍 Earth", Icon = "🌍", Power = 1, Color = Color3.fromRGB(110, 205, 90) },
	{ Name = "Sky", Display = "☁️ Sky", Icon = "☁️", Power = 2, Color = Color3.fromRGB(110, 190, 255) },
	{ Name = "Space", Display = "🚀 Space", Icon = "🚀", Power = 4, Color = Color3.fromRGB(150, 110, 255) },
}

-- Old keys are kept so old saves still work (v3 moved some pets to another rarity: a one-time
-- save migration lowers levels above the new max and gives the used copies back).
-- SUPER MONKEYS: every floor's Legendary + Secret is a monkey (the game's mascot).
-- Retired = in no egg any more, but kept (and still working) for players who own one.
Pets.Helpers = {
	-- EARTH: garden + jungle critters
	Ladybug = {
		Name = "Ladybug",
		Floor = 1,
		Rarity = "Common",
		Move = "Walk",
		Reach = 0,
		Color = Color3.fromRGB(220, 40, 40),
		Icon = "🐞",
	},
	Squirrel = {
		Name = "Squirrel",
		Floor = 1,
		Rarity = "Common",
		Move = "Climb",
		Reach = 0.4,
		Color = Color3.fromRGB(210, 120, 50),
		Icon = "🐿️",
	},
	Bunny = {
		Name = "Bunny",
		Floor = 1,
		Rarity = "Common",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(245, 245, 245),
		Icon = "🐰",
	},
	Snail = {
		Name = "Snail",
		Floor = 1,
		Rarity = "Uncommon",
		Move = "Glide",
		Reach = 0,
		Color = Color3.fromRGB(230, 160, 80),
		Icon = "🐌",
	},
	Monkey = {
		Name = "Monkey",
		Floor = 1,
		Rarity = "Uncommon",
		Move = "Climb",
		Reach = 0.6,
		Color = Color3.fromRGB(150, 95, 50),
		Icon = "🐵",
	},
	Frog = {
		Name = "Frog",
		Floor = 1,
		Rarity = "Rare",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(90, 200, 80),
		Icon = "🐸",
	},
	Toucan = {
		Name = "Toucan",
		Floor = 1,
		Rarity = "Rare",
		Move = "Fly",
		Reach = 0.7,
		Color = Color3.fromRGB(255, 150, 30),
		Icon = "🦜",
	},
	Panda = {
		Name = "Panda",
		Floor = 1,
		Rarity = "Epic",
		Move = "Walk",
		Reach = 0,
		Color = Color3.fromRGB(240, 240, 240),
		Icon = "🐼",
	},
	NinjaMonkey = {
		Name = "Ninja Monkey",
		Floor = 1,
		Rarity = "Legendary",
		Move = "Climb",
		Reach = 0.9,
		Color = Color3.fromRGB(70, 200, 90),
		Icon = "🥷",
	},
	RainbowMonkey = {
		Name = "Rainbow Monkey",
		Floor = 1,
		Rarity = "Secret",
		Move = "Climb",
		Reach = 1.0,
		Color = Color3.fromRGB(255, 120, 200),
		Icon = "🌈",
	},
	-- SKY: flyers
	Bluebird = {
		Name = "Bluebird",
		Floor = 2,
		Rarity = "Common",
		Move = "Fly",
		Reach = 0.5,
		Color = Color3.fromRGB(90, 170, 255),
		Icon = "🐦",
	},
	CloudSheep = {
		Name = "Cloud Sheep",
		Floor = 2,
		Rarity = "Common",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(235, 245, 255),
		Icon = "🐑",
	},
	Butterfly = {
		Name = "Butterfly",
		Floor = 2,
		Rarity = "Common",
		Move = "Fly",
		Reach = 0.5,
		Color = Color3.fromRGB(150, 200, 255),
		Icon = "🦋",
	},
	Owl = {
		Name = "Owl",
		Floor = 2,
		Rarity = "Uncommon",
		Move = "Fly",
		Reach = 0.7,
		Color = Color3.fromRGB(140, 105, 70),
		Icon = "🦉",
	},
	Dove = {
		Name = "Dove",
		Floor = 2,
		Rarity = "Uncommon",
		Move = "Fly",
		Reach = 0.6,
		Color = Color3.fromRGB(245, 248, 255),
		Icon = "🕊️",
	},
	Pegasus = {
		Name = "Pegasus",
		Floor = 2,
		Rarity = "Rare",
		Move = "Fly",
		Reach = 0.9,
		Color = Color3.fromRGB(250, 240, 255),
		Icon = "🦄",
	},
	Eagle = {
		Name = "Eagle",
		Floor = 2,
		Rarity = "Rare",
		Move = "Fly",
		Reach = 0.8,
		Color = Color3.fromRGB(150, 100, 60),
		Icon = "🦅",
	},
	SkyDragon = {
		Name = "Sky Dragon",
		Floor = 2,
		Rarity = "Epic",
		Move = "Fly",
		Reach = 1.0,
		Color = Color3.fromRGB(120, 210, 255),
		Icon = "🐉",
	},
	-- (key GoldenMonkey kept for old saves; it's the SUN Monkey now, so "golden" only means the gold skin)
	GoldenMonkey = {
		Name = "Sun Monkey",
		Floor = 2,
		Rarity = "Legendary",
		Move = "Climb",
		Reach = 1.0,
		Color = Color3.fromRGB(255, 200, 40),
		Icon = "☀️",
	},
	KingMonkey = {
		Name = "King Monkey",
		Floor = 2,
		Rarity = "Secret",
		Move = "Climb",
		Reach = 1.0,
		Color = Color3.fromRGB(255, 190, 60),
		Icon = "👑",
	},
	-- SPACE: aliens + cosmic critters. Jetpack = flies without wings: Helpers adds a flame
	AlienBlob = {
		Name = "Alien Blob",
		Floor = 3,
		Rarity = "Common",
		Move = "Glide",
		Reach = 0,
		Color = Color3.fromRGB(150, 235, 90),
		Icon = "👽",
	},
	MiniRobot = {
		Name = "Mini Robot",
		Floor = 3,
		Rarity = "Common",
		Move = "Walk",
		Reach = 0,
		Color = Color3.fromRGB(170, 190, 215),
		Icon = "🤖",
	},
	MoonBunny = {
		Name = "Moon Bunny",
		Floor = 3,
		Rarity = "Common",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(215, 200, 255),
		Icon = "🐇",
	},
	AstroPup = {
		Name = "Astro Pup",
		Floor = 3,
		Rarity = "Uncommon",
		Move = "Walk",
		Reach = 0,
		Color = Color3.fromRGB(240, 240, 250),
		Icon = "🐶",
	},
	UFOCat = {
		Name = "Mini UFO",
		Floor = 3,
		Rarity = "Uncommon",
		Move = "Fly",
		Reach = 0.7,
		Color = Color3.fromRGB(200, 205, 220),
		Icon = "🛸",
	},
	CometFox = {
		Name = "Comet Fox",
		Floor = 3,
		Rarity = "Rare",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(60, 90, 200),
		Icon = "☄️",
	},
	StarJelly = {
		Name = "Star Jelly",
		Floor = 3,
		Rarity = "Rare",
		Move = "Fly",
		Reach = 0.8,
		Color = Color3.fromRGB(255, 120, 220),
		Icon = "⭐",
	},
	RocketTurtle = {
		Name = "Rocket Turtle",
		Floor = 3,
		Rarity = "Epic",
		Move = "Fly",
		Reach = 0.9,
		Color = Color3.fromRGB(90, 190, 90),
		Icon = "🐢",
		Jetpack = true,
	},
	SpaceMonkey = {
		Name = "Space Monkey",
		Floor = 3,
		Rarity = "Legendary",
		Move = "Fly",
		Reach = 1.0,
		Color = Color3.fromRGB(240, 240, 255),
		Icon = "🚀",
		Jetpack = true,
	},
	GalaxyMonkey = {
		Name = "Galaxy Monkey",
		Floor = 3,
		Rarity = "Secret",
		Move = "Fly",
		Reach = 1.0,
		Color = Color3.fromRGB(120, 80, 230),
		Icon = "🌌",
	},
	-- ❓ MYSTERY FRUIT exclusives: never in any egg, ONLY from cracking a Mystery Fruit
	-- (Source = "Mystery": strength = Config.MysteryFruit.PetPower instead of a floor's Power)
	FruitBat = {
		Name = "Fruit Bat",
		Source = "Mystery",
		Rarity = "Rare",
		Move = "Fly",
		Reach = 0.8,
		Color = Color3.fromRGB(190, 90, 220),
		Icon = "🦇",
	},
	SkyFox = {
		Name = "Sky Fox",
		Source = "Mystery",
		Rarity = "Epic",
		Move = "Hop",
		Reach = 0,
		Color = Color3.fromRGB(200, 230, 255),
		Icon = "🦊",
	},
	StarMonkey = {
		Name = "Star Monkey",
		Source = "Mystery",
		Rarity = "Legendary",
		Move = "Climb",
		Reach = 1.0,
		Color = Color3.fromRGB(60, 80, 200),
		Icon = "🌟",
	},
	-- retired
	GoldenBee = {
		Name = "Golden Bee",
		Floor = 1,
		Rarity = "Legendary",
		Move = "Fly",
		Reach = 0.9,
		Color = Color3.fromRGB(255, 200, 40),
		Icon = "🐝",
		Retired = true,
	},
}
-- every floor's 10 pets in display order (3 Common, 2 Uncommon, 2 Rare, Epic, Legendary, Secret)
Pets.FloorPets = {
	{ "Ladybug", "Squirrel", "Bunny", "Snail", "Monkey", "Frog", "Toucan", "Panda", "NinjaMonkey", "RainbowMonkey" },
	{
		"Bluebird",
		"CloudSheep",
		"Butterfly",
		"Owl",
		"Dove",
		"Pegasus",
		"Eagle",
		"SkyDragon",
		"GoldenMonkey",
		"KingMonkey",
	},
	{
		"AlienBlob",
		"MiniRobot",
		"MoonBunny",
		"AstroPup",
		"UFOCat",
		"CometFox",
		"StarJelly",
		"RocketTurtle",
		"SpaceMonkey",
		"GalaxyMonkey",
	},
}
-- saves write helpers in THIS order: old keys must stay, new keys only ever go at the end
Pets.HelperOrder = {
	"Ladybug",
	"Snail",
	"Bunny",
	"Frog",
	"NinjaMonkey",
	"RainbowMonkey",
	"Squirrel",
	"Monkey",
	"Toucan",
	"Panda",
	"GoldenMonkey",
	"KingMonkey",
	"Bluebird",
	"Owl",
	"CloudSheep",
	"Pegasus",
	"SpaceMonkey",
	"GalaxyMonkey",
	"FruitBat",
	"SkyFox",
	"StarMonkey", -- Mystery Fruit exclusives
	"GoldenBee",
	"SkyDragon", -- (Golden Bee is retired: must stay listed)
	"Butterfly",
	"Dove",
	"Eagle",
	"AlienBlob",
	"MiniRobot",
	"MoonBunny",
	"AstroPup",
	"UFOCat",
	"CometFox",
	"StarJelly",
	"RocketTurtle",
}
-- GOLDEN PETS: "Gold_<Key>" for every egg pet (gold skin, x PowerMult power), added to
-- HelperOrder after the normal ones. Only the Golden Egg event hatches them. (Not "Golden<Key>":
-- that would clash with the old key GoldenMonkey.) Always check h.Golden, never the name.
Pets.GoldenPet = { PowerMult = 2, Color = Color3.fromRGB(255, 200, 40) }
for f, keys in Pets.FloorPets do
	for _, k in keys do
		local h = Pets.Helpers[k]
		Pets.Helpers["Gold_" .. k] = {
			Name = "Golden " .. h.Name,
			Floor = f,
			Rarity = h.Rarity,
			Move = h.Move,
			Reach = h.Reach,
			Color = Pets.GoldenPet.Color,
			Icon = h.Icon,
			Jetpack = h.Jetpack,
			Golden = true,
			Base = k,
		}
		table.insert(Pets.HelperOrder, "Gold_" .. k)
	end
end

-- ROBUX PETS. One game pass each (Config.GamePasses Pet<Key>); HelperService gives the pet to whoever
-- owns the pass. Never in an egg, not in the Index.
-- They come ready: rarity Exclusive has no levels, and Power is their fixed strength (for scale: a
-- maxed Space Legendary = 31.5, a maxed Space Secret = 50, a maxed GOLDEN Space Secret = 100).
Pets.Rarities.Exclusive = { Order = 7, Color = Color3.fromRGB(255, 70, 90), Power = 1, MaxLevel = 1 }
Pets.Helpers.StarUnicorn = {
	Name = "Star Unicorn",
	Source = "Robux",
	Pass = "PetStarUnicorn",
	Rarity = "Exclusive",
	Power = 34,
	Move = "Fly",
	Reach = 1.0,
	Color = Color3.fromRGB(255, 200, 250),
	Icon = "🦄",
}
Pets.Helpers.Phoenix = {
	Name = "Phoenix",
	Source = "Robux",
	Pass = "PetPhoenix",
	Rarity = "Exclusive",
	Power = 50,
	Move = "Fly",
	Reach = 1.0,
	Color = Color3.fromRGB(255, 130, 30),
	Icon = "🔥",
}
Pets.Helpers.InfernoDragon = {
	Name = "Inferno Dragon",
	Source = "Robux",
	Pass = "PetInfernoDragon",
	Rarity = "Exclusive",
	Power = 70,
	Move = "Fly",
	Reach = 1.0,
	Color = Color3.fromRGB(230, 50, 40),
	Icon = "🐲",
}
for _, k in { "StarUnicorn", "Phoenix", "InfernoDragon" } do -- (new keys only ever go at the END)
	table.insert(Pets.HelperOrder, k)
end
Pets.RobuxPets = { "InfernoDragon", "Phoenix", "StarUnicorn" } -- the top-left showcase order (Menu)

return Pets
