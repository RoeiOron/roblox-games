--!strict
-- The lane after the launch pad.

local LobbyPoints = require(script.Parent.Parent.worlds.LobbyPoints)

local LaunchLane = {}

-- Best-launch flags (ServerScriptService/Services/FlagService). One per player in the server, standing where the best launch landed.
LaunchLane.Flags = {
	FolderName = "BestFlags", -- Workspace folder
	PoleSize = Vector3.new(0.7, 16, 0.7),
	BaseSize = Vector3.new(3, 1, 3),
	ClothSize = Vector3.new(7, 4.5, 0.4), -- thin in Z: it faces the launch pads
	PoleColor = Color3.fromRGB(235, 235, 240),
	BaseColor = Color3.fromRGB(60, 55, 80),
	Colors = { -- cloth colour by UserId
		Color3.fromRGB(255, 90, 90),
		Color3.fromRGB(255, 170, 50),
		Color3.fromRGB(255, 225, 70),
		Color3.fromRGB(110, 230, 90),
		Color3.fromRGB(80, 210, 230),
		Color3.fromRGB(90, 150, 255),
		Color3.fromRGB(190, 110, 255),
		Color3.fromRGB(255, 120, 190),
	},
	LabelSize = Vector2.new(16, 6), -- studs (BillboardGui)
	LabelLift = 3.5, -- studs above the pole top
	LabelMaxDistance = 700,
	NameLine = "🚩 {name}", -- {name} = DisplayName
	LandingWaitSeconds = 15, -- after a new best, wait this long for the landing before placing the flag anyway
	LandingPollSeconds = 0.1,
}

-- Map layout. World studs, ground top = GroundY.
LaunchLane.Map = {
	Seed = 1337,
	GroundY = 0,
	FloorThickness = 4,
	-- Lane start (lane center, ground level) per built world. Zones run +Z from here.
	LaneOrigins = { [1] = Vector3.new(-3112, 0, 804) },
	LaneArchived = true, -- Lane1 / LaneUnderside / LaneProps, the path, the LaunchPads spawn point and the BEST LAUNCH board are in ServerStorage.Archive.LaunchLane_Oct28; MapService skips their checks
	LaneDirection = Vector3.new(-1, 0, 0), -- the lane runs west (-X) from the pads: straight on from the lobby bridge. Unit vector on the ground plane. -- moved right (west) of the lobby spawn; was (0, 0, 185)
	LaunchPlatformDepth = 24, -- floor before the lane start (the pads stand on it)
	WallsBackDepth = 44, -- lane walls start this far before the lane start (meets the lobby cliffs)
	ConnectorBackDepth = 70, -- ground-level floor from the lobby cliff opening to the pads (covers the dip)
	LaunchPadOffsetZ = -12, -- pad row center, relative to the lane start
	LaunchPadSize = Vector3.new(6, 1, 6),
	EndPlatformDepth = 30, -- floor after the last zone (the portal stands on it)
	WallSink = 6, -- MapKit.WallSegment bottom sits this far below ground
	GrassWidth = 140, -- grass strip outside each lane wall
	TreeSpacing = 45, -- studs between trees along each side (jittered)
	TreeInner = 64, -- trees start this far outside the wall (the zone set pieces use the first ~60 studs)
	ZoneSignHeight = 55, -- high enough not to block the view down the lane
	ZoneSignSize = Vector3.new(40, 8, 1),
	ZoneSignStagger = 14, -- the zone signs stand this far left / right of the lane's middle in turn ...
	ZoneSignDistance = 260, -- ... and their text shows from this close
	EggScale = 2,
	LabelMaxDistance = 150, -- BillboardGuis
	SignMaxDistance = 2000, -- SurfaceGuis (zone signs must read from the pads)
	Colors = {
		LaunchPlatform = Color3.fromRGB(235, 235, 240),
		LaunchPad = Color3.fromRGB(255, 140, 30),
		Grass = Color3.fromRGB(116, 204, 80),
		ZoneStripe = Color3.fromRGB(255, 255, 255),
		EggStand = Color3.fromRGB(255, 255, 255),
		EggStandTrim = Color3.fromRGB(90, 170, 255),
		Leaderboard = Color3.fromRGB(45, 40, 70),
		LeaderboardLegs = Color3.fromRGB(120, 80, 50),
		PortalFrame = Color3.fromRGB(150, 90, 255),
		Portal = Color3.fromRGB(255, 120, 200),
		Sign = Color3.fromRGB(45, 40, 70),
		SodaMachine = Color3.fromRGB(225, 40, 50),
		SodaMachineTrim = Color3.fromRGB(150, 20, 30),
		ShakeZoneFloor = Color3.fromRGB(90, 200, 255),
	},
	Plaza = {
		BottlePads = {
			Origin = Vector3.new(-82, 0, -36),
			Columns = 2,
			StepX = 28,
			StepZ = 24,
			Yaw = 0,
			LabelDistance = 60,
		}, -- (label: studs)
		EggStands = { Vector3.new(45, 0, -50), Vector3.new(45, 0, 20) },
		Leaderboards = { Vector3.new(42, 0, -104), Vector3.new(72, 0, -104), Vector3.new(102, 0, -104) },
		LeaderboardFacing = Vector3.new(0, 0, 1),
		LeaderboardSize = Vector3.new(24, 30, 1.5),
		LeaderboardLegHeight = 6,
		Fountains = {
			Vector3.new(95, 0, -70),
			Vector3.new(95, 0, -42),
			Vector3.new(95, 0, -14),
			Vector3.new(95, 0, 14),
			Vector3.new(95, 0, 42), -- 5th slot (DiamondFountain joined the order: Gold, Rose, Diamond, Ruby, Rainbow)
		},
		FountainYaw = 0,
		TitanStatue = Vector3.new(-71, 0, 87),
		TitanYaw = 0,
		SodaMachine = Vector3.new(70, 0, 105), -- back against the south cliffs
		SodaMachineFacing = Vector3.new(0, 0, -1),
		ShakeZoneSize = Vector3.new(40, 12, 30),
		-- key = Config.SpawnPoints key; the CFrame looks the way the player should face
		SpawnPoints = {
			Spawn = CFrame.lookAt(
				LobbyPoints.LOBBY_CENTER + LobbyPoints.SPAWN_PAD,
				LobbyPoints.LOBBY_CENTER + LobbyPoints.SPAWN_PAD + Vector3.new(0, 0, 60)
			), -- the main lobby (the old plaza spawn is Flight.FarmArrive)
			ShakeZone = CFrame.lookAt(Vector3.new(70, 0, 72), Vector3.new(70, 0, 105)),
			LaunchPads = CFrame.lookAt(Vector3.new(-3077, 0, 804), Vector3.new(-3112, 0, 804)),
			EggShop = CFrame.lookAt(Vector3.new(-2740, 0, 854), Vector3.new(-2720, 0, 854)), -- beside the egg line (along z between the number pads and the W1 portal), looking at the middle egg
		},
	},
}

-- Lane scenery (ServerStorage/Tools/Scenery, built by MapBuilder). Everything is non-colliding decoration.
-- Small pieces stand in the lane edge band (pads end at x = ±42, the lane wall is at ±60): InnerMargin from the wall.
-- Big pieces stand outside the wall. Nothing is ever placed above the flight path (x within ±42 of the lane centre).
LaunchLane.Scenery = require(script.Parent.Scenery)

-- Launch lane props (Fuel1): Lego trees, houses, towers, palms, pines, clouds and balloons standing IN the flight corridor of the
-- farm lane. A launch flies a fixed arc (Formulas.ParabolaPoint over Formulas.FlightDuration), so every client works out which props
-- that arc passes through and breaks them into flying bricks (StarterPlayerScripts/Controllers/LaneFxController): visual only, the
-- flight itself is never slowed. A flight is low only near the pad and near its landing spot, so the rows are dense and some
-- landmarks are tall. Built by ServerStorage/Tools/LaneProps (MapBuilder.Build calls it; LaneProps.Build() rebuilds just the props).
LaunchLane.LaneProps = require(script.Parent.LaneProps)

-- The giant blocky Moon above the end of the lane (visible from the launch pads). Built from row slabs (a pixel disc).
LaunchLane.Moon = {
	Unit = 28, -- studs per pixel
	Radius = 9, -- pixels: diameter ≈ 19 pixels
	Depth = 50,
	Distance = 430, -- studs beyond the end of the lane
	CenterHeight = 300, -- studs above the ground
	Color = Color3.fromRGB(238, 238, 228),
	CraterColor = Color3.fromRGB(196, 196, 186),
	Craters = { -- { x, y, size } in pixels from the centre
		{ -3, 3, 3 },
		{ 4, 1, 2 },
		{ -1, -3, 4 },
		{ 5, -4, 2 },
		{ -6, -1, 2 },
		{ 2, 6, 2 },
	},
	LabelSize = Vector3.new(300, 50, 4),
	LabelGap = 30, -- studs between the Moon's bottom and the sign
	LabelPixelsPerStud = 3,
}

LaunchLane.MapLabels = {
	LaunchPad = "LAUNCH",
	Zone = "ZONE %d · %s · %s m", -- zone index, place (capitals), threshold
	PortalLocked = "COMING SOON · %s Fizz", -- unlock Fizz
	PortalUnlock = "UNLOCK · %s Fizz",
	BottleName = "🥤 %s",
	BottlePerShake = "+%s/shake",
	BottlePrice = "Costs %s Fizz",
	BottleFree = "Free",
	EggTitle = "%s · %s Wins", -- egg name, price
	EggOdds = "%s  %s  +%s", -- pet name, chance, bonus
	FountainMult = "%s Fizz",
	Price = "R$%s",
	TitanTitle = "👑 TITAN BUNDLE",
	ShakeZoneTitle = "SHAKE ZONE",
	ShakeZone = "%s Fizz · %s XP",
	LeaderboardEmpty = "---",
}

return LaunchLane
