--!strict
-- Edit it here; Config.lua requires it.
return {
	StreakWindow = 0.7, -- seconds without a shake before the streak resets and the fizz stops
	StreakMax = 12, -- streak at which the fizz reaches its maximum rate
	ShakeOffset = Vector3.new(0, 0.9, 0), -- how far the bottle jumps per shake (alternates up/down)
	ShakeTilt = math.rad(25), -- how far the bottle tilts per shake (alternates direction)
	ShakeSeconds = 0.14, -- time for the bottle to settle back into the hand
	ParticleTexture = "rbxasset://textures/particles/sparkles_main.dds",
	ParticleColor = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 200, 255)),
	ParticleRateMin = 8, -- particles/sec at streak 1
	ParticleRateMax = 70, -- particles/sec at StreakMax
	ParticleBurst = 2, -- extra particles emitted on every shake
	ParticleLifetime = NumberRange.new(0.5, 0.9),
	ParticleSpeed = NumberRange.new(7, 13),
	ParticleSize = 0.35,
	ParticleSpread = 28, -- degrees
	-- Inflate: bottle parts with attribute Inflate=true swell sideways while shaking (BlueFizz uses it)
	InflateMax = 0.45, -- extra width at StreakMax: width = base * (1 + InflateMax * streak / StreakMax)
	InflateSeconds = 0.18, -- swell tween per shake
	DeflateSeconds = 0.6, -- shrink back after StreakWindow without a shake
	PopupFormat = "+{amount}", -- {amount}; the jumping soda icon (PopupIcon) sits next to it
	PopupIcon = "🥤",
	PopupJump = { Scale = 1.35, UpSeconds = 0.1, SettleSeconds = 0.14, IconTilt = 18 }, -- every popup pops and its soda icon jumps
	BarFullPopup = "BAR FULL!", -- shown instead of +Fizz while the bar is full
	PopupPool = 12, -- reusable popup labels
	PopupSize = Vector2.new(220, 52), -- pixels
	PopupHeadOffset = Vector3.new(0, 3.2, 0),
	PopupJitter = 1.5, -- random sideways studs so popups don't stack
	PopupRise = 3, -- studs
	PopupSeconds = 0.9,
	PopupTextColor = Color3.fromRGB(190, 235, 255),
	-- HUD SHAKE button
	ButtonText = "🥤 SHAKE",
	ButtonColors = { Color3.fromRGB(122, 208, 255), Color3.fromRGB(38, 148, 236) }, -- top, bottom (HUD blue)
	ButtonHeight = 60, -- pixels: taller than AUTO (44), it is the main button
}
