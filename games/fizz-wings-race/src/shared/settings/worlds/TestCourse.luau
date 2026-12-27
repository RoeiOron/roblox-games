--!strict
-- A short course used while building the flight.

local WorldPoints = require(script.Parent.WorldPoints)

local TestCourse = {}

TestCourse.testCourse = {
	Name = "Test Course",
	Wins = 20, -- base Wins for a clear (x medal factor x Wins multipliers), Rewards.MedalFactor
	-- forward = -X, away from the hub's west cliff. Local (R, Y, D) -> Origin * CFrame.new(R, Y, -D)
	Origin = CFrame.lookAt(Vector3.new(-188, 0, -40), Vector3.new(-189, 0, -40)),
	Medals = { Gold = 13, Silver = 19, Bronze = 28 }, -- seconds (F1 autopilot: 8/Dragon 10.8 s, 3/Feather 16.5 s, 1/Cardboard 26.4 s)
	Start = { D = 0, Tower = 40, TowerSize = 30, PadSize = Vector3.new(6, 1, 6), ArriveD = -10 },
	Teleporter = { Position = Vector3.new(-115, 0, -40), Size = 12 }, -- in the plaza
	Ground = {
		{ From = -20, To = 900, Y = 0, Colors = WorldPoints.FLIGHT_GRASS, Tile = 40 },
	},
	Blocks = { -- solid lego blocks (cliffs / plateaus) from D From to To, Bottom..Top; Drip = -1 drips on the From face, 1 on the To face
		{
			From = 890,
			To = 900,
			Bottom = -30,
			Top = 0,
			Colors = { Color3.fromRGB(176, 110, 62), Color3.fromRGB(150, 92, 52) },
			TopColor = Color3.fromRGB(120, 205, 70),
			Drip = 1,
		}, -- gap edge
		{
			From = 1200,
			To = 1330,
			Bottom = -30,
			Top = 30,
			Colors = { Color3.fromRGB(176, 110, 62), Color3.fromRGB(150, 92, 52) },
			TopColor = WorldPoints.FLIGHT_SAND[1],
			Drip = -1,
		},
		{
			From = 1330,
			To = 1760,
			Bottom = -30,
			Top = 100,
			Colors = { Color3.fromRGB(160, 160, 166), Color3.fromRGB(130, 130, 138) },
			TopColor = WorldPoints.FLIGHT_SNOW[1],
			Drip = -1,
		},
	},
	Water = { From = 900, To = 1200, Y = -30 },
	HalfWidth = 80, -- ground / block width each side
	Rings = { -- 25 gold rings (R, Y, D); Radius = Course.RingRadius
		{ 0, 50, 80 },
		{ 8, 56, 140 },
		{ -8, 58, 200 },
		{ 0, 50, 300 },
		{ -12, 40, 400 },
		{ 12, 36, 460 },
		{ -12, 32, 520 },
		{ 12, 28, 580 },
		{ 0, 16, 630 },
		{ 0, 12, 690 },
		{ 0, 12, 730 },
		{ 0, 12, 770 },
		{ 0, 14, 950 },
		{ -10, 2, 1010 },
		{ 10, -6, 1070 },
		{ 0, 14, 1150 }, -- greedy: low over the water
		{ 0, 54, 1240 },
		{ 0, 82, 1285 },
		{ 0, 112, 1335 },
		{ 0, 112, 1430 },
		{ 0, 114, 1495 },
		{ -12, 120, 1535 },
		{ 12, 116, 1575 },
		{ 0, 112, 1615 },
		{ 0, 110, 1655 },
	},
	RingRadius = 7,
	BoostRings = { { 0, 55, 250 }, { 0, 14, 830 }, { 0, 42, 1210 } },
	BoostRingRadius = 8,
	Checkpoints = { -- gate openings: centre R, ground Y, D, opening Width x Height
		{ R = 0, Y = 0, D = 340, Width = 44, Height = 64 },
		{ R = 0, Y = 0, D = 860, Width = 44, Height = 56 },
		{ R = 0, Y = 100, D = 1395, Width = 44, Height = 56 },
	},
	Finish = { R = 0, Y = 100, D = 1700, Width = 48, Height = 50 },
	Pillars = { -- slalom: R, D, Width, Height (from the ground)
		{ 26, 400, 10, 90 },
		{ -26, 460, 10, 90 },
		{ 26, 520, 10, 90 },
		{ -26, 580, 10, 90 },
	},
	Tunnel = { From = 660, To = 800, Width = 26, Height = 24, Y = 0, Module = 20 },
	House = { R = 0, Y = 100, D = 1460, Size = Vector3.new(30, 22, 24), Roof = 8 }, -- breakable
	RestartSpeed = 85, -- speed when restarting from a checkpoint (x bottle LaunchPower)
	Scenery = { -- trees (R, D) beside the course
		{ -60, 60 },
		{ 62, 150 },
		{ -66, 260 },
		{ 58, 360 },
		{ -58, 640 },
		{ 60, 720 },
		{ -62, 840 },
		{ 55, 1230 },
		{ -50, 1290 },
		{ -60, 1480 },
		{ 64, 1600 },
		{ -56, 1680 },
	},
	-- Studio autopilot route (tests only): extra guide points between the course objects (R, Y, D)
	Guides = {
		{ 0, 13, 650 },
		{ 0, 12, 665 },
		{ 0, 12, 795 },
		{ 0, 18, 900 },
		{ 0, 40, 1190 },
		{ 0, 112, 1395 },
		{ 0, 112, 1700 },
	},
}

return TestCourse
