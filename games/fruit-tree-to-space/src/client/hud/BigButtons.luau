--!strict
-- How a big button looks and how it is built.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

type Chunky = { button: TextButton, title: TextLabel, sub: TextLabel, dim: Frame, color: Color3 }

local HudParts = require(script.Parent.HudParts)

local BigButtons = {}

-- CHUNKY BUTTONS (bottom center). Two bars:
--   mainBar = Grow/Evolve + Sell (on the ground).
--              into the Upgrade Gear stall/window, GearShop, and SELL took its place)
--   climbBar = x2 Climb Speed, Sell Harvest, x2 Cash (while climbing / on your tree)
-- Look: bright color, lighter top (gradient), LEGO studs, thick black outline,
-- round icon on the left, big outlined title + price line.
local function darker(c: Color3, f: number): Color3
	return Color3.new(c.R * f, c.G * f, c.B * f)
end

local function makeBar(name: string, width: number): Frame
	local bar = Instance.new("Frame")
	bar.Name = name
	bar.AnchorPoint = Vector2.new(0.5, 1)
	bar.Position = UDim2.new(0.5, 0, 1, -16)
	bar.Size = UDim2.fromOffset(width, 82)
	bar.BackgroundTransparency = 1
	bar.Parent = HudParts.gui
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 14)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = bar
	Instance.new("UIScale").Parent = bar -- shrinks on small screens (see fitBars)
	return bar
end
BigButtons.mainBar = makeBar("MainBar", 530)
BigButtons.MAIN_BAR_SCALE = 0.85 -- the ground bar is a bit smaller than the climbing bar
BigButtons.climbBar = makeBar("ClimbBar", 800)
BigButtons.climbBar.Visible = false

function BigButtons.chunky(
	parent: Frame,
	name: string,
	order: number,
	color: Color3,
	width: number,
	iconText: string?,
	badge: string?
): Chunky
	local b = Instance.new("TextButton")
	b.Name = name
	b.LayoutOrder = order
	b.Text = ""
	b.AutoButtonColor = false
	b.Size = UDim2.fromOffset(width, 78)
	b.BackgroundColor3 = color
	b.Parent = parent
	HudParts.corner(b, 12)
	HudParts.stroke(b, Color3.fromRGB(15, 15, 20), 4)
	local grad = Instance.new("UIGradient")
	grad.Rotation = 90
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 180))
	grad.Parent = b

	-- LEGO studs pattern (little rounded squares, very transparent)
	local studs = Instance.new("Frame")
	studs.BackgroundTransparency = 1
	studs.ClipsDescendants = true
	studs.Size = UDim2.fromScale(1, 1)
	studs.Parent = b
	for x = 0, math.ceil(width / 26) do
		for y = 0, 2 do
			local s = Instance.new("Frame")
			s.Size = UDim2.fromOffset(13, 13)
			s.Position = UDim2.fromOffset(7 + x * 26, 7 + y * 26)
			s.BackgroundTransparency = 1
			s.Parent = studs
			HudParts.corner(s, 3)
			local ss = Instance.new("UIStroke")
			ss.Color = Color3.new(1, 1, 1)
			ss.Transparency = 0.72
			ss.Thickness = 2
			ss.Parent = s
		end
	end

	local left = 14
	if iconText then
		local circle = Instance.new("Frame")
		circle.Size = UDim2.fromOffset(60, 60)
		circle.Position = UDim2.new(0, 8, 0.5, -30)
		circle.BackgroundColor3 = darker(color, 0.55)
		circle.ZIndex = 2
		circle.Parent = b
		HudParts.corner(circle, 30)
		HudParts.stroke(circle, Color3.fromRGB(255, 225, 120), 3)
		local icon = Instance.new("TextLabel")
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.fromScale(0.75, 0.75)
		icon.Position = UDim2.fromScale(0.125, 0.125)
		icon.TextScaled = true
		icon.FontFace = Config.FONT
		icon.Text = iconText
		icon.ZIndex = 3
		icon.Parent = circle
		if badge then
			local tag = Instance.new("TextLabel")
			tag.BackgroundTransparency = 1
			tag.AnchorPoint = Vector2.new(0.5, 0.5)
			tag.Position = UDim2.fromScale(0.5, 0.9)
			tag.Size = UDim2.fromOffset(34, 20)
			tag.FontFace = Config.FONT
			tag.TextSize = 18
			tag.TextColor3 = Color3.new(1, 1, 1)
			tag.Text = badge
			tag.ZIndex = 4
			tag.Parent = circle
			local ts = Instance.new("UIStroke")
			ts.Thickness = 2
			ts.Parent = tag
		end
		left = 76
	end

	local function label(y: number, h: number, maxSize: number, color: Color3, thickness: number): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(left, y)
		l.Size = UDim2.new(1, -left - 10, 0, h)
		l.FontFace = Config.FONT
		l.TextScaled = true
		l.TextColor3 = color
		l.ZIndex = 3
		l.Parent = b
		local c = Instance.new("UITextSizeConstraint")
		c.MaxTextSize = maxSize
		c.Parent = l
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(15, 15, 20)
		s.Thickness = thickness
		s.Parent = l
		return l
	end
	local title = label(7, 38, 34, Color3.new(1, 1, 1), 3)
	local sub = label(46, 24, 22, Color3.fromRGB(255, 240, 160), 2)

	-- dark cover = "can't afford / not available"
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.5
	dim.ZIndex = 5
	dim.Visible = false
	dim.Parent = b
	HudParts.corner(dim, 12)

	-- feel: grow a bit on hover, squish on press
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local function to(v: number)
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.05)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.92)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.05)
	end)

	return { button = b, title = title, sub = sub, dim = dim, color = color }
end

return BigButtons
