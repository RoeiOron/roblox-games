--!strict
-- RACE MAP "Fizz Grand Prix". A course in the classic format (built by CourseBuilder.BuildCourse), far
-- away from every other map (x 20100..22000) and NOT part of any level list / portal. RaceOnly = no
-- plaza teleporter, no level progress; the race event (RaceEventService) sends everyone there with the
-- same gear. Registered in Config.Flight.Courses.RACE1. Local (R, Y, D) -> Origin * CFrame.new(R, Y,
-- -D); forward = -X.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local CANDY = { rgb(255, 150, 200), rgb(240, 120, 180) }
local MINT = { rgb(120, 230, 200), rgb(96, 210, 182) }
local SUGAR = { rgb(255, 244, 214), rgb(246, 228, 190) }
local SKYBLUE = { rgb(140, 200, 255), rgb(110, 176, 245) }

-- SKY CIRCUIT: no ground, no tunnel, no house (those made it look like the tutorial level). The race
-- flies high over the sea between floating candy islands; 17 big rings (one every 100 studs, radius
-- 11) weave left / right / up / down, and EVERY ring is a must (FlightService.raceRewind: a missed
-- ring or a crash = back to the last ring taken; the finish only counts with all 17). { R, Y, D }
local rings: { { number } } = {
	{ 0, 45, 90 },
	{ 30, 60, 190 },
	{ 40, 75, 290 },
	{ 10, 55, 390 },
	{ -25, 35, 490 },
	{ -30, 30, 590 },
	{ -35, 55, 690 },
	{ 0, 80, 790 },
	{ 35, 70, 890 },
	{ 35, 40, 990 },
	{ 0, 20, 1090 },
	{ -30, 45, 1190 },
	{ -40, 75, 1290 },
	{ -10, 100, 1390 },
	{ 25, 110, 1490 },
	{ 30, 105, 1590 },
	{ 5, 100, 1690 },
}

-- trees only stand on the islands (CourseBuilder puts a tree where there is ground under it)
local scenery: { { number } } = {
	{ -42, -20 },
	{ 44, 22 },
	{ -45, 530 },
	{ 46, 560 },
	{ 40, 1020 },
	{ -44, 1055 },
	{ -46, 1730 },
	{ 45, 1800 },
}

return {
	Name = "Fizz Grand Prix",
	RaceOnly = true,
	Wins = 0, -- nothing is paid by the flight itself; RaceEventService pays the race Wins
	Origin = CFrame.lookAt(Vector3.new(22000, 0, 0), Vector3.new(21999, 0, 0)),
	Medals = { Gold = 14, Silver = 20, Bronze = 30 }, -- unused by the race, the course format needs them
	Start = { D = 0, Tower = 40, TowerSize = 40, PadSize = Vector3.new(6, 1, 6), ArriveD = -10 },
	Ground = {}, -- no ground: a sky race
	Blocks = { -- floating candy islands (HalfWidth 60 = 120 wide)
		{ From = -50, To = 50, Bottom = -40, Top = 0, Colors = CANDY, TopColor = MINT[1], Drip = 1 }, -- under the start tower
		{ From = 510, To = 580, Bottom = -30, Top = 10, Colors = SKYBLUE, TopColor = SUGAR[1], Drip = 1 }, -- checkpoint 1
		{ From = 1010, To = 1070, Bottom = -50, Top = -10, Colors = CANDY, TopColor = MINT[1], Drip = 1 }, -- checkpoint 2
		{ From = 1720, To = 1820, Bottom = 40, Top = 90, Colors = SKYBLUE, TopColor = SUGAR[1], Drip = 1 }, -- the finish island
	},
	Water = { From = -120, To = 1950, Y = -160 }, -- the sea far below (fall = back to your last ring)
	HalfWidth = 60,
	Rings = rings,
	RingRadius = 11,
	BoostRings = {}, -- no speed boosts: the race is about taking every ring
	BoostRingRadius = 8,
	Checkpoints = {
		{ R = 0, Y = 10, D = 545, Width = 140, Height = 64 },
		{ R = 0, Y = -10, D = 1040, Width = 140, Height = 64 },
		{ R = 0, Y = 70, D = 1440, Width = 150, Height = 64 },
	},
	Finish = { R = 0, Y = 90, D = 1780, Width = 120, Height = 56 },
	Pillars = {},
	RestartSpeed = 85,
	Scenery = scenery,
	Camera = { Distance = 12, Height = 3.5 },
	Guides = {},
}
