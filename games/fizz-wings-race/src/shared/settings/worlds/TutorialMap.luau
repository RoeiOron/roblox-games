--!strict
-- TUTORIAL RACE MAP "First Flight". Its own course (built by CourseBuilder.BuildCourse("TUT1")), far
-- from every other map (x 25100..26000), not in any level list / portal (RaceOnly). Registered in
-- Config.Flight.Courses.TUT1; TourConfig.TutorialRace sends new players here. Easy on purpose: 10 big
-- rings (radius 17, the race has 11) on a gentle wave, low and close to the meadow islands, and
-- SpeedScale 0.75 = the flight cap and the takeoff are 25% slower (FlightController speedCap,
-- FlightService begin). Local (R, Y, D) -> Origin * CFrame.new(R, Y, -D); forward = -X.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local DIRT = { rgb(150, 105, 70), rgb(128, 88, 58) }
local SAND = { rgb(240, 214, 150), rgb(226, 196, 130) }
local GRASS = rgb(110, 205, 90)
local CLOVER = rgb(150, 225, 95)

-- { R, Y, D }: a soft wave, never more than 15 studs sideways or up between two rings
local rings: { { number } } = {
	{ 0, 30, 90 },
	{ 8, 34, 190 },
	{ 14, 40, 290 },
	{ 6, 44, 390 },
	{ -6, 40, 490 },
	{ -14, 34, 590 },
	{ -8, 30, 690 },
	{ 4, 34, 790 },
	{ 12, 40, 890 },
	{ 4, 44, 990 },
}

local scenery: { { number } } = {
	{ -40, -10 },
	{ 42, 20 },
	{ -44, 470 },
	{ 44, 520 },
	{ -40, 1080 },
	{ 40, 1110 },
}

return {
	Name = "First Flight",
	RaceOnly = true,
	Wins = 0,
	SpeedScale = 0.75, -- 25% slower than every other course
	Origin = CFrame.lookAt(Vector3.new(26000, 0, 0), Vector3.new(25999, 0, 0)),
	Medals = { Gold = 20, Silver = 28, Bronze = 40 }, -- unused (the course format needs them)
	Start = { D = 0, Tower = 30, TowerSize = 40, PadSize = Vector3.new(6, 1, 6), ArriveD = -10 },
	Ground = {}, -- floating islands over a lake
	Blocks = { -- grassy meadow islands (the race has candy ones)
		{ From = -50, To = 50, Bottom = -40, Top = 0, Colors = DIRT, TopColor = GRASS, Drip = 0 }, -- under the start tower
		{ From = 450, To = 540, Bottom = -36, Top = 4, Colors = SAND, TopColor = CLOVER, Drip = 0 }, -- the checkpoint island
		{ From = 1050, To = 1150, Bottom = -20, Top = 24, Colors = DIRT, TopColor = GRASS, Drip = 0 }, -- the finish island
	},
	Water = { From = -120, To = 1250, Y = -120 },
	HalfWidth = 60,
	Rings = rings,
	RingRadius = 17,
	BoostRings = {},
	BoostRingRadius = 8,
	Checkpoints = {
		{ R = 0, Y = 6, D = 495, Width = 150, Height = 70 },
	},
	Finish = { R = 0, Y = 24, D = 1100, Width = 130, Height = 60 },
	Pillars = {},
	RestartSpeed = 64, -- 85 x 0.75
	Scenery = scenery,
	Camera = { Distance = 12, Height = 3.5 },
	Guides = {},
}
