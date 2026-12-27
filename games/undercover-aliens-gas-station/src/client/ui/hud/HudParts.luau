--!strict
-- Fonts, scaling and small pieces the HUD is made of.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UI = require(script.Parent.Parent.UI)

local HudParts = {}

HudParts.player = Players.LocalPlayer
local gui = UI.screen("StationHUD", 1)

HudParts.BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
HudParts.SEMI = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.SemiBold)
HudParts.MONEY_GREEN = Color3.fromRGB(122, 236, 84)
HudParts.WHITE = Color3.new(1, 1, 1)

-- root in 1080p units
HudParts.root = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
HudParts.scale = UI.make("UIScale", {}, HudParts.root)
local function rescale()
	local v = Workspace.CurrentCamera.ViewportSize
	HudParts.scale.Scale = math.clamp(v.Y / 1080, 0.5, 1.3)
	-- keep the root covering the whole screen at any scale
	HudParts.root.Size = UDim2.fromOffset(v.X / HudParts.scale.Scale, v.Y / HudParts.scale.Scale)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

function HudParts.label(props: { [string]: any }, parent: Instance): TextLabel
	local l = UI.make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = HudParts.BOLD,
		TextColor3 = HudParts.WHITE,
		TextSize = 30,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.75,
		TextStrokeColor3 = Color3.new(0, 0, 0),
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- soft dark band behind text
function HudParts.band(parent: Instance, pos: UDim2, size: UDim2): Frame
	local f = UI.make(
		"Frame",
		{
			Position = pos,
			Size = size,
			BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.55,
			BorderSizePixel = 0,
		},
		parent
	)
	UI.make(
		"UIGradient",
		{
			Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.2),
				NumberSequenceKeypoint.new(0.75, 0.6),
				NumberSequenceKeypoint.new(1, 1),
			}),
		},
		f
	)
	return f
end

-- flash (raids / wins)
HudParts.flash = UI.make(
	"Frame",
	{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = UI.RED, ZIndex = 0 },
	HudParts.root
)

return HudParts
