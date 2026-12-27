--!strict
-- The weapons booth.

local Weapons = {}

-- WEAPONS BOOTH. WeaponService + Weapons. The weapon you pick sits in slot 4 (the Spray takes
-- it only while your bugs attack). Every weapon hits dummies, YOUR bugs and other players
-- (Config.Ragdoll.BatPvP rules). Cartoon only: no blood, no fire.
Weapons.Weapons = {
	Booths = { 200, 20 }, -- degrees around the World Tree
	BoothRadius = 64,
	ResetCooldown = 20, -- s: the "Reset dummies" prompt on each booth
	Order = { "Bat", "Slingshot", "Bomb", "Axe", "Blaster", "Rocket" },
	Bat = { Display = "Bat", Icon = "🏏", Free = true, Info = "Swing it! Knocks dummies flying." },
	Slingshot = {
		Display = "Slingshot",
		Icon = "🎯",
		Coins = 500,
		Model = "Slingshot",
		Info = "Shoots pebbles far.",
		Cooldown = 0.55,
		Speed = 170,
		Gravity = 40,
		Range = 140,
		Life = 1.6,
		Radius = 1.8,
		Push = 32,
		Up = 16,
	},
	Bomb = {
		Display = "Bomb",
		Icon = "💣",
		Coins = 1000,
		Model = "Bomb",
		Info = "Throw it: BOOM, everything near flies.",
		Cooldown = 2.2,
		Speed = 60,
		Gravity = 90,
		Range = 70,
		Fuse = 1.3,
		Blast = 14,
		Push = 70,
		Up = 60,
	},
	Axe = {
		Display = "Axe",
		Icon = "🪓",
		Pass = "WeaponAxe",
		Model = "Axe",
		Info = "Chop! Arms, legs, even heads pop off. They stay off until the reset.",
		Cooldown = 0.65,
		Reach = 3.8,
		Radius = 4.5,
		Push = 45,
		Up = 22,
	},
	Blaster = {
		Display = "Knockback Blaster",
		Icon = "💨",
		Pass = "WeaponBlaster",
		Model = "KnockbackBlaster",
		Info = "A gust of air: blasts everything in front of you away.",
		Cooldown = 1.1,
		Range = 45,
		Width = 6,
		Push = 110,
		Up = 45,
	},
	Rocket = {
		Display = "Rocket Launcher",
		Icon = "🚀",
		Pass = "WeaponRocket",
		Model = "RocketLauncher",
		Shot = "Rocket",
		Info = "A huge cartoon BOOM. Dummies fly to the sky.",
		Cooldown = 2.6,
		Speed = 95,
		Gravity = 0,
		Range = 220,
		Life = 3,
		Blast = 20,
		Push = 105,
		Up = 95,
	},
}

return Weapons
