--!strict
-- What each bottle and pair of wings does in the air.

local FlightGear = {}

-- Gear. Bottles not listed use the nearest lower listed tier.
FlightGear.flightBottles = {
	-- FUEL-ONLY: every bottle has the same Thrust / LaunchPower; only the fuel (seconds of boost / air time) grows
	[1] = { FuelSeconds = 2, Thrust = 70, LaunchPower = 1.0 },
	[2] = { FuelSeconds = 3, Thrust = 70, LaunchPower = 1.0 },
	[3] = { FuelSeconds = 5, Thrust = 70, LaunchPower = 1.0 },
	[4] = { FuelSeconds = 7, Thrust = 70, LaunchPower = 1.0 },
	[5] = { FuelSeconds = 9, Thrust = 70, LaunchPower = 1.0 },
	[6] = { FuelSeconds = 12, Thrust = 70, LaunchPower = 1.0 },
	[7] = { FuelSeconds = 16, Thrust = 70, LaunchPower = 1.0 },
	[8] = { FuelSeconds = 22, Thrust = 70, LaunchPower = 1.0 },
	[9] = { FuelSeconds = 9, Thrust = 70, LaunchPower = 1.0 }, -- Pumpkin Spice Soda (Halloween event bottle = tier 5 fuel)
	[10] = { FuelSeconds = 28, Thrust = 70, LaunchPower = 1.0 }, -- Lava Surge
	[11] = { FuelSeconds = 36, Thrust = 70, LaunchPower = 1.0 }, -- Toxic Brew
	[12] = { FuelSeconds = 46, Thrust = 70, LaunchPower = 1.0 }, -- Galaxy Jug
	[13] = { FuelSeconds = 58, Thrust = 70, LaunchPower = 1.0 }, -- Royal Fizz
}

-- WINGS: the glide tiers, bought with WINS (Price) and kept forever (profile.flight.wingsOwned, string keys); profile.flight.wings = the equipped tier.
-- Fuel-only progression: every wing flies at the same speed, only the glide ratio (studs forward per stud down), turn rate and stall speed grow.
-- NeedGear.Glide of a course is compared with GlideRatio. The look = ReplicatedStorage.WingModels.<Id> (server/bottles/WingForge, same 8 Ids).
FlightGear.flightWings = {
	{
		Id = "Cardboard",
		Name = "Cardboard Flaps",
		Price = 0,
		GlideRatio = 3.5,
		TurnRate = 60,
		StallSpeed = 34,
		MaxSpeed = 110,
	},
	-- ECONOMY prices: each = ~half the time to the next level spent farming the level before it (WORK_NOTES "Economy")
	{
		Id = "PaperPlane",
		Name = "Paper Gliders",
		Price = 300,
		GlideRatio = 4.5,
		TurnRate = 72,
		StallSpeed = 31,
		MaxSpeed = 110,
	},
	{
		Id = "Wooden",
		Name = "Timber Wings",
		Price = 1_200,
		GlideRatio = 5.2,
		TurnRate = 83,
		StallSpeed = 28.5,
		MaxSpeed = 110,
	},
	{
		Id = "Feather",
		Name = "Feather Glide",
		Price = 5_000,
		GlideRatio = 6,
		TurnRate = 95,
		StallSpeed = 26,
		MaxSpeed = 110,
	},
	{
		Id = "Metal",
		Name = "Steel Flyers",
		Price = 20_000,
		GlideRatio = 7.4,
		TurnRate = 107,
		StallSpeed = 24,
		MaxSpeed = 110,
	},
	{
		Id = "Jet",
		Name = "Jet Blasters",
		Price = 75_000,
		GlideRatio = 8.8,
		TurnRate = 120,
		StallSpeed = 22,
		MaxSpeed = 110,
	},
	{
		Id = "Dragon",
		Name = "Dragon Wings",
		Price = 300_000,
		GlideRatio = 10,
		TurnRate = 135,
		StallSpeed = 20,
		MaxSpeed = 110,
	},
	{
		Id = "Rainbow",
		Name = "Rainbow Dash",
		Price = 1_200_000,
		GlideRatio = 12,
		TurnRate = 150,
		StallSpeed = 18,
		MaxSpeed = 110,
	},
	-- EVENT wings (Event = the Shared.Events name): bought with the event currency only (Events.<name>.Shop), kept forever.
	-- Real stats: = Jet Wings. Model: WingForge.EventTiers (ReplicatedStorage.WingModels.Bat).
	{
		Id = "Bat",
		Name = "Bat Wings",
		Price = 0,
		GlideRatio = 8.8,
		TurnRate = 120,
		StallSpeed = 22,
		MaxSpeed = 110,
		Event = "Halloween",
	},
	-- Four more wings after the event wings (indexes 10-13 so no saved index moves;
	-- FizzPadsConfig.WingsTierById = tiers 9-12). Models: WingForge.Tiers.
	{
		Id = "Angel",
		Name = "Angel Halo",
		Price = 5_000_000,
		GlideRatio = 14,
		TurnRate = 165,
		StallSpeed = 16.5,
		MaxSpeed = 110,
	},
	{
		Id = "Crystal",
		Name = "Crystal Wings",
		Price = 20_000_000,
		GlideRatio = 16,
		TurnRate = 180,
		StallSpeed = 15,
		MaxSpeed = 110,
	},
	{
		Id = "Phoenix",
		Name = "Phoenix Fire",
		Price = 75_000_000,
		GlideRatio = 18.5,
		TurnRate = 195,
		StallSpeed = 14,
		MaxSpeed = 110,
	},
	{
		Id = "Galaxy",
		Name = "Galaxy Wings",
		Price = 300_000_000,
		GlideRatio = 21,
		TurnRate = 210,
		StallSpeed = 13,
		MaxSpeed = 110,
	},
	-- LIMITED exclusive, Robux only (Products.GearWings14, R$249; never sold for Wins): glide between
	-- Rainbow and Angel, Wins tier 9 (FizzPadsConfig.WingsTierById), the look = WingForge.EventTiers
	-- "Vampire" (glowing red veins, sparkles, mist, red glow)
	{
		Id = "Vampire",
		Name = "Vampire Wings",
		Price = 0,
		RobuxOnly = true,
		Limited = true,
		GlideRatio = 13,
		TurnRate = 158,
		StallSpeed = 17,
		MaxSpeed = 110,
	},
}

return FlightGear
