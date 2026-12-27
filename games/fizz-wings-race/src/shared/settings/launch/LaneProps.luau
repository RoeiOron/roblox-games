--!strict
-- Edit it here; Config.lua requires it.
return {
	Seed = 7788,
	Folder = "LaneProps", -- Workspace.Map.Generated.<Folder>
	HalfWidth = 46, -- props stand within this of the lane centre (pads: ±42, lane walls: ±60)
	FirstRow = 15, -- first row this far into each zone (studs from the zone start)
	RowSpacing = 24, -- studs between rows along the lane
	PerRow = 4, -- props across one row (cell width = 2 x HalfWidth / PerRow)
	Jitter = 0.3, -- of a cell: random sideways / forward offset
	CenterClear = 22, -- props taller than CenterTall stay out of |x| < CenterClear (the zone signs hang over the middle)
	CenterTall = 40,
	MaxParts = 2600, -- the builder warns above this
	-- per zone: Kinds = weighted list (repeat a name for more of it): Tree, Bush, House, Tower, Lamp, Pine, Palm, Snowman, Cloud,
	-- Balloon. Leaf / Wall / Roof = colour lists. Tall = { Chance per row, Min, Max height } for one landmark Tower per row.
	-- Float = { Min, Max } height above the ground for the flying kinds (Cloud, Balloon).
	Zones = {
		[1] = { -- Backyard
			Kinds = { "Tree", "Tree", "Tree", "Bush", "Bush", "House" },
			Leaf = { Color3.fromRGB(96, 190, 60), Color3.fromRGB(120, 205, 70), Color3.fromRGB(80, 170, 70) },
			Wall = { Color3.fromRGB(200, 90, 70), Color3.fromRGB(190, 135, 80), Color3.fromRGB(250, 248, 240) },
			Roof = { Color3.fromRGB(90, 60, 70), Color3.fromRGB(120, 80, 50) },
		},
		[2] = { -- Garden Fence
			Kinds = { "Tree", "Tree", "Bush", "Bush", "Bush", "Lamp" },
			Leaf = {
				Color3.fromRGB(238, 160, 186),
				Color3.fromRGB(255, 200, 120),
				Color3.fromRGB(120, 205, 70),
				Color3.fromRGB(190, 130, 255),
			},
			Wall = { Color3.fromRGB(250, 248, 240) },
			Roof = { Color3.fromRGB(205, 90, 75) },
		},
		[3] = { -- Street
			Kinds = { "House", "House", "House", "Lamp", "Lamp", "Tree" },
			Leaf = { Color3.fromRGB(96, 190, 60), Color3.fromRGB(80, 170, 70) },
			Wall = {
				Color3.fromRGB(255, 214, 226),
				Color3.fromRGB(200, 230, 255),
				Color3.fromRGB(255, 240, 170),
				Color3.fromRGB(210, 255, 210),
				Color3.fromRGB(255, 200, 160),
			},
			Roof = { Color3.fromRGB(205, 90, 75), Color3.fromRGB(90, 95, 110), Color3.fromRGB(60, 120, 235) },
			Tall = { Chance = 0.35, Min = 50, Max = 80 },
		},
		[4] = { -- School
			Kinds = { "House", "House", "Tree", "Tree", "Lamp", "Bush" },
			Leaf = { Color3.fromRGB(96, 190, 60), Color3.fromRGB(235, 190, 60), Color3.fromRGB(255, 150, 60) },
			Wall = { Color3.fromRGB(205, 90, 75), Color3.fromRGB(235, 150, 70), Color3.fromRGB(255, 246, 225) },
			Roof = { Color3.fromRGB(90, 95, 110), Color3.fromRGB(60, 60, 75) },
			Tall = { Chance = 0.3, Min = 50, Max = 75 },
		},
		[5] = { -- Park
			Kinds = { "Tree", "Tree", "Tree", "Tree", "Bush", "Balloon" },
			Leaf = {
				Color3.fromRGB(96, 190, 60),
				Color3.fromRGB(120, 205, 70),
				Color3.fromRGB(255, 150, 60),
				Color3.fromRGB(235, 190, 60),
			},
			Wall = { Color3.fromRGB(190, 135, 80) },
			Roof = { Color3.fromRGB(120, 80, 50) },
			Float = { Min = 40, Max = 120 },
		},
		[6] = { -- Downtown
			Kinds = { "Tower", "Tower", "Tower", "Tower", "Lamp", "House" },
			Leaf = { Color3.fromRGB(96, 190, 60) },
			Wall = {
				Color3.fromRGB(120, 150, 200),
				Color3.fromRGB(150, 215, 255),
				Color3.fromRGB(200, 205, 215),
				Color3.fromRGB(90, 95, 110),
				Color3.fromRGB(235, 150, 70),
			},
			Roof = { Color3.fromRGB(90, 95, 110) },
			Tall = { Chance = 0.7, Min = 90, Max = 210 },
		},
		[7] = { -- Beach
			Kinds = { "Palm", "Palm", "Palm", "Bush", "House", "Lamp" },
			Leaf = { Color3.fromRGB(80, 190, 90), Color3.fromRGB(110, 210, 90) },
			Wall = {
				Color3.fromRGB(255, 120, 190),
				Color3.fromRGB(255, 230, 80),
				Color3.fromRGB(110, 200, 255),
				Color3.fromRGB(255, 255, 255),
			},
			Roof = { Color3.fromRGB(255, 140, 30), Color3.fromRGB(235, 60, 60) },
		},
		[8] = { -- Snowy Mountains
			Kinds = { "Pine", "Pine", "Pine", "Pine", "Snowman", "House" },
			Leaf = { Color3.fromRGB(40, 140, 70), Color3.fromRGB(30, 120, 60) },
			Wall = { Color3.fromRGB(160, 110, 66), Color3.fromRGB(130, 84, 50) },
			Roof = { Color3.fromRGB(244, 248, 255) },
		},
		[9] = { -- Clouds
			Kinds = { "Cloud", "Cloud", "Cloud", "Cloud", "Balloon", "Balloon" },
			Leaf = { Color3.fromRGB(255, 255, 255) },
			Wall = { Color3.fromRGB(255, 255, 255) },
			Roof = { Color3.fromRGB(255, 255, 255) },
			Float = { Min = 30, Max = 170 },
		},
	},
	-- breaking (client, LaneFxController)
	Break = {
		Margin = 9, -- studs added round a prop's box: the flyer's body + spread wings (probed: 4 -> ~2 smashes per launch, 9 -> ~5)
		Delay = 0.08, -- seconds added to every hit (the flyer's replication lags the maths a little)
		Pieces = 28, -- bricks flying out of one prop (phones / "Reduce effects": x LaunchFx.LowFxFactor)
		MaxAlive = 150, -- bricks alive on one screen
		Speed = NumberRange.new(18, 48), -- studs/s away from the hit
		Lift = 0.45, -- of that speed is added upward
		Carry = 0.35, -- of the flyer's own velocity the bricks keep
		Seconds = 3, -- brick lifetime
		RestoreSeconds = 7, -- the prop grows back after this
		FxDistance = 320, -- farther than this from your camera a prop only vanishes (no bricks, no sound)
		Sound = "Explode",
		SoundVolume = 0.5,
		SoundCooldown = 0.12, -- seconds between two smash sounds
	},
}
