--!strict
-- How flying works: speed, steering, wings, rings, finish and the server checks.

local StoneCaves = require(script.Parent.Parent.worlds.StoneCaves)
local SandstoneCanyons = require(script.Parent.Parent.worlds.SandstoneCanyons)
local GiantToyRoom = require(script.Parent.Parent.worlds.GiantToyRoom)
local TestCourse = require(script.Parent.Parent.worlds.TestCourse)
local FlightGear = require(script.Parent.FlightGear)
local FlightScreens = require(script.Parent.FlightScreens)
local WorldHubs = require(script.Parent.Parent.worlds.WorldHubs)
local LobbyMap = require(script.Parent.Parent.worlds.LobbyMap)
local PortalLineMap = require(script.Parent.Parent.worlds.PortalLineMap)
local TunnelLobby = require(script.Parent.Parent.worlds.TunnelLobby)
local SkyMeadow = require(script.Parent.Parent.worlds.SkyMeadow)

local Flight = {}

Flight.Flight = {
	-- Flight model (client, FlightController) = HYBRID: speed s runs along the nose.
	--   Cruise: in level flight / dives the engine pulls s toward your Custom Speed (cap):  + Cruise.Gain * (cap - s)
	--     The engine fades out as the nose rises: x clamp(1 - pitchUp / Cruise.ClimbLimit, 0, 1) -> steep climbs are
	--     ballistic and need BOOST (fuel), held too long you stall.
	--   Climbs cost speed, dives add it:  - Gravity * sin(pitch). Above the cap the extra speed fades: Cruise.OverCapDecay / s.
	--   Wings: without BOOST you sink s * Cruise.SinkFactor / GlideRatio studs/s (GlideRatio studs forward per stud down x 1/SinkFactor).
	--   Turning bleeds speed: - TurnDrag * |turn| * TurnBleed. BOOST: + Thrust and the cap rises to cap x BoostCapMult.
	--   Hard ceiling: MAX x HardCapMult. MAX = Formulas.FlightMaxSpeed(wings MaxSpeed, Fizz).
	-- (Gravity / DragRefSpeed / OverMaxDrag below are kept for the stall + ceiling maths.)
	Gravity = 60, -- studs/s^2 (flight only; Workspace.Gravity is untouched)
	DragRefSpeed = 80,
	TurnDrag = 0.35,
	OverMaxDrag = 3, -- above MaxSpeed: speed -= (speed - MaxSpeed) * OverMaxDrag * dt
	MinSpeed = 8,
	PitchRate = 85, -- deg/s at full stick
	PitchMin = -70,
	PitchMax = 45,
	AutoLevelPitch = -4, -- with no pitch input the nose eases back to this (deg) ...
	AutoLevelRate = 40, -- ... at this rate (deg/s)
	StallDropRate = 75, -- deg/s nose drop at 0 speed (scales with how far below StallSpeed)
	StallSteer = 0.4, -- steering authority while stalled
	BankAngle = 55, -- body roll at full turn (deg, visual)
	TurnSpeedFloor = 0.45, -- turn rate x clamp(speed / StallSpeed, TurnSpeedFloor, 1)
	TakeoffPitch = 18, -- deg, nose up at launch
	TakeoffLift = 3, -- studs above the pad stand point at launch
	-- Takeoff speed = BaseTakeoff * bottle LaunchPower * Formulas.ChargeMult(charge) * PressureFactor(Fizz)
	-- PressureFactor = min(PressureMax, 1 + PressurePerLog10 * log10(1 + Fizz))
	BaseTakeoff = 85,
	PressurePerLog10 = 0, -- fuel-only progression: no speed from Fizz
	PressureMax = 1,
	-- Collisions (client spherecast along the move every frame)
	HitRadius = 2,
	GroundNormalY = 0.7, -- hit normal.Y above this = ground, else wall (bonk)
	LandMaxSpeed = 60, -- ground touch at or below this speed ...
	LandMaxDescent = 28, -- ... and at most this steep (deg) = soft landing, otherwise crash
	BoundsHalfWidth = 150, -- |R| beyond this = out of bounds
	KillY = -22, -- below this = splash
	-- Breakable lego buildings (client only)
	BreakSlow = 0.3, -- speed x (1 - BreakSlow) on smashing through
	BreakRadius = 9, -- bricks within this of the hit point fly off
	BreakRestoreSeconds = 8,
	DebrisSeconds = 4,
	DebrisSpeed = NumberRange.new(20, 55),
	MaxDebris = 160,
	BreakIgnoreSeconds = 0.35, -- after a smash the same building can't stop you again for this long
	-- Fuel / boost rings
	BoostRingFuel = 1.5, -- seconds added (capped at the bottle's FuelSeconds, never below BoostRingFuel)
	-- REFUEL RINGS: a course's RefuelRings { R, Y, D } fill the tank to full when you fly through (once
	-- per flight); green, a bit bigger than a boost ring. L4-L9 have one at ~55 % of the level.
	RefuelRing = { Radius = 9, Color = Color3.fromRGB(80, 230, 110) },

	Cruise = {
		Gain = 1.2, -- 1/s: how hard the engine pulls the speed back to the cap
		ClimbLimit = 25, -- deg: the engine gives nothing at this nose-up angle or steeper
		OverCapDecay = 0.6, -- 1/s: dive / takeoff speed above the cap fades this fast
		SinkFactor = 0.5,
		TurnBleed = 20, -- studs/s^2 at full turn (x TurnDrag)
		BoostCapMult = 1.35,
		HardCapMult = 1.3,
	},
	-- HONEST flight in world levels (courses with a World): the Cruise engine above is OFF there.
	-- Energy comes only from diving (Gravity x sin(dive)) and the soda (bottle Thrust while BOOST burns
	-- fuel); the wings set the losses
	--   drag = Gravity x cos(pitch) x Drag x (speed / RefSpeed) / GlideRatio   speed lost per second, proportional to speed: every stud
	--          flown costs the same speed, so a level's length is paid with height (diving), takeoff speed and soda; on a descent
	--          the wings settle at a glide speed of slope x RefSpeed x GlideRatio / Drag (better wings glide faster and further)
	--   sink = speed x Sink / GlideRatio                      studs/s down while not boosting
	--   below StallSpeed you drop: sink += StallFall x (1 - speed / StallSpeed)
	-- So weak wings bleed speed and sink fast, a small bottle runs dry: you physically come up short (the +1 "fail until you
	-- upgrade"). Course.Air = { Drag, Sink, StallFall } overrides a level (tuned with the autopilot grid). The Test course
	-- and the old tunnels keep the Cruise model.
	LevelAir = { Enabled = true, Drag = 1, Sink = 0.5, StallFall = 45, RefSpeed = 80 },
	PilotCruise = 80, -- Studio autopilot: also boosts below this speed, like a player (0 = only to climb / not to stall)
	-- FlightEvent is rate limited (RateLimits.FlightEvent per second, one shared bucket): fast boost tapping used to send a "Fuel"
	-- report per toggle, empty the bucket and the server then dropped the Checkpoint / Finish reports (the flyer hung at the gate)
	FuelReportSeconds = 0.2, -- client: at most one fuel / boost report per this many seconds (the latest state is sent after)
	FinishRetrySeconds = 0.4, -- client: re-send the Finish report this often while no answer came (still near the gate) ...
	FinishRetries = 2, -- ... this many times (the server ignores a Finish once the flight is over)
	-- MAX speed = wings MaxSpeed x min(Max, 1 + PerLog10 * log10(1 + Fizz)) (Formulas.FlightMaxSpeed): shaking raises it
	MaxPressure = { PerLog10 = 0, Max = 1 }, -- fuel-only: MAX speed is the same for every wing and Fizz
	-- Custom Speed: the player caps their own flight speed at 1-100% of MAX (Formulas.FlightMaxSpeed).
	-- Saved in profile.flight.speedPct (default 100). The cap never goes below StallSpeed x StallMargin
	-- (you'd just fall).
	CustomSpeed = {
		Enabled = false, -- fuel-only progression: no speed setting (the box is hidden, the cap is always MAX)
		DefaultPercent = 100,
		MinPercent = 1,
		StepPercent = 5, -- the - / + buttons
		StallMargin = 1.15,
		Label = "Custom Speed",
		MaxLabel = "· MAX {max}",
		SendDelay = 0.4, -- seconds after the last click before the value is saved
	},
	-- Fizz while flying: every IntervalSeconds in the air adds PerSecond x Power x Multiplier Fizz (=
	-- Formulas.FizzPerShake with a +1 bottle, no Shake Zone), up to the Fizz cap, with "+N Fizz" popups.
	AirFizz = {
		PerSecond = 1,
		IntervalSeconds = 1,
	},

	Bottles = FlightGear.flightBottles,
	Wings = FlightGear.flightWings,
	-- UNUSED since the Wings install (kept for the backups): the old placeholder block wings. The wings are now the
	-- WingForge models (server/bottles/WingForge -> ReplicatedStorage.WingModels.<Wings Id>).
	WingModels = {
		Cardboard = { Main = Color3.fromRGB(196, 150, 96), Trim = Color3.fromRGB(150, 108, 64), Span = 4, Panels = 2 },
		Feather = { Main = Color3.fromRGB(245, 248, 255), Trim = Color3.fromRGB(120, 190, 255), Span = 6, Panels = 3 },
		Dragon = { Main = Color3.fromRGB(150, 40, 60), Trim = Color3.fromRGB(60, 20, 40), Span = 8, Panels = 4 },
	},
	WingMount = CFrame.new(0, 0.3, 0.75), -- UNUSED (old placeholder wings); poses now come from WingForge.PoseC0
	-- In flight the bottle is hugged under the body (FlightService, replicated): welded to the torso, cap toward the feet,
	-- both arms wrapped round it. It starts inflated (InflateFull at a full tank) and shrinks with the fuel (10% steps);
	-- the cap sprays pressure (light while cruising, strong while boosting).
	Hug = {
		BottleC0 = CFrame.new(0, -0.3, -1.25) * CFrame.Angles(math.pi, 0, 0), -- torso -> bottle Handle
		ArmRight = CFrame.Angles(math.rad(80), 0, math.rad(35)), -- extra shoulder rotation (C0 x this)
		ArmLeft = CFrame.Angles(math.rad(80), 0, math.rad(-35)),
		InflateFull = 1.35, -- bottle scale at a full tank (1 = empty)
		SprayTexture = "rbxasset://textures/particles/smoke_main.dds",
		SprayColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 215, 255)),
		-- A much bigger spray + a second emitter of foam sparkles while boosting
		SprayCruiseRate = 20,
		SprayBoostRate = 200,
		SpraySpeed = NumberRange.new(16, 34),
		SprayLifetime = NumberRange.new(0.45, 0.9),
		SpraySize = 2.2,
		FoamTexture = "rbxasset://textures/particles/sparkles_main.dds",
		FoamColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 230, 255)),
		FoamCruiseRate = 0,
		FoamBoostRate = 70,
		FoamSpeed = NumberRange.new(8, 22),
		FoamLifetime = NumberRange.new(0.5, 1.1),
		FoamSize = 1.4,
		FoamSpread = 35, -- deg: the foam fans out wider than the spray
	},
	WingTilt = 25, -- deg the spread wings roll (around the torso's Y axis) with the turn (client, local only)
	-- WingForge wings: FlightService welds them Folded (walking) and sets FlightWings.Spread in flight; every client eases
	-- the weld C0 between the Folded and Spread poses (weld attributes FoldedC0 / SpreadC0).
	WingAnim = {
		SpreadSeconds = 0.25, -- Folded <-> Spread
		StallLift = 18, -- deg the wing tips lift while stalled (local player)
		FlapAngle = 8, -- deg of the flap while boosting
		FlapRate = 22, -- rad/s of the flap
	},
	-- Trail between each wing's Tip and Mid attachments, colours from the model's TrailColorA / TrailColorB, on only in flight
	WingTrail = {
		Lifetime = 0.4,
		LightEmission = 0.4,
		Transparency = 0.25, -- start (fades to 1)
		MinLength = 0.05,
	},

	Rewards = {
		-- Level clear: Wins = Course.Wins x MedalFactor x Wins multipliers (passes / boosts). The card offers 3x (Config.Products.WinsTriple).
		FinishWins = 20, -- a course without its own Wins
		MedalFactor = { Gold = 2, Silver = 1.5, Bronze = 1.2 },
		-- Rings give FIZZ (no more feathers): RingShakes x your Fizz per shake (bottle x Power x Multiplier) for every ring ...
		RingShakes = 2, -- ECONOMY: flying pays Wins; Fizz comes from shaking (a run of ~25 rings = ~45 shakes of Fizz)
		ComboEvery = 5, -- ... and every 5 rings in a row (no ring missed in between) ...
		ComboShakes = 5, -- ... this many shakes' worth on top
		-- UNUSED since the economy step (feathers retired); kept for the old backups and /feathers
		FeathersPerRing = 1,
		ComboFeathers = 3,
		MedalWins = { Gold = 30, Silver = 15, Bronze = 5 },
	},

	-- Server checks + flow
	Server = {
		SampleSeconds = 0.25, -- HumanoidRootPart speed sampling
		SpeedSlack = 1.35, -- allowed speed = wings MaxSpeed * SpeedSlack + SpeedExtra
		SpeedExtra = 30,
		StrikesToEnd = 3, -- too-fast samples in a row before the flight is cancelled (no rewards)
		RestartGraceSeconds = 0.6, -- no speed check right after a restart / launch
		RingTolerance = 8, -- studs added to a ring radius for the HumanoidRootPart distance check
		LatencySeconds = 0.35, -- + last speed x this
		GateTolerance = 10, -- studs around a checkpoint / finish opening
		MaxFlightSeconds = 240,
		ReturnDelaySeconds = 4, -- result card -> back to the hub
		FinishReturnSeconds = 10, -- a level CLEAR keeps its card this long (time to pick 3x WINS), then back to the hub
		RagdollSeconds = 1.6,
		TeleportCheckSeconds = 0.2,
		GhostMaxSamples = 1500,
		GhostHz = 10,
	},
	-- The end of every world level is TWO gates side by side (Formulas.EndGates splits course.Finish in halves):
	-- LEFT = free (+ the clear's Trophies), RIGHT = 3x (also prompts the WinsTriple product, R$84, which pays 2x more on top).
	-- Flying through either one clears the level, pays and sends you back to the tier hub (course.ReturnTo) after ReturnSeconds.
	-- Built by tools/LevelGates (replaces the old single finish band / hoop).
	-- Checkpoints inside the levels: OFF. The finish needs no checkpoint and a retry (button / R / the
	-- fail card) puts you back on the level's launch pad (RetryFromPad) to launch again. The
	-- course.Checkpoints tables stay (the Studio autopilot uses them as guide points);
	-- Formulas.Checkpoints(course) is {} while this is false. FinishPlatforms.Build moves the old bands
	-- away.
	UseCheckpoints = false,
	RetryFromPad = true,
	-- Fly-through end gates: OFF since the finish platform (below) replaced them. The finish is
	-- one line again (course.Finish); LevelGates.luau / Formulas.EndGates stay for the backups.
	EndGates = {
		Enabled = false,
		Divider = 4, -- width of the decorative pillar between the two openings (the two halves touch: no dead zone)
		ReturnSeconds = 3,
		Free = { Text = "🏆 +{wins} TROPHIES", Sub = "FREE", Color = Color3.fromRGB(90, 230, 110) },
		Triple = { Text = "🏆 3x TROPHIES", Sub = "R$84", Color = Color3.fromRGB(255, 200, 40) },
	},
	-- FINISH PLATFORM: every world level ends in ONE big portal across the cave (the finish line). Flying
	-- through it (all checkpoints) ends the flight: the Wins are paid, you drop onto a landing deck right
	-- behind it, standing (wings folded, no soda / space-wings: launchState stays "flight"), and choose by
	-- stepping on one of TWO PLATFORMS: LEFT green "+N · FREE" (step on it = leave) and RIGHT gold "
	-- +3N · 3x · R$84" (step on it = Config.Products.WinsTriple prompt; bought = leave, +2x the clear's
	-- Wins; cancel = stay). Leaving always goes to the tier hub (course.ReturnTo), never back into the
	-- course. An invisible wall behind the deck, railings and the server's box check keep you there; no
	-- choice after ChooseSeconds = FREE. Geometry (course-local R, Y, D from course.Finish):
	-- Formulas.FinishPlatform. Built by tools/FinishPlatforms. (No signs on the deck: the
	-- numbers are on the platforms.)
	FinishPlatform = {
		Enabled = true,
		Ahead = 8, -- the deck starts (and the invisible wall stands) this far past the portal; caves have 53-87 studs there
		Depth = 38, -- deck length along the course
		MaxWidth = 64,
		Margin = 10, -- deck width = min(MaxWidth, Finish.Width - 2 x Margin)
		Lift = 5, -- deck top above the finish ground (course.Finish.Y): the cave floor there is within ±4 studs of it
		LandAt = 9, -- you drop in this far onto the deck, facing the two platforms ...
		LandDrop = 5, -- ... from this high above it
		PadAt = 25, -- the platforms' centre D from the deck entrance (R = ∓ deck width / 4)
		PadSize = 16, -- each platform is PadSize x PadSize ...
		PadHeight = 1.2, -- ... and this tall above the deck
		PadTop = 8, -- standing on a platform = within its square and up to this high above the deck
		TriplePromptCooldown = 3, -- seconds before stepping on the gold platform again prompts again
		PromptGraceSeconds = 15, -- the automatic FREE waits this long after a prompt
		ChooseSeconds = 180, -- no choice after this = FREE
		WarnSeconds = 10, -- "FREE in 10 s" toast this long before
		CheckSeconds = 0.1, -- server check of the players on a deck
		LeaveMargin = 6, -- further than this outside the deck box (walked / jumped off) = put back on the deck
		WallHeight = 70, -- the invisible wall behind you, above the finish ground ...
		WallWidth = 150, -- ... and this wide (closes the cave; L9's toy room too)
		RailHeight = 3,
		CardSeconds = 4, -- the clear card hides itself after this (the platforms are the choice)
		Portal = { -- the finish portal: an oval rim of Lego blocks + a glowing see-through field (no collision, never in a ray)
			Segments = 28,
			Rim = Color3.fromRGB(170, 80, 255),
			RimAlt = Color3.fromRGB(255, 255, 255),
			Field = Color3.fromRGB(255, 130, 210), -- pinkish see-through sheet across the whole cave
			FieldTransparency = 0.6,
			Text = "🏁 FINISH",
		},
		-- the two trophy pads: NEON, title floating mid-air above each: yellow "+N Wins" / purple "(3X WINS)"
		-- + "+3N Wins"
		Free = { Color = Color3.fromRGB(255, 226, 30), TextColor = Color3.fromRGB(255, 232, 40) },
		Triple = { Color = Color3.fromRGB(170, 60, 255), TextColor = Color3.fromRGB(196, 110, 255), Sub = "(3X WINS)" },
		EndWall = { Width = 150, Height = 80, Color = Color3.fromRGB(44, 52, 104) }, -- the plain wall behind the pads (no pillar)
		DeckColor = Color3.fromRGB(255, 246, 225), -- LegoKit Cream
		EdgeColor = Color3.fromRGB(255, 205, 50), -- LegoKit Gold
		RailColor = Color3.fromRGB(255, 255, 255),
	},

	-- Client feel
	Camera = {
		Distance = 17,
		Height = 5.5,
		LookAhead = 24,
		FollowSharpness = 9, -- 1 - exp(-k dt) lerp
		RollFollow = 0.25, -- camera rolls this much of the body bank
		FovMin = 70,
		FovMax = 100, -- at the wings' MaxSpeed
		ShakeBoost = 0.08,
	},
	-- the old 2D white screen lines: OFF -> WindFx below
	SpeedLines = { Enabled = false, Count = 22, StartFraction = 0.45, MaxTransparencyDrop = 0.6, Thickness = 3 },
	-- WIND FX: real 3D wind streaks rushing past the camera while flying (client only): an invisible
	-- emitter plane Ahead studs in front of the camera blows long thin streaks (stretched along their way)
	-- and a few soft motes toward you, faster and denser the faster you fly (k = (speed / MAX -
	-- StartFraction) / (1 - StartFraction), boosting >= BoostK). Half on "Reduce effects".
	WindFx = {
		Enabled = true,
		Ahead = 60, -- studs in front of the camera
		Area = Vector2.new(90, 56), -- emitter plane (wide: most streaks pass beside the screen centre)
		StartFraction = 0.3,
		BoostK = 0.6,
		StreakRate = 160, -- at k = 1
		StreakSize = 0.22,
		StreakSquash = 5,
		StreakColor = Color3.fromRGB(235, 248, 255),
		StreakTransparency = 0.35,
		SpeedFactor = 1.6, -- streak speed = flight speed x this (+ 40)
		MoteRate = 30,
		MoteSize = 0.6,
		MoteColor = Color3.fromRGB(200, 235, 255),
	},
	Exhaust = {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(140, 210, 255)),
		Rate = 60,
		Speed = NumberRange.new(14, 24),
		Lifetime = NumberRange.new(0.25, 0.5),
		Size = 1.4,
	},
	Ghost = { Color = Color3.fromRGB(150, 220, 255), Transparency = 0.55 },
	Input = {
		MouseSteer = false, -- OFF. true = move the mouse away from the screen centre to steer (WASD takes over while pressed)
		MouseDeadZone = 0.06, -- fraction of the screen height
		MouseFullAt = 0.3,
		InvertPitch = false, -- false: W / stick up = nose up
		BoostKeys = { Enum.KeyCode.Space, Enum.KeyCode.ButtonR2, Enum.KeyCode.LeftControl, Enum.KeyCode.RightControl }, -- Ctrl = gas
		RestartKeys = { Enum.KeyCode.R, Enum.KeyCode.ButtonY },
	},
	Ui = FlightScreens.flightUi,
	Sounds = {
		Wind = "Wind",
		Boost = "Boost",
		Ring = "Ring",
		BoostRing = "BoostRing",
		Smash = "Explode",
		Crash = "Land",
	},

	-- Tunnel courses (Courses.<Id>.Path): wall scrapes, out-of-tube check, camera
	Tunnel = {
		ScrapeMaxApproach = 0.45, -- hitting the wall with less than this share of your speed into it = slide along it, not bonk
		ScrapeSlow = 0.08, -- speed lost per scrape
		ScrapeCooldown = 0.15, -- seconds between scrape slow-downs
		ScrapePush = 0.15, -- studs pushed off the wall
		OutMargin = 8, -- further than tube radius + this from the centre line = "Out"
		CameraPad = 1.5, -- camera stays this far in front of a wall
		CaveOut = 1.7, -- caves: (R / W)^2 + (Y / H)^2 above this^2 = "Out" (W, H = the cave's half size there)
		RoomMargin = 12, -- rooms: this far outside the room box = "Out"
	},
	-- Natural caves: world-aligned voxel rock (Cell studs) around a path whose half width W / half height
	-- H follow Cave.Size keyframes { D, W, H }; noise roughens the walls, the floor is flat at -Floor x H,
	-- Open = { { From, To } } opens the roof into a canyon. Stream = floor stripe half width.
	Caves = require(script.Parent.Parent.features.CavesConfig), -- (in its own module: Config hit Studio's 200,000-character Source limit)
	-- Worlds: a lobby door -> diving board -> portal -> you fall into the world's themed cave, open your
	-- wings (Space) and glide to the start platform of your level (1 / 2 / 3; locked ones are caged). Each
	-- level starts from its platform's flight pad and leaves the cave through its own mouth. After a level
	-- you fall in again (Arrive).
	Vent = {
		Color = Color3.fromRGB(150, 225, 255),
		Label = "💨 AIR BOOSTER",
		Rise = 30, -- Rise = how fast the lift builds (1/s)
		-- Air streaks (stretched along their way up), soft rising puffs, a brighter column
		Streaks = { Rate = 70, Size = 1.1, Squash = 3, Transparency = 0.25, LifetimeOfRise = 1 }, -- lifetime = column height / speed
		Puffs = { Rate = 14, Size = 4, Transparency = 0.55, Speed = 0.45 }, -- Speed x the lift
		ColumnTransparency = 0.55,
		Light = { Brightness = 2, Range = 30 },
		-- The pad glows cyan (a pale neon disc rendered as a white hole) under a dark metal rim
		-- and grate
		PadColor = Color3.fromRGB(40, 120, 150),
		Grate = { Rim = 3, Height = 2.4, Bars = 5, Bar = 1.6, Metal = Color3.fromRGB(58, 62, 76) },
	},
	Worlds = WorldHubs.worldHubs,
	Lobby = LobbyMap.lobbyMap,
	-- Plaza arrival from the lobby's Launch Lane gate (the old spawn point)
	FarmArrive = CFrame.lookAt(Vector3.new(0, 3, -15), Vector3.new(0, 3, 40)),

	PortalLine = PortalLineMap.portalLine,

	-- tools/LevelDecor changes the built levels in place (safe to re-run).
	-- Landmarks: one big themed piece per level in its widest chamber of the middle half, on the floor at
	-- Side x 0.42 x the half width (the side away from the rings there), decoration only (no collision).
	LevelDecor = require(script.Parent.Parent.features.LooksConfig), -- (own module: Config is near the 200,000-character Source limit)

	Tunnels = TunnelLobby.tunnelLobby,

	Meadow = SkyMeadow.skyMeadow,

	TeleportTag = "FlightTeleporter", -- plaza pad that takes you to a course start
	HubReturn = CFrame.lookAt(Vector3.new(-100, 3, -40), Vector3.new(-80, 3, -40)), -- after a flight

	Courses = {
		Test = TestCourse.testCourse,
		L1 = StoneCaves.level1,
		L2 = StoneCaves.level2,
		L3 = StoneCaves.level3,
		L4 = SandstoneCanyons.level4,
		L5 = SandstoneCanyons.level5,
		L6 = SandstoneCanyons.level6,
		L7 = GiantToyRoom.level7,
		L8 = GiantToyRoom.level8,
		L9 = GiantToyRoom.level9,
	},
	StartCourse = "Test",
}

return Flight
