--!strict
-- The numbered portals to each level.

local WorldPoints = require(script.Parent.WorldPoints)
local Portals = require(script.Parent.Portals)

local PortalLineMap = {}

-- PORTAL LINE: one long avenue of numbered portals from the fountain plaza north through a cut in the
-- ridge and out over the clouds on a causeway. Portal n = level n: stand on its pad, hold to launch,
-- you fly level n; afterwards you stand beside its pad again. Built by tools/PortalLine
-- (from LobbyBuilder.Build); positions in lobby-local studs (shared/logic/PortalLayout):
-- pairs along +z, odd numbers on the left (+x), even on the right; a tier arch every 6.
PortalLineMap.portalLine = {
	Enabled = Portals.PORTAL_LINE,
	Count = 60, -- portals on the line (10 tiers x 6); past the built levels they are sealed and show their number + reward
	Levels = { "L1", "L2", "L3", "L4", "L5", "L6", "L7", "L8", "L9" }, -- the built levels in play order: portal n = Levels[n]
	PerTier = 6,
	FirstZ = 46, -- z of the first pair (the plaza's hedge ring ends at z 18.5)
	PairGap = 20, -- z between two pairs
	TierGap = 18, -- extra z between two tiers (the tier arch stands there)
	WalkHalf = 8, -- the walkway: x -8 .. 8
	PadX = 14.5, -- pad centre |x| (its inner edge clears the walkway's curb)
	PortalX = 24, -- portal centre |x| (it faces the walkway)
	HalfWidth = 46, -- the avenue (walkway, pads, portals, the blocks behind them) reaches |x| <= this; = Lobby.Look.Ridge.Gap - 4
	EndPad = 64, -- floor past the last pair (the giant trophy stands there)
	Portal = {
		Width = 16,
		Opening = Vector2.new(10, 13),
		Pillar = 3,
		Depth = 4,
		Lintel = 6,
		NumberPps = 8,
		SignPps = 20,
		SignHeight = 2.6,
		SignTextSize = 21,
		SignStroke = 2.5,
	},
	-- the house template: a stepped cornice over the cap + gold door posts and a threshold round the
	-- opening
	House = { Cornice = 0.8, CorniceOut = 1.1, CorniceShade = -0.35, Trim = 0.7, Gold = WorldPoints.rgb(255, 205, 50) },
	PadSize = Vector3.new(6, 1, 6),
	PadIndex0 = 200, -- a pad's PadIndex = 200 + n (FlightController: > 100 = a flight pad)
	ReturnX = 4, -- after a level you stand on the walkway at |x| = this, beside your portal's pad, facing it
	GearDistance = 90, -- the recommended-gear billboard over a pad (levels you have not cleared yet) shows within this many studs
	FieldTransparency = 0.25,
	TierColors = { -- the number plate (lintel) of each tier, a rainbow from the spawn outwards
		WorldPoints.rgb(70, 170, 255),
		WorldPoints.rgb(60, 200, 120),
		WorldPoints.rgb(255, 190, 40),
		WorldPoints.rgb(255, 130, 50),
		WorldPoints.rgb(240, 70, 80),
		WorldPoints.rgb(235, 90, 190),
		WorldPoints.rgb(150, 100, 240),
		WorldPoints.rgb(90, 110, 230),
		WorldPoints.rgb(40, 190, 200),
		WorldPoints.rgb(255, 215, 90),
	},
	Themes = { -- the theme of portal n: the first entry with n <= To (field colour + the blocks and props behind the portal)
		{ To = 3, Theme = "Stone" },
		{ To = 6, Theme = "Sand" },
		{ To = 9, Theme = "Toy" },
		{ To = 15, Theme = "Ice" },
		{ To = 21, Theme = "Jungle" },
		{ To = 27, Theme = "Volcano" },
		{ To = 33, Theme = "Sea" },
		{ To = 39, Theme = "Candy" },
		{ To = 45, Theme = "Clock" },
		{ To = 51, Theme = "Space" },
		{ To = 57, Theme = "Haunted" },
		{ To = 60, Theme = "Rainbow" },
	},
	-- Field = the glowing portal, Blocks = the stepped blocks behind it, Prop = what stands on them, FrameA / FrameB = the portal's
	-- checker pillars, Cap = the trim on top, Roof = the ornament on the roof (PortalLine.roof): every theme has its own house
	Looks = {
		Stone = {
			Field = WorldPoints.rgb(96, 214, 255),
			Blocks = { WorldPoints.rgb(132, 136, 146), WorldPoints.rgb(116, 120, 132), WorldPoints.rgb(150, 154, 162) },
			Prop = "Crystals",
			Accent = { WorldPoints.rgb(90, 232, 255), WorldPoints.rgb(196, 110, 255) },
			FrameA = WorldPoints.rgb(176, 182, 196),
			FrameB = WorldPoints.rgb(138, 146, 164),
			Cap = WorldPoints.rgb(96, 214, 255),
			Roof = "Crystal",
			Backdrop = "Crates",
			Crate = WorldPoints.rgb(216, 52, 52),
			Glass = WorldPoints.rgb(80, 186, 116),
			Caps = { WorldPoints.rgb(255, 205, 50), WorldPoints.rgb(250, 250, 250), WorldPoints.rgb(96, 214, 255) },
		}, -- (the first portals: soda crates behind them)
		Sand = {
			Field = WorldPoints.rgb(255, 176, 64),
			Blocks = { WorldPoints.rgb(238, 216, 162), WorldPoints.rgb(226, 202, 148), WorldPoints.rgb(216, 108, 52) },
			Prop = "Cactus",
			Accent = { WorldPoints.rgb(84, 170, 72) },
			FrameA = WorldPoints.rgb(244, 220, 160),
			FrameB = WorldPoints.rgb(226, 190, 128),
			Cap = WorldPoints.rgb(216, 108, 52),
			Roof = "Steps",
		},
		Toy = {
			Field = WorldPoints.rgb(255, 122, 200),
			Blocks = {
				WorldPoints.rgb(255, 90, 90),
				WorldPoints.rgb(255, 205, 50),
				WorldPoints.rgb(80, 170, 255),
				WorldPoints.rgb(110, 220, 110),
			},
			Prop = "Toys",
			Accent = { WorldPoints.rgb(255, 255, 255) },
			FrameA = WorldPoints.rgb(80, 170, 255),
			FrameB = WorldPoints.rgb(255, 205, 50),
			Cap = WorldPoints.rgb(255, 90, 90),
			Roof = "Block",
		},
		Ice = {
			Field = WorldPoints.rgb(140, 230, 255),
			Blocks = { WorldPoints.rgb(150, 210, 250), WorldPoints.rgb(120, 190, 245), WorldPoints.rgb(200, 232, 255) },
			Prop = "Spikes",
			Accent = { WorldPoints.rgb(150, 220, 255) },
			FrameA = WorldPoints.rgb(240, 250, 255),
			FrameB = WorldPoints.rgb(186, 222, 248),
			Cap = WorldPoints.rgb(255, 255, 255),
			Roof = "Snow",
		},
		Jungle = {
			Field = WorldPoints.rgb(120, 235, 90),
			Blocks = { WorldPoints.rgb(110, 92, 70), WorldPoints.rgb(76, 150, 62), WorldPoints.rgb(92, 170, 70) },
			Prop = "Leaves",
			Accent = { WorldPoints.rgb(60, 140, 50), WorldPoints.rgb(255, 120, 160) },
			FrameA = WorldPoints.rgb(110, 200, 80),
			FrameB = WorldPoints.rgb(255, 196, 60),
			Cap = WorldPoints.rgb(76, 160, 62),
			Roof = "Leaves",
		},
		Volcano = {
			Field = WorldPoints.rgb(255, 120, 50),
			Blocks = { WorldPoints.rgb(112, 74, 64), WorldPoints.rgb(132, 86, 70), WorldPoints.rgb(94, 64, 58) },
			Prop = "Lava",
			Accent = { WorldPoints.rgb(255, 110, 30), WorldPoints.rgb(255, 200, 60) },
			FrameA = WorldPoints.rgb(232, 96, 40),
			FrameB = WorldPoints.rgb(86, 62, 58),
			Cap = WorldPoints.rgb(255, 120, 40),
			Roof = "Cone",
		},
		Sea = {
			Field = WorldPoints.rgb(60, 210, 230),
			Blocks = { WorldPoints.rgb(46, 118, 178), WorldPoints.rgb(60, 140, 196), WorldPoints.rgb(232, 206, 150) },
			Prop = "Coral",
			Accent = { WorldPoints.rgb(255, 120, 150), WorldPoints.rgb(255, 170, 80) },
			FrameA = WorldPoints.rgb(90, 196, 214),
			FrameB = WorldPoints.rgb(244, 226, 176),
			Cap = WorldPoints.rgb(255, 120, 150),
			Roof = "Star",
		},
		Candy = {
			Field = WorldPoints.rgb(255, 150, 220),
			Blocks = { WorldPoints.rgb(255, 214, 226), WorldPoints.rgb(255, 240, 214), WorldPoints.rgb(200, 170, 255) },
			Prop = "Canes",
			Accent = { WorldPoints.rgb(235, 60, 70), WorldPoints.rgb(255, 255, 255) },
			FrameA = WorldPoints.rgb(255, 255, 255),
			FrameB = WorldPoints.rgb(255, 150, 196),
			Cap = WorldPoints.rgb(235, 60, 70),
			Roof = "Lolly",
		},
		Clock = {
			Field = WorldPoints.rgb(255, 205, 90),
			Blocks = { WorldPoints.rgb(150, 110, 70), WorldPoints.rgb(124, 92, 62), WorldPoints.rgb(200, 160, 90) },
			Prop = "Gears",
			Accent = { WorldPoints.rgb(255, 205, 50), WorldPoints.rgb(190, 190, 200) },
			FrameA = WorldPoints.rgb(214, 170, 92),
			FrameB = WorldPoints.rgb(150, 108, 66),
			Cap = WorldPoints.rgb(255, 205, 50),
			Roof = "Clock",
		},
		Space = {
			Field = WorldPoints.rgb(170, 120, 255),
			Blocks = { WorldPoints.rgb(64, 66, 104), WorldPoints.rgb(80, 82, 124), WorldPoints.rgb(52, 54, 86) },
			Prop = "Planets",
			Accent = { WorldPoints.rgb(255, 150, 80), WorldPoints.rgb(120, 200, 255) },
			FrameA = WorldPoints.rgb(124, 112, 220),
			FrameB = WorldPoints.rgb(60, 70, 140),
			Cap = WorldPoints.rgb(170, 120, 255),
			Roof = "Antenna",
		},
		Haunted = {
			Field = WorldPoints.rgb(150, 255, 120),
			Blocks = { WorldPoints.rgb(96, 74, 118), WorldPoints.rgb(80, 62, 102), WorldPoints.rgb(112, 92, 136) },
			Prop = "Pumpkins",
			Accent = { WorldPoints.rgb(255, 140, 30) },
			FrameA = WorldPoints.rgb(156, 104, 206),
			FrameB = WorldPoints.rgb(72, 60, 102),
			Cap = WorldPoints.rgb(150, 255, 120),
			Roof = "Pumpkin",
		},
		Rainbow = {
			Field = WorldPoints.rgb(255, 255, 255),
			Blocks = {
				WorldPoints.rgb(255, 120, 120),
				WorldPoints.rgb(255, 210, 90),
				WorldPoints.rgb(120, 220, 140),
				WorldPoints.rgb(110, 170, 255),
				WorldPoints.rgb(190, 130, 255),
			},
			Prop = "Clouds",
			Accent = { WorldPoints.rgb(255, 255, 255) },
			FrameA = WorldPoints.rgb(255, 255, 255),
			FrameB = WorldPoints.rgb(255, 232, 150),
			Cap = WorldPoints.rgb(255, 120, 120),
			Roof = "Cloud",
		},
	},
	Frame = {
		A = WorldPoints.rgb(250, 246, 236),
		B = WorldPoints.rgb(210, 206, 196),
		Base = WorldPoints.rgb(160, 160, 166),
		Cap = WorldPoints.rgb(255, 205, 50),
	},
	Walkway = {
		A = WorldPoints.rgb(240, 212, 140),
		B = WorldPoints.rgb(226, 196, 120),
		Curb = WorldPoints.rgb(210, 206, 196),
		Tile = 16,
	},
	Causeway = {
		GrassA = WorldPoints.rgb(116, 204, 80),
		GrassB = WorldPoints.rgb(102, 190, 70),
		Segment = 40,
		DripEvery = 14,
		Clouds = 14,
	},
	-- the lock over a locked portal: a see-through panel in the tier colour + a chunky gold padlock (it vanishes for you once the
	-- level before is cleared)
	Lock = {
		Transparency = 0.4,
		PanelLighten = 0.4,
		Body = WorldPoints.rgb(255, 205, 50),
		Steel = WorldPoints.rgb(170, 178, 196),
		Shackle = WorldPoints.rgb(216, 220, 232),
		Hole = WorldPoints.rgb(52, 40, 30),
	},
	-- a lamp between two pads (no light object: the neon top glows; its colour = the theme's Field; the post = the theme's FrameB darker)
	Lamp = { Height = 6.5, PostShade = -0.3, Top = 1.8 },
	Trophy = {
		Scale = 4.2,
		Dark = WorldPoints.rgb(214, 150, 26), -- the gold cup at the end...
		-- on a tower of the 10 tier colours (numbered 1-10), so from the spawn the cup shows between the TIER
		-- 1 arch and the hint banner: the cup at ~150-210 studs, 940 studs away
		Tower = { Height = 124, Width = 26, NumberPps = 10 },
	},
	Sealed = WorldPoints.rgb(96, 96, 112), -- the slab in a portal whose level is not built yet
	Arch = { Height = 26, HalfWidth = 11, Pillar = 3, Banner = 3.4 }, -- the banner hangs in front of the pillars (both faces)
	Reward = { Growth = 1.37 }, -- a sealed portal shows the Wins it will pay: the last built level's Wins x Growth^(n - #Levels)
	Ui = {
		Open = "▶ {name}", -- the sign over an open portal (the number is on the plate above it)
		Best = "{name}\n⏱ {time} {medal}", -- (two lines: the sign has one fixed text size, Portal.SignTextSize)
		Locked = "🔒 CLEAR LEVEL {m}",
		Soon = "✨ COMING SOON",
		Reward = "🏆 +{wins}",
		Arch = "TIER {k} · {a}–{b}",
		Next = "⬇ NEXT",
	},
}

return PortalLineMap
