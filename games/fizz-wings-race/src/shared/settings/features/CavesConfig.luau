--!strict
-- Config.Flight.Caves: the natural cave rock (CaveBuilder), its themes (palettes, streams, light rows,
-- strata bands), the floating start islands and the hub decor. Config.luau requires it
-- (Config.Flight.Caves = require(script.Parent.CavesConfig)); edit the numbers here.

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

return {
	Cell = 6,
	LightEvery = 3, -- light rows: 2 lit cells, 1 dark, along the cave (sea-lantern windows)
	Themes = {
		Stone = { -- blue-grey stone, dripstone, a water stream and sea-lantern rows
			Rock = { rgb(132, 136, 146), rgb(116, 120, 132), rgb(150, 154, 162), rgb(96, 104, 120), rgb(78, 96, 140) },
			Drip = { rgb(220, 200, 160), rgb(198, 178, 140) },
			Stream = rgb(40, 120, 255),
			StreamNeon = true,
			-- Neon renders ~2x brighter than its colour, so pale neon blew out to white and read as
			-- holes in the rock. Light rows are now deep colours (they glow cyan), or plain light bricks in the
			-- bright themes (LightNeon = false).
			Light = rgb(30, 116, 132),
			-- LevelDecor.Strata recolours the rock bricks by height in the cave: Floor (bricks whose
			-- top is under FloorTop of the height), Base (to BaseTo), Mid (to MidTo) with a broken Accent line at
			-- AccentAt, Top (the roof): darker below, light above; two shades each, in big noise patches
			Bands = {
				Floor = { rgb(84, 94, 124), rgb(92, 100, 128) },
				Base = { rgb(78, 96, 140), rgb(88, 100, 128) },
				Mid = { rgb(116, 120, 132), rgb(126, 130, 142) },
				Top = { rgb(158, 162, 172), rgb(170, 174, 184) },
				Accent = rgb(214, 196, 156),
				FloorTop = 0.1,
				BaseTo = 0.33,
				MidTo = 0.62,
				AccentAt = { 0.44, 0.52 },
			},
		},
		Sand = { -- sandstone with terracotta strata, an orange floor line and sea-lantern rows
			Rock = { rgb(238, 216, 162), rgb(226, 202, 148), rgb(244, 226, 180), rgb(216, 190, 134) },
			Drip = { rgb(228, 206, 152), rgb(206, 182, 130) },
			Stream = rgb(226, 114, 52),
			StreamNeon = false,
			Band = rgb(216, 108, 52),
			Light = rgb(64, 190, 200),
			LightNeon = false, -- turquoise inlay bricks
			Cactus = rgb(84, 170, 72),
			Lake = rgb(52, 196, 206), -- the oasis in World 2's hub
			Bands = { -- (the terracotta strata bricks keep their colour)
				Floor = { rgb(214, 186, 128), rgb(208, 180, 122) },
				Base = { rgb(212, 184, 126), rgb(220, 194, 138) },
				Mid = { rgb(228, 204, 150), rgb(234, 212, 158) },
				Top = { rgb(246, 230, 186), rgb(250, 238, 200) },
				FloorTop = 0.1,
				BaseTo = 0.33,
				MidTo = 0.62,
			},
		},
		Tomb = { -- Level 6: darker sandstone, a gold floor line, turquoise strata and torch-orange light rows
			Rock = { rgb(214, 178, 118), rgb(198, 160, 100), rgb(224, 192, 134), rgb(182, 146, 90) },
			Drip = { rgb(206, 170, 112), rgb(186, 150, 96) },
			Stream = rgb(150, 110, 24),
			StreamNeon = true, -- (glows gold)
			Band = rgb(52, 150, 170),
			Light = rgb(140, 72, 22), -- (glows torch orange)
			Bands = {
				Floor = { rgb(176, 140, 86), rgb(170, 134, 82) },
				Base = { rgb(176, 140, 86), rgb(186, 150, 94) },
				Mid = { rgb(204, 166, 106), rgb(214, 178, 118) },
				Top = { rgb(232, 202, 144), rgb(226, 194, 136) },
				FloorTop = 0.1,
				BaseTo = 0.33,
				MidTo = 0.62,
			},
		},
		Toy = { -- World 3's hub cave + the crack into the giant room (Level 9): big patches of bright toy-block colours
			Rock = {
				rgb(228, 72, 72),
				rgb(250, 206, 62),
				rgb(72, 132, 232),
				rgb(84, 192, 104),
				rgb(255, 150, 60),
				rgb(160, 102, 222),
			},
			Drip = { rgb(255, 172, 204), rgb(255, 240, 214) },
			Band = rgb(250, 250, 250),
			Light = rgb(255, 244, 214),
			LightNeon = false,
			Lake = rgb(120, 200, 255), -- a puddle of blue juice
			-- The HUB is a calm kid's room so the giant toys stand out (random toy colours everywhere
			-- were noise): wood plank floor, sky-blue wallpaper walls with a few toy-brick accents, a cream
			-- ceiling. Levels keep Rock.
			Hub = {
				Floor = { rgb(204, 154, 104), rgb(190, 140, 92), rgb(216, 166, 114) },
				Wall = { rgb(150, 196, 250), rgb(138, 184, 244), rgb(162, 206, 252) },
				Accent = {
					rgb(228, 72, 72),
					rgb(250, 206, 62),
					rgb(84, 192, 104),
					rgb(255, 150, 60),
					rgb(160, 102, 222),
				},
				AccentChance = 0.025,
				Ceiling = { rgb(250, 246, 236), rgb(238, 232, 222) },
				CeilingFrom = 0.55, -- of the hub's half height above its centre
			},
		},
		Blocks = { -- Level 7 Block Alley: pastel alphabet-block colours, cream strata, warm sea-lantern rows
			Rock = {
				rgb(255, 170, 190),
				rgb(150, 200, 255),
				rgb(150, 230, 190),
				rgb(255, 235, 150),
				rgb(200, 170, 255),
				rgb(255, 200, 160),
			},
			Drip = { rgb(255, 214, 226), rgb(255, 244, 214) },
			Band = rgb(250, 246, 236),
			Light = rgb(255, 240, 180),
			LightNeon = false, -- light brick rows
			Bands = { -- calm pastel layers instead of a six-colour patchwork (the saturated ABC blocks have to pop)
				Floor = { rgb(186, 214, 250), rgb(176, 206, 246) },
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
		UnderBed = { -- Level 8 Under the Bed: dark indigo shadows, dust, a wooden floor and a warm night-light glow
			Rock = { rgb(46, 42, 92), rgb(58, 52, 110), rgb(40, 36, 80), rgb(70, 60, 120) },
			Drip = { rgb(150, 146, 160), rgb(120, 116, 134) },
			Stream = rgb(206, 160, 104),
			StreamNeon = false,
			Band = rgb(110, 72, 172),
			Light = rgb(140, 94, 40), -- (glows night-light orange)
			Bands = {
				Floor = { rgb(52, 46, 100), rgb(46, 42, 92) },
				Base = { rgb(38, 34, 78), rgb(44, 40, 86) },
				Mid = { rgb(58, 52, 110), rgb(66, 58, 118) },
				Top = { rgb(86, 76, 142), rgb(94, 84, 152) },
				FloorTop = 0.1,
				BaseTo = 0.33,
				MidTo = 0.62,
			},
		},
		Crystal = { -- World 1's hub cave: dark blue stone, glowing crystals, a lake
			Rock = { rgb(76, 84, 112), rgb(64, 72, 98), rgb(88, 96, 126), rgb(70, 78, 104) },
			Drip = { rgb(104, 112, 146), rgb(92, 100, 132) }, -- close to the rock (light grey read as noise)
			Crystals = { rgb(104, 52, 150), rgb(30, 120, 140), rgb(140, 50, 110) }, -- deep: they glow purple / cyan / magenta
			Light = rgb(56, 92, 140), -- (glows light blue)
			Lake = rgb(70, 170, 255),
			Bands = {
				Floor = { rgb(58, 66, 92), rgb(52, 60, 84) },
				Base = { rgb(52, 60, 88), rgb(60, 68, 98) },
				Mid = { rgb(84, 96, 130), rgb(76, 88, 120) },
				Top = { rgb(118, 132, 168), rgb(108, 122, 158) },
				Accent = rgb(150, 110, 210),
				FloorTop = 0.1,
				BaseTo = 0.33,
				MidTo = 0.62,
				AccentAt = { 0.44, 0.52 },
			},
		},
	},
	-- The floating start islands (HubStarts.BuildPlatform), per hub theme. Top = checker cap
	-- (A / B), Drip = moss / sand hanging off the slab edge, Hang = a glowing crystal under the island's
	-- tip (with a light), Prop = one small thing on a back corner ("Crystal" | "Cactus" | "Blocks"),
	-- Lantern = the two lantern heads behind the pad.
	Islands = {
		Crystal = {
			TopA = rgb(64, 170, 140),
			TopB = rgb(52, 150, 124),
			Drip = rgb(58, 160, 132),
			Hang = rgb(30, 120, 140),
			Prop = "Crystal",
			Lantern = rgb(150, 236, 255),
		},
		Sand = {
			TopA = rgb(240, 214, 140),
			TopB = rgb(226, 196, 120),
			Drip = rgb(232, 204, 132),
			Hang = rgb(255, 170, 70),
			Prop = "Cactus",
			Lantern = rgb(255, 176, 80),
		},
		Toy = {
			TopA = rgb(255, 214, 226),
			TopB = rgb(150, 200, 255),
			Drip = rgb(250, 206, 62),
			Hang = rgb(255, 120, 220),
			Prop = "Blocks",
			Lantern = rgb(255, 236, 160),
		},
		Default = {
			TopA = rgb(120, 205, 70),
			TopB = rgb(102, 190, 70),
			Drip = rgb(120, 205, 70),
			Hang = rgb(170, 222, 255),
			Prop = "Crystal",
			Lantern = rgb(255, 236, 170),
		},
		HangLight = { Brightness = 1.6, Range = 22 },
	},
	HubDecor = { -- tools/HubDecor.Build puts life on the hub floors (no rock rebuild)
		Seed = 77,
		FloorFraction = 0.78, -- decor stays inside this fraction of the hub's half size (an ellipse on the floor)
		AisleHalfWidth = 42, -- and out of the middle strip (arrival tower -> vents -> start islands), so the view stays open
		Stem = rgb(236, 226, 206),
		Light = { Brightness = 1.4, Range = 20 },
		PalmTrunk = rgb(170, 120, 70),
		PalmLeaf = rgb(70, 170, 70),
		DryBush = rgb(176, 156, 96),
		W1 = {
			Kind = "Mushrooms",
			Count = 10,
			Lights = 4,
			Caps = { rgb(170, 90, 230), rgb(60, 170, 220), rgb(230, 90, 170) },
			Glow = rgb(140, 240, 255),
		},
		W2 = { Kind = "Palms", Count = 7, Bushes = 10 },
		W3 = {
			Kind = "Toys",
			Count = 14,
			Scale = 1.5,
			Colors = {
				rgb(255, 90, 90),
				rgb(255, 205, 50),
				rgb(80, 170, 255),
				rgb(110, 220, 110),
				rgb(255, 140, 60),
				rgb(190, 120, 255),
			},
		},
	},
}
