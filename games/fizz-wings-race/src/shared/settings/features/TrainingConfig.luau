--!strict
-- Fizz training stations: stand on a coloured tile and your bottle auto-shakes for you (AFK) at
-- x{Mult} Fizz. Tier 1 is free, the rest are bought with Robux (dev products: fill in ProductId, 0 =
-- not created yet -> "coming soon" toast). Fizz per second on a station = Formulas.FizzPerShake(ctx) x
-- Mult x ShakesPerSecond (server: TrainingService).
-- Visuals: tools/TrainingBuilder (tile, brick border, crate of bottles, billboard) + TrainingController (shake, bubbles).

local Training = {}

Training.Tag = "TrainingPad" -- the tile part; attribute Tier = index into Tiers
Training.ShakesPerSecond = 2
Training.TickSeconds = 1 / 1.4 -- one server tick per curl (Design.Curl.On.Hz = 1.4), so the +N popup of each curl (TrainingController: Fizz/sec / Hz) = the Fizz the bar really gets per tick
Training.Reach = 0.5 -- studs beyond the tile edge that still count as "on it"
-- The HUD SHAKE tile makes you bicep-curl your shake anywhere, at the free tier's rate (x1), like
-- standing on the green pad. Moving / jumping (client) or running faster than MaxSpeed studs/s
-- (server) or standing on a launch pad stops it.
Training.Manual = { Tier = 1, MaxSpeed = 6, OnCaption = "Stop", OffCaption = "Shake" }
Training.Origin = Vector3.new(58, 0, 58) -- centre of the 3 x 2 block on the ground (lobby, right of the spawn path)
-- Where the block really stands. The lobby is turned 90 degrees, so Origin above is lobby-local and
-- the builder moves the finished model: world = Center + Yaw x (local - Origin).
Training.World = { Center = Vector3.new(-2882, 0, 808), Yaw = 270 } -- soft launch hub: left of the spawn (lobby-local -82, -92), facing the spawn (east)
Training.TileSize = 30 -- 1.5x: free room to run around while training; the crates keep their size
Training.Gap = 1.5

-- Layout render: top row 3x / 1x / 10x, bottom row 25x / 1000x / 100x.
Training.Layout = { { 2, 1, 3 }, { 4, 6, 5 } } -- indexes into Tiers; the first row is the far one
Training.Tiers = {
	{
		Mult = 1,
		Name = "Green",
		Price = 0,
		ProductId = 0,
		Tile = { Color3.fromRGB(70, 200, 90), Color3.fromRGB(56, 178, 76) },
		Bottle = Color3.fromRGB(60, 190, 70),
		Count = 3,
		Scale = 0.8,
	},
	{
		Mult = 3,
		Name = "Yellow",
		Price = 29,
		ProductId = 3723248009,
		Tile = { Color3.fromRGB(255, 214, 40), Color3.fromRGB(232, 188, 28) },
		Bottle = Color3.fromRGB(245, 190, 30),
		Count = 4,
		Scale = 0.9,
	},
	{
		Mult = 10,
		Name = "Pink",
		Price = 167,
		ProductId = 3723248036,
		Tile = { Color3.fromRGB(255, 130, 200), Color3.fromRGB(238, 108, 182) },
		Bottle = Color3.fromRGB(240, 80, 160),
		Count = 4,
		Scale = 1.0,
	},
	{
		Mult = 25,
		Name = "Blue",
		Price = 359,
		ProductId = 3723248050,
		Tile = { Color3.fromRGB(40, 130, 240), Color3.fromRGB(28, 112, 218) },
		Bottle = Color3.fromRGB(50, 130, 245),
		Count = 7,
		Scale = 1.15,
	},
	{
		Mult = 100,
		Name = "Red",
		Price = 999,
		ProductId = 3723248072,
		Tile = { Color3.fromRGB(235, 50, 50), Color3.fromRGB(212, 38, 40) },
		Bottle = Color3.fromRGB(225, 40, 40),
		Count = 7,
		Scale = 1.3,
	},
	{
		Mult = 1000,
		Name = "Purple",
		Price = 3999,
		ProductId = 3723248088,
		Tile = { Color3.fromRGB(150, 70, 230), Color3.fromRGB(128, 54, 206) },
		Bottle = Color3.fromRGB(140, 60, 220),
		Count = 9,
		Scale = 1.5,
	},
}

-- Smooth parts only (no studs), neon inlay in the tier colour, big "Nx" number on the floor, corner
-- lamps, a clean apron under the block.
Training.Design = {
	Apron = { Margin = 5, Height = 0.6, Color = Color3.fromRGB(236, 230, 218), Edge = Color3.fromRGB(190, 180, 164) }, -- smooth plate hiding the lobby studs
	InlayInset = 2.2, -- studs from the tile edge to the neon frame
	InlayWidth = 0.6,
	PanelInset = 3.4, -- darker inset panel inside the frame
	Lip = { Width = 0.5, Height = 0.35 }, -- light lip on top of the brick border
	Lamp = { Radius = 1.1, Height = 3.2 }, -- corner posts with a glowing cap
	-- One giant Fizz bottle per tile; Tier.Scale sizes it, it shakes and erupts foam while you train.
	Bottle = {
		Height = 12,
		Width = 4.2,
		PlinthRadius = 3.6,
		PlinthHeight = 0.9,
		GlassAlpha = 0.25,
		GeyserRate = 80,
		Geyser = { Size0 = 1.0, Size1 = 3.6, Speed0 = 24, Speed1 = 36, Life0 = 0.9, Life1 = 1.5 },
		LabelLift = 4,
	},
	-- Smooth bottle shoulders = this many thin slices on a circular curve
	ShoulderSlices = 14,
	-- 2-storey gym-style rack of small bottles (same shape as the big ones) behind the pads, one colour
	-- per tier, repeated along the shelf.
	Rack = {
		Length = 78,
		Depth = 5,
		Gap = 4,
		Tiers = 2,
		TierHeight = 7.5,
		Base = 0.8,
		PerShelf = 7,
		BottleHeight = 3.8,
		BottleWidth = 1.4,
		Slices = 5,
		BarGap = 1.6,
		Post = Color3.fromRGB(70, 48, 40),
		Shelf = Color3.fromRGB(176, 98, 52),
		Trim = Color3.fromRGB(120, 205, 255),
	},
	-- A post with an elbow hub, a lever arm and a bottle-bell. Tier.Scale sizes the bottles. PostX = share
	-- of the tile (negative = left third, the middle stays free). Arm/Height/Width/Gap are studs at Scale
	-- 1.
	Dumbbell = { Height = 7, Width = 2.6, Gap = 5, Arm = 6, BarRadius = 0.45, PostX = -0.38, Slices = 10 },
	-- Curl = angle of the RIGHT elbow in degrees (0 = hanging down, 90 = forearm horizontal), Hz = curls per second. Sideways = the held bottle is turned this many degrees so it lies across the fist like a dumbbell. Only the right arm curls.
	Curl = {
		Shoulder = 0,
		Sideways = 90,
		On = { Lo = 5, Hi = 90, Hz = 1.4 },
		Idle = { Lo = 8, Hi = 30, Hz = 0.4 },
		Locked = { Lo = 6, Hi = 6, Hz = 0 },
	},
	FloorNumber = { Size = 0.6, Text = "{mult}x", Rotation = -90, Shift = 0.12 }, -- Shift: moves the number away from the crate (share of the tile), -- big number lying on the tile, as a share of the tile size
}
-- Particles on the higher pads: tiers with Mult >= MinMult sparkle over the whole tile (one emitter per tile, Rate per second).
Training.Fx = {
	MinMult = 10,
	Rate = { [10] = 9, [25] = 13, [100] = 18, [1000] = 28 },
	Lifetime = NumberRange.new(1.6, 2.8),
	RiseSpeed = NumberRange.new(2, 5),
	Size = 1.2,
	LockedFactor = 0.5, -- while the station is locked the sparkles are dimmer (client)
}

Training.Colors = {
	Border = Color3.fromRGB(176, 98, 52),
	Wood = Color3.fromRGB(176, 118, 64),
	WoodDark = Color3.fromRGB(128, 82, 44),
	Cap = Color3.fromRGB(226, 40, 40),
	Label = Color3.fromRGB(245, 245, 245),
	Unlocked = Color3.fromRGB(70, 235, 70),
	Locked = Color3.fromRGB(255, 50, 50),
}

Training.Ui = {
	Title = "{mult}x Fizz/sec",
	Unlocked = "Unlocked",
	Locked = "Locked",
	Price = "{price}",
	LockedToast = "Locked! Unlock the {mult}x station with Robux.",
	ComingSoon = "This station isn't on sale yet.",
	Active = "Training: +{fizz} Fizz/sec",
	LabelDistance = 260,
	ShakeDistance = 90, -- crates farther than this don't animate (mobile)
}

return Training
