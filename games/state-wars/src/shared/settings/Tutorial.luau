--!strict
-- The guided first battle and the starter pack.

local Tutorial = {}

-- first-time guide: the guided first battle (level 1, until won) is easier than the normal level 1,
-- and a step may freeze the match for at most MaxPause seconds at a time
Tutorial.Tutorial = {
	neutral = 5, -- grey bases start with 5 (your 10 starting troops take one easily)
	botStart = 4,
	botProd = 0.45,
	botAggro = 0.2,
	botThink = 6, -- weak, slow enemy
	MaxPause = 60,
	-- onboarding funnel (Creator Hub > Analytics > Funnels), logged once per player in this order
	Steps = {
		"Joined",
		"Pressed Play",
		"First Drag",
		"First Capture",
		"Owns 4 Bases",
		"Won First Battle",
		"Saw Game Modes",
		"Upgraded Base",
		"First Upgrade",
		"First Pack",
		"Used Hero Power",
	},
}
-- reward for winning the guided first battle: exactly enough for the first base upgrade (Outpost LVL 1 -> 2 = 1 card + 10 tokens)
Tutorial.StarterPack = {
	id = "Starter",
	name = "STARTER PACK",
	stars = 1,
	gems = 0,
	cards = 2,
	tokens = 10,
	color = Color3.fromRGB(70, 190, 100),
	odds = {},
}

return Tutorial
