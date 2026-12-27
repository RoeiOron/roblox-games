--!strict
-- Shaking a bottle: Fizz per shake, levels and fuel.

local Shaking = {}

-- Shaking, level, power
Shaking.Shake = {
	MaxPerSecond = 8, -- server cap for manual shakes
	AutoPerSecond = 3, -- free AUTO toggle
	FastAutoPerSecond = 6, -- with FastAuto pass
	XpPerShake = 1,
	ShakeZoneXpPerShake = 2,
	ShakeZoneFizzMult = 1.5,
	PopupsPerSecond = 12,
	PadTolerance = 1, -- studs around a launch pad footprint that still count as "on the pad" (no shaking)
	PadHeight = 8, -- studs above a launch pad's top that still count as "on the pad"
	TelemetryFlushSeconds = 30, -- Fizz earned by shaking is reported to TelemetryService in batches
	TapMaxMove = 14, -- touch: max finger travel (pixels) for a tap to count as a shake
	TapMaxSeconds = 0.35, -- touch: max press time for a tap to count as a shake
}

Shaking.Level = {
	XpBase = 5, -- xpToNext(L) = floor(XpBase * L ^ XpExponent)
	XpExponent = 1.5,
	PowerPerLevel = 0.2, -- Power = 1 + PowerPerLevel * (L - 1)
	-- the shake POWER comes from your rebirths only, Power(r) = 1 + PowerPerRebirth x r. It no longer
	-- grows while you fill the bar (that fed itself: more Fizz -> more power -> more Fizz, a new player
	-- hit level 100 in 49 shakes); now a new player needs ~300 shakes for level 100.
	PowerPerRebirth = 0, -- 0 = Power x1: the rebirth part of the gain is Formulas.RebirthMult only
}

-- FIZZ FUEL: your flight fuel (course flights + the free-fly tank) comes from your Fizz LEVEL, not
-- from the bottle. Fuel(L) = min(Max, Base x Growth ^ L) seconds. The level starts at 0 after every
-- rebirth, so the fuel does too; later rebirths have more levels on the bar
-- (FizzPadsConfig.LevelsPerRebirth) so a full bar reaches more fuel. Old bottle fuel 3 / 9 / 22 s =
-- level 74 / 274 / 437.
Shaking.FizzFuel = { Base = 2, Growth = 1.0086, Max = 60 } -- full bar: r0 2.4 s, r6 4 s, r14 7.9 s, r26 22 s, r40+ 60 s

return Shaking
