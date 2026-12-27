--!strict
-- Boosts and events for the whole server.

local ServerBoosts = {}

-- SERVER LUCK (Robux, Developer Product "ServerLuck"): every mutation chance x2 for EVERYONE
-- in the server for 15 min. Buying again adds 15 more minutes. Announced to the server.
ServerBoosts.ServerLuck = { Minutes = 15, Multiplier = 2 }

-- GOLD RUSH: whoever buys it gives the WHOLE server Minutes where every tree fruit grows GOLDEN (x3)
-- or better, and fruit grows SpawnMult x faster. The fruit already on the trees turns golden at once.
-- Buying again adds more minutes. Works in every server (public + private). Every fruit is golden
-- (nothing random), so it isn't a paid random item. GoldRushService; Workspace attribute
-- GoldRushUntil.
ServerBoosts.GoldRush = { Minutes = 10, Mutation = "Golden", SpawnMult = 2, Color = Color3.fromRGB(255, 200, 40) }

-- FRUIT RUSH (RushService): every ~30 min, a 2.5-min race on the WORLD TREE for everyone in
-- the server. Star Fruit appears on the trunk (and a few on the ground); you collect one by
-- touching it. Most fruit wins. While a rush is live, everyone climbs the World Tree at the
-- SAME speed (boots/passes don't count there) so it's skill, not Robux.
-- Prizes scale with YOUR progress (x your next upgrade price), so they matter at every tree:
--   every fruit  = CashPerFruit (max FruitCashCap fruit count)
--   top 3        = Podium[rank] on top (only when 2+ players took part)
--   everyone else who grabbed at least one fruit = ThanksItem
ServerBoosts.Rush = {
	Enabled = false, -- the World Tree stays climbable, no rushes
	Interval = 30 * 60, -- seconds between rushes
	FirstAfter = 6 * 60, -- first rush this long after the server starts
	Warning = 60, -- "Fruit Rush in 1:00!" heads-up
	EarlyWarning = 5 * 60, -- "...in 5 minutes!" heads-up; the last 10 s count down on screen
	Duration = 150,
	MaxFruit = 30, -- on the tree at once (light for mobile)
	StartFruit = 18,
	SpawnEvery = 0.5, -- refill speed
	FruitLife = 40, -- an untouched fruit moves elsewhere after this long
	GroundShare = 0.3, -- share of fruit that lands on the ground around the roots
	HighFrom = 115, -- trunk fruit above this height is a Super Star (2 points)
	PickRange = 6.5,
	ClimbSpeed = 30, -- everyone's climb speed on the World Tree (always the same for all)
	CashPerFruit = 0.02,
	FruitCashCap = 25,
	MinPlayersForPodium = 2,
	Podium = {
		{ Cash = 0.6, Item = "MegaCashShake" },
		{ Cash = 0.35, Item = "MegaClimbSoda" },
		{ Cash = 0.2, Item = "CashShake" },
	},
	ThanksItem = "CashShake",
}

-- EARTHQUAKE: a small server event. The ground shakes (Quake, client) and EVERY fruit on every
-- tree drops to the ground around its trunk (FruitService.Quake). It keeps its value (height kg +
-- mutation) and you pick it up by just walking into it (or E).
ServerBoosts.Earthquake = {
	MinGap = 12 * 60,
	MaxGap = 20 * 60, -- seconds between quakes (only while no sky weather is on)
	ShakeSeconds = 3, -- camera shake; the fruit drops halfway through it
	FallSeconds = 1.4, -- how long a fruit takes to fall (x0.8..1.25 each)
	SpreadMin = 6,
	SpreadMax = 26, -- lands this far past the bark
	GroundSeconds = 75, -- then it rots away
}

return ServerBoosts
