--!strict
-- The monitor, its wallpaper and taskbar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)

local Desktop = {}

Desktop.player = Players.LocalPlayer
Desktop.BOLD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
Desktop.HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
Desktop.WHITE = Color3.new(1, 1, 1)
Desktop.INK = Color3.fromRGB(25, 25, 30)

local gui = UI.screen("AlienScreen", 5)
Desktop.dim = UI.make(
	"Frame",
	{
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		Visible = false,
	},
	gui
)
UI.freeMouse(Desktop.dim)
local root = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1600, 900),
		BackgroundTransparency = 1,
	},
	Desktop.dim
)
local scale = UI.make("UIScale", {}, root)
-- the monitor fills the screen BELOW Roblox's top bar (phones: the menu/chat buttons never cover it)
local GuiService = game:GetService("GuiService")
local function rescale()
	local v = Workspace.CurrentCamera.ViewportSize
	local top = math.max(GuiService.TopbarInset.Max.Y, 0)
	local h = v.Y - top
	scale.Scale = math.clamp(math.min(v.X / 1680, h / 960), 0.3, 1.4)
	root.Position = UDim2.new(0.5, 0, 0, top + h / 2)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(rescale)
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

function Desktop.text(props: { [string]: any }, parent: Instance): TextLabel
	local l = UI.make(
		"TextLabel",
		{ BackgroundTransparency = 1, FontFace = Desktop.BOLD, TextColor3 = Desktop.WHITE, TextSize = 24 },
		parent
	)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end
function Desktop.button(props: { [string]: any }, parent: Instance): TextButton
	local b = UI.make(
		"TextButton",
		{
			AutoButtonColor = true,
			FontFace = Desktop.BOLD,
			TextColor3 = Desktop.WHITE,
			TextSize = 24,
			BorderSizePixel = 0,
		},
		parent
	)
	for k, v in props do
		(b :: any)[k] = v
	end
	return b
end

-- monitor bezel + screen
local bezel = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(58, 62, 52) }, root)
UI.corner(bezel, 0.025)
UI.make(
	"UIGradient",
	{ Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(110, 116, 100), Color3.fromRGB(60, 62, 54)) },
	bezel
)
Desktop.text(
	{
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -4),
		Size = UDim2.fromOffset(120, 26),
		Text = "XENOTEK",
		TextSize = 16,
		TextColor3 = Color3.fromRGB(150, 60, 50),
		FontFace = Desktop.HEAVY,
	},
	bezel
)
Desktop.screen = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(34, 30),
		Size = UDim2.new(1, -68, 1, -64),
		BackgroundColor3 = Color3.fromRGB(20, 30, 40),
		ClipsDescendants = true,
	},
	bezel
)

-- desktop wallpaper (our own: dusk sky, desert hills, the station silhouette, a lounging alien)
local wall = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, Desktop.screen)
UI.make(
	"UIGradient",
	{
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 140, 205)),
			ColorSequenceKeypoint.new(0.55, Color3.fromRGB(240, 186, 120)),
			ColorSequenceKeypoint.new(0.62, Color3.fromRGB(176, 120, 76)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 84, 56)),
		}),
	},
	wall
)
local sun = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.7, 0.22),
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = Color3.fromRGB(255, 230, 160),
		BackgroundTransparency = 0.1,
	},
	wall
)
UI.corner(sun, 1)
local house = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.38, 0.4),
		Size = UDim2.fromOffset(380, 150),
		BackgroundColor3 = Color3.fromRGB(60, 96, 146),
		BorderSizePixel = 0,
	},
	wall
)
local roof = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(420, 40),
		BackgroundColor3 = Color3.fromRGB(92, 74, 60),
		BorderSizePixel = 0,
	},
	house
)
Desktop.text(
	{
		Position = UDim2.fromScale(0.1, 0.12),
		Size = UDim2.fromScale(0.8, 0.3),
		Text = "TOTALLY NORMAL GAS",
		TextScaled = true,
		TextColor3 = Color3.fromRGB(230, 60, 50),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(245, 245, 240),
	},
	house
)
Desktop.text(
	{
		Position = UDim2.fromScale(0.52, 0.58),
		Size = UDim2.fromOffset(240, 200),
		Text = "👽",
		TextSize = 170,
		TextTransparency = 0.05,
	},
	wall
)
Desktop.text(
	{
		Position = UDim2.fromScale(0.08, 0.84),
		Size = UDim2.fromOffset(500, 40),
		Text = "XENOTEK OS — totally human software",
		TextSize = 20,
		TextColor3 = Color3.fromRGB(255, 240, 220),
		TextTransparency = 0.25,
		TextXAlignment = Enum.TextXAlignment.Left,
	},
	wall
)
-- the real wallpaper: an uploaded picture (Config.AlienPcWallpaper) covers the drawn one when it's set
if type(Config.AlienPcWallpaper) == "string" and Config.AlienPcWallpaper ~= "" then
	UI.make(
		"ImageLabel",
		{
			Name = "WallImage",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Image = Config.AlienPcWallpaper,
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 2,
		},
		wall
	)
	for _, c in wall:GetChildren() do
		if c:IsA("GuiObject") and c.Name ~= "WallImage" then
			c.Visible = false
		end
	end
end

-- taskbar
local bar = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = Color3.fromRGB(32, 106, 176),
		BorderSizePixel = 0,
		ZIndex = 50,
	},
	Desktop.screen
)
-- Exit: a Windows-style red X in the screen's top-right corner (it used to be a red EXIT button at the
-- bottom left of the taskbar). Square, red, white X, a thin white edge so it reads on the wallpaper;
-- big enough to hit on a phone.
Desktop.exitBtn = Desktop.button(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, 0, 0, 0),
		Size = UDim2.fromOffset(96, 64),
		BackgroundColor3 = Color3.fromRGB(215, 40, 40),
		Text = "X",
		TextSize = 40,
		FontFace = Desktop.HEAVY,
		ZIndex = 60,
	},
	Desktop.screen
)
UI.make(
	"UIStroke",
	{ Thickness = 2, Color = Desktop.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	Desktop.exitBtn
)
Desktop.exitBtn.MouseEnter:Connect(function()
	Desktop.exitBtn.BackgroundColor3 = Color3.fromRGB(240, 70, 60)
end)
Desktop.exitBtn.MouseLeave:Connect(function()
	Desktop.exitBtn.BackgroundColor3 = Color3.fromRGB(215, 40, 40)
end)
Desktop.idLabel = Desktop.text(
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.fromOffset(600, 40),
		Text = "",
		TextSize = 22,
		ZIndex = 51,
		RichText = true,
	},
	bar
)
Desktop.clockLabel = Desktop.text(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 0),
		Size = UDim2.fromOffset(260, 40),
		Text = "",
		TextSize = 18,
		ZIndex = 51,
		TextXAlignment = Enum.TextXAlignment.Right,
	},
	bar
)

-- app icons down the left
-- desktop icons: a column centred on the left edge (clear of Roblox's top-left buttons on phones)
Desktop.icons = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 18, 0.5, 0),
		Size = UDim2.fromOffset(110, 500),
		BackgroundTransparency = 1,
	},
	Desktop.screen
)
UI.make(
	"UIListLayout",
	{
		Padding = UDim.new(0, 14),
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	Desktop.icons
)

Desktop.endDay = Desktop.button(
	{
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -24, 1, -60),
		Size = UDim2.fromOffset(170, 56),
		BackgroundColor3 = Color3.fromRGB(46, 58, 50),
		Text = "End Day",
		TextSize = 24,
	},
	Desktop.screen
)
UI.make(
	"UIStroke",
	{ Thickness = 3, Color = Color3.fromRGB(150, 220, 140), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	Desktop.endDay
)
Desktop.endDay.TextStrokeTransparency = 0
UI.corner(Desktop.endDay, 0.2)

return Desktop
