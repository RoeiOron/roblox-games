--!strict
-- Particles, landing effects and light.

local LaunchSettings = require(script.Parent.launch.LaunchSettings)

local Effects = {}

-- Shake visuals (client, ShakeController). Bottle offsets are relative to the RightHand.
Effects.ShakeFx = require(script.Parent.launch.ShakeFx)

-- Bottle in hand (BottleService). The bottle is a Model welded to the RightHand, not a Tool.
Effects.BottleHold = {
	ModelName = "EquippedBottle", -- name of the clone inside the character
	WeldName = "HandWeld", -- Weld between RightHand and the bottle's Handle (client tweens its C0)
	Grip = CFrame.new(0, -0.5, -0.6), -- RightHand -> Handle
	PadCooldown = 2, -- seconds before the same pad reacts to the same player again
	HandWaitSeconds = 10, -- how long to wait for the hand after a respawn
}

-- BOTTLE SIZE: the bottle grows with the Fizz bar in visible steps. Each bottle has its own number of
-- Levels and its own MaxScale: level = floor(Levels x Fizz / FizzCap), a full bar = the last level =
-- MAX (only a rebirth makes room again, and a rebirth deflates it back to level 0).
-- Formulas.BottleLevel / Formulas.BottleScale
--   scale(level) = 1 + (MaxScale - 1) x (level / Levels) ^ Curve          (each level a bit bigger, the last ones the most)
-- From CarryFromScale on the bottle no longer hangs from the hand: it stands beside you (welded to the HumanoidRootPart, its
-- bottom just above the ground), so a giant bottle never swings with the arm or hides the view ahead. In flight the bottle is
-- hugged at flight size (Config.Flight.Hug: the pressure goes into the launch) and grows back after the landing.
-- Server: BottleService (model scale + weld + player attributes BottleLevel / BottleLevels). Client fx: BottleFxController.
Effects.BottleSize = require(script.Parent.launch.BottleSize)

-- Toast stack (PopupController). The labels live in MainHUD.Root.Toasts (top centre, edges only).
Effects.Toast = {
	Slots = 3,
	Seconds = 2.5,
	FadeSeconds = 0.3,
	Height = 44, -- px at HUD scale 1 (3 x 44 + gaps fit the 140 px Toasts frame)
	Colors = {
		Default = Color3.fromRGB(255, 255, 255),
		LevelUp = Color3.fromRGB(255, 220, 70),
		Error = Color3.fromRGB(255, 110, 110),
		Good = Color3.fromRGB(150, 255, 150),
		Admin = Color3.fromRGB(180, 200, 255),
		Event = Color3.fromRGB(255, 160, 50), -- event (Pumpkins) toasts
	},
}

-- Landing effects (client, LaunchController). Which one plays = Config.Worlds[w].Zones[i].Fx.
--       TransparencyStart?, Sound (key of Config.Sounds; 0 there = the Land sound plays), Ring?, CameraBounce?
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

Effects.LandingFx = {
	GroundOffset = 2.8, -- studs from the landing HumanoidRootPart centre down to the floor (rings sit there)
	Bounce = { Hops = 2, Height = 1.1, Seconds = 0.2, Decay = 0.5 }, -- local camera hops on a trampoline landing
	Types = {
		Dust = {
			Texture = Effects.ShakeFx.ParticleTexture,
			Color = LaunchSettings.LaunchFx.DustColor,
			Count = LaunchSettings.LaunchFx.DustCount,
			Speed = LaunchSettings.LaunchFx.DustSpeed,
			Lifetime = LaunchSettings.LaunchFx.DustLifetime,
			SizeStart = LaunchSettings.LaunchFx.DustSize,
			SizeEnd = 0,
			Spread = LaunchSettings.LaunchFx.DustSpread,
			Acceleration = Vector3.zero,
			LightEmission = 0,
			Sound = "Land",
		},
		Splash = {
			Texture = SPARKLE,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(110, 190, 255)),
			Count = 40,
			Speed = NumberRange.new(14, 28),
			Lifetime = NumberRange.new(0.6, 1.1),
			SizeStart = 1.1,
			SizeEnd = 0.3,
			Spread = 55,
			Acceleration = Vector3.new(0, -45, 0),
			LightEmission = 0.2,
			Sound = "Splash",
			Ring = {
				Color = Color3.fromRGB(150, 215, 255),
				Transparency = 0.35,
				StartSize = 4,
				EndSize = 22,
				Seconds = 0.7,
			},
		},
		Bounce = {
			Texture = SPARKLE,
			Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 170, 60)),
			Count = 26,
			Speed = NumberRange.new(12, 22),
			Lifetime = NumberRange.new(0.5, 0.9),
			SizeStart = 0.9,
			SizeEnd = 0,
			Spread = 40,
			Acceleration = Vector3.new(0, -30, 0),
			LightEmission = 0.4,
			Sound = "Bounce",
			Ring = {
				Color = Color3.fromRGB(255, 225, 90),
				Transparency = 0.4,
				StartSize = 3,
				EndSize = 12,
				Seconds = 0.45,
			},
			CameraBounce = true,
		},
		Snow = {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(225, 240, 255)),
			Count = 30,
			Speed = NumberRange.new(5, 12),
			Lifetime = NumberRange.new(0.9, 1.5),
			SizeStart = 2.5,
			SizeEnd = 5,
			Spread = 70,
			Acceleration = Vector3.new(0, -4, 0),
			LightEmission = 0.1,
			TransparencyStart = 0.2,
			Sound = "Snow",
		},
		Cloud = {
			Texture = SMOKE,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 228, 255)),
			Count = 26,
			Speed = NumberRange.new(4, 9),
			Lifetime = NumberRange.new(1.2, 1.9),
			SizeStart = 4,
			SizeEnd = 8,
			Spread = 80,
			Acceleration = Vector3.new(0, 2, 0),
			LightEmission = 0.15,
			TransparencyStart = 0.25,
			Sound = "Cloud",
		},
	},
}

-- The daytime lighting + post-processing recipe for the whole place, applied in Edit by
-- tools/LightingKit.Apply (it saves the old values on Lighting first; Restore puts them
-- back). Events (Halloween night) still override ClockTime / Brightness / Ambient / OutdoorAmbient /
-- Exposure / Atmosphere at runtime.
Effects.Lighting = require(script.Parent.worlds.Lighting)

return Effects
