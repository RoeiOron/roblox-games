--!strict
-- Numbers for tools/LevelDecor, which changes the look of levels, hubs and the lobby that are already built.
-- Used as Config.Flight.LevelDecor.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return {
	-- Foot = the landmark's footprint radius (studs) for the placement
	Landmarks = {
		L1 = { Kind = "BrickBottle", Tilt = 6, Lean = 24, Foot = 16 }, -- a giant green Lego bottle leaning along the line (Lean; Tilt =
		-- toward it: at 26 its neck and pour crossed the line), pouring onto the floor beside it
		L2 = { Kind = "Crystals", Foot = 12 },
		L3 = { Kind = "HangingBottle", Foot = 9 }, -- a giant cola bottle hanging upside down from the roof, dripping (the ColaArch across the
		L4 = { Kind = "BrickCan", Foot = 15 }, -- two giant Lego soda cans, one standing, one on its side
		L5 = { Kind = "Cactus", Foot = 10 },
		L6 = { Kind = "Pyramid", Foot = 21 }, -- a stepped sandstone pyramid with a gold cap (the tomb level)
		L7 = { Kind = "Blocks", Foot = 13 }, -- a tower of four big ABCD toy blocks (red / blue / yellow / green), each turned a bit
		L8 = { Kind = "Sock", Foot = 16 }, -- a giant striped sock standing under the bed (the sock icon) + a toy brick
	},
	LineGap = 12, -- a landmark's near edge stays this far from the flight line
	RingClear = 10, -- every landmark part stays this far (studs) past a ring's radius from its centre
	LineClear = 10, -- ... and this far from the flight line within 70 studs of it
	MaxTries = 24, -- placement candidates tried (best first) before giving up
	ArchY = 0.45, -- the cola arch hangs this share of the cave's half height above the line ...
	ArchMaxSpan = 100, -- ... where the side walls are at most this far apart
	ArchRingGap = 20, -- ... and no ring is closer than this (along the line)
	ThinCrystals = { W1 = { FloorBand = 30, KeepEvery = 4 } }, -- hub crystals: keep the low ones + 1 in 4 cells higher up
	FloorSink = 2, -- studs into the floor (the floor is a 6-stud brick grid)
	Out = 0.55, -- the landmark stands at this share of the distance from the flight line to the side wall (found by a ray) ...
	MinOut = 22, -- ... but at least this far out
	Grow = 1.5, -- the procedural landmarks are sized from 1.5 x the cave's half height there
	CrystalGlass = 0.3, -- Level 2's crystals: see-through glass this transparent round a thin neon core
	TombLight = rgb(232, 140, 66), -- Level 6's light rows: warm studded bricks instead of flat red neon
	ToyBricks = { rgb(228, 72, 72), rgb(250, 206, 62), rgb(72, 132, 232), rgb(84, 192, 104), rgb(255, 150, 60) }, -- Level 8: lost toy bricks
	StudMinSize = 6, -- Level 9: smooth parts at least this big get studs

	-- ROUND D: every level its own wall bands (LevelDecor.Strata uses these instead of its theme's Bands),
	-- colour swaps for the flat neon panels that read as holes, and a few soft PointLights along the race
	-- line in the level's colour
	LevelBands = {
		L2 = { -- Crystal Gorge: amethyst
			Floor = { rgb(66, 52, 104), rgb(60, 48, 96) },
			Base = { rgb(74, 58, 118), rgb(82, 64, 128) },
			Mid = { rgb(112, 88, 164), rgb(122, 98, 176) },
			Top = { rgb(164, 142, 214), rgb(176, 156, 224) },
			Accent = rgb(110, 222, 240),
			FloorTop = 0.1,
			BaseTo = 0.33,
			MidTo = 0.62,
			AccentAt = { 0.44, 0.52 },
		},
		L3 = { -- Dripstone Deep: mossy teal stone
			Floor = { rgb(58, 92, 84), rgb(52, 86, 78) },
			Base = { rgb(60, 100, 92), rgb(68, 110, 100) },
			Mid = { rgb(96, 140, 124), rgb(106, 150, 132) },
			Top = { rgb(156, 196, 170), rgb(168, 206, 180) },
			Accent = rgb(226, 206, 150),
			FloorTop = 0.1,
			BaseTo = 0.33,
			MidTo = 0.62,
			AccentAt = { 0.44, 0.52 },
		},
		L5 = { -- Sandstone Canyon: terracotta red rock
			Floor = { rgb(150, 74, 48), rgb(142, 68, 44) },
			Base = { rgb(164, 82, 54), rgb(176, 92, 60) },
			Mid = { rgb(204, 112, 70), rgb(214, 124, 78) },
			Top = { rgb(236, 168, 112), rgb(244, 182, 126) },
			Accent = rgb(250, 232, 184),
			FloorTop = 0.1,
			BaseTo = 0.33,
			MidTo = 0.62,
			AccentAt = { 0.44, 0.52 },
		},
		L6 = { -- Pyramid Tomb: dark tomb sandstone (gold trim: ColorSwaps)
			Floor = { rgb(118, 88, 54), rgb(110, 82, 50) },
			Base = { rgb(130, 98, 60), rgb(140, 106, 66) },
			Mid = { rgb(156, 118, 74), rgb(166, 128, 82) },
			Top = { rgb(196, 160, 104), rgb(206, 170, 114) },
			FloorTop = 0.1,
			BaseTo = 0.33,
			MidTo = 0.62,
		},
		L7 = { -- Block Alley: a lilac floor (the near-white one glared), pastel layers
			Floor = { rgb(170, 160, 230), rgb(160, 150, 224) },
			Base = { rgb(200, 176, 250), rgb(190, 166, 244) },
			Mid = { rgb(170, 206, 255), rgb(160, 198, 252) },
			Top = { rgb(255, 244, 222), rgb(250, 236, 212) },
			Accent = rgb(255, 176, 198),
			FloorTop = 0.1,
			BaseTo = 0.33,
			MidTo = 0.62,
			AccentAt = { 0.44, 0.52 },
		},
	},
	-- exact colour swaps per level (From = the built colour; Neon = false makes it studded plastic). The first swap keeps the old
	-- colour in attribute SwapFrom, so a re-run is safe.
	ColorSwaps = {
		L1 = { { From = rgb(30, 116, 132), To = rgb(140, 226, 236), Neon = false } }, -- cyan neon light rows -> pale cyan bricks
		L2 = { { From = rgb(56, 92, 140), To = rgb(150, 236, 255), Neon = false } },
		L3 = { { From = rgb(30, 116, 132), To = rgb(170, 236, 210), Neon = false } },
		L6 = { { From = rgb(52, 150, 170), To = rgb(226, 178, 64) } }, -- the tomb's turquoise strata -> gold trim
	},
	ValueRamp = { Floor = 0.06, Roof = -0.4 },
	LineLights = { -- PointLights over the race line (no shadows): Count from 10 % to 90 % of the level, Height x the half height
		Count = 9,
		Range = 30,
		Brightness = 2,
		Height = 0.45,
		Colors = {
			L1 = rgb(150, 230, 255),
			L2 = rgb(210, 160, 255),
			L3 = rgb(160, 255, 210),
			L4 = rgb(255, 214, 150),
			L5 = rgb(255, 176, 120),
			L6 = rgb(255, 176, 90),
			L7 = rgb(255, 196, 236),
			L8 = rgb(255, 190, 110),
		},
	},
	-- hubs
	HubDrips = { "W1", "W2", "W3" }, -- their dripstone pieces (Obstacles "Drip") -> ServerStorage.Backups.LooksPass2_HubDrips
	HubPads = { W1 = 0, W2 = 3, W3 = 6 }, -- the hubs' start pads: rim + level number (pad n of Wk = level offset + n)
	DigitBacks = { W2 = rgb(76, 50, 34), W3 = rgb(36, 50, 112) }, -- the plate behind the big neon numbers: dark on light walls
	-- the levels' columns (Obstacles "Pillar" modules, alternating A / B up the column) in their own palette; CeilingDrips = the pieces
	-- hanging from the roof take the roof's band colours (LevelDecor.Pillars)
	Pillars = {
		L2 = { A = rgb(84, 62, 130), B = rgb(150, 124, 200) }, -- amethyst (they were navy)
		L3 = { A = rgb(52, 96, 86), B = rgb(226, 206, 150) }, -- dark moss / cream (they were blue / grey)
		L8 = { A = rgb(150, 98, 58), B = rgb(122, 78, 46), CeilingDrips = true }, -- wooden bed legs; the slats' bricks under the bed
	},
	-- medium themed props against the cave walls (LevelDecor.WallProps): every Every studs along the line, left / right in turn, from
	-- Start to End of the level; Gap = studs in front of the wall; skipped where the wall is nearer than MinOut, the roof lower than
	-- MinFree, within LandmarkGap of the landmark, near a column, or near a ring / the line
	WallProps = {
		Every = 64,
		Start = 0.06,
		End = 0.94,
		Gap = 5,
		MinOut = 16,
		MinFree = 18,
		LandmarkGap = 40,
		Levels = {
			L1 = { Kind = "MineFrame" },
			L3 = { Kind = "Mushrooms" },
			L4 = { Kind = "Fossil" },
			L5 = { Kind = "Barrels" },
			L6 = { Kind = "Sconce" },
			L7 = { Kind = "ToyBlocks" },
			L8 = { Kind = "Pencil" },
		},
	},
	-- Level 9's ceiling mobile (LevelDecor.ToyMobiles): the hub + arms hang BarY studs up (the race line under it peaks at y 132)
	Mobiles = {
		Level = "L9",
		BarY = 172,
		Bar = rgb(250, 246, 236),
		Hub = rgb(255, 205, 50),
		String = rgb(72, 72, 92),
		StringWidth = 0.35,
		CloudA = rgb(250, 250, 255),
		CloudB = rgb(214, 232, 255),
		CloudScale = 0.9,
	},
	-- the old plaza and the launch lane
	Plaza = { Rug = rgb(96, 176, 246), Border = rgb(250, 250, 250), BorderWidth = 1.6 }, -- the bottle pads' rug
	Gantry = { -- over the launch pads: Ahead = studs past the pads' far edge, Out = the towers past the outer pads
		Ahead = 6,
		Out = 6,
		Height = 30,
		TowerA = rgb(228, 52, 52),
		TowerB = rgb(250, 250, 250),
		Beam = rgb(40, 150, 255),
		Frame = rgb(20, 80, 160),
		Lamp = rgb(255, 214, 90),
		Text = "▲  LAUNCH LANE  ▲",
	},
}
