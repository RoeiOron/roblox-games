--!strict
-- The landing zones and what they pay.

local LaunchZones = {}

-- Worlds and zones (thresholds are launchPower = meters)
-- Zone Wins are multiplied by the world's WinsMult.
-- Zone details: Place = name on the sign / HUD, Scene = set pieces built by Tools/Scenery (nil = none),
--               Fx = landing effect key of Config.LandingFx.Types.
local ZONE_COLORS = {
	Color3.fromRGB(120, 220, 100),
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(255, 160, 60),
	Color3.fromRGB(255, 120, 180),
	Color3.fromRGB(170, 110, 255),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(80, 230, 230),
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 200, 40),
}

local function makeZones(thresholds, wins, details)
	local zones = {}
	for i = 1, #thresholds do
		local d = if details then details[i] or {} else {}
		zones[i] = {
			Threshold = thresholds[i],
			Wins = wins[i],
			Color = ZONE_COLORS[i],
			Place = d.Place or ("Zone " .. i),
			Scene = d.Scene,
			Fx = d.Fx or "Dust",
		}
	end
	return zones
end

-- ECONOMY: the lane is the easy farm, about 1/4 of what flying the levels pays at the same progress (Wins per ~9 s launch);
-- packs / gifts / Daily pay ZoneWinsTimes x this, so they follow your progress too.
local BASE_ZONE_WINS = { 1, 2, 4, 7, 11, 15, 20, 27, 36 }

local WORLD1_DETAILS = {
	{ Place = "Backyard", Scene = "Backyard", Fx = "Splash" }, -- kiddie pool
	{ Place = "Garden Fence", Scene = "Garden", Fx = "Bounce" }, -- trampoline
	{ Place = "Street", Scene = "Street", Fx = "Dust" },
	{ Place = "School", Scene = "School", Fx = "Dust" },
	{ Place = "Park", Scene = "Park", Fx = "Splash" }, -- duck pond
	{ Place = "Downtown", Scene = "Downtown", Fx = "Dust" },
	{ Place = "Beach", Scene = "Beach", Fx = "Splash" }, -- ocean
	{ Place = "Snowy Mountains", Scene = "Mountains", Fx = "Snow" },
	{ Place = "Clouds", Scene = "Clouds", Fx = "Cloud" },
}

local WORLD2_DETAILS = {
	{ Place = "Launch Crater" },
	{ Place = "Dusty Plain" },
	{ Place = "Rocky Ridge" },
	{ Place = "Lunar Base" },
	{ Place = "Crater Field" },
	{ Place = "Moon Dunes" },
	{ Place = "Silver Hills" },
	{ Place = "Glass Lake" },
	{ Place = "Far Side" },
}

LaunchZones.Worlds = {
	[1] = {
		Id = 1,
		Name = "Earth",
		Built = true,
		UnlockFizz = 0,
		WinsMult = 1,
		SpawnName = "Spawn",
		Zones = makeZones(
			{ 0, 300, 2_000, 10_000, 60_000, 330_000, 2_000_000, 7_000_000, 30_000_000 }, -- ECONOMY: ~ the full bar of r1, r5, r8, r12, r16, r19, r22, r24
			BASE_ZONE_WINS,
			WORLD1_DETAILS
		),
	},
	[2] = {
		Id = 2,
		Name = "The Moon",
		Built = false, -- v1: portal shows COMING SOON
		UnlockFizz = 200_000_000,
		WinsMult = 10,
		SpawnName = "World2Spawn",
		Zones = makeZones(
			{ 0, 20_000, 160_000, 1_000_000, 4_000_000, 24_000_000, 140_000_000, 600_000_000, 3_000_000_000 },
			BASE_ZONE_WINS,
			WORLD2_DETAILS
		),
	},
}

return LaunchZones
