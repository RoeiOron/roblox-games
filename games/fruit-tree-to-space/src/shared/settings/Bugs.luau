--!strict
-- Bugs that attack a tree.

local Bugs = {}

-- BUGS ATTACK YOUR TREE
--   A wave = a few cute bugs fly onto YOUR tree near you, crawl to a fruit and eat it (that fruit is
--   gone; never coins or levels). Swat one (Bat or a thrown fruit) = SPLAT + coins. Server: BugService,
--   path maths: ReplicatedStorage.SkyTree.BugPath (every client animates the bugs itself).
Bugs.Bugs = {
	Enabled = true,
	AfterLv2 = 12, -- s: the first wave right after your first Grow
	FirstWave = 120, -- s after joining: everyone's first wave
	Gap = { 150, 240 }, -- s between waves (random), only while you're at your own tree
	Count = { 8, 10 }, -- bugs per wave (2 can share a fruit when there aren't enough)
	Stagger = 0.18, -- s between the bugs of one wave: they arrive as ONE swarm
	Swarm = { Out = 55, Up = 35, Spread = 9 }, -- they all fly in from one cloud this far out / up from your tree
	FlyTime = 3,
	CrawlTime = 14,
	EatTime = 2,
	LeaveTime = 1.5, -- (crawl 8 -> 14 s: time to chase a big swarm)
	NearTree = 70, -- studs (flat) from your trunk: you get waves only this close
	FruitBand = 45, -- bugs go for fruit within this height of you
	SwatRange = 15, -- server check: you to the bug's real position
	Reward = 0.6, -- coins per bug = this x one fruit's base value x your cash boosts (a wave of 9 = ~5 fruits)
	GoldChance = 0.1,
	GoldMult = 10,
	Scale = 3,
	Alert = { Sfx = "rbxassetid://9112883318", Volume = 0.9 }, -- the red top banner + swarm buzz (Pro Sound Effects)
	-- BUG SPRAY. Hold to spray a mist: every puff that reaches a bug shrinks it, wraps it in more bubbles
	-- and holds it still; the last puff POPS it (coins as a swat).
	Spray = {
		Puffs = 4,
		Interval = 0.14,
		Range = 15,
		Cone = 45,
		Sfx = { "rbxassetid://9113045686" },
		Pop = { "rbxassetid://109359226723492" },
	},
}

return Bugs
