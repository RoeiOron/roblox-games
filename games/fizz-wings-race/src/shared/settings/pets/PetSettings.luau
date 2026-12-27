--!strict
-- Eggs, pets and hatching.

local PetSettings = {}

-- Pets and eggs (eggs cost Wins, server RNG, odds always visible)
-- Pet model: ReplicatedStorage.PetModels.<PetId>
-- Egg model: ServerStorage.EggModels.<EggId>
PetSettings.Rarities = {
	Common = { Order = 1, Color = Color3.fromRGB(200, 200, 200) },
	Uncommon = { Order = 2, Color = Color3.fromRGB(90, 220, 90) },
	Rare = { Order = 3, Color = Color3.fromRGB(70, 150, 255) },
	Epic = { Order = 4, Color = Color3.fromRGB(180, 90, 255) },
	Legendary = { Order = 5, Color = Color3.fromRGB(255, 190, 40) },
	Special = { Order = 6, Color = Color3.fromRGB(255, 80, 160) },
}

PetSettings.Pets = require(script.Parent.Pets)

PetSettings.Eggs = {
	{
		Id = "SodaEgg",
		Name = "Soda Egg",
		Price = 25,
		Odds = {
			{ Pet = "FizzyCat", Chance = 50 },
			{ Pet = "BubbleDog", Chance = 30 },
			{ Pet = "ColaBunny", Chance = 15 },
			{ Pet = "LimeFox", Chance = 4.5 },
			{ Pet = "GoldenFizzDragon", Chance = 0.5 },
		},
	},
	{
		Id = "GoldenEgg",
		Name = "Golden Egg",
		Price = 2_500,
		Odds = {
			{ Pet = "GoldCat", Chance = 50 },
			{ Pet = "GoldDog", Chance = 30 },
			{ Pet = "GoldBunny", Chance = 15 },
			{ Pet = "DiamondFox", Chance = 4.5 },
			{ Pet = "RainbowUnicorn", Chance = 0.5 },
		},
	},
	{
		-- Halloween event egg: paid in PUMPKINS (Currency), hatchable only while the event is on (Event); its stand is built by
		-- HalloweenKit next to the plaza egg stands. Pumpkins can never be bought with Robux (paid-random-item rule).
		Id = "HauntedEgg",
		Name = "Haunted Egg",
		Price = 120,
		Currency = "Pumpkins",
		Event = "Halloween",
		Odds = {
			{ Pet = "PumpkinCat", Chance = 50 },
			{ Pet = "GhostDog", Chance = 30 },
			{ Pet = "BatBunny", Chance = 15 },
			{ Pet = "CandyFox", Chance = 4.5 },
			{ Pet = "JackDragon", Chance = 0.5 },
		},
	},
}

PetSettings.PetSlots = { Base = 1, PassExtra = 0 } -- Only ONE pet equipped at a time
PetSettings.PetInventoryCap = 50
PetSettings.TripleHatchCount = 3
PetSettings.HatchMaxDistance = 15 -- studs from an egg stand (distance to the stand's Base part, edge to player)

-- Pets rendered next to their owner (PetController, client only)
PetSettings.PetRender = {
	FolderName = "ClientPets", -- local folder in Workspace
	MaxPerPlayer = 5,
	CullDistance = 150, -- other players' pets farther than this from the camera are removed from the world
	CullCheckSeconds = 0.5,
	Back = 4.5, -- studs behind the owner (middle pet)
	Side = 3.2, -- sideways step between neighbours
	ArcBack = 1.2, -- extra studs back per step away from the middle (small arc)
	Hover = 0.4, -- studs above the ground
	BobHeight = 0.35,
	BobSpeed = 3.2,
	FollowRate = 9, -- exponential follow speed
	TurnRate = 10,
	SnapDistance = 60, -- farther from the target than this (respawn, launch) = jump straight there
}

-- Egg stand prompt, hatch panel and hatch animation (HatchController)
PetSettings.Hatch = {
	ServerCooldown = 0.8, -- seconds between two hatches of the same player (server)
	PromptDistance = 14, -- ProximityPrompt range from the stand's Base centre
	CloseDistance = 24, -- the panel closes when you walk this far from the stand
	ResultTimeout = 4, -- the client stops waiting for HatchResult after this
	PromptAction = "Hatch",
	-- panel
	PanelSize = Vector2.new(440, 480),
	EggBoxHeight = 100,
	EggPanelHeight = 92,
	PriceHeight = 28,
	RowHeight = 28,
	ButtonHeight = 54,
	ButtonGap = 12,
	PriceLine = "{price} 🏆 each · You have {wins} 🏆",
	-- event eggs (Config.Eggs[i].Currency = "Pumpkins"): the same lines with
	PriceLinePumpkins = "{price} 🎃 each · You have {wins} 🎃",
	HatchOnePumpkins = "HATCH x1 · {price} 🎃",
	HatchThreePumpkins = "HATCH x{count} · {price} 🎃",
	HatchOne = "HATCH x1 · {price} 🏆",
	HatchThree = "HATCH x{count} · {price} 🏆",
	HatchThreeLocked = "🔒 HATCH x3",
	OddsHeader = { "PET", "CHANCE", "BONUS" },
	HeaderColor = Color3.fromRGB(190, 190, 205),
	BonusColor = Color3.fromRGB(255, 205, 50),
	LockedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
	-- animation (sizes in px at HUD scale 1)
	OverlayDisplayOrder = 30,
	MinFactor = 0.8,
	DimTransparency = 0.4,
	FadeSeconds = 0.2,
	EggColor = Color3.fromRGB(255, 255, 255),
	EggColors = {
		SodaEgg = Color3.fromRGB(120, 200, 255),
		GoldenEgg = Color3.fromRGB(255, 205, 60),
		HauntedEgg = Color3.fromRGB(120, 60, 190),
	},
	EggSpots = { Vector3.new(0.3, 0.32, 0.28), Vector3.new(0.68, 0.5, 0.22), Vector3.new(0.4, 0.74, 0.2) }, -- x, y, width (fractions of the egg)
	EggHeight = 150,
	TripleEggHeight = 110,
	EggGap = 24,
	EggShakes = 3,
	ShakeSeconds = 0.15,
	ShakeAngle = 14, -- degrees
	ShakeGrow = 0.05, -- extra scale per shake
	PopSeconds = 0.3,
	SparkCount = 16,
	SparkSize = NumberRange.new(8, 16),
	SparkTravel = NumberRange.new(90, 200),
	SparkSeconds = 0.7,
	SparkColors = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 220, 80),
		Color3.fromRGB(120, 200, 255),
		Color3.fromRGB(255, 130, 200),
	},
	CardSize = Vector2.new(200, 250),
	TripleCardSize = Vector2.new(150, 200),
	CardColor = Color3.fromRGB(45, 40, 70),
	CardStagger = 0.15,
	CardPopSeconds = 0.35,
	LegendaryOrder = 5, -- Rarities with this Order or higher get a bigger burst
	AutoCloseSeconds = 5,
	TapHint = "TAP TO CONTINUE",
	BonusFormat = "{bonus} Fizz", -- {bonus} = Format.Times (1.5x)
}

-- Pets panel (PetsController, Window_Pets)
PetSettings.PetPanel = require(script.Parent.PetPanel)

return PetSettings
