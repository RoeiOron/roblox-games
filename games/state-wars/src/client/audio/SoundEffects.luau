--!strict
-- Every sound effect and its on/off button.

local Players = game:GetService("Players")

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)

local SoundEffects = {}

-- sound effects: UI.sfx(key, speed?, volume?) plays a fresh copy so sounds can overlap
UI.SFX = {
	hit = 9113537815,
	captured = 16480578737,
	capture = 112485797063762,
	coin = 80977935658780,
	win = 12222253,
	click = 88442833509532,
	ability = 138269694368715,
	drumroll = 4718483268,
	packopen = 3406813517,
}
UI.SFXVol = {
	hit = 0.8,
	captured = 0.5,
	capture = 0.55,
	coin = 0.45,
	win = 0.7,
	click = 0.4,
	ability = 0.6,
	drumroll = 0.7,
	packopen = 0.8,
}
UI.sfxBank = {}
for k, id in UI.SFX do
	UI.sfxBank[k] = Widgets.new(
		"Sound",
		{
			Name = "SFX_" .. k,
			SoundId = "rbxassetid://" .. id,
			Volume = UI.SFXVol[k],
			Parent = game:GetService("SoundService"),
		}
	)
end
UI.sfx = function(key: string, speed: number?, vol: number?): Sound?
	local base = UI.sfxBank[key]
	if not base or UI.sfxOff then
		return nil
	end
	local s = base:Clone()
	s.PlaybackSpeed = speed or 1
	if vol then
		s.Volume = vol
	end
	s.Parent = game:GetService("SoundService")
	s:Play()
	s.Ended:Once(function()
		s:Destroy()
	end)
	task.delay(8, function()
		if s.Parent then
			s:Destroy()
		end
	end)
	return s
end
-- sound-effects on/off toggle, just left of the music button (same look)
do
	local b = Widgets.new(
		"TextButton",
		{
			Text = "FX",
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = Theme.DARK,
			AutoButtonColor = true,
			Size = UDim2.fromOffset(42, 42),
			Position = UDim2.new(1, -66, 0, 64),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Theme.WHITE,
			ZIndex = 20,
			Parent = Screen.uiRoot,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = b })
	Widgets.new(
		"UIStroke",
		{
			Thickness = 2,
			Color = Color3.fromRGB(200, 207, 228),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = b,
		}
	)
	Widgets.new(
		"UIPadding",
		{
			PaddingTop = UDim.new(0.22, 0),
			PaddingBottom = UDim.new(0.22, 0),
			PaddingLeft = UDim.new(0.18, 0),
			PaddingRight = UDim.new(0.18, 0),
			Parent = b,
		}
	)
	local slash = Widgets.new(
		"Frame",
		{
			Size = UDim2.new(0, 4, 1.3, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			Rotation = 45,
			BackgroundColor3 = Color3.fromRGB(225, 60, 60),
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 21,
			Parent = b,
		}
	)
	b.Activated:Connect(function()
		UI.sfxOff = not UI.sfxOff
		slash.Visible = UI.sfxOff == true
	end)
end
-- every button click on any screen
do
	local function hook(o: Instance)
		if o:IsA("GuiButton") and not o:GetAttribute("NoClick") then
			(o :: GuiButton).Activated:Connect(function()
				UI.sfx("click")
			end)
		end
	end
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, o in pg:GetDescendants() do
		hook(o)
	end
	pg.DescendantAdded:Connect(hook)
end

return SoundEffects
