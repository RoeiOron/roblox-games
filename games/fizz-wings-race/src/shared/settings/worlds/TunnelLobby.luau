--!strict
-- The hall with one tunnel door per level.

local WorldPoints = require(script.Parent.WorldPoints)

local TunnelLobby = {}

-- Tunnel Lobby + tube building (CourseBuilder.BuildTunnels)
TunnelLobby.tunnelLobby = {
	LobbyArrive = WorldPoints.LOBBY_ARRIVE, -- the main lobby (the old hall's TUNNEL_LOBBY is no longer used)
	-- The old hall + its 280-stud cliff is retired (it stood between the plaza and the Sky
	-- Meadow as a giant flat wall). BuildTunnelLobby still makes the plaza's LOBBY pad but puts the hall
	-- in ServerStorage.Backups; the meadow's south wall is closed (no NorthGap). The plaza now looks out
	-- over the meadow's skyline.
	Retired = true,
	Cliff = { MinX = -190, MaxX = 190, FrontZ = -300, BackZ = -380, Top = 280 }, -- lego cliff under the hall
	Hall = { HalfWidth = 178, FrontZ = -300, BackZ = -376, Floor = 281, Height = 42, Wall = 4 }, -- Floor = top of the hall floor
	Doors = {
		Count = 10,
		X0 = -153,
		Spacing = 34,
		Y = WorldPoints.TUNNEL_DOOR_Y,
		Z = WorldPoints.TUNNEL_DOOR_Z,
		Hole = 16,
		Collar = 3,
		PadZ = -366,
		LockZ = -357,
		PadSize = Vector3.new(6, 1, 6),
		PadIndex0 = 110,
	},
	Worlds = { "W1", "W2", "W3" }, -- door i -> world id (Flight.Worlds); doors past the list are sealed ("SOON")
	-- behind an open door: a diving board over the cliff's back, and a glowing portal below it (TeleportTo = world id)
	Board = { Length = 36, Width = 12 },
	Portal = { Drop = 34, Ahead = 58, Radius = 24 }, -- centre = (door X, hall floor - Drop, hall back - Ahead)
	Teleporter = { Position = Vector3.new(75, 0, -75), Size = 12 }, -- plaza pad -> lobby
	BackPad = { Position = Vector3.new(60, 280, -312), Size = 10 }, -- lobby pad -> plaza
	Ground = { MinX = -3340, MaxX = -2260, NearZ = 503, FarZ = -887, Y = 0, Tile = 40 }, -- = the Sky Meadow floor
	PillarEvery = 160, -- lego support pillars under the tubes (studs along the tube)
	PillarWidth = 8,
	Step = 6, -- tube ring length (studs along the path)
	Overlap = 1.6, -- extra stave length so curves have no gaps
	Thick = 3, -- wall thickness
	WindowEvery = 3, -- every Nth ring has glowing windows (tube themes)
	CaveRough = 1.3, -- cave themes: walls bulge in by up to about 2x this (bigger bulges = head-on bonks at speed)
	EndRoom = Vector3.new(44, 34, 46), -- finish room after the tube
	Ui = {
		Title = "🏠 LOBBY",
		Back = "🏠 HUB",
		Meadow = "🏝️ SKY MEADOW",
		Soon = "SOON",
		Lock = "🔒",
		Best = "⏱ {time} {medal}",
		World = "{n} · {name}",
		Stars = "⭐ {done}/{total}",
		Jump = "JUMP IN! ⬇",
		Up = "⬆ BACK UP",
		Lobby = "🏠 LOBBY",
	},
	-- Kind "Tube" = clean ribbed tube (A/B checker, neon Stripe on the floor, neon Window rows); "Cave" = rough biome cave
	-- (Colors mixed, Deco: Vines | Icicles | Cactus | Lava | Crystals). Accent = the ring band where a section starts.
	Themes = {
		Orange = {
			Kind = "Tube",
			A = WorldPoints.rgb(255, 146, 44),
			B = WorldPoints.rgb(238, 120, 30),
			Stripe = WorldPoints.rgb(255, 238, 120),
			Window = WorldPoints.rgb(255, 248, 215),
		},
		Lime = {
			Kind = "Tube",
			A = WorldPoints.rgb(128, 222, 64),
			B = WorldPoints.rgb(104, 200, 52),
			Stripe = WorldPoints.rgb(236, 255, 140),
			Window = WorldPoints.rgb(236, 255, 220),
		},
		Pink = {
			Kind = "Tube",
			A = WorldPoints.rgb(255, 128, 196),
			B = WorldPoints.rgb(240, 104, 176),
			Stripe = WorldPoints.rgb(255, 236, 120),
			Window = WorldPoints.rgb(255, 230, 245),
		},
		Sky = {
			Kind = "Tube",
			A = WorldPoints.rgb(92, 182, 250),
			B = WorldPoints.rgb(72, 160, 236),
			Stripe = WorldPoints.rgb(255, 255, 255),
			Window = WorldPoints.rgb(210, 240, 255),
		},
		Purple = {
			Kind = "Tube",
			A = WorldPoints.rgb(164, 96, 232),
			B = WorldPoints.rgb(140, 78, 212),
			Stripe = WorldPoints.rgb(255, 186, 255),
			Window = WorldPoints.rgb(240, 220, 255),
		},
		Red = {
			Kind = "Tube",
			A = WorldPoints.rgb(236, 66, 60),
			B = WorldPoints.rgb(210, 48, 46),
			Stripe = WorldPoints.rgb(255, 206, 84),
			Window = WorldPoints.rgb(255, 230, 200),
		},
		Gold = {
			Kind = "Tube",
			A = WorldPoints.rgb(255, 212, 64),
			B = WorldPoints.rgb(242, 190, 40),
			Stripe = WorldPoints.rgb(255, 255, 255),
			Window = WorldPoints.rgb(255, 250, 220),
		},
		Jungle = {
			Kind = "Cave",
			Colors = {
				WorldPoints.rgb(92, 168, 62),
				WorldPoints.rgb(70, 140, 50),
				WorldPoints.rgb(122, 92, 56),
				WorldPoints.rgb(104, 182, 70),
			},
			Deco = "Vines",
			DecoColor = WorldPoints.rgb(60, 176, 70),
			Accent = WorldPoints.rgb(255, 230, 90),
		},
		Ice = {
			Kind = "Cave",
			Colors = {
				WorldPoints.rgb(214, 238, 255),
				WorldPoints.rgb(176, 216, 248),
				WorldPoints.rgb(236, 246, 255),
				WorldPoints.rgb(150, 200, 240),
			},
			Deco = "Icicles",
			DecoColor = WorldPoints.rgb(170, 230, 255),
			Accent = WorldPoints.rgb(120, 240, 255),
		},
		Lava = {
			Kind = "Cave",
			Colors = {
				WorldPoints.rgb(70, 60, 66),
				WorldPoints.rgb(52, 46, 52),
				WorldPoints.rgb(90, 74, 72),
				WorldPoints.rgb(62, 54, 58),
			},
			Deco = "Lava",
			DecoColor = WorldPoints.rgb(255, 110, 30),
			Accent = WorldPoints.rgb(255, 150, 40),
		},
		Desert = {
			Kind = "Cave",
			Colors = {
				WorldPoints.rgb(240, 212, 140),
				WorldPoints.rgb(226, 194, 118),
				WorldPoints.rgb(212, 170, 100),
				WorldPoints.rgb(246, 222, 160),
			},
			Deco = "Cactus",
			DecoColor = WorldPoints.rgb(84, 170, 72),
			Accent = WorldPoints.rgb(255, 120, 60),
		},
	},
}

return TunnelLobby
