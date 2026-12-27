--!strict
-- The screen every window is drawn on. It scales one fixed layout to phones, tablets, PC and TV.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local player = Players.LocalPlayer

local Widgets = require(script.Parent.Widgets)
local UI = require(script.Parent.UI)

local Screen = {}

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
end)

Screen.gui = Widgets.new(
	"ScreenGui",
	{
		Name = "StateGui",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	}
)
-- phones/tablets/consoles: landscape only, and every screen is laid out on a virtual 1100x720 canvas
-- that is scaled down to fit (UIScale on uiRoot), inside the safe area (no Roblox buttons, notch or
-- nav bar) phones (touch only, no keyboard/gamepad) play upright; PC/console stay landscape
do
	local phone = UserInputService.TouchEnabled
		and not UserInputService.KeyboardEnabled
		and not UserInputService.GamepadEnabled
		and not GuiService:IsTenFootInterface()
	pcall(function()
		(player:WaitForChild("PlayerGui") :: PlayerGui).ScreenOrientation = if phone
			then Enum.ScreenOrientation.Portrait
			else Enum.ScreenOrientation.LandscapeSensor
	end)
end
Screen.uiRoot = Widgets.new(
	"Frame",
	{ Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = Screen.gui }
)
-- no avatar in this game: make sure the mobile thumbstick/jump buttons never show up
task.spawn(function()
	pcall(function()
		local pm = require((player:WaitForChild("PlayerScripts") :: any):WaitForChild("PlayerModule", 10)) :: any
		pm:GetControls():Disable()
	end)
end)
do
	local uiScale = Widgets.new("UIScale", { Parent = Screen.uiRoot })
	local function applyUiScale()
		local abs = Screen.gui.AbsoluteSize
		if abs.X < 2 or abs.Y < 2 then
			return
		end
		UI.portrait = abs.Y > abs.X
		if UI.portrait then -- upright phone: a narrow, tall virtual canvas (about 470 x 860)
			UI.scale = math.clamp(math.min(abs.X / 470, abs.Y / 860), 0.4, UI.maxScale)
		else
			UI.scale = math.clamp(math.min(abs.X / (UI.refW * 0.82), abs.Y / UI.refH), 0.4, UI.maxScale) -- height-led: wide phones get a wider canvas, no dead side bands
		end
		uiScale.Scale = UI.scale
		Screen.uiRoot.Size = UDim2.fromScale(1 / UI.scale, 1 / UI.scale)
	end
	applyUiScale()
	Screen.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(applyUiScale)
end

return Screen
