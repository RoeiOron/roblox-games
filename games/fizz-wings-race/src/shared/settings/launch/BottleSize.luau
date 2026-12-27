--!strict
-- Edit it here; Config.lua requires it.
return {
	Curve = 1.35,
	PopOvershoot = 1.12, -- a level-up first overshoots to this x the new scale ...
	PopSeconds = 0.14, -- ... and settles after this long
	CarryFromScale = 1.9,
	CarryGap = 0.15, -- studs between your side (the root part's half width) and the bottle
	CarryLift = 0.2, -- the bottle's bottom this high above the ground
	CarryForward = -0.4, -- studs forward (-Z) of your root part
	HandPush = 1, -- in the hand: the bottle moves forward by its radius x (scale - 1) x this
	Bottles = { -- per bottle Id: Levels, MaxScale (the basic can tops out at x3, the Rainbow Rocket at x5.2 = ~20 studs) and its fizz colour
		SodaCan = { Levels = 8, MaxScale = 1, Color = Color3.fromRGB(255, 90, 90) },
		GlassBottle = { Levels = 9, MaxScale = 1, Color = Color3.fromRGB(120, 230, 150) },
		TwoLiter = { Levels = 10, MaxScale = 1, Color = Color3.fromRGB(205, 145, 95) },
		PartyKeg = { Levels = 11, MaxScale = 1, Color = Color3.fromRGB(255, 245, 210) },
		FireExtinguisher = { Levels = 12, MaxScale = 1, Color = Color3.fromRGB(235, 240, 255) },
		WaterCooler = { Levels = 13, MaxScale = 1, Color = Color3.fromRGB(120, 200, 255) },
		GoldenSoda = { Levels = 14, MaxScale = 1, Color = Color3.fromRGB(255, 210, 60) },
		RainbowRocket = { Levels = 15, MaxScale = 1, Color = Color3.fromRGB(255, 120, 230) },
		PumpkinSpice = { Levels = 12, MaxScale = 1, Color = Color3.fromRGB(255, 150, 40) },
		LavaSurge = { Levels = 16, MaxScale = 1, Color = Color3.fromRGB(255, 120, 40) },
		ToxicBrew = { Levels = 17, MaxScale = 1, Color = Color3.fromRGB(130, 255, 80) },
		GalaxyJug = { Levels = 18, MaxScale = 1, Color = Color3.fromRGB(150, 120, 255) },
		RoyalFizz = { Levels = 19, MaxScale = 1, Color = Color3.fromRGB(255, 110, 210) },
	},
	Default = { Levels = 10, MaxScale = 1, Color = Color3.fromRGB(190, 235, 255) },
	-- client fx on every player's bottle (BottleFxController)
	BurstCount = 16, -- fizz particles on a level-up (x2 at MAX and on the deflate)
	LeakFrom = 0.5, -- from this much of the bar on, fizz leaks out of the cap ...
	LeakRate = 24, -- ... up to this many particles/s at MAX (a phone caps an emitter at 100/s)
	TrembleFrom = 0.75, -- the bottle trembles from this much of the bar on ...
	TrembleAngle = 1.5, -- ... this many degrees, growing to MaxTrembleAngle at MAX
	MaxTrembleAngle = 5,
	TrembleSpeed = 26, -- rad/s
	MaxLight = { Brightness = 1.6, Range = 12 }, -- a glow while at MAX
	SoundSeconds = 0.6, -- the level-up sound is cut after this long (with a short fade)
	PopupFormat = "⬆ SIZE {level}/{levels}", -- local player, on a level-up
	MaxToast = "🥤 MAX SIZE! Rebirth to grow even bigger!",
	DeflateFrom = 0.5, -- a drop to level 0 from at least this much of the bar (a rebirth) plays the deflate
}
