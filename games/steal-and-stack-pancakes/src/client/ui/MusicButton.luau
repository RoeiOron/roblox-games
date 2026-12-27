--!strict
-- Turns the music on and off. M does the same on a keyboard.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)

local Client = script.Parent.Parent
local Music = require(Client.audio.Music)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local MusicButton = {}

function MusicButton.init()
	local b = Instance.new("TextButton")
	b.Name = "MusicToggle"
	b.Size = UDim2.fromOffset(28, 28)
	b.Position = UDim2.new(1, -36, 0, 8)
	b.BackgroundColor3 = Theme.PANEL
	b.BorderSizePixel = 0
	b.Text = "🔊"
	b.TextSize = 16
	b.Font = InterfaceSettings.FONT_WORLD
	Widgets.corner(b, 8)
	b.Parent = Screen.gui

	local function toggle()
		b.Text = if Music.toggle() then "🔊" else "🔇"
	end
	b.MouseButton1Click:Connect(toggle)
	ContextActionService:BindAction("ToggleMusic", function(_name, state)
		if state == Enum.UserInputState.Begin then
			toggle()
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.M)
end

return MusicButton
