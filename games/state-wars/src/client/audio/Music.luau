--!strict
-- Background music and its on/off button.

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)

local Music = {}

-- background music with a small on/off toggle, top-right on every screen
local music = Widgets.new(
	"Sound",
	{
		Name = "Music",
		SoundId = "rbxassetid://1839150950",
		Looped = true,
		Volume = 0.3,
		Parent = game:GetService("SoundService"),
	}
)
local musicBtn = Widgets.new(
	"TextButton",
	{
		Text = "♪",
		Font = Enum.Font.GothamBlack,
		TextScaled = true,
		TextColor3 = Theme.DARK,
		AutoButtonColor = true,
		Size = UDim2.fromOffset(42, 42),
		Position = UDim2.new(1, -16, 0, 64),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Theme.WHITE,
		ZIndex = 20,
		Parent = Screen.uiRoot,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = musicBtn })
Widgets.new(
	"UIStroke",
	{
		Thickness = 2,
		Color = Color3.fromRGB(200, 207, 228),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = musicBtn,
	}
)
local musicOff = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0, 4, 0.8, 0),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Widgets.CENTER,
		Rotation = 45,
		BackgroundColor3 = Color3.fromRGB(225, 60, 60),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 21,
		Parent = musicBtn,
	}
)
local musicOn = true
musicBtn.Activated:Connect(function()
	musicOn = not musicOn
	musicOff.Visible = not musicOn
	if musicOn then
		music:Resume()
	else
		music:Pause()
	end
end)
music:Play()

return Music
