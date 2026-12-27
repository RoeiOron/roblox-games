--!strict
-- Tiles in the top right corner, and the ON / OFF tag.

local ShopSkin = require(script.Parent.Parent.Parent.shop.ShopSkin)

local SkinBasics = require(script.Parent.SkinBasics)

local CornerButtons = {}

function CornerButtons.rainbow(label: TextLabel)
	local colors: { Color3 } = SkinBasics.UI.Rainbow
	local points: { ColorSequenceKeypoint } = {}
	for i, c in ipairs(colors) do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(points)
	g.Parent = label
end

-- SHAKE / AUTO / AUTO REBIRTH / EVENT: square tiles in the left menu's frame, two per row in one
-- holder at the end of the column. The original TextButton stays (HudController / ShakeController /
-- EventController keep driving it); its Label is hidden and mirrored: "AUTO: ON" -> an ON / OFF tag on
-- the tile, the tile colour is still set by HudController (green on, red off).
function CornerButtons.tileHolder(right: Frame): Frame
	local R = SkinBasics.S.Right
	local found = right:FindFirstChild("SkinTiles")
	if found and found:IsA("Frame") then
		return found
	end
	local holder = Instance.new("Frame")
	holder.Name = "SkinTiles"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(R.Width, R.Tile)
	holder.LayoutOrder = 50
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(R.Tile, R.Tile)
	grid.CellPadding = UDim2.fromOffset(R.TileGap, R.TileGap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirection = Enum.FillDirection.Horizontal
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Left
	grid.VerticalAlignment = Enum.VerticalAlignment.Top
	grid.Parent = holder
	holder.Parent = right
	return holder
end

-- the top-right corner holder (the EVENT tile): its own frame on Root, right-aligned, under Roblox's
-- top bar
function CornerButtons.topRightHolder(right: Frame): Frame
	local R = SkinBasics.S.Right
	local root = right.Parent :: Instance
	local found = root:FindFirstChild("SkinTopRight")
	if found and found:IsA("Frame") then
		return found
	end
	local holder = Instance.new("Frame")
	holder.Name = "SkinTopRight"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 0)
	holder.Position = UDim2.new(1, -12, 0, 64)
	holder.Size = UDim2.fromOffset(R.Width, R.Tile)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(R.Tile, R.Tile)
	grid.CellPadding = UDim2.fromOffset(R.TileGap, R.TileGap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Right
	grid.Parent = holder
	holder.Parent = root
	-- the offer column must start BELOW the event tile (it is centred at 42% height and overlapped it on a
	-- 786 px screen): when the screen is tall enough, the column hangs from just under the tile; on a
	-- short screen it stays centred and the tile goes up into the top bar row instead.
	local basePos, baseAnchor = right.Position, right.AnchorPoint
	local function place()
		local rootGui = root :: GuiObject
		local top = 64 + R.Tile + R.Gap
		local need = top + right.AbsoluteSize.Y + 150
		if rootGui.AbsoluteSize.Y >= need then
			right.AnchorPoint = Vector2.new(baseAnchor.X, 0)
			right.Position = UDim2.new(basePos.X.Scale, basePos.X.Offset, 0, top)
			holder.Position = UDim2.new(1, -12, 0, 64)
		else
			right.AnchorPoint = baseAnchor
			right.Position = basePos
			holder.Position = UDim2.new(1, -(12 + R.Width + R.Gap), 0, 6)
		end
	end
	place();
	(root :: GuiObject):GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	right:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	return holder
end

-- HudController measures the column from its children's Size.Y.Offset, so the holder's height follows the tiles that show.
local function holderFit(holder: Frame)
	local R = SkinBasics.S.Right
	local shown = 0
	for _, c in ipairs(holder:GetChildren()) do
		if c:IsA("GuiObject") and c.Visible then
			shown += 1
		end
	end
	local rows = math.ceil(shown / 2)
	holder.Size = UDim2.fromOffset(R.Width, if rows > 0 then rows * R.Tile + (rows - 1) * R.TileGap else 0)
	holder.Visible = rows > 0
end

function CornerButtons.skinTile(button: GuiButton, look: any, holder: Frame)
	local R = SkinBasics.S.Right
	button.Text = ""
	button.ClipsDescendants = false
	button.Size = UDim2.fromOffset(R.Tile, R.Tile)
	button.BackgroundColor3 = SkinBasics.WHITE
	button.BackgroundTransparency = 0
	local gradient = button:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = button
	if look.Colors then
		gradient.Color = ColorSequence.new(look.Colors[1], look.Colors[2])
	end
	SkinBasics.frameTile(button, look.Top)

	local label = button:FindFirstChild("Label")
	if label and label:IsA("GuiObject") then
		label.Visible = false -- the old one-line text; the caption + tag below replace it
		label:GetPropertyChangedSignal("Visible"):Connect(function()
			if label.Visible then
				label.Visible = false
			end
		end)
	end

	local art = ShopSkin.art(button, SkinBasics.UI, look.Art, "", 40)
	art.Name = "SkinArt"
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, SkinBasics.S.Icon.Y)
	art.Size = UDim2.fromScale(SkinBasics.S.Icon.Size, SkinBasics.S.Icon.Size)
	SkinBasics.setZ(art, 2)

	local twoLines = string.find(look.Caption, "\n", 1, true) ~= nil
	local caption = SkinBasics.bigText(button, look.Caption, SkinBasics.S.Caption.Max, SkinBasics.S.Caption.Stroke)
	caption.Name = "SkinCaption"
	caption.AnchorPoint = Vector2.new(0.5, 0.5)
	caption.Position = UDim2.fromScale(0.5, if twoLines then 0.8 else SkinBasics.S.Caption.Y)
	caption.Size = UDim2.fromScale(1.0, if twoLines then 0.38 else SkinBasics.S.Caption.Height)
	caption.TextColor3 = SkinBasics.WHITE
	caption.TextScaled = true
	SkinBasics.cap(caption, SkinBasics.S.Caption.Max)
	SkinBasics.setZ(caption, 3)

	-- ON / OFF tag (only the AUTO tiles have a state in their old text: "AUTO: ON")
	local tag = SkinBasics.bigText(button, "", SkinBasics.S.NewTag.Max, 3.5)
	tag.Name = "SkinState"
	tag.AnchorPoint = Vector2.new(1, 0)
	tag.Position = UDim2.new(1, -5, 0, 4) -- inside the tile (a tag poking out would sit on the tile above)
	tag.Size = UDim2.fromOffset(SkinBasics.S.NewTag.Width - 10, SkinBasics.S.NewTag.Height - 4)
	tag.Visible = false
	SkinBasics.setZ(tag, 4)
	local function sync()
		local old = if label and label:IsA("TextLabel") then label.Text else ""
		local state = string.match(string.upper(old), ":%s*(%a+)%s*$")
		tag.Visible = state ~= nil
		if state then
			tag.Text = state
			tag.TextColor3 = if state == "ON" then R.TileOnColor else R.TileOffColor
		end
	end
	if label and label:IsA("TextLabel") then
		label:GetPropertyChangedSignal("Text"):Connect(sync)
	end
	sync()

	button.Parent = holder
	button:GetPropertyChangedSignal("Visible"):Connect(function()
		holderFit(holder)
	end)
	holderFit(holder)
end

return CornerButtons
