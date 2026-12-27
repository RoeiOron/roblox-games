--!strict
-- The three hubs that lead to the levels.

local WorldPoints = require(script.Parent.WorldPoints)

local WorldHubs = {}

WorldHubs.worldHubs = {
	W1 = {
		Name = "BACKYARD GARDEN",
		Theme = "Crystal",
		Levels = { "L1", "L2", "L3" },
		Center = Vector3.new(2000, 130, -500), -- hub cave: rounded box (Shape exponent) of half size Half, flat floor at FloorY
		Half = Vector3.new(160, 115, 140),
		Shape = 2.4,
		FloorY = 62,
		Lake = { X = 1995, Z = -445, R = 46, Depth = 6 },
		Arrive = WorldPoints.W1_ARRIVE,
		Tower = { X = 2000, Z = WorldPoints.TOWER_Z, Top = WorldPoints.TOWER_TOP, Size = 40, Board = 26 }, -- arrival tower (HubTowers): deck centre, deck size, diving board length (-Z)
		-- one per level: Pad = top centre of the flight pad, Face = toward the level's mouth. the start
		-- platforms
		-- FLOAT in the middle of the tier: each pad sits on its level path's straight back-extension, 90 studs before the mouth
		-- (path:CF(0, -5.5, -90); the course starts at D = -76, 14 studs ahead of the pad, as before). Mouth = the old wall-side pad
		-- position (the big neon level number stays there, above the mouth). Built by tools/HubStarts.
		Platforms = {
			{
				Level = "L1",
				Pad = Vector3.new(1962, 135, -500),
				Mouth = Vector3.new(1880, 128, -500),
				Face = Vector3.new(-1, 0, 0),
				Color = WorldPoints.rgb(90, 220, 255),
			},
			{
				Level = "L2",
				Pad = Vector3.new(2000, 119, -528),
				Mouth = Vector3.new(2000, 112, -608),
				Face = Vector3.new(0, 0, -1),
				Color = WorldPoints.rgb(255, 170, 60),
			},
			{
				Level = "L3",
				Pad = Vector3.new(2038, 101, -500),
				Mouth = Vector3.new(2120, 96, -500),
				Face = Vector3.new(1, 0, 0),
				Color = WorldPoints.rgb(255, 120, 210),
			},
		},
		PlatformSize = Vector3.new(30, 4, 30),
		PadSize = Vector3.new(10, 1, 10),
		PadIndex0 = 120,
		UpPad = { Position = Vector3.new(1935, 62, -565), Size = 12 }, -- cave floor -> fall in again from the top
		HallPad = { Position = Vector3.new(2065, 62, -565), Size = 12 }, -- cave floor -> Tunnel Lobby hall
		Drip = 0.035,
		Crystals = 0.012,
		Vents = { -- air boosters: glide over one and the updraft lifts you (HubFlyController); { X, Z, Radius, Height, Lift }
			{ 1905, -425, 24, 150, 60 },
			{ 2095, -425, 24, 150, 60 },
			{ 2000, -575, 24, 150, 60 },
		},
	},
	W2 = {
		Name = "SUNNY BEACH",
		Theme = "Sand",
		Levels = { "L4", "L5", "L6" },
		Center = Vector3.new(6000, 130, -500),
		Half = Vector3.new(160, 115, 140),
		Shape = 2.4,
		FloorY = 62,
		Lake = { X = 5995, Z = -445, R = 46, Depth = 6 }, -- an oasis
		Arrive = WorldPoints.W2_ARRIVE,
		Tower = { X = 6000, Z = WorldPoints.TOWER_Z, Top = WorldPoints.TOWER_TOP, Size = 40, Board = 26 }, -- arrival tower (HubTowers): deck centre, deck size, diving board length (-Z)
		Platforms = {
			{
				Level = "L4",
				Pad = Vector3.new(5962, 133, -500),
				Mouth = Vector3.new(5880, 128, -500),
				Face = Vector3.new(-1, 0, 0),
				Color = WorldPoints.rgb(90, 220, 255),
			},
			{
				Level = "L5",
				Pad = Vector3.new(6000, 119, -528),
				Mouth = Vector3.new(6000, 112, -608),
				Face = Vector3.new(0, 0, -1),
				Color = WorldPoints.rgb(255, 170, 60),
			},
			{
				Level = "L6",
				Pad = Vector3.new(6038, 101, -500),
				Mouth = Vector3.new(6120, 96, -500),
				Face = Vector3.new(1, 0, 0),
				Color = WorldPoints.rgb(255, 120, 210),
			},
		},
		PlatformSize = Vector3.new(30, 4, 30),
		PadSize = Vector3.new(10, 1, 10),
		PadIndex0 = 130,
		UpPad = { Position = Vector3.new(5935, 62, -565), Size = 12 },
		HallPad = { Position = Vector3.new(6065, 62, -565), Size = 12 },
		Drip = 0.03,
		Vents = {
			{ 5905, -425, 24, 150, 60 },
			{ 6095, -425, 24, 150, 60 },
			{ 6000, -575, 24, 150, 60 },
		},
	},
	W3 = {
		Name = "THE GIANT TOY ROOM",
		Theme = "Toy",
		Levels = { "L7", "L8", "L9" },
		Center = Vector3.new(10000, 130, -500),
		Half = Vector3.new(160, 115, 140),
		Shape = 3.2, -- boxier than the caves: a toy chest
		FloorY = 62,
		Lake = { X = 9995, Z = -445, R = 40, Depth = 6 },
		Arrive = WorldPoints.W3_ARRIVE,
		Tower = { X = 10000, Z = WorldPoints.TOWER_Z, Top = WorldPoints.TOWER_TOP, Size = 40, Board = 26 }, -- arrival tower (HubTowers): deck centre, deck size, diving board length (-Z)
		Platforms = {
			{
				Level = "L7",
				Pad = Vector3.new(9962, 133, -500),
				Mouth = Vector3.new(9880, 128, -500),
				Face = Vector3.new(-1, 0, 0),
				Color = WorldPoints.rgb(90, 220, 255),
			},
			{
				Level = "L8",
				Pad = Vector3.new(10000, 117, -528),
				Mouth = Vector3.new(10000, 112, -608),
				Face = Vector3.new(0, 0, -1),
				Color = WorldPoints.rgb(255, 170, 60),
			},
			{
				Level = "L9",
				Pad = Vector3.new(10038, 101, -500),
				Mouth = Vector3.new(10120, 96, -500),
				Face = Vector3.new(1, 0, 0),
				Color = WorldPoints.rgb(255, 120, 210),
			},
		},
		PlatformSize = Vector3.new(30, 4, 30),
		PadSize = Vector3.new(10, 1, 10),
		PadIndex0 = 140,
		UpPad = { Position = Vector3.new(9935, 62, -565), Size = 12 },
		HallPad = { Position = Vector3.new(10065, 62, -565), Size = 12 },
		Drip = 0.03,
		Vents = {
			{ 9905, -425, 24, 150, 60 },
			{ 10095, -425, 24, 150, 60 },
			{ 10000, -575, 24, 150, 60 },
		},
	},
}

return WorldHubs
