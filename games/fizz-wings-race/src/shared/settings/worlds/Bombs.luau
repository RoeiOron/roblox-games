--!strict
-- Sky Meadow bombs, new numbers: the bomb is a Tool you hold, aim with a trail and throw (also while
-- flying). Buildings now collapse. The old blast numbers (Radius, Knockback...) stay in
-- Config.Flight.Meadow.Bombs. Physics model of a thrown bomb (the client preview uses the same)
--   velocity = aim * Speed + up * (Up * Speed) + throwerVelocity * InheritVelocity
--   position(t) = origin + velocity * t - up * 0.5 * (workspace.Gravity * GravityScale) * t^2
return {
	ToolName = "Fizz Bomb",
	ToolTip = "Hold to aim, let go to throw",
	Size = 1.0, -- studs; the bomb in the hand is the same one that flies
	Color = Color3.fromRGB(32, 32, 38),
	SparkColor = Color3.fromRGB(255, 140, 40),
	GripPos = Vector3.new(0, 0, -0.4),

	Speed = 130, -- studs/s along the aim
	Up = 0.12, -- extra lift as a share of Speed
	GravityScale = 0.4, -- share of workspace.Gravity: a longer, flatter arc
	InheritVelocity = 0.6, -- share of the thrower's own velocity (so throwing while flying carries on)
	Cooldown = 0.8, -- seconds between throws (the bomb in the hand is hidden meanwhile)
	MaxAlivePerPlayer = 4,
	Fuse = 6, -- seconds in the air before it blows on its own
	KillY = -150, -- below this height it blows
	AimRange = 300, -- the aim ray target distance (studs)
	PollSeconds = 0.4, -- tool give / take and filter refresh

	Excluded = { Underside = true, Pond = true, PondEdge = true }, -- never broken (on top of Config...Bombs.Excluded)

	Preview = {
		Dots = 26,
		DotSeconds = 0.1, -- time between two dots of the trail
		StartSeconds = 0.1, -- first dot (keeps the view clear)
		MaxSeconds = 3.6,
		DotSize = 0.45,
		Color = Color3.fromRGB(255, 170, 60),
		HitColor = Color3.fromRGB(255, 70, 40),
		MarkerSize = 1.6,
		RingSize = 24, -- flat disc at the impact (studs across)
		EveryFrames = 2, -- the trail is recomputed every N frames
	},

	-- lookup grid for scenery that physics queries cannot see (CanQuery = false): islands, trees, walls
	Grid = { Cell = 48, MaxCellsPerPart = 400, MeshShrink = 0.85 },

	Ui = {
		Key = Enum.KeyCode.G,
		Button = "\u{1F4A3}",
		Hint = "\u{1F4A3} Click (or tap) to throw a bomb! Hold to aim, let go to throw. G puts it away.",
		Equipped = "Click (or tap) to throw, hold to aim",
		Title = "\u{1F4A3} CLICK (OR TAP) TO THROW BOMBS", -- A title shown the whole time you are inside the Sky Meadow; the bomb is in your hand when you arrive
	},

	Collapse = {
		Names = {
			Skyscraper = true,
			Castle = true,
			Pyramid = true,
			Windmill = true,
			Lighthouse = true,
			Tree = true,
			WelcomeGate = true,
			HeroStatue = true,
			PetStatue = true,
			BottleMonument = true,
			WingsMonument = true,
			Trophy = true,
			Knight = true,
		}, -- models that fall
		BlastRadius = 18, -- studs: blocks this close to the blast are destroyed
		LayerHeight = 12, -- tall blocks are cut into floors of about this height
		SliceMinSize = 24, -- a block longer than this is cut (height) / halved (width, depth)
		MaxLayers = 16,
		ContactTolerance = 0.6, -- studs: blocks this close count as touching
		MinBearingWidth = 6, -- studs: a block thinner than this (horizontally) carries nothing above it
		RootHeight = 2.5, -- blocks starting this close to the lowest point stand on the ground
		FloatingMinY = 30, -- a model whose lowest point is higher than this never collapses (it floats)
		TipShrink = 0.12, -- the centre of mass must be this share inside the support footprint, or the top topples
		TipSpin = 0.5, -- rad/s nudge toward the missing side
		TipPush = 6, -- studs/s nudge
		DebrisBlocks = 14, -- blocks of one blast that fly away as debris
		DebrisSpeed = 55,
		DebrisSeconds = 3.5,
		ShatterAfter = 6, -- seconds: a falling chunk breaks up at the latest then
		ShatterMinSpeed = 25, -- the chunk must have been this fast ...
		ShatterSpeedDrop = 0.45, -- ... and slow to this share of its top speed (an impact) to break up
		ShatterKeepBlocks = 40, -- blocks of one chunk that tumble on as debris (the rest vanish)
		FractureBand = 36, -- studs: the first impact breaks the falling part into pieces of about this height
		FractureKick = 5, -- studs/s the pieces are pushed apart
		FragmentSeconds = 2.2, -- a piece breaks up this long after the first impact
		FragmentKeepBlocks = 14, -- blocks of one piece that tumble on as debris
		ShatterSpeed = 16,
		MaxLiveShards = 220, -- tumbling blocks at once, all chunks together
		ShardDebrisSeconds = 5,
		MaxSpeed = 110, -- studs/s: no falling chunk is faster (free fall from a tower is 400+ and tunnels through the 4 stud ground)
	},
}
