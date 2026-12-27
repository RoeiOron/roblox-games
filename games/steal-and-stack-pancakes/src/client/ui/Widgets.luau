--!strict
-- The small pieces every window is made of.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local PancakeKinds = require(Shared.logic.PancakeKinds)

local Client = script.Parent.Parent
local Theme = require(Client.ui.Theme)

local Widgets = {}

function Widgets.corner(obj: GuiObject, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = obj
end

function Widgets.stroke(obj: GuiObject, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
end

-- Dark outline around text, so it reads on any background.
function Widgets.outline(l: GuiObject, thickness: number?, color: Color3?)
	local st = Instance.new("UIStroke")
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	st.Color = color or Color3.fromRGB(40, 20, 10)
	st.Thickness = math.max(1, (thickness or 2) * 0.6)
	st.Parent = l
end

-- A window background with brick studs tiled over it.
function Widgets.studPanel(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundColor3 = Color3.fromRGB(245, 222, 185)
	f.BorderSizePixel = 0
	Widgets.corner(f, 14)
	Widgets.stroke(f, Theme.BORDER, 4)
	f.Parent = parent
	local tile = Instance.new("ImageLabel")
	tile.Name = "Studs"
	tile.Size = UDim2.fromScale(1, 1)
	tile.BackgroundTransparency = 1
	tile.Image = Theme.STUDS
	tile.ScaleType = Enum.ScaleType.Tile
	tile.TileSize = UDim2.fromOffset(96, 96)
	tile.ImageTransparency = 0.8
	tile.ImageColor3 = Color3.fromRGB(215, 175, 120)
	Widgets.corner(tile, 12)
	tile.Parent = f
	return f
end

function Widgets.card(parent: Instance, name: string, size: UDim2, pos: UDim2, anchor: Vector2?): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = anchor or Vector2.zero
	f.BackgroundColor3 = Theme.CREAM
	f.BorderSizePixel = 0
	Widgets.corner(f, 14)
	Widgets.stroke(f, Theme.SYRUP, 3)
	f.Parent = parent
	return f
end

function Widgets.label(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	pos: UDim2,
	textSize: number,
	color: Color3?,
	align: Enum.TextXAlignment?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.Size = size
	l.Position = pos
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = Theme.FONT
	l.TextSize = textSize
	l.TextColor3 = color or Theme.BROWN
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Parent = parent
	return l
end

-- Shrinks a little while pressed.
function Widgets.button(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	pos: UDim2,
	color: Color3,
	textColor: Color3?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.BorderSizePixel = 0
	b.Text = text
	b.Font = Theme.FONT
	b.TextSize = 18
	b.TextColor3 = textColor or Theme.BROWN
	b.AutoButtonColor = true
	Widgets.corner(b, 10)
	b.Parent = parent
	b.MouseButton1Down:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.06), { Size = size - UDim2.fromOffset(4, 4) }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(b, TweenInfo.new(0.1), { Size = size }):Play()
	end)
	return b
end

-- A progress bar. Returns the frame, the fill and the text on it. Hidden until it is needed.
function Widgets.bar(
	parent: Instance,
	name: string,
	size: UDim2,
	pos: UDim2,
	fillColor: Color3,
	strokeColor: Color3
): (Frame, Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = size
	f.Position = pos
	f.AnchorPoint = Vector2.new(0.5, 1)
	f.BackgroundColor3 = Color3.fromRGB(60, 40, 30)
	f.BorderSizePixel = 0
	f.Visible = false
	Widgets.corner(f, 12)
	Widgets.stroke(f, strokeColor, 3)
	f.Parent = parent
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = fillColor
	fill.BorderSizePixel = 0
	Widgets.corner(fill, 12)
	fill.Parent = f
	local t =
		Widgets.label(f, "Text", "", UDim2.fromScale(1, 1), UDim2.new(), 18, Theme.CREAM, Enum.TextXAlignment.Center)
	t.ZIndex = 2
	return f, fill, t
end

-- A round picture of a pancake.
function Widgets.kindIcon(parent: Instance, kind: string, size: number, pos: UDim2, z: number): GuiObject
	local disc = Instance.new("Frame")
	disc.Size = UDim2.fromOffset(size, size)
	disc.Position = pos
	disc.BackgroundColor3 = (PancakeKinds.style(kind))
	disc.BorderSizePixel = 0
	disc.ZIndex = z
	Widgets.corner(disc, size // 2)
	Widgets.stroke(disc, Theme.BROWN, 2)
	disc.Parent = parent
	local decal = PancakeKinds.decal(kind)
	if decal then
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(0.86, 0.86)
		img.Position = UDim2.fromScale(0.07, 0.07)
		img.Image = "rbxassetid://" .. decal
		img.ScaleType = Enum.ScaleType.Fit
		img.ZIndex = z + 1
		img.Parent = disc
	end
	return disc
end

return Widgets
