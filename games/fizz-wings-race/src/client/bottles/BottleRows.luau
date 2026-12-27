--!strict
-- Builds the lists and one row of them, with its turning model.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local Store: any = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local BottlesState = require(script.Parent.BottlesState)
type Row = BottlesState.Row

type Pieces = { label: Instance }

local BuyBottles = require(script.Parent.BuyBottles)

local BottleRows = {}

-- Build
local function leftAligned(label: TextLabel, position: UDim2, size: UDim2): TextLabel
	label.AnchorPoint = Vector2.zero
	label.Position = position
	label.Size = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	return label
end

function BottleRows.makeList(content: Frame, top: number, name: string): ScrollingFrame
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = name
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(0, top)
	scroll.Size = UDim2.new(1, 0, 1, -top)
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 8) -- room for the tilted NEW! tags above the first row
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 12)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, BottlesState.LOOK.RowGap or BottlesState.B.RowGap)
	layout.Parent = scroll
	scroll.Visible = false
	scroll.Parent = content
	return scroll
end

-- every row shows the REAL in-game model of that drink / wings, turning slowly in a ViewportFrame:
-- ReplicatedStorage.BottleIconModels (copy of ServerStorage.BottleModels) /
-- ReplicatedStorage.WingIconModels (both sides of ReplicatedStorage.WingModels, anchored in the
-- WingForge "Spread" pose, built once in Edit), named by the Config Id. Falls back to the drawn
-- ShopArt icon when there is no model.
BottleRows.spinning = {} :: { { cam: Camera, focus: Vector3, dist: number, dir: Vector3 } }
local function modelArt(tile: Frame, folderName: string, id: string?): GuiObject?
	local folder = ReplicatedStorage:FindFirstChild(folderName)
	local template = if folder and id then folder:FindFirstChild(id) else nil
	if not (template and template:IsA("Model")) then
		return nil
	end
	local vf = Instance.new("ViewportFrame")
	vf.Name = "Art"
	vf.BackgroundTransparency = 1
	vf.Ambient = Color3.fromRGB(190, 190, 200)
	vf.LightColor = Color3.new(1, 1, 1)
	vf.LightDirection = Vector3.new(-0.5, -1, -0.6)
	local model = template:Clone()
	for _, d in ipairs(model:GetDescendants()) do
		if
			d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("Sound")
			or d:IsA("ParticleEmitter")
			or d:IsA("Trail")
			or d:IsA("Beam")
		then
			d:Destroy()
		end
	end
	model:PivotTo(CFrame.new())
	model.Parent = vf
	local box, size = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 28
	local radius = math.max(size.X, size.Y, size.Z) * (if folderName == "WingIconModels" then 0.47 else 0.56)
	local dist = radius / math.tan(math.rad(14))
	local dir = Vector3.new(0.6, 0.25, 1).Unit
	if size.Z < size.X * 0.6 then -- a flat flask: face its broad side
		dir = Vector3.new(0.3, 0.2, 1).Unit
	elseif size.X < size.Z * 0.6 then
		dir = Vector3.new(1, 0.2, 0.3).Unit
	end
	if folderName == "WingIconModels" then -- look at the broad face of the wings: along their thinnest axis
		if size.X <= size.Y and size.X <= size.Z then
			dir = Vector3.new(1, 0.12, 0.25).Unit
		elseif size.Z <= size.Y then
			dir = Vector3.new(0.25, 0.12, 1).Unit
		else
			dir = Vector3.new(0.2, 1, 0.25).Unit
		end
	end
	local front = template:GetAttribute("IconDir") -- a model can say where to look from
	if typeof(front) == "Vector3" then
		dir = front.Unit
	end
	cam.CFrame = CFrame.lookAt(box.Position + dir * dist, box.Position)
	cam.Parent = vf
	vf.CurrentCamera = cam
	vf.Parent = tile
	table.insert(BottleRows.spinning, { cam = cam, focus = box.Position, dist = dist, dir = dir })
	return vf
end

function BottleRows.makeRow(
	scroll: ScrollingFrame,
	pieces: Pieces,
	tabKey: string,
	index: number,
	rowName: string,
	nameText: string,
	infoText: string,
	artKind: string,
	isNew: boolean,
	robuxKey: string?,
	modelFolder: string?,
	modelId: string?
): Row
	local rowHeight: number = BottlesState.LOOK.RowHeight or BottlesState.B.RowHeight
	local priceLook = BottlesState.LOOK.Price
	local columnWidth: number = priceLook.Size.X
	local frame = Instance.new("Frame")
	frame.Name = rowName
	frame.LayoutOrder = index
	frame.Size = UDim2.new(1, 0, 0, rowHeight)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	local palette = BottlesState.LOOK.Palettes[(index - 1) % #BottlesState.LOOK.Palettes + 1]
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = BottlesState.LOOK.GradientRotation or 90
	gradient.Color = ColorSequence.new(palette[1], palette[2])
	gradient.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, BottlesState.STYLE.CornerRadius)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = BottlesState.normalStroke
	stroke.Thickness = BottlesState.STYLE.StrokeThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame

	local tileSize = rowHeight - BottlesState.LOOK.TilePad * 2
	if BottlesState.LOOK.Studs then
		ShopSkin.studs(frame, BottlesState.SKIN, BottlesState.LOOK.StudsWidth) -- the faint Lego-stud squares across the row
	end
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, BottlesState.LOOK.TilePad + 2, 0.5, 0)
	tile.Size = UDim2.fromOffset(tileSize, tileSize)
	tile.BackgroundColor3 = Color3.new(1, 1, 1)
	tile.BackgroundTransparency = 0
	tile.BorderSizePixel = 0
	tile.Parent = frame
	local tileCorner = Instance.new("UICorner")
	tileCorner.CornerRadius = UDim.new(0.2, 0)
	tileCorner.Parent = tile
	local tileGradient = Instance.new("UIGradient")
	tileGradient.Rotation = 90
	tileGradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), palette[1]:Lerp(Color3.new(1, 1, 1), 0.62))
	tileGradient.Parent = tile
	local tileStroke = Instance.new("UIStroke")
	tileStroke.Color = palette[2]:Lerp(Color3.new(0, 0, 0), 0.5)
	tileStroke.Thickness = 2.5
	tileStroke.Parent = tile
	-- Wings rows show a wind orb picture per wing (ShopUiConfig.WingOrbs), effects grow with its Level. No
	-- picture uploaded yet = the 3D model as before.
	local orb = if tabKey == BottlesState.TAB_WINGS and modelId then ShopUiConfig.WingOrbs.Images[modelId] else nil
	local art: GuiObject
	if orb and orb ~= "" then
		local O = ShopUiConfig.WingOrbs
		local level: number = O.Levels[modelId :: string] or 0
		art = ShopSkin.art(tile, BottlesState.SKIN, { Kind = artKind, Color = palette[1], Image = orb }, "", 26)
		if level >= O.BorderFrom then -- gold glowing rim round the tile, brighter per level
			local rim = Instance.new("UIStroke")
			rim.Color = O.BorderColor
			rim.Thickness = O.BorderThickness + (level - O.BorderFrom)
			rim.Transparency = math.max(0, 0.45 - 0.15 * (level - O.BorderFrom))
			rim.Parent = tile
		end
		if level >= O.PulseFrom then -- the top orbs breathe so they catch the eye (the starter ones stay still)
			local pulse = Instance.new("UIScale")
			pulse.Parent = art
			local amp = O.PulseScale * (1 + (level - O.PulseFrom) * 0.5)
			TweenService:Create(
				pulse,
				TweenInfo.new(O.PulseSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
				{ Scale = 1 + amp }
			):Play()
		end
	else
		-- one distinct 3D icon per drink / wings: ShopArt builders.drink / builders.wings, n = the Config index
		art = (if modelFolder then modelArt(tile, modelFolder, modelId) else nil)
			or ShopSkin.art(tile, BottlesState.SKIN, { Kind = artKind, Color = palette[1], N = index }, "", 26)
	end
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	-- the orb pictures carry their rays / sparkles round a small ball: draw them bigger so the ball fills the tile
	local artScale = if orb and orb ~= "" then ShopUiConfig.WingOrbs.Scale else 0.92
	art.Size = UDim2.fromScale(artScale, artScale)
	local textX = tileSize + BottlesState.LOOK.TilePad * 2 + 10

	local textWidth = UDim2.new(1, -(textX + columnWidth + 24), 0.5, -4)
	local T = BottlesState.LOOK.Text or { NameY = 0.04, NameH = 0.5, InfoY = 0.52, InfoH = 0.4 }
	local name = leftAligned(
		pieces.label:Clone() :: TextLabel,
		UDim2.new(0, textX, T.NameY, 0),
		UDim2.new(textWidth.X.Scale, textWidth.X.Offset, T.NameH, 0)
	)
	name.Name = "Name"
	name.Text = nameText
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Parent = frame
	local info = leftAligned(
		pieces.label:Clone() :: TextLabel,
		UDim2.new(0, textX, T.InfoY, 0),
		UDim2.new(textWidth.X.Scale, textWidth.X.Offset, T.InfoH, 0)
	)
	info.Name = "Info"
	info.Text = infoText
	info.TextColor3 = BottlesState.LOOK.InfoColor
	info.Parent = frame

	-- right side: owned = a small EQUIP / EQUIPPED button; not owned = yellow price button over the purple Robux button
	local equipSize: Vector2 = BottlesState.LOOK.EquipSize
	local equip, equipLabel = ShopSkin.bigButton(
		frame,
		BottlesState.SKIN,
		BottlesState.B.Equip,
		BottlesState.SKIN.BuyColors,
		UDim2.fromOffset(equipSize.X, equipSize.Y),
		function()
			BuyBottles.onEquip(tabKey, index)
		end
	)
	equip.Name = "Equip"
	equip.AnchorPoint = Vector2.new(1, 0.5)
	equip.Position = UDim2.new(1, -12, 0.5, 0)
	equip.Visible = false

	local box = Instance.new("Frame")
	box.Name = "Prices"
	box.BackgroundTransparency = 1
	box.AnchorPoint = Vector2.new(1, 0.5)
	box.Position = UDim2.new(1, -10, 0.5, 0)
	box.Size = UDim2.fromOffset(columnWidth, rowHeight - 12)
	local boxLayout = Instance.new("UIListLayout")
	boxLayout.FillDirection = Enum.FillDirection.Vertical
	boxLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	boxLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	boxLayout.SortOrder = Enum.SortOrder.LayoutOrder
	boxLayout.Padding = UDim.new(0, 6)
	boxLayout.Parent = box
	box.Parent = frame

	local price, priceLabel = ShopSkin.bigButton(
		box,
		BottlesState.SKIN,
		"",
		priceLook.Colors,
		UDim2.fromOffset(priceLook.Size.X, priceLook.Size.Y),
		function()
			BuyBottles.onBuy(tabKey, index)
		end
	)
	price.Name = "Price"
	price.LayoutOrder = 1
	priceLabel.TextColor3 = priceLook.TextColor

	local robux: GuiButton? = nil
	if robuxKey and Config.Products[robuxKey] then
		local button, label = ShopSkin.priceButton(box, BottlesState.SKIN, function()
			BuyBottles.onRobux(tabKey, index)
		end)
		button.Name = "Robux"
		button.LayoutOrder = 2
		button.Size = UDim2.fromOffset(priceLook.RobuxSize.X, priceLook.RobuxSize.Y)
		UiKit.SetGradient(button, priceLook.RobuxColors)
		ShopSkin.setPrice(button, label, Store.PriceText(false, robuxKey))
		robux = button
	end

	if isNew then
		local tag = ShopSkin.tag(frame, BottlesState.SKIN, BottlesState.LOOK.New.Text, BottlesState.LOOK.New.Color)
		tag.Position = UDim2.fromOffset(-10, -12)
	end

	frame.Parent = scroll
	return {
		index = index,
		stroke = stroke,
		frame = frame,
		equip = equip,
		equipLabel = equipLabel,
		priceBox = box,
		price = price,
		priceLabel = priceLabel,
		robux = robux,
	}
end

function BottleRows.contains(list: { number }?, value: number): boolean
	return list ~= nil and table.find(list, value) ~= nil
end

return BottleRows
