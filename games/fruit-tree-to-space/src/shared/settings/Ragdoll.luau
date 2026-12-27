--!strict
-- Ragdolls, punches and dummies.

local Ragdoll = {}

-- RAGDOLL UPDATE: RagdollService (server) + Ragdoll (client).
--   • ragdoll = joints go loose (ball sockets), back on your feet after `Seconds` once you've landed
--   • self-ragdoll: R / button / gamepad B, while climbing or standing on a tree
--   • landing from `MinDrop`+ studs cracks the ground (size by height) + "X FALL!" for everyone;
--     the shockwave knocks the gray dummies (and PvP-ON players if you're PvP-ON too)
--   • PvP toggle (session only): weapons/shockwaves only hit players who turned it ON
--   • gray dummies wander the plaza around the World Tree and reset every `Dummies.ResetEvery` s
Ragdoll.Ragdoll = {
	-- PUNCH TEST. Lite = ONLY the gray dummies at the
	-- World Tree: click / tap one (pad R2) to punch it. No hotbar, no Hand / Fists tools, no self-ragdoll,
	-- no PvP, no fall crack. Analytics: custom events "PunchTest_*" (RagdollService).
	-- false = the full ragdoll update (Stage 1): Hotbar + the Hand / Fists from ServerStorage.RagdollTools.
	Lite = true,
	LiteDummies = 8,
	-- self-ragdoll (button / R / pad B) + fall cracks work in Lite too
	LiteSelf = true,
	-- a limp fall of MinDrop+ studs pays Config.DiveReward(your tree, drop) x your cash boosts, like a dive.
	-- At most one paid fall per Cooldown s, and never the same fall a dive already paid.
	FallMoney = { On = true, Cooldown = 2, Mult = 1 },
	-- a dummy you hold (or let go of < Watch s ago) that crashes: a limb going >= MinSpeed that loses >=
	-- MinDelta studs/s in one frame = a SLAM there: damage = clamp((dv - 0.8 MinDelta) x Damage,
	-- MinDamage, MaxDamage) + a bruise. Swinging it into another dummy (torso >= SwatSpeed, within
	-- SwatRadius) = a SWAT: that one flies + takes SwatDamage.
	Impact = {
		MinSpeed = 35,
		MinDelta = 50,
		Damage = 0.3,
		MinDamage = 4,
		MaxDamage = 35,
		Strong = 110,
		Cooldown = 0.3,
		Watch = 4,
		SwatSpeed = 30,
		SwatRadius = 3.5,
		SwatCooldown = 0.6,
		SwatPush = 55,
		SwatUp = 22,
		SwatDamage = 16,
	},
	-- bruises: each hit adds to that limb (1 = full purple); it holds `Hold` s, then fades back over
	-- `Fade` s. Head = a face punch (= a knockdown)
	Bruise = {
		Punch = 0.34,
		Head = 0.6,
		Toy = 0.6,
		Hold = 8,
		Fade = 36,
		Red = Color3.fromRGB(200, 72, 82),
		Purple = Color3.fromRGB(104, 46, 140),
	},
	HeadKO = true, -- a punch in the face knocks a dummy down at once (body hits still need 3)
	HurtHold = 1.2, -- s: a hit dummy holds the hurt spot this long (after getting up: x1.5)
	-- the bat knocks ANY other player over, climbing ones too. Safe = s after a hit when they can't be hit
	-- again (so nobody gets stun-locked forever).
	BatPvP = { On = true, Push = 55, Up = 35, Safe = 6 },
	-- a knocked-down PLAYER is back up after PlayerDown s (not "when the body is still"), and gets up this
	-- much faster
	PlayerDown = 1.4,
	PlayerGetUpSpeed = 2.1,
	-- dummy health: every hit takes this much; at 0 it's DEAD (lies there, X eyes) until the dummies
	-- reset. Chopped limbs / heads never grow back: only a reset fixes them.
	Health = {
		Max = 100,
		Punch = 9,
		Face = 22,
		Toy = 18,
		Bat = 26,
		Axe = 34,
		Slingshot = 14,
		Bomb = 60,
		Rocket = 80,
		Blaster = 24,
	},
	-- one hotbar for everything: SellBar. The old coil bar + toy slots hide.
	UnifiedBar = true,
	LiteTapRange = 18, -- studs: tap a dummy this close and you walk up to it and punch
	LiteHintRange = 45, -- the "Tap me!" bubble shows over the nearest dummy this close, until your first punch
	Seconds = 2.5, -- on the ground this long, then you get up
	MaxSeconds = 20, -- never longer than this (a fall from space)
	SelfCooldown = 3,
	SelfOnlyOnTrees = false, -- true = self-ragdoll only while climbing / standing on a tree
	SelfPush = { Out = 26, Up = 22, Spin = 6 }, -- the jump off the trunk
	MaxFallSpeed = 170, -- studs/s: ragdolls fall no faster (no clipping into the ground, nicer to watch)
	MinDrop = 45, -- studs: smaller falls don't crack the ground
	MinImpactSpeed = 85, -- studs/s down at the moment of landing (a 45-stud free fall hits at ~130)
	MinAirTime = 0.5, -- seconds in the air (a bouncing ragdoll never counts)
	Crack = { Base = 2.5, PerStud = 0.02, Max = 14, Life = 5, Fade = 1.5 }, -- radius = Base + drop x PerStud
	Shockwave = { RadiusMult = 1.8, Out = 55, Up = 35 },
	PvPOffLockSeconds = 10, -- can't switch PvP off right after being hit
	-- how a body flops
	JointFriction = 1, -- x the per-joint table in RagdollService: heavier, less floaty limbs
	LimbFriction = 0.9,
	LimbBounce = 0, -- the body sticks to the ground instead of sliding / bouncing
	Punch = { Range = 7.5, Cone = 70, Push = 45, Up = 18, Cooldown = 0.45 }, -- (old, kept for the shockwave tags)
	-- the Fists (hotbar slot 2): a one-two combo; 3 quick hits knock a dummy down
	Fist = {
		Cooldown = 0.32,
		Range = 4.2,
		Reach = 3.0, -- hit sphere: `Reach` in front of you, `Range` wide
		Stun = 34,
		KnockAt = 80,
		StunDecay = 22, -- every hit adds Stun; at KnockAt they go down; -Decay per second
		Push = 30,
		Up = 14, -- a knockdown punch
		FlinchPush = 10, -- a normal hit: a step back
	},
	Hand = {
		Range = 40, -- how far you can grab
		Distance = 9,
		MinDistance = 5,
		MaxDistance = 22, -- the mouse wheel moves it
		Throw = 95,
		ThrowUp = 25,
		Force = 30000,
		Responsiveness = 28,
		MaxSpeed = 140,
	},
	-- animations (made with Studio's animation generator; each clip is long, we play a slice)
	Anims = {
		Punch = {
			Id = "rbxassetid://132507448481668",
			Right = { 1.66, 2.02 },
			Left = { 2.02, 2.42 },
			Guard = 0.8,
			Speed = 1.45,
		},
		GetUpBack = {
			Id = "rbxassetid://120676766646003",
			From = 1.2,
			To = 4.6,
			Speed = 1.7,
			Hips = Vector3.new(0, -2.8, 0.2),
			EndZ = -0.1,
		},
		GetUpFront = {
			Id = "rbxassetid://80681697692726",
			From = 1.6,
			To = 4.4,
			Speed = 1.6,
			Hips = Vector3.new(0, -2.6, -0.2),
			EndZ = 1.4,
		},
		Flinch = { Id = "rbxassetid://101060001237878", From = 1.0, To = 1.75, Speed = 1.5 },
		-- living dummies
		Wave = { Id = "rbxassetid://87794618801552", From = 0.3, To = 3.3, Speed = 1.2 },
		CPR = { Id = "rbxassetid://118330721956414", From = 0.6, To = 3.6, Speed = 1.2 },
		Cheer = { Id = "rbxassetid://84562493390041", From = 0.5, To = 3.0, Speed = 1.3 },
		Scared = { Id = "rbxassetid://111892526522875", From = 0.4, To = 2.2, Speed = 1.4 },
		Crawl = { Id = "rbxassetid://83021382438127" }, -- (a 2 s loop)
		Limp = { Id = "rbxassetid://125855219550108" }, -- (a 2.5 s loop, the left leg drags)
		Hop = { Id = "rbxassetid://96057738236295" }, -- (a 6 s loop: one leg chopped off, it hops)
	},
	-- sounds (free Creator Store audio; a list = pick one at random)
	Sfx = {
		PunchHit = { "rbxassetid://132504023010884", "rbxassetid://126895218143022", "rbxassetid://126976659766267" },
		Swing = { "rbxassetid://9120972444", "rbxassetid://9120972321" },
		Thud = { "rbxassetid://9113480917", "rbxassetid://9113480915", "rbxassetid://9113525391" },
		BigFall = { "rbxassetid://9113475819" },
		Coins = { "rbxassetid://135483737426662" }, -- a paid fall: the Sell coins sound
		Grunt = { "rbxassetid://9120417632" },
		Throw = { "rbxassetid://9120972323" },
	},
	Dummies = {
		Count = 6,
		DownSeconds = 4, -- a knocked-over dummy lies still this long (time to grab it)
		ResetEvery = 150,
		RingMin = 40,
		RingMax = 56, -- the stone plaza around the World Tree (studs from its centre)
		WalkSpeed = 7,
		BumpSpeed = 32, -- a player hitting a dummy at least this fast knocks it over
		Color = Color3.fromRGB(150, 152, 158),
	},
	-- hold the click / finger on a dummy this long = the yellow rope; let go = throw it by how fast you
	-- swung (x ThrowMult)
	HoldToGrab = 0.22,
	SwingThrow = { Mult = 1.15, Max = 150, Forward = 22, Up = 10 },
}

return Ragdoll
