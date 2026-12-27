--!strict
-- Fruit thieves.

local Thieves = {}

-- TREE THIEVES: BullyService (server). Big angry dummies ("a small boss") with a basket.
--   • TUTORIAL: right after your first plant one drops from the sky next to your tree: "Hey! That's MY
--     tree!", shoves you over ONCE (your first ragdoll), then climbs your tree to steal fruit.
--   • RAIDS (his pick: "like the bugs"): bug waves and thief raids take turns (BugService schedules them).
--     The thieves land on YOUR side of the tree (you see them), walk to the trunk, CLIMB it and pick
--     your fruit into their basket. They punch anyone close, climbers too (you fall off).
--     Kill them: the basket bursts (all the stolen fruit drops back) + bonus coins. Too slow, and they
--     climb down and run off with it.
--   • each tree makes them bigger, tougher, faster
--     climbers with bigger baskets and their own colours ("ORANGE THIEF" ... "GALAXY THIEF").
--   • Hard to drop: punches never knock them over; heavy hits (bat
--     weapons) add poise damage, and only `Poise` of it within `PoiseWindow` s knocks them down / off the tree.
--   • ADMIN TROLL: chat  /bully <name> [count]  ·  /bully me  ·  /bully stop  (Admins / group owner only).
--     They land IN FRONT of that player and chase + punch them (and climb after them).
Thieves.Bully = {
	On = true,
	Tutorial = true,
	Raids = true, -- every 2nd bug wave is a thief raid instead
	TutorialDelay = 4.5, -- s after the plant
	WalkSpeed = 15,
	PunchEvery = 1.4, -- s between punches; every 2nd one knocks you over (6 s safe rule after)
	-- by tree (1 Apple ... 10 Galaxy): value = a + b x (tier - 1)
	Scale = { 1.5, 0.12 }, -- 1.5x ... 2.6x
	Health = { 60, 16 }, -- 60 ... 204 HP (punch 9, bat 26, rocket 80)
	TutorialHealth = 45,
	Basket = { 3, 1 }, -- steals up to 3 ... 12 fruit
	ClimbSpeed = { 9, 1.2 }, -- studs / s up the trunk
	Count = { 1, 1, 1, 1, 2, 2, 2, 2, 3, 3 }, -- thieves per raid
	PickTime = 0.9, -- s to pick one fruit
	Poise = 3, -- heavy hits (a bat hit ~1, a rocket ~2, a punch knockdown ~0.5) within PoiseWindow s
	PoiseWindow = 8,
	BonusFruits = 0.5, -- a kill pays this many average fruit of your tree in coins (x your cash boosts; 2 paid $360 at Apple Lv1)
	TutorialLife = 75, -- s before he gives up
	RaidLife = 100, -- s before they climb down and run
	TrollLife = 60,
	MaxTroll = 6,
	Admins = {} :: { number },
	-- true = the thieves are NAUGHTY
	-- ELVES: green coat, red legs, a Santa hat, a gift SACK instead of the basket, Christmas lines and banner.
	-- false = the normal tree-coloured thieves with a headband + basket.
	Christmas = true,
	Xmas = {
		Skin = Color3.fromRGB(240, 200, 170),
		Coat = Color3.fromRGB(40, 140, 60),
		Legs = Color3.fromRGB(190, 35, 40),
		Hat = Color3.fromRGB(210, 30, 40),
		Sack = Color3.fromRGB(150, 30, 35),
		Tie = Color3.fromRGB(255, 210, 60),
	},
	XmasLines = {
		Intro = { "Ho ho NO! That's MY tree! 😈" },
		Raid = { "Into the sack it goes! 🎁", "Santa won't miss these! 🎅", "I'm on the naughty list anyway! 😈" },
		Shove = { "Out of my way! 😤", "Naughty list for YOU! 😡" },
		Steal = { "Into the sack! 🎁", "Yoink! 🎄", "Thanks for the gift! 😆" },
		KO = { "Nooo! My sack! 😭", "Ow... I'll be good! 😵", "Fine! Keep your fruit! 😭" },
		Escape = { "Merry Christmas, sucker! 🎅", "HO HO HO! Got your fruit! 😈" },
		Taunt = { "Catch me if you can! 🎄", "Too slow! 😏", "Ho ho ho! 😆" },
	},
	-- a colour per tree (dark enough that bruises still show red -> purple) + a bright headband
	Colors = {
		Color3.fromRGB(120, 45, 45),
		Color3.fromRGB(140, 80, 30),
		Color3.fromRGB(130, 110, 30),
		Color3.fromRGB(140, 60, 95),
		Color3.fromRGB(55, 85, 140),
		Color3.fromRGB(150, 75, 130),
		Color3.fromRGB(40, 120, 130),
		Color3.fromRGB(95, 95, 110),
		Color3.fromRGB(150, 125, 40),
		Color3.fromRGB(80, 45, 140),
	},
	Bands = {
		Color3.fromRGB(255, 60, 60),
		Color3.fromRGB(255, 150, 40),
		Color3.fromRGB(255, 220, 60),
		Color3.fromRGB(255, 120, 190),
		Color3.fromRGB(120, 200, 255),
		Color3.fromRGB(255, 150, 230),
		Color3.fromRGB(90, 255, 230),
		Color3.fromRGB(220, 220, 240),
		Color3.fromRGB(255, 240, 120),
		Color3.fromRGB(190, 120, 255),
	},
	Lines = {
		Intro = { "Hey! That's MY tree! 😠" },
		Raid = { "Ooh, nice fruit! 😈", "Those are MINE now! 😈", "Don't mind me... 😏" },
		Shove = { "Get away from my tree! 😤", "Mine! MINE! 😡" },
		Hit = { "OW! 😡", "Is that all you got?!", "Hey! Stop that! 😤", "You'll regret that! 😠", "Ouch! 😫" },
		Shrug = { "Ha! That tickles! 😏", "Not even close! 😤", "Try harder! 😆" },
		Steal = { "Mine! 😈", "Yoink! 😏", "Thanks! 😆" },
		Taunt = { "It's MY tree! 😤", "Come on then! 😠", "Scared? 😏" },
		KO = { "NOOO! My fruit! 😭", "Ow ow ow... I'm out! 😵", "Fine! Keep your fruit! 😭" },
		Escape = { "HAHA! Got your fruit! 😈", "See ya, sucker! 😆" },
		Leave = { "Hmph! You're no fun. 😤" },
		Troll = {
			"Come here, you! 😠",
			"You look punchable! 😤",
			"That's MY tree! 😠",
			"I'm gonna get you! 😡",
		},
		TrollTaunt = { "HAHA! 😆", "Get up! 😤", "Too easy! 😏", "Stay down! 😤" },
	},
}
function Thieves.BullyStat(key: string, tier: number): number
	local v = Thieves.Bully[key]
	return v[1] + v[2] * (math.clamp(tier, 1, 10) - 1)
end

return Thieves
