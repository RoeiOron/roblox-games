--!strict
-- Money, Alien Points, reputation and suspicion.

local UI = require(script.Parent.Parent.UI)

local HudParts = require(script.Parent.HudParts)

local Meters = {}

-- Top-right meters
local right = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(420, 230),
		BackgroundTransparency = 1,
	},
	HudParts.root
)
local function icon(parent: Instance, y: number, text: string, size: number?): TextLabel
	return HudParts.label(
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, y),
			Size = UDim2.fromOffset(56, 56),
			TextSize = size or 44,
			Text = text,
			TextXAlignment = Enum.TextXAlignment.Center,
			TextStrokeTransparency = 1,
		},
		parent
	)
end
Meters.moneyLabel = HudParts.label(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -62, 0, 0),
		Size = UDim2.fromOffset(340, 64),
		TextSize = 56,
		Text = "$0.00",
		TextColor3 = HudParts.MONEY_GREEN,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.6,
	},
	right
)
icon(right, 2, "💰")
Meters.apLabel = HudParts.label(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -62, 0, 62),
		Size = UDim2.fromOffset(340, 56),
		TextSize = 46,
		Text = "0",
		TextColor3 = HudParts.MONEY_GREEN,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextStrokeTransparency = 0.6,
	},
	right
)
icon(right, 62, "👽")

-- reputation: thin track with a chevron marker, thumbs-up icon
local repTrack = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -66, 0, 148),
		Size = UDim2.fromOffset(240, 7),
		BackgroundColor3 = Color3.fromRGB(200, 200, 200),
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
	},
	right
)
Meters.repMarker = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.6, 0, 0, -8),
		Size = UDim2.fromOffset(11, 11),
		Rotation = 45,
		BackgroundColor3 = HudParts.WHITE,
		BorderSizePixel = 0,
	},
	repTrack
) -- marker (diamond)
Meters.thumbs = icon(right, 120, "👍", 40)

-- suspicion: 3 segments + red eye (drawn so it can be tinted)., the permanent part from installed
-- alien tech is striped; incident spikes fill solid on top of it
local function stripes(n: number): NumberSequence
	local kp = { NumberSequenceKeypoint.new(0, 0.45) }
	for k = 1, n - 1 do
		local t = k / n
		local odd = k % 2 == 1
		table.insert(kp, NumberSequenceKeypoint.new(t - 0.001, if odd then 0.45 else 1))
		table.insert(kp, NumberSequenceKeypoint.new(t, if odd then 1 else 0.45))
	end
	table.insert(kp, NumberSequenceKeypoint.new(1, if n % 2 == 1 then 0.45 else 1))
	return NumberSequence.new(kp)
end
local segs: { Frame } = {}
Meters.segFills = {} :: { Frame }
Meters.segBases = {} :: { Frame }
for i = 1, 3 do
	local seg = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(1, -306 + (i - 1) * 81, 0, 194),
			Size = UDim2.fromOffset(78, 13),
			BackgroundColor3 = Color3.fromRGB(190, 190, 190),
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
		},
		right
	)
	local fill = UI.make(
		"Frame",
		{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(230, 50, 45), BorderSizePixel = 0 },
		seg
	)
	local base = UI.make(
		"Frame",
		{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(40, 10, 10), BorderSizePixel = 0, ZIndex = 2 },
		seg
	)
	UI.make("UIGradient", { Transparency = stripes(8), Rotation = 0 }, base)
	segs[i] = seg
	Meters.segFills[i] = fill
	Meters.segBases[i] = base
end
local eye = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -4, 0, 194),
		Size = UDim2.fromOffset(48, 30),
		BackgroundColor3 = Color3.fromRGB(200, 30, 40),
	},
	right
)
UI.corner(eye, 1)
local white = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.72, 0.62),
		BackgroundColor3 = Color3.fromRGB(250, 240, 240),
	},
	eye
)
UI.corner(white, 1)
Meters.pupil = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(15, 15),
		BackgroundColor3 = Color3.fromRGB(150, 15, 25),
	},
	eye
)
UI.corner(Meters.pupil, 1)

-- tap the eye / meter: what raises suspicion, what lowers it, what happens when it's full
local susHelp = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, 214),
		Size = UDim2.fromOffset(330, 236),
		BackgroundColor3 = Color3.fromRGB(25, 25, 32),
		BackgroundTransparency = 0.08,
		Visible = false,
		ZIndex = 20,
	},
	right
)
UI.corner(susHelp, 0.06)
UI.make("UIStroke", { Thickness = 2, Color = Color3.fromRGB(200, 30, 40) }, susHelp)
UI.make("TextLabel", {
	Position = UDim2.fromOffset(12, 8),
	Size = UDim2.new(1, -24, 1, -16),
	BackgroundTransparency = 1,
	FontFace = UI.FACE,
	TextSize = 15,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextColor3 = HudParts.WHITE,
	ZIndex = 21,
	RichText = true,
	Text = "<b>👁 HUMAN SUSPICION</b>\n"
		.. "<font color='#ff8080'>Goes UP:</font> a human sees goo (+5), sees you take a photo (+10), wrong change or fuel, Snoop Plushie sales. Striped part = alien tech you installed (stays).\n"
		.. "<font color='#80ff99'>Goes DOWN:</font> every sale, time passing, Memory Fog tech. Resets each morning.\n"
		.. "<font color='#ffd060'>FULL:</font> agents raid the station and take Alien Points and cash.\n<i>Tap to close</i>",
}, susHelp)
local susBtn = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, 0, 0, 194),
		Size = UDim2.fromOffset(310, 40),
		BackgroundTransparency = 1,
		Text = "",
		ZIndex = 19,
	},
	right
)
susBtn.Activated:Connect(function()
	susHelp.Visible = not susHelp.Visible
end)
susHelp.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		susHelp.Visible = false
	end
end)

return Meters
