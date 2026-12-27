--!strict
-- The meadow with bombs and islands.

local WorldPoints = require(script.Parent.WorldPoints)

local SkyMeadow = {}

-- Sky Meadow: the big field under the tunnels (Tunnels.Ground) is a free-fly area: colourful patchwork grass, flower
-- beds, ponds, trees, floating islands and a spiral of floating platforms (CourseBuilder.BuildMeadow).
SkyMeadow.skyMeadow = {
	Arrive = CFrame.lookAt(Vector3.new(-2800, 4, 463), Vector3.new(-2800, 4, 390)), -- The meadow now lies right behind the lobby spawn (moved by MovedBy; the numbers below are the OLD coordinates)
	MovedBy = Vector3.new(-2780, 0, 893), -- (a 262-stud bridge now joins the lobby spawn to the meadow)
	-- BOMBS: throw bombs, they blow the meadow's scenery apart and shove players (no damage, no kills).
	-- Everything that was destroyed comes back, and everyone in the meadow is moved to Arrive, every
	-- ResetSeconds (UTC clock), with a WarnSeconds countdown. Server: MeadowService. Client:
	-- MeadowBombController (key G / the touch bomb button).
	Bombs = {
		ResetSeconds = 300,
		WarnSeconds = 10,
		Cooldown = 1.2, -- seconds between two throws of one player
		MaxAlivePerPlayer = 3,
		Speed = 85, -- studs/s at the throw
		Up = 0.3, -- extra upward share of the throw direction
		Fuse = 2.5, -- seconds until it blows if it hit nothing
		ArmSeconds = 0.12, -- a touch counts only after this
		Radius = 24, -- blast radius (studs)
		MaxPartsPerBlast = 450,
		MaxPartMagnitude = 150, -- bigger pieces (mountain blocks) are left standing
		DebrisPieces = 36,
		DebrisSeconds = 3.5,
		DebrisSpeed = 60,
		Knockback = 85,
		Lift = 50,
		StunSeconds = 0.8, -- players inside Radius x PlayerReach
		PlayerReach = 1.5,
		Size = 2.4,
		Color = Color3.fromRGB(35, 35, 40),
		Excluded = { Walls = true }, -- children of the meadow model that never break
		GroundBreakRadius = 30, -- a floor tile (40 x 40) breaks when its centre is this close (horizontally) to the blast: 1 tile, up to 4 at a corner
		ResetTo = CFrame.lookAt(Vector3.new(-2800, 4, 545), Vector3.new(-2800, 4, 400)), -- at every rebuild, and when you fall through the floor, you go back to the Meadow bridge (Arrive was inside the WelcomeGate)
		VoidY = -8, -- below this height inside the meadow (fell through a hole) -> ResetTo
		Ui = {
			Hint = "💣 Press G (or tap the bomb) to throw!",
			Warn = "🏝️ MEADOW REBUILDS IN {s}",
			Rebuilt = "🏝️ The Sky Meadow is rebuilt!",
			Button = "💣",
			Key = Enum.KeyCode.G,
		},
	},
	Teleporter = { Position = Vector3.new(-60, 0, 80), Size = 12 }, -- plaza pad -> meadow
	HubPad = { Position = Vector3.new(-26, 0, -420), Size = 10 }, -- meadow -> plaza
	LobbyPad = { Position = Vector3.new(26, 0, -420), Size = 10 }, -- meadow -> tunnel hall
	Grass = {
		WorldPoints.rgb(116, 210, 84),
		WorldPoints.rgb(98, 196, 72),
		WorldPoints.rgb(134, 222, 96),
		WorldPoints.rgb(150, 214, 92),
	},
	Flowers = {
		WorldPoints.rgb(255, 120, 190),
		WorldPoints.rgb(255, 230, 80),
		WorldPoints.rgb(190, 120, 255),
		WorldPoints.rgb(255, 255, 255),
		WorldPoints.rgb(255, 150, 70),
		WorldPoints.rgb(110, 200, 255),
	},
	IslandTops = {
		WorldPoints.rgb(120, 222, 92),
		WorldPoints.rgb(255, 160, 210),
		WorldPoints.rgb(170, 140, 255),
		WorldPoints.rgb(110, 220, 220),
		WorldPoints.rgb(255, 220, 110),
	},
	Islands = { -- floating islands { X, Y, Z, radius } (world)
		{ -120, 45, -520, 16 },
		{ 140, 70, -560, 20 },
		{ -300, 95, -640, 18 },
		{ 300, 60, -700, 14 },
		{ 40, 130, -800, 24 },
		{ -420, 150, -900, 18 },
		{ 380, 170, -950, 20 },
		{ -160, 200, -1050, 22 },
		{ 220, 230, -1150, 18 },
		{ -380, 120, -1250, 16 },
		{ 60, 260, -1300, 26 },
		{ 255, 110, -1470, 18 },
		{ -260, 290, -1450, 20 },
		{ 150, 330, -1600, 22 },
	},
	Platforms = {
		Center = Vector3.new(-20, 0, -1000),
		Radius = 70,
		Count = 16,
		Rise = 18,
		Size = Vector3.new(16, 2, 16),
	}, -- spiral
	Ponds = { { -200, -560, 40 }, { 260, -1050, 50 }, { -100, -1500, 36 } }, -- { X, Z, radius }
	FlowerBeds = 60,
	Trees = 40,
	NoWalls = true, -- CourseBuilder.BuildMeadow builds no invisible walls / ceiling round the meadow
	WallHeight = 1400, -- invisible walls AND ceiling: far above the top island (330) + the tallest landmark (260), so the free fly never meets a low cap
	NorthGap = { MinX = -200, MaxX = -106, Bottom = 230, Top = 330 }, -- hole in the north wall for the World 1 board + portal (walled again above Top)
	-- Landmarks (ServerStorage/Tools/MeadowScenery, called by CourseBuilder.BuildMeadow). Kind = builder name, X / Z = world,
	-- Yaw = degrees (0 faces north = -Z, 180 faces the arrival pad), R = clear radius for the random trees / flower beds
	-- (Keep = extra { dx, dz, r } circles instead of R), Variant = colour set.
	SceneSeed = 9911, -- random layout of the giant trees / clouds / balloons / bubbles (the landmarks are fixed below)
	Landmarks = {
		{ Kind = "Welcome", X = 0, Z = -455, Yaw = 180, R = 0, Keep = { { -26, 0, 10 }, { 26, 0, 10 } } }, -- the big sign gate in front of the arrival
		{ Kind = "Hero", X = -72, Z = -505, Yaw = 180, Variant = 1, R = 20 }, -- giant hero statues either side of the arrival
		{ Kind = "Hero", X = 72, Z = -505, Yaw = 180, Variant = 2, R = 20 },
		{ Kind = "Bottle", X = 0, Z = -660, Yaw = 180, R = 34 }, -- the Fizz bottle monument
		{ Kind = "Wings", X = -150, Z = -760, Yaw = 180, R = 34 }, -- giant wings on a pillar
		{ Kind = "Pet", X = 150, Z = -760, Yaw = 180, R = 30 }, -- giant pet statue holding a bottle
		{ Kind = "Rainbow", X = 0, Z = -850, Yaw = 180, R = 0, Keep = { { -100, 0, 18 }, { 100, 0, 18 } } },
		{ Kind = "Trophy", X = -20, Z = -1000, Yaw = 180, R = 34 }, -- inside the spiral of platforms
		{ Kind = "Windmill", X = 360, Z = -520, Yaw = 200, R = 36 },
		{ Kind = "Windmill", X = -430, Z = -540, Yaw = 160, R = 36 },
		{ Kind = "Lighthouse", X = 335, Z = -1105, Yaw = 0, R = 24 },
		{
			Kind = "City",
			X = -445,
			Z = -1060,
			Yaw = 270,
			HeightScale = 1,
			R = 0,
			Keep = WorldPoints.rectKeep(210, 210, 12),
		}, -- 14 towers on a 210 plaza (tallest 455), the doors / FIZZ sign face the field
		{ Kind = "Castle", X = 210, Z = -1330, Yaw = 180, R = 0, Keep = { { 0, 0, 84 }, { 0, 90, 46 } } }, -- the 2nd circle keeps the gate approach (drawbridge + the two knights) free of random trees
		{
			Kind = "Pyramid",
			X = -330,
			Z = -1690,
			Yaw = 0,
			R = 0,
			Keep = { { 0, 0, 70 }, { -78, 20, 26 }, { 78, 20, 26 } },
		}, -- + two small pyramids beside it
		-- Mountains: a Lego mountain ring on the far wall and both side walls (stacked terraces: grass foot, dirt, stone, snow cap; 3 peaks each).
		-- Width = local X, Depth = local Z (front = -Z faces the field: Yaw 180 far wall, 270 west wall, 90 east wall); Keep = rectKeep(world X extent, world Z extent, 44): circles covering the footprint + the foot trees.
		-- Foot = trees / boulders round the base, Fall = waterfall down the front into a pond.
		{
			Kind = "Mountain",
			X = -110,
			Z = -1675,
			Yaw = 180,
			Width = 200,
			Depth = 190,
			Height = 310,
			Seed = 11,
			Foot = 4,
			R = 0,
			Keep = WorldPoints.rectKeep(200, 190, 44),
		},
		{
			Kind = "Mountain",
			X = 130,
			Z = -1675,
			Yaw = 180,
			Width = 220,
			Depth = 200,
			Height = 400,
			Seed = 12,
			Foot = 4,
			Fall = true,
			R = 0,
			Keep = WorldPoints.rectKeep(220, 200, 44),
		},
		{
			Kind = "Mountain",
			X = 385,
			Z = -1665,
			Yaw = 180,
			Width = 230,
			Depth = 210,
			Height = 340,
			Seed = 13,
			Foot = 4,
			R = 0,
			Keep = WorldPoints.rectKeep(230, 210, 44),
		},
		{
			Kind = "Mountain",
			X = -495,
			Z = -1690,
			Yaw = 180,
			Width = 110,
			Depth = 170,
			Height = 360,
			Seed = 14,
			Foot = 3,
			R = 0,
			Keep = WorldPoints.rectKeep(110, 170, 44),
		},
		{
			Kind = "Mountain",
			X = -455,
			Z = -1390,
			Yaw = 270,
			Width = 240,
			Depth = 200,
			Height = 380,
			Seed = 15,
			Foot = 4,
			R = 0,
			Keep = WorldPoints.rectKeep(200, 240, 44),
		},
		{
			Kind = "Mountain",
			X = -455,
			Z = -770,
			Yaw = 270,
			Width = 230,
			Depth = 200,
			Height = 330,
			Seed = 16,
			Foot = 4,
			Fall = true,
			R = 0,
			Keep = WorldPoints.rectKeep(200, 230, 44),
		},
		{
			Kind = "Mountain",
			X = 420,
			Z = -820,
			Yaw = 90,
			Width = 240,
			Depth = 190,
			Height = 420,
			Seed = 17,
			Foot = 4,
			Fall = true,
			R = 0,
			Keep = WorldPoints.rectKeep(190, 240, 44),
		},
		{
			Kind = "Mountain",
			X = 420,
			Z = -1430,
			Yaw = 90,
			Width = 230,
			Depth = 190,
			Height = 350,
			Seed = 18,
			Foot = 4,
			R = 0,
			Keep = WorldPoints.rectKeep(190, 230, 44),
		},
		-- The floating sky castle above the rainbow spiral: Y = height of the island top, Radius = half the (square) island, Scale = of the castle.
		-- Its waterfall pours from the front rim (the arrival side, +Z) to a pond on the ground at about (-20, -905).
		{
			Kind = "SkyCastle",
			X = -20,
			Z = -1000,
			Y = 440,
			Yaw = 180,
			Radius = 84,
			Scale = 0.8,
			R = 0,
			Keep = { { 0, 0, 100 }, { 0, 90, 30 } },
		},
		-- The sky station far above the castle (Y = deck level; Scale 1.2 -> deck 144, panels out to +-182, top about 1020): a goal for a big bottle, the clouds in between are stepping stones.
		-- GroundFree = the random trees on the ground below ignore its Keep circles. Its ring turns (MeadowSpin).
		{
			Kind = "Station",
			X = -20,
			Z = -1000,
			Y = 900,
			Yaw = 180,
			Scale = 1.2,
			R = 0,
			GroundFree = true,
			Keep = WorldPoints.rectKeep(370, 170, 10),
		},
		-- Two knight statues guard the ground Castle's gate (the drawbridge runs from the gate at Z -1280 to Z -1247)
		{ Kind = "Knight", X = 186, Z = -1262, Yaw = 180, Scale = 0.55, Variant = 2, R = 14 }, -- Variant 2 = mirrored, so both shields face outwards
		{ Kind = "Knight", X = 234, Z = -1262, Yaw = 180, Scale = 0.55, R = 14 },
	} :: { any },
	GiantTrees = { Count = 10, ScaleMin = 5.5, ScaleMax = 8.5, MinGap = 110 }, -- huge Lego trees you can land on (solid canopies); 10 is what fits between the landmarks, islands and ponds
	Clouds = { Count = 36, MinY = 240, MaxY = 840, Scale = NumberRange.new(0.8, 2.2) }, -- solid Lego clouds up in the sky (the high ones are stepping stones to the station at 900)
	Balloons = { Count = 8, MinY = 170, MaxY = 560 }, -- hot-air balloons (solid: land on the basket to refuel)
	SceneryKeepIslands = 26, -- giant trees / clouds / balloons stay this far (studs) from a floating island
	SceneryParts = 3500, -- warn when the scenery builds more parts than this
	-- Birds, airplanes and blimps (StarterPlayerScripts/Controllers/SkyLifeController): client only, they exist while you are in the meadow
	Sky = {
		Enabled = true,
		Birds = {
			Flocks = 6,
			PerFlock = 7,
			MinY = 60,
			MaxY = 470,
			Speed = NumberRange.new(20, 30),
			Radius = NumberRange.new(140, 380),
			FlapHz = 6.5,
			FlapAngle = 38,
		},
		Planes = {
			Count = 3,
			MinY = 260,
			MaxY = 720,
			Speed = NumberRange.new(70, 95),
			Radius = NumberRange.new(330, 520),
			Bank = 22,
			TrailSeconds = 2.5,
		},
		Blimps = {
			Count = 2,
			MinY = 200,
			MaxY = 600,
			Speed = NumberRange.new(9, 13),
			Radius = NumberRange.new(180, 300),
		},
		LowFxFactor = 0.4, -- "Reduce effects" / phones: flocks and planes are scaled by this
		Seed = 4242,
	},
}

return SkyMeadow
