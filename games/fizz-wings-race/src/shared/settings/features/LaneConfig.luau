--!strict
-- Launch lane air minigame: steer left/right while flying, grab coins (small soda icon = Fizz) and
-- multiplier rings. Coins and rings are made per launch for that player only (server decides, the
-- client only draws). Numbers live here. Coin Fizz = coins collected x CoinShakes x
-- Formulas.FizzPerShake (so it scales with the player's power) and obeys the Fizz cap. Ring bonus =
-- extra launch Wins: wins x (Mult - 1) for every ring flown through (additive: x2 + x3 = x4 in total).
return {
	Enabled = true,
	AirTimeMult = 3, -- the lane flight lasts this much longer than Formulas.FlightDuration (same distance, floatier: more time to steer and grab coins)
	LaneHalf = 54, -- studs from the lane centre line the player may steer to (the lane is 120 wide today)
	SteerSpeed = 95, -- studs per second sideways at full steer
	CoinCount = 16,
	CoinShakes = 5, -- one coin is worth this many shakes of Fizz. Soft launch: a lane run should give 1.5-2x the Fizz of AUTO-shaking (3/s) for the same time.
	-- Cycle ~ ChargeSecondsToMax 2 + FlightDuration(zone) x AirTimeMult 3 + ReturnDelaySeconds 2.5 + PadCooldown 1 = ~10-15 s (zone 1-8) = 30-45 auto shakes;
	-- a run = coins x CoinShakes = 16 x 5 = 80 shakes at all coins, ~60 at 3/4 of them = 1.4-2.7x. (Fast Auto 6/s is double the shaking: the lane is then ~1x.)
	CoinRadius = 7, -- pick-up distance in studs
	CoinSpread = 34, -- coins sit up to this far sideways of the flight line
	CoinLift = 8, -- and up to this far above / below it
	FirstAlpha = 0.10, -- share of the flight where the first coin sits
	LastAlpha = 0.93,
	Rings = { -- Alpha = share of the flight, Mult = bonus multiplier of this ring
		{ Alpha = 0.30, Mult = 2 },
		{ Alpha = 0.55, Mult = 3 },
		{ Alpha = 0.80, Mult = 5 },
	},
	RingRadius = 12,
	RingSpread = 30,
	RingWindow = 0.03, -- a ring counts while the flight is within this alpha of it
	Ui = {
		Summary = "Coins {coins}/{total} · +{fizz} Fizz",
		Bonus = " · Rings x{mult} (+{wins} Wins)",
		Ring = "RING x{mult}!",
		Miss = "missed a ring",
	},
}
