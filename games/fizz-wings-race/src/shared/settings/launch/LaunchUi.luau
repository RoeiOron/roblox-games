--!strict
-- Edit it here; Config.lua requires it.
return {
	DisplayOrder = 15,
	ButtonIcon = "🚀",
	ButtonText = "LAUNCH",
	ButtonSize = 130, -- px at factor 1 (square, like the HUD grid buttons)
	ButtonMargin = Vector2.new(24, 170), -- from the right / bottom edge; the bottom gap keeps it above the mobile jump button
	ButtonColors = { Color3.fromRGB(255, 182, 105), Color3.fromRGB(255, 150, 40) }, -- top, bottom (HUD orange)
	ButtonHeldColors = { Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) }, -- HUD red while charging
	MinFactor = 0.85, -- LAUNCH and meter follow the HUD scale but never get smaller than this (phones keep a big button)
	MaxFactor = 1.25,
	MeterSize = Vector2.new(34, 220), -- px at factor 1
	MeterGap = 14,
	MeterGreen = Color3.fromRGB(70, 210, 120), -- HUD level-bar green
	MeterYellow = Color3.fromRGB(255, 205, 50), -- HUD yellow
	MeterRed = Color3.fromRGB(245, 72, 72), -- HUD red
	ShakePixels = 4, -- meter jitter while in OVERPRESSURE
	OverpressureText = "OVERPRESSURE!",
	CounterSize = Vector2.new(460, 84), -- in-flight distance; same slot as the result card
	ResultLine = "ZONE %d · %s · +%s Wins", -- zone, meters (Format.Meters), Wins
	ExplodeLine = "+%s Wins", -- consolation Wins
	TagSeparator = "  ",
	TagColors = {
		Explode = Color3.fromRGB(245, 72, 72),
		Secret = Color3.fromRGB(255, 120, 220),
		NewBest = Color3.fromRGB(255, 246, 225),
	},
	AgainText = "LAUNCH AGAIN",
	PopFromScale = 0.6,
	PopSeconds = 0.25,
	ConfettiSize = UDim2.fromOffset(10, 16),
	ClipHides = { "Left", "Right", "Bottom", "HintLine", "NextGoal", "Banner", "StageCard", "Toasts", "SettingsButton" }, -- MainHUD.Root children hidden by /clipmode (the result card stays)
}
