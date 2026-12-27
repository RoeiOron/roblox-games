--!strict
-- The lobby island.

local LobbyPoints = require(script.Parent.LobbyPoints)
local WorldPoints = require(script.Parent.WorldPoints)
local Portals = require(script.Parent.Portals)

local LobbyMap = {}

-- MAIN LOBBY (LobbyBuilder): you spawn on the pad facing three big tier gates; stepping into a gate drops you into that
-- tier's cave (Flight.Worlds.<World>.Arrive). Two smaller gates lead to the launch lane (the plaza) and the Sky Meadow.
-- The three gates stand on a circle (ArcRadius) round ArcCenter and face it; Angle = degrees from north (the way the spawn faces),
-- + = to the LEFT of a player who spawns facing north (tier 1 on the left, tier 3 on the right).
LobbyMap.lobbyMap = {
	Center = LobbyPoints.LOBBY_CENTER,
	Size = if Portals.TIER_PORTALS then Vector2.new(510, 405) else Vector2.new(340, 270), -- floor x, z
	SpawnAt = LobbyPoints.LOBBY_SPAWN,
	ArcCenter = Vector3.new(0, 0, -24),
	ArcRadius = if Portals.TIER_PORTALS then 116 else 104, -- (soft launch: the 5 big portals are 42 wide and need the room)
	Fountain = Vector3.new(0, 0, -24), -- = ArcCenter: the monument stands between the spawn and the gates
	GateWidth = if Portals.TIER_PORTALS then 28 else 26, -- opening of a tier gate (the pillars stand outside it)
	GateHeight = if Portals.TIER_PORTALS then 35 else 34,
	SideGateWidth = 18,
	SideGateHeight = 22,
	SideGateSignWidth = 46, -- wide enough for "UPGRADE & SHOPPING" on one line
	Junction = if Portals.TIER_PORTALS then { At = Vector3.new(0, 0, 104), R = 22 } else nil,
	Heroes = if Portals.TIER_PORTALS
		then { -- beside the trunk road: tools/LobbyHeroes (Workspace.Map.LobbyHeroes + TitanStatue)
			Titan = Vector3.new(-50, 0, 58), -- right of the trunk (as seen from the spawn): the Titan statue, with an aura
			Exclusive = {
				At = Vector3.new(50, 0, 58),
				Pet = "UltraColaCat",
				Scale = 5,
				Title = "👑 EXCLUSIVE PET",
				Sub = "ULTRA COLA CAT · ULTRA PACK",
			}, -- left: a podium with the exclusive pet
		}
		else nil, -- the round plaza at the end of the trunk road north of the spawn: the paths to W3 / W4 / W5 start here
	Hub = Portals.TIER_PORTALS, -- soft launch redesign: no fountain / plaza / hint arch / signpost; the spawn stands in the middle of the portal arc with clear paths to the 5 portals, the Sky Meadow bridge (south) and the Launch Lane bridge (east)
	Bridges = if Portals.TIER_PORTALS
		then { -- soft launch: the island's exits are bridges (tools/LobbyBridges); the Sky Meadow gate stands at the end of the south one
			Width = 20,
			Meadow = { Width = 60, Length = 170, PlatformWidth = 120, PlatformDepth = 40, WalkIn = true }, -- from the south edge; 3x wider, long, so the big gate can be seen from the island; WalkIn = no disc / no end wall: a wide trigger across the platform end
			Farm = {
				Off = true,
				Z = -24,
				Length = 100,
				PlatformSize = 44,
				Label = "🛒 UPGRADE & SHOPPING",
				Sub = "BOTTLES · WINGS · EGGS · LAUNCH LANE",
				Color = WorldPoints.rgb(96, 230, 112),
			}, -- from the east edge
			Reserved = { -- lobby-local boxes kept free of scenery: the moved training block (east) and the number-pad stand (west)
				{ X = -82, Z = -92, HX = 62, HZ = 54 }, -- training pads, left of the spawn
				{ X = 80, Z = -116, HX = 42, HZ = 46 }, -- number / upgrade pads
				{ X = 80, Z = -46, HX = 12, HZ = 36 }, -- the egg podium line between the number pads and the W1 portal
				{ X = -50, Z = 58, HX = 22, HZ = 22 }, -- the Titan
				{ X = 50, Z = 58, HX = 20, HZ = 20 }, -- the exclusive pet podium
				{ X = -124, Z = -156, HX = 112, HZ = 16 }, -- the path to the Launch Lane: south leg
				{ X = -225, Z = -126, HX = 16, HZ = 26 }, -- ... corner leg
				{ X = -238, Z = -96, HX = 24, HZ = 16 }, -- ... the lane mouth
				{ X = 185, Z = -90, HX = 70, HZ = 100 }, -- the egg stands + leaderboards moved here from the deleted gray plaza
			},
		}
		else nil,
	-- the path from the hub to the Launch Lane mouth (west edge): south of the training pads, then north
	-- to the lane. Lobby-local; Width = path width, Z = the lane mouth, SouthZ/TurnX = the corner, Gap =
	-- half-opening of the west wall
	LaunchPath = nil, -- was { Z = -96, Width = 20, SouthZ = -156, TurnX = -225, Gap = 24 }
	Gates = if Portals.TIER_PORTALS
		then Portals.TIER_PORTAL_GATES
		elseif Portals.PORTAL_LINE then {}
		else Portals.TIER_GATES, -- the tier gates (TIER_GATES above); soft launch = the 5 big portals
	SideGates = if Portals.TIER_PORTALS
		then {}
		else { -- (soft launch: the Launch Lane is a bridge, see Bridges) Goto: "Farm" (the plaza + launch lane).
			{
				Goto = "Farm",
				Angle = 90,
				Label = "🛒 UPGRADE & SHOPPING",
				Sub = "BOTTLES · WINGS · EGGS · LAUNCH LANE",
				Color = WorldPoints.rgb(96, 230, 112),
			},
		},
	-- SKY MEADOW GATE: a very big gate right behind the spawn (lobby-local At, facing the spawn) with a
	-- light-blue portal field; walking into it = the Sky Meadow (TeleportTo "Meadow").
	-- LobbyBuilder.BuildMeadowGate (or Build).
	MeadowGate = {
		At = if Portals.TIER_PORTALS then Vector3.new(0, 0, -402) else Vector3.new(0, 0, -122), -- the gate's ground centre (the spawn pad is at z -96, the island edge at -135). Soft launch: at the far end of the Meadow bridge (edge -202.5, bridge 170, platform 40, gate 10 before its end)
		Width = 48, -- the oval portal opening ...
		Height = if Portals.TIER_PORTALS then 48 else 60, -- ... (the trigger fills it). Soft launch: 80% of the old height, same width
		Pillar = 10,
		Color = WorldPoints.rgb(235, 246, 255), -- pillars (white / ice blue checker)
		Accent = WorldPoints.rgb(120, 210, 255),
		Field = WorldPoints.rgb(140, 225, 255), -- the glowing portal
		Label = "🏝️ SKY MEADOW",
		Sub = "FREE FLY",
		Clear = 42, -- scenery (trees, rocks, flowers) closer than this to the gate is moved away
	},
	Themes = { -- gate dressing
		Stone = {
			Rock = {
				WorldPoints.rgb(132, 136, 146),
				WorldPoints.rgb(116, 120, 132),
				WorldPoints.rgb(150, 154, 162),
				WorldPoints.rgb(96, 104, 120),
			},
			Pillar = WorldPoints.rgb(126, 130, 146),
			Crystals = { WorldPoints.rgb(90, 232, 255), WorldPoints.rgb(196, 110, 255), WorldPoints.rgb(120, 150, 255) },
			Drip = WorldPoints.rgb(220, 200, 160),
		},
		Sand = {
			Rock = {
				WorldPoints.rgb(238, 216, 162),
				WorldPoints.rgb(226, 202, 148),
				WorldPoints.rgb(244, 226, 180),
				WorldPoints.rgb(216, 190, 134),
			},
			Pillar = WorldPoints.rgb(232, 202, 130),
			Band = WorldPoints.rgb(216, 108, 52),
			Cactus = WorldPoints.rgb(84, 170, 72),
			Cap = WorldPoints.rgb(255, 205, 50),
		},
		Toy = {
			Blocks = {
				WorldPoints.rgb(255, 90, 90),
				WorldPoints.rgb(255, 205, 50),
				WorldPoints.rgb(80, 170, 255),
				WorldPoints.rgb(110, 220, 110),
				WorldPoints.rgb(255, 140, 60),
				WorldPoints.rgb(190, 120, 255),
			},
			Pillar = WorldPoints.rgb(255, 214, 226),
			Letters = "ABCDEFGH123",
		},
	},
	Trees = 28,
	SkyWall = 3000, -- invisible walls + a ceiling this high above the floor (the free fly has no height cap; this only keeps you on the island's sky)
	Ui = {
		Hint = if Portals.PORTAL_LINE
			then "👆 PICK A PORTAL · LAUNCH IN!"
			else if Portals.TIER_PORTALS
				then "👆 PICK A PORTAL AND JUMP IN!"
				else "👆 PICK A CAVE AND JUMP IN!", -- on the arch over the spawn path
		Title = "+1 FIZZ LAUNCH",
		Soon = "COMING SOON",
	},
	-- tools/LobbyScenery. Lobby-local like everything above. Angles = degrees
	-- from north round Ridge.Center (+ = left of the spawn's view), like the gates.
	Look = {
		Enabled = true,
		Seed = 4242,
		NorthExtend = 64, -- the island grows this much to the north: the ridge stands there (floor, earth, edge walls)
		SpawnMonuments = false, -- the two rocket statues beside the spawn (the giant rockets on the ridge are the landmark now)
		Ridge = { -- three stepped cliff terraces in an arc behind the gates (you can walk / land on them)
			Center = Vector3.new(0, 0, 60),
			Terraces = {
				{ R = 140, H = 24, Span = 70 }, -- R = radius of the cliff face (studs), H = its height, Span = +/- degrees
				{ R = 158, H = 50, Span = 60 },
				{ R = 176, H = 80, Span = 46 },
			},
			BackDepth = 24, -- the top terrace's grass reaches this far behind its face
			Gap = if Portals.PORTAL_LINE then 50 else 0, -- half-width (studs) of the cut through the ridge for the Portal Line (PortalLine.HalfWidth + 4)
			Step = 8, -- degrees per cliff segment
			Thick = 10,
			TreesPerTerrace = { 11, 9, 6 }, -- trees / rocks on each terrace top
			CrownClear = 34, -- no trees on the top terrace within +/- this angle (the giant bottles, the title and its flags stand there)
		},
		GiantBottles = { -- the hero landmark: two giant soda rockets on the ridge top, either side of the title
			{ Angle = 24, Scale = 13, Bottle = "RainbowRocket" },
			{ Angle = -24, Scale = 13, Bottle = "RainbowRocket" },
		},
		Geyser = {
			ColorA = WorldPoints.rgb(255, 196, 110),
			ColorB = WorldPoints.rgb(255, 255, 255),
			Rate = 36,
			Speed = 40,
			Gravity = 42,
		}, -- fizz out of their caps
		Title = { -- on two Lego pylons over the ridge top, high enough to clear the W2 pyramid from the spawn
			Width = if Portals.PORTAL_LINE then 124 else 84,
			Height = 14,
			Lift = 36,
			Pylon = 5,
			Color = WorldPoints.rgb(40, 150, 255),
			Frame = WorldPoints.rgb(20, 80, 160), -- (124: the pylons stand beside the cut)
			Pps = 7, -- SurfaceGui pixels per stud: TextScaled stops at 100 px, so a big board needs few pixels per stud to get big text
			FlagAngle = if Portals.PORTAL_LINE then 19 else 13,
			FlagHeight = 24,
			FlagColors = {
				WorldPoints.rgb(255, 90, 90),
				WorldPoints.rgb(255, 205, 50),
				WorldPoints.rgb(80, 170, 255),
				WorldPoints.rgb(110, 220, 110),
			}, -- (19: outside the cut)
		},
		Waterfalls = { -- off the first terrace at both ends of the ridge, into a pool
			List = { { Terrace = 1, Angle = 64 }, { Terrace = 1, Angle = -64 } },
			Width = 10,
			Spread = 4,
			ColorA = WorldPoints.rgb(120, 205, 255),
			ColorB = WorldPoints.rgb(84, 178, 246),
			PoolRadius = 9,
			MistRate = 16,
		},
		Lamps = {
			Every = 15,
			Height = 8,
			Metal = WorldPoints.rgb(58, 60, 72),
			Glow = WorldPoints.rgb(255, 190, 100),
			Brightness = 1.1,
			Range = 18,
			MaxLights = 8,
		},
		Plaza = {
			Radius = 40, -- the round stepped plaza round the fountain (replaces the square tiles)
			GapDegrees = 12, -- the hedge ring leaves gaps this wide (+/-) where the paths come in
			HedgeStep = 10,
			Hedge = WorldPoints.rgb(72, 162, 62),
			FlowerColors = {
				WorldPoints.rgb(255, 120, 190),
				WorldPoints.rgb(255, 230, 80),
				WorldPoints.rgb(190, 120, 255),
				WorldPoints.rgb(255, 255, 255),
				WorldPoints.rgb(255, 150, 70),
			},
			BenchAngles = { 62, 122, 152, 208, 238, 298 },
		},
		Ground = {
			FlowerBeds = 10,
			Bushes = 26,
			BushA = WorldPoints.rgb(84, 172, 62),
			BushB = WorldPoints.rgb(62, 150, 72),
			FlowerColors = {
				WorldPoints.rgb(255, 120, 190),
				WorldPoints.rgb(255, 230, 80),
				WorldPoints.rgb(190, 120, 255),
				WorldPoints.rgb(255, 255, 255),
				WorldPoints.rgb(255, 150, 70),
				WorldPoints.rgb(110, 200, 255),
			},
			GrassB = WorldPoints.rgb(92, 176, 62), -- the lobby floor's darker checker tile
		},
		SpawnProps = {
			Flowers = { From = 13, To = 31, Every = 4.5, X = 10.4, Plate = WorldPoints.rgb(84, 168, 60) },
			Crates = {
				X = 28,
				Z = 21,
				Color = WorldPoints.rgb(216, 52, 52),
				Glass = WorldPoints.rgb(80, 186, 116),
				Cap = WorldPoints.rgb(250, 250, 250),
			},
			Bench = { X = 21, Z = 13, Can = WorldPoints.rgb(228, 52, 52), Rim = WorldPoints.rgb(214, 218, 228) },
		},
		Pond = {
			At = Vector3.new(-196, 0, 30),
			Radius = 19,
			Water = WorldPoints.rgb(92, 192, 246),
			Lilies = 10,
			ReedAngle = -100,
			DockAngle = 80,
		},
		-- a stream from the right-hand waterfall's pool down to the pond, with a little plank bridge (Waterfalls.List[From])
		Stream = {
			From = 2,
			Width = 5,
			Segment = 7,
			Meander = 2.5,
			Waves = 1.5,
			ColorA = WorldPoints.rgb(120, 205, 255),
			ColorB = WorldPoints.rgb(96, 186, 250),
			Bed = WorldPoints.rgb(60, 110, 170),
			BridgeAt = 0.5,
		},
		-- the arch over the spawn path with Ui.Hint on it: high enough that you look UNDER it at the fountain and the caves
		Hint = {
			Width = 30,
			Height = 5,
			Lift = 19,
			PillarHeight = 26,
			PillarX = 16.5,
			PillarA = WorldPoints.rgb(250, 250, 250),
			PillarB = WorldPoints.rgb(40, 150, 255),
		},
		-- the spawn pad: smaller, mustard, a blue rim, a white star inlay
		SpawnPad = {
			Radius = 6,
			Color = WorldPoints.rgb(206, 156, 44),
			Rim = WorldPoints.rgb(40, 150, 255),
			Star = WorldPoints.rgb(250, 250, 250),
		},
		-- the fountain (LobbyScenery.Fountain): blue basin, white rim, a giant red / white soda bottle in the middle whose mouth
		-- (Mouth = height above the floor) stays under the sightline from the spawn to the first Portal Line arch
		Fountain = {
			Basin = WorldPoints.rgb(96, 176, 246),
			Rim = WorldPoints.rgb(250, 250, 250),
			Bottle = WorldPoints.rgb(228, 52, 52),
			Label = WorldPoints.rgb(250, 250, 250),
			Spray = WorldPoints.rgb(130, 232, 255),
			Mouth = 14.6,
		},
		Signpost = {
			Offset = Vector3.new(-27, 0, -25), -- from the fountain: inside the plaza ring, front right
			Height = 10,
			Arms = {
				{
					Angle = 0,
					Text = if Portals.PORTAL_LINE then "PORTALS" else "RACES",
					Width = 8,
					Color = WorldPoints.rgb(255, 150, 60),
				},
				{ Angle = 90, Text = "SHOP", Width = 7, Color = WorldPoints.rgb(96, 200, 110) },
				{ Angle = 180, Text = "SKY MEADOW", Width = 10, Color = WorldPoints.rgb(90, 180, 255) },
			},
		},
		Rim = {
			Inset = 4,
			HedgeLen = 12,
			HedgeChance = 0.8,
			HedgeA = WorldPoints.rgb(72, 160, 60),
			HedgeB = WorldPoints.rgb(60, 146, 56),
			Roots = 46,
		},
		Shop = { -- dressing round the UPGRADE & SHOPPING side gate
			Bottles = { { Side = -1, Bottle = "TwoLiter", Scale = 5 }, { Side = 1, Bottle = "GlassBottle", Scale = 6 } },
			Awning = { WorldPoints.rgb(255, 90, 90), WorldPoints.rgb(255, 255, 255) },
			Crates = 5,
		},
		Sky = {
			Islands = {
				{ At = Vector3.new(262, 24, 130), Size = 40 },
				{ At = Vector3.new(-270, 36, 96), Size = 46 },
				{ At = Vector3.new(236, -14, -128), Size = 30 },
				{ At = Vector3.new(-248, 6, -158), Size = 34 },
				{ At = Vector3.new(215, 125, 340), Size = 36 },
				{ At = Vector3.new(-235, 110, 330), Size = 30 },
			},
			Clouds = 14,
			CloudR = { 230, 420 },
			CloudY = { -24, 96 }, -- brick clouds round the lobby
			-- big clouds high over the ridge to the north, above the ridge line seen from the spawn (y ~120 at r 300)
			High = { Count = 6, Span = 55, R = { 300, 430 }, Y = { 140, 195 }, Scale = { 1.8, 2.8 } },
			UnderClouds = 12,
			UnderY = -78, -- a cloud sea under the island
		},
	},
}

return LobbyMap
