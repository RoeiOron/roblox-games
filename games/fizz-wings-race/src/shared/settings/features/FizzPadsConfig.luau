--!strict
-- Fizz pads ("+N/step" pads) and the new roles of bottles and wings. Single source of these numbers.
--
-- Fizz per shake = Pad.Step x BottleMult^(bottleTier - 1) x Power(level) x Multiplier(rebirth, pets, passes, boosts) x ShakeZone
--   * the pad you STAND on / last stepped on sets the base (+1, +2, +4 ... +2.05K per shake)
--   * a bottle is a x1.5 jump per tier (+ its fuel, Config.Flight.Bottles) -- it no longer sets the base
--   * wings give glide (Config.Flight.Wings) and a Wins multiplier WingsMult^(wingsTier - 1) on every Wins payout
-- A pad unlocks when your lifetime Wins (profile.totalWinsEarned, never spent) reach Pad.Wins, so buying wings never locks a pad.

local FizzPadsConfig = {}

FizzPadsConfig.Tag = "FizzPad" -- every pad plate carries this tag + attribute PadIndex
FizzPadsConfig.StepSeconds = 0.25 -- the server checks who stands on a pad this often
FizzPadsConfig.Reach = 1.15 -- stand within (plate radius x Reach) horizontally and 8 studs above the plate
FizzPadsConfig.LockedToastSeconds = 4 -- same "locked" toast at most this often per pad

FizzPadsConfig.BottleMult = 1.5 -- UNUSED: BottleMults
-- Iceborn 75x)
FizzPadsConfig.BottleMults = { 1, 1.5, 2, 2.5, 3, 5, 7.5, 10, 15, 25, 50, 75 }
FizzPadsConfig.WingsMult = 1.5 -- UNUSED: see WingsWinsStep
FizzPadsConfig.WingsWinsStep = 0.5 -- Wins x (1 + 0.5 (tier - 1)): x1, x1.5... x6.5
-- event gear sits at the end of the lists: it counts as this tier (Pumpkin Spice = Fire Extinguisher, Bat Wings = Jet Wings)
FizzPadsConfig.EventBottleTier = { PumpkinSpice = 5 }
FizzPadsConfig.EventWingsTier = { Bat = 6 }
-- The 4 late drinks / wings sit after the event gear in the lists (indexes 10-13) but are tiers 9-12
-- for the multiplier
FizzPadsConfig.BottleTierById = { LavaSurge = 9, ToxicBrew = 10, GalaxyJug = 11, RoyalFizz = 12 }
FizzPadsConfig.WingsTierById = { Angel = 9, Crystal = 10, Phoenix = 11, Galaxy = 12, Vampire = 9 } -- Vampire: the R$249 limited wings

-- Step = Fizz per shake the pad gives; Wins = lifetime Wins needed (0 = free)
FizzPadsConfig.Pads = {
	-- Round steps and Wins, close to the old doubling series Robux = Developer Product price
	-- (Products.FizzPad<i>), ProductId = its Creator Hub id (0 = not created yet: the pad says COMING
	-- SOON)
	{ Step = 1, Wins = 0 },
	{ Step = 2, Wins = 100, Robux = 19, ProductId = 3723248316 },
	{ Step = 4, Wins = 500, Robux = 39, ProductId = 3723248342 },
	{ Step = 8, Wins = 2_000, Robux = 79, ProductId = 3723248370 },
	{ Step = 16, Wins = 10_000, Robux = 99, ProductId = 3723248394 },
	{ Step = 32, Wins = 25_000, Robux = 179, ProductId = 3723248427 },
	{ Step = 64, Wins = 50_000, Robux = 299, ProductId = 3723248442 },
	{ Step = 256, Wins = 200_000, Robux = 699, ProductId = 3723248475 },
	{ Step = 512, Wins = 2_500_000, Robux = 999, ProductId = 3723248504 },
	{ Step = 1_024, Wins = 10_000_000, Robux = 1_499, ProductId = 3723248527 },
	{ Step = 2_048, Wins = 50_000_000, Robux = 2_499, ProductId = 3723248554 },
}

-- stand layout (lobby-local studs, built by tools/FizzPadsBuilder): three steps, pads per step
FizzPadsConfig.Stand = {
	Rows = { { 1, 2, 3, 4 }, { 5, 6, 7, 8 }, { 9, 10, 11 } },
	Colors = { -- step floor colours (tan, purple, maroon) and the orange trim
		Floor = { Color3.fromRGB(235, 205, 130), Color3.fromRGB(110, 80, 160), Color3.fromRGB(130, 40, 70) },
		Trim = Color3.fromRGB(214, 120, 70),
		Rim = Color3.fromRGB(245, 240, 225),
		Unlocked = Color3.fromRGB(80, 235, 60),
		Equipped = Color3.fromRGB(255, 240, 0),
		Locked = Color3.fromRGB(225, 40, 40),
	},
	PadRadius = { 4.2, 4.6, 5.0 }, -- plate radius per step row
	PadSpacing = { 14, 14, 14 },
	StepDepth = 16,
	StepHeight = 1.2,
	RowPitch = { 0, 12, 30 }, -- degrees: row 1 flat, row 2 a bit off the ground, row 3 about 30 degrees
	RowYaw = { 0, 0, 0 }, -- degrees: every row turns a bit more towards the middle of the map (+X)
}

FizzPadsConfig.Ui = {
	Step = "+{step} Fizz",
	Unlocked = "Unlocked",
	Equipped = "Equipped",
	Locked = "Requires {wins} Wins",
	EquipToast = "✅ +{step} Fizz pad equipped",
	LockedToast = "🔒 This pad needs {wins} Wins (or buy it now!)",
	BottleInfo = "x{mult} Fizz per shake", -- bottles only multiply; the fuel comes from the Fizz level
	WingsInfo = "Glide {glide} · x{mult} Wins",
	LabelDistance = 260, -- the label is sized in studs (LabelStuds) so it shrinks with distance and never overlaps its neighbour
	LabelStuds = Vector2.new(9, 6), -- billboard size in studs (pads are 14 studs apart; 11 x 7.5 overlapped the row behind), like TrainingConfig's 13 x 6.8
}

-- Level = Fizz bar progress: level = floor(LevelCount x Fizz / FizzCap), 0 after every rebirth; Power
-- = 1 + Config.Level.PowerPerLevel x level: a SMALL first level cap that every rebirth raises by ~10,
-- reaching the cap = the rebirth, the rebirth multiplier is additive (x2, x3, x4...), the Fizz for a
-- level is fixed for everybody.
FizzPadsConfig.LevelCount = 20 -- max level at 0 rebirths
FizzPadsConfig.LevelGrowth = 1.054 -- level 1 = 10, L5 24, L10 75, L20 870, L30 8.1K, L50 750K
FizzPadsConfig.FirstLevelCost = 10 -- Fizz for level 0 -> 1 (Formulas.LevelStart)
-- the level cost is now a POWER curve, not geometric: cost(L) = FirstLevelCost x L ^ LevelPower (x the
-- first-level ease below): 10, 23, 37, 69 (L5), 158 (L10), 364 (L20), 592 (L30), 1.1K (L50).
-- Why: with the additive rebirth multiplier (1 + 0.5 r) a geometric curve makes every bar ~9x the last; a power curve grows the bar
-- polynomially (r0 3.5K, r1 8.4K, r5 53K, r10 172K, r20 650K) so a bar takes ~1.6x / 4.3x / 8x the r0 shakes at r1 / r5 / r10 before
-- any purchase, and every x2 you buy (pads, gyms, pets, bottles, passes) halves it.
FizzPadsConfig.LevelPower = 1.2
-- the first levels are cheaper, fading out: cost(L) = c x g^(L-1) x (1 - EaseDiscount x
-- EaseDecay^(L-1)) level 1 = 3, L2 5, L3 7, L4 11, L5 15, L6 20, L7 27, L8 36, L9 47, L10 62, L12 98
-- (then the normal 25%); the 20-level bar only drops ~2%
FizzPadsConfig.EaseDiscount = 0.75
FizzPadsConfig.EaseDecay = 0.85
FizzPadsConfig.LevelsPerRebirth = 12 -- -- every rebirth raises the level limit by this much
-- No decoration (event pumpkins, jack-o'-lanterns...) inside these ground boxes: the training block
-- and the number stand
FizzPadsConfig.KeepOut = {
	{ Center = Vector3.new(-2882, 0, 808), Half = Vector3.new(54, 0, 46) }, -- training block, left of the spawn
	{ Center = Vector3.new(-2720, 0, 784), Half = Vector3.new(36, 0, 36) }, -- number / upgrade pads
}
FizzPadsConfig.MinFizzPerLevel = 3 -- Every level costs at least this much Fizz
FizzPadsConfig.LevelCurve = 0.25 -- -- level = floor(LevelCount x (Fizz / Cap) ^ LevelCurve): the first levels come fast after every rebirth (1 percent of the bar = level 10)

-- The higher pads sparkle. Pads from MinPad up get an emitter on the plate; Rate per second grows with
-- the pad index.
FizzPadsConfig.Fx = {
	MinPad = 8,
	RateBase = 6, -- Rate = RateBase + RatePerPad x (index - MinPad)
	RatePerPad = 3,
	Lifetime = NumberRange.new(1.4, 2.4),
	RiseSpeed = NumberRange.new(2, 4.5),
	Size = 1.0,
	-- Every plate gets a dark base and a glowing neon ring (hue runs along the pad index), under the white
	-- rim
	Ring = { Extra = 1.5, Height = 0.3, BaseExtra = 2.6, BaseHeight = 0.4, Hue0 = 0.5, HueStep = 0.045, Sat = 0.55 },
}

return FizzPadsConfig
