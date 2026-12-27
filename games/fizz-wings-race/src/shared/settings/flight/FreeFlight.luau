--!strict
-- Flying freely around the lobby and the meadow.

local FreeFlight = {}

-- Free fly + glide: EVERYWHERE while launchState is idle (lobby, plaza, lane, caves, Sky Meadow).
-- No zones and no height cap any more; the limit is the FUEL TANK
--   FUEL  one tank, always shown on a bar. Size = max(Fuel.MinSeconds, bottle FuelSeconds x Fuel.TankMult) seconds.
--     FLY burns Fuel.BurnPerSecond per second, gliding is free, and it refills ONLY while you stand on the ground.
--   FLY (soda, wings folded): hold FlyKeys (Ctrl / RT) or the FLY button -> you fly like Superman toward where the
--     camera looks (+ the move stick: strafe / back), body stretched along the flight, bottle hugged + spraying.
--   GLIDE: while FALLING press Jump (Space / A / touch jump) -> the wings open.
--     You fly where the camera looks (+ PitchOffset): looking down dives and speeds up, looking up trades speed for height,
--     too slow and the nose drops. Jump again folds the wings. Touching the ground ends it.
--   Holding FLY while gliding folds the wings for the boost; let go and they open again. When the tank runs dry in the
--     air the wings open by themselves.
-- Maps stop you with their own invisible walls and a ceiling far above everything (Config.Flight.Lobby.SkyWall, Config.Flight.Meadow.WallHeight).
FreeFlight.HubFly = {
	Fuel = {
		MinSeconds = 4, -- smallest tank (Fizz level 0: Config.FizzFuel.Base 2 x TankMult 2)
		TankMult = 2, -- tank seconds = max(MinSeconds, Formulas.FuelSeconds(Fizz level) x TankMult)
		BurnPerSecond = 1, -- tank seconds used per second of FLY (gliding is free)
		RefillSeconds = 1.5, -- empty -> full while standing on the ground (never in the air)
		LowFraction = 0.25, -- the bar turns red at or below this
		-- server MIRROR of the tank (FlightService.checkHubFuel): the client owns the real tank, the server cuts a soda flight that outlasts it
		Grace = 0.75, -- seconds of flying past what the mirror allows before the server switches the flight off (lag, coarse ticks)
		GroundLinger = 0.6, -- a flight that starts this soon after standing on the ground starts with a full mirror
		TickSeconds = 0.1, -- mirror tick
	},
	FlySpeed = 46, -- studs/s, + FlySpeedPerBottle x (bottle - 1)
	FlySpeedPerBottle = 0,
	-- faster free fly inside these boxes: soda fly speed and the glide's level / start / max speed x Mult
	-- (client, HubFlyController; the server has no hub-fly speed check) PLAY BOUNDS, checked 4x a second
	-- by MeadowService: a player inside Outer (and not inside any Area grown by Margin studs) is pushed
	-- back to the nearest Area's edge (Inset studs inside), or sent to its Return CFrame when below Y 1
	-- (fell off). Areas are x / z rectangles: { Min = Vector2(x, z), Max = Vector2(x, z) }.
	Bounds = {
		Margin = 150,
		Inset = 3,
		VoidY = -30, -- below this inside the Bridge gap = fell off: back on the deck
		BridgeDeck = { X = -2800, Y = 8, MinZ = 512, MaxZ = 688 },
		Outer = { Min = Vector3.new(-4200, -500, -1600), Max = Vector3.new(-1350, 3500, 2100) }, -- nothing else lives in here (the old Test course starts at x -1258)
		Areas = {
			{ Name = "Lobby", Min = Vector2.new(-3056, 690), Max = Vector2.new(-2544, 1167), Return = "Lobby" },
			-- the whole gap between the spawn island and the Meadow is free air now (it was only the 120-stud
			-- deck, so flying / jumping beside the bridge got clamped sideways); falling below VoidY in the gap
			-- puts you back on the deck (BridgeDeck) instead of the Meadow spawn
			{ Name = "Bridge", Min = Vector2.new(-3056, 495), Max = Vector2.new(-2544, 700), Return = "Bridge" },
			{ Name = "Meadow", Min = Vector2.new(-3340, -887), Max = Vector2.new(-2260, 503), Return = "Meadow" },
		},
	},
	SpeedZones = {
		-- the spawn island + the Meadow bridge
		{ Name = "Lobby", Min = Vector3.new(-3070, -60, 495), Max = Vector3.new(-2530, 1400, 1180), Mult = 1.5 },
		{ Name = "Meadow", Min = Vector3.new(-3340, -60, -887), Max = Vector3.new(-2260, 1400, 503), Mult = 1.5 },
	},
	FlyAccel = 3.5, -- 1/s: velocity eases toward the target this fast
	TakeoffLift = 0.6, -- from the ground the first TakeoffSeconds point up this much more
	TakeoffSeconds = 0.4,
	PitchOffset = 15, -- deg added to the camera's pitch (the normal camera looks a bit down)
	Glide = {
		LevelSpeed = 26, -- studs/s the glide settles at when level
		Gravity = 32, -- speed gained per second looking straight down (lost looking up)
		Drag = 0.45, -- 1/s toward LevelSpeed
		MaxSpeed = 100,
		StallSpeed = 11, -- below this the nose drops ...
		StallDrop = 70, -- ... at this many deg/s
		Sink = 4, -- studs/s down when level (less when diving / climbing)
		TurnRate = 3.5, -- 1/s: the flight direction follows the view this fast
		StartSpeed = 18, -- at least this fast when the wings open
		MinPitch = -80,
		MaxPitch = 50,
	},
	OpenMinFall = 2, -- wings only open while falling at least this fast (studs/s) ...
	OpenMinHeight = 6, -- ... with this much air below you
	LandRay = 4.6, -- ground this close under the root ends a glide
	BankMax = 50, -- deg body roll in turns
	BankPerTurn = 0.55, -- roll = turn rate (rad/s) x this (rad)
	JumpGap = 0.08, -- JumpRequest repeats while held; a new press needs this gap
	-- ONE-BUTTON boost: everything is the jump button (Space / A / touch jump), no FLY key or button.
	--   on the ground: jump; in the air (at least DoubleJumpDelay after leaving the ground) jump again = BOOST (burns fuel, wings fold)
	--   boosting: jump = stop the boost -> the wings open by themselves (glide)
	--   gliding: jump = boost again (when there is fuel). You cannot fold the wings: the glide ends when you touch the ground.
	--   gliding: hold S (stick down) = DIVE: the nose points DivePitch down, so you come down fast to land on something
	JumpBoost = true, -- false = the old controls (hold FlyKeys / the FLY button, Jump opens / folds the wings)
	DoubleJumpDelay = 0.12, -- -- s after the ground jump before a second jump counts (a quick double tap meant as one jump does not burn fuel)
	DivePitch = -70, -- deg: the glide's nose while S is held
	MaxForce = 400000,
	Responsiveness = 30, -- body orientation (AlignOrientation)
	FlyKeys = { Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl, Enum.KeyCode.ButtonR2 }, -- Ctrl = gas (Shift clashed with Shift Lock)
	LockMouse = true, -- PC: the mouse steers the camera while flying / gliding
	Ui = {
		FlyButton = "🚀 FLY",
		TouchButtonSize = 76, -- touch: left of the jump button, under the right column
		TouchButtonMargin = Vector2.new(150, 26), -- from the bottom-right
		ButtonSize = 110,
		ButtonMargin = Vector2.new(24, 190), -- from the bottom-right (above the jump button)
		-- the fuel bar: always on screen while the free fly is available (top centre, under the banner + hint + next-goal lines)
		Fuel = {
			-- Fizz-green like the HUD level bar, fizz bubbles rising in it, a soda badge with your Fizz level on
			-- the left, a caption under it; the bar pops when a level-up makes the tank bigger
			Text = "BOOST {fuel}s", -- {fuel} = seconds left, {tank} = the tank size
			Badge = "🥤", -- the round badge on the left
			Level = "LV {level}", -- the pill under the badge
			Caption = "More Fizz = more fuel! 🥤",
			CaptionColor = Color3.fromRGB(190, 255, 200),
			BadgeSize = 56,
			Bubbles = 9, -- fizz bubbles rising through the fill
			Size = Vector2.new(380, 40),
			Top = 62, -- px from the top
			TextSize = 26,
			Corner = 10,
			BackColor = Color3.fromRGB(28, 50, 40),
			FillColor = Color3.fromRGB(70, 210, 120), -- Fizz green (Config.RebirthUi.BarFillColor, the HUD level bar)
			FillTop = Color3.fromRGB(150, 255, 170), -- the gradient's light top
			BadgeColor = Color3.fromRGB(40, 160, 90),
			LowColor = Color3.fromRGB(255, 90, 90),
			EmptyHint = "Land to refuel ⛽",
		},
		Hints = {
			Keyboard = "Jump twice = BOOST (uses fuel) · jump again = glide · hold S = dive · land to refuel", -- one-button boost
			Touch = "Jump twice = BOOST (uses fuel) · jump again = glide · pull back = dive · land to refuel",
			Gamepad = "A twice = BOOST (uses fuel) · A again = glide · stick back = dive · land to refuel",
		},
		HintSeconds = 7,
		HintTimes = 3, -- per session
		WingsToast = "✈️ Jump off and press SPACE to open your wings!", -- shown when you arrive on a tier's tower
		WingsToastTouch = "✈️ Jump off and tap JUMP to open your wings!",
	},
}

return FreeFlight
