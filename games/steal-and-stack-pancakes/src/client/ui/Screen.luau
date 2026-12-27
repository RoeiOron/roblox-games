--!strict
-- The one ScreenGui, and the scaling that lets one layout fit a phone, a tablet and a PC.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)

local Screen = {}

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui") :: PlayerGui

local gui = Instance.new("ScreenGui")
gui.Name = "HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets -- keeps clear of the top bar and phone notches
gui.Parent = playerGui
Screen.gui = gui

playerGui.ScreenOrientation = Enum.ScreenOrientation.LandscapeSensor

-- True on phones and tablets, so hints say "tap" instead of naming a key.
Screen.isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- Call after everything is built.
function Screen.fitToDevice()
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function fit()
		local size = gui.AbsoluteSize
		if size.Y > 0 then
			local wanted =
				math.min(size.Y / InterfaceSettings.HUD_DESIGN_HEIGHT, size.X / InterfaceSettings.HUD_DESIGN_WIDTH)
			scale.Scale = math.clamp(wanted, InterfaceSettings.HUD_MIN_SCALE, 1)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

return Screen
