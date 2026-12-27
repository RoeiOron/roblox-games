--!strict
-- Tile frame, outline, gradient and text used by every button on the screen.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local ShopSkin = require(script.Parent.Parent.Parent.shop.ShopSkin)

local SkinBasics = {}

SkinBasics.S = ShopUiConfig.HudSkin
SkinBasics.UI = ShopUiConfig.Ui
SkinBasics.WHITE = Color3.new(1, 1, 1)

local function lighten(c: Color3, t: number): Color3
	return c:Lerp(SkinBasics.WHITE, t)
end

function SkinBasics.setZ(root: Instance, z: number)
	if root:IsA("GuiObject") then
		root.ZIndex = z
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = z
		end
	end
end

function SkinBasics.cap(label: TextLabel, max: number)
	local c = label:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.MinTextSize = 1
	c.Parent = label
end

function SkinBasics.setGradient(obj: GuiObject, colors: { Color3 }, rotation: number)
	local g = obj:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	g.Color = ColorSequence.new(colors[1], colors[2])
	g.Rotation = rotation
	g.Parent = obj
	obj.BackgroundColor3 = SkinBasics.WHITE
	obj.BackgroundTransparency = 0
end

-- Thick dark outer frame, rounded corners, bright inner rim and the stud squares. top = the tile's top
-- colour.
function SkinBasics.frameTile(obj: GuiObject, top: Color3)
	local stroke = obj:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = SkinBasics.S.FrameColor
	stroke.Thickness = SkinBasics.S.FrameThickness
	stroke.LineJoinMode = Enum.LineJoinMode.Round
	stroke.Transparency = 0
	stroke.Parent = obj
	local corner = obj:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, SkinBasics.S.Corner)
	corner.Parent = obj

	local studs = Instance.new("Frame") -- S.Studs = false: no stud squares, the frame stays empty (kept so the z-order code below is unchanged)
	studs.Name = "SkinStuds"
	studs.BackgroundTransparency = 1
	studs.Size = UDim2.fromScale(1, 1)
	studs.ClipsDescendants = true
	studs.Active = false
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(SkinBasics.S.StudCell, SkinBasics.S.StudCell)
	grid.CellPadding = UDim2.new()
	grid.Parent = studs
	local w = math.max(obj.Size.X.Offset, SkinBasics.S.Cell)
	local h = math.max(obj.Size.Y.Offset, SkinBasics.S.Cell)
	local count = math.ceil(w / SkinBasics.S.StudCell) * math.ceil(h / SkinBasics.S.StudCell)
	for _ = 1, if SkinBasics.S.Studs == false then 0 else math.min(count, 60) do
		local cell = Instance.new("Frame")
		cell.BackgroundTransparency = 1
		local sq = Instance.new("Frame")
		sq.AnchorPoint = Vector2.new(0.5, 0.5)
		sq.Position = UDim2.fromScale(0.5, 0.5)
		sq.Size = UDim2.fromScale(SkinBasics.S.StudFill, SkinBasics.S.StudFill)
		sq.BackgroundTransparency = 1
		local line = Instance.new("UIStroke")
		line.Color = SkinBasics.WHITE
		line.Transparency = SkinBasics.S.StudAlpha
		line.Thickness = 2
		line.Parent = sq
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0, 3)
		round.Parent = sq
		sq.Parent = cell
		cell.Parent = studs
	end
	studs.Parent = obj
	SkinBasics.setZ(studs, 1)

	local rim = Instance.new("Frame")
	rim.Name = "SkinRim"
	rim.BackgroundTransparency = 1
	rim.Position = UDim2.fromOffset(SkinBasics.S.RimInset, SkinBasics.S.RimInset)
	rim.Size = UDim2.new(1, -SkinBasics.S.RimInset * 2, 1, -SkinBasics.S.RimInset * 2)
	local rimStroke = Instance.new("UIStroke")
	rimStroke.Color = lighten(top, 0.55)
	rimStroke.Thickness = SkinBasics.S.RimThickness
	rimStroke.Transparency = SkinBasics.S.RimAlpha
	rimStroke.Parent = rim
	local rimCorner = Instance.new("UICorner")
	rimCorner.CornerRadius = UDim.new(0, math.max(2, SkinBasics.S.Corner - SkinBasics.S.RimInset))
	rimCorner.Parent = rim
	rim.Parent = obj
	SkinBasics.setZ(rim, 1)
end

function SkinBasics.bigText(parent: Instance, text: string, max: number, stroke: number): TextLabel
	local t = ShopSkin.text(parent, SkinBasics.UI, text, nil, max)
	local s = t:FindFirstChildOfClass("UIStroke")
	if s then
		s.Thickness = stroke
	end
	return t
end

return SkinBasics
