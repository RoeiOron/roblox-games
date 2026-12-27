--!strict
-- Controller buttons and TV sizes.

local Console = {}

-- ConsoleController: gamepad actions, panel selection and button hints (the hints only show while a gamepad is the last input).
Console.Console = {
	ShakeButton = Enum.KeyCode.ButtonX, -- hold = repeat at Config.Shake.MaxPerSecond
	PanelButtons = { -- gamepad button -> FrameManager panel name
		{ Key = Enum.KeyCode.ButtonL1, Panel = "Shop", Text = "LB SHOP" },
		{ Key = Enum.KeyCode.ButtonR1, Panel = "Pets", Text = "RB PETS" },
		{ Key = Enum.KeyCode.ButtonY, Panel = "Teleport", Text = "Y TELEPORT" },
	},
	PanelHint = "A SELECT   B BACK",
	HatchHint = "A SELECT", -- egg panel (HatchUI)
	HatchGui = "HatchUI", -- PlayerGui ScreenGui of the egg panel ...
	HatchWindow = "Window", -- ... and the frame inside it that shows / hides
	HintAvoid = { "MainHUD", "LaunchUI" }, -- the hint line sits above the lowest elements of these in the middle of the screen
	HintGap = 6, -- px between the hint and what it avoids
	HudHint = "X SHAKE   A LAUNCH   LB SHOP   RB PETS   Y TELEPORT",
	HintSize = 24, -- px at HUD scale 1
	HintColor = Color3.fromRGB(255, 255, 255),
	SelectionColor = Color3.fromRGB(255, 205, 50),
	SelectionThickness = 3,
	RepeatSeconds = 0.12,
}

return Console
