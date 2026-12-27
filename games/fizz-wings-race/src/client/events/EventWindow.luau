--!strict
-- Builds the event window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)

local EventState = require(script.Parent.EventState)
local EventShop = require(script.Parent.EventShop)

local EventWindow = {}

local function makeList(content: Frame, top: number, name: string): ScrollingFrame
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
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingLeft = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, EventState.B.RowGap)
	layout.Parent = scroll
	scroll.Parent = content
	return scroll
end

local function card(scroll: ScrollingFrame, order: number, height: number): (Frame, UIStroke)
	local frame = Instance.new("Frame")
	frame.LayoutOrder = order
	frame.Size = UDim2.new(1, 0, 0, height)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BorderSizePixel = 0
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color =
		ColorSequence.new(EventState.H.Colors.Night:Lerp(EventState.PURPLE, 0.35), EventState.H.Colors.Night)
	gradient.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, EventState.STYLE.CornerRadius)
	corner.Parent = frame
	local stroke = Instance.new("UIStroke")
	stroke.Color = EventState.STYLE.StrokeColor
	stroke.Thickness = EventState.STYLE.StrokeThickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = frame
	frame.Parent = scroll
	return frame, stroke
end

local function textLabel(
	template: TextLabel,
	parent: Instance,
	text: string,
	position: UDim2,
	size: UDim2,
	color: Color3?
): TextLabel
	local label = template:Clone()
	label.AnchorPoint = Vector2.zero
	label.Position = position
	label.Size = size
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = text
	label.Visible = true
	if color then
		label.TextColor3 = color
	end
	label.Parent = parent
	return label
end

function EventWindow.build(hud: Instance)
	local root = hud:WaitForChild("Root")
	local right = root:WaitForChild("Right")
	local left = root:WaitForChild("Left")
	local counters = left:WaitForChild("Counters")
	local buttonTemplate = right:WaitForChild("PassAd") :: GuiButton
	local winsTemplate = counters:WaitForChild("WinsCount") :: TextLabel
	local labelTemplate = counters:WaitForChild("RebirthCount") :: TextLabel

	-- counter (last row of the counters)
	local c = labelTemplate:Clone()
	c.Name = "PumpkinCount"
	c.LayoutOrder = 1000
	c.TextColor3 = EventState.ORANGE
	c.Visible = false
	c.Parent = counters
	EventState.counter = c
	EventState.countersBase[counters] = (counters :: Frame).Size
	EventState.countersBase[left] = (left :: Frame).Size

	-- the EVENT button (top of the right column)
	local button = buttonTemplate:Clone()
	button.Name = "EventButton"
	button.LayoutOrder = -10
	button.Visible = false
	button.Parent = right
	local label = button:WaitForChild("Label") :: TextLabel
	label.Visible = true
	label.Text = EventState.UI.Button
	UiKit.SetGradient(button, { EventState.ORANGE, EventState.PURPLE })
	EventState.eventButton = button
	EventState.eventLabel = label

	-- the window: a clone of the Gear window's frame (title bar, close button, size), new content
	local gear = root:WaitForChild("Window_Bottles") :: Frame
	local window = gear:Clone()
	window.Name = "Window_Event"
	window.Visible = false
	local content = window:WaitForChild("Content") :: Frame
	for _, child in ipairs(content:GetChildren()) do
		child:Destroy()
	end
	local titleBar = window:WaitForChild("TitleBar")
	local title = titleBar:FindFirstChild("Title")
	if title and title:IsA("TextLabel") then
		title.Text = EventState.UI.Title
	end
	UiKit.SetGradient(titleBar, { EventState.ORANGE, EventState.ORANGE:Lerp(EventState.PURPLE, 0.5) })
	window.Parent = root
	EventState.windowFrame = window

	-- tabs
	local count = #EventState.UI.Tabs
	for i, def in ipairs(EventState.UI.Tabs) do
		local tab = buttonTemplate:Clone()
		tab.Name = "Tab_" .. def.Key
		tab.AnchorPoint = Vector2.zero
		tab.Position = UDim2.new((i - 1) / count, (i - 1) * EventState.B.TabGap / count, 0, 0)
		tab.Size = UDim2.new(1 / count, -EventState.B.TabGap * (count - 1) / count, 0, EventState.B.TabHeight)
		tab.LayoutOrder = 0
		tab.Visible = true
		tab.Parent = content
		local tl = tab:WaitForChild("Label") :: TextLabel
		tl.Visible = true
		tl.Text = def.Text
		local key: string = def.Key
		UiKit.Press(tab, function()
			EventShop.selectTab(key)
		end)
		EventState.tabs[key] = { button = tab, list = nil :: any }
	end
	local headerTop = EventState.B.TabHeight + 6
	local h = winsTemplate:Clone()
	h.Name = "Header"
	h.LayoutOrder = 0
	h.Position = UDim2.fromOffset(0, headerTop)
	h.Size = UDim2.new(1, 0, 0, EventState.B.HeaderHeight)
	h.TextXAlignment = Enum.TextXAlignment.Center
	h.TextColor3 = EventState.ORANGE
	h.Parent = content
	EventState.header = h
	local listTop = headerTop + EventState.B.HeaderHeight + 6

	-- SHOP
	local shop = makeList(content, listTop, "List_Shop")
	EventState.tabs.Shop.list = shop
	for i, item in ipairs(EventState.H.Shop) do
		local frame, stroke = card(shop, i, EventState.B.RowHeight)
		local palette = EventState.ROWS.Palettes[(i - 1) % #EventState.ROWS.Palettes + 1]
		if item.Robux and EventState.GEAR.Limited then -- Robux rows: the dark blood-red LIMITED look of the Backpack's Vampire row
			palette = EventState.GEAR.Limited.Palette
		end
		local rowGradient = frame:FindFirstChildOfClass("UIGradient")
		if rowGradient then
			rowGradient.Color = ColorSequence.new(palette[1], palette[2])
		end
		local tileSize = EventState.B.RowHeight - EventState.GEAR.TilePad * 2
		local tile = Instance.new("Frame")
		tile.Name = "Tile"
		tile.AnchorPoint = Vector2.new(0, 0.5)
		tile.Position = UDim2.new(0, EventState.GEAR.TilePad + 2, 0.5, 0)
		tile.Size = UDim2.fromOffset(tileSize, tileSize)
		tile.BackgroundColor3 = EventState.GEAR.TileColor
		tile.BorderSizePixel = 0
		tile.Parent = frame
		-- a round-cornered tile in the row's own colours (lighter), soft top-to-bottom gradient + a thin dark
		-- outline, so it blends into the row instead of a flat cream square
		local tileCorner = Instance.new("UICorner")
		tileCorner.CornerRadius = UDim.new(0.22, 0)
		tileCorner.Parent = tile
		local tileStroke = Instance.new("UIStroke")
		tileStroke.Color = palette[2]:Lerp(Color3.new(0, 0, 0), 0.45)
		tileStroke.Thickness = 2
		tileStroke.Transparency = 0.2
		tileStroke.Parent = tile
		local tileGradient = Instance.new("UIGradient")
		tileGradient.Rotation = 90
		tileGradient.Color =
			ColorSequence.new(palette[1]:Lerp(Color3.new(1, 1, 1), 0.55), palette[1]:Lerp(Color3.new(1, 1, 1), 0.2))
		tileGradient.Parent = tile
		-- every item shows a real 3D model: ReplicatedStorage.EventIconModels.<Id> (pumpkin head, ghost, bat
		-- wings), the drink's / egg's own model; the drawn icon only as a fallback
		local source: Instance? = nil
		local eventModels = ReplicatedStorage:FindFirstChild("EventIconModels")
		if eventModels then
			source = eventModels:FindFirstChild(item.Icon or item.Id)
		end
		if not source and item.Kind == "Wings" then -- e.g. the Vampire Wings: the Backpack's own wing icon model
			local f = ReplicatedStorage:FindFirstChild("WingIconModels")
			local wing = Config.Flight.Wings[item.Index or 0]
			source = if f and wing then f:FindFirstChild(wing.Id) else nil
		end
		if not source and item.Kind == "Bottle" then
			local f = ReplicatedStorage:FindFirstChild("BottleIconModels")
			local bottle = Config.Bottles[item.Index or 0]
			source = if f and bottle then f:FindFirstChild(bottle.Id) else nil
		elseif not source and item.Kind == "Egg" then
			local f = ReplicatedStorage:FindFirstChild("EggModels")
			source = if f then f:FindFirstChild(item.Id) else nil
		end
		local art: GuiObject
		if source and source:IsA("Model") then
			local vf = Instance.new("ViewportFrame")
			vf.BackgroundTransparency = 1
			vf.Ambient = Color3.fromRGB(235, 230, 240)
			vf.LightColor = Color3.new(1, 1, 1)
			vf.LightDirection = Vector3.new(-0.4, -1, 0.6)
			tile.BackgroundColor3 = Color3.new(1, 1, 1) -- the gradient above gives the colour (light, so the dark items read on it)
			local model = source:Clone()
			model:PivotTo(CFrame.new())
			model.Parent = vf
			local box, size = model:GetBoundingBox()
			local cam = Instance.new("Camera")
			cam.FieldOfView = 28
			local dir = if size.Z < size.X * 0.6
				then Vector3.new(0.25, 0.15, -1).Unit
				else Vector3.new(0.35, 0.2, -1).Unit
			local custom = source:GetAttribute("IconDir")
			if typeof(custom) == "Vector3" then
				dir = custom.Unit
			end
			cam.CFrame = CFrame.lookAt(
				box.Position + dir * (math.max(size.X, size.Y, size.Z) * 0.4 / math.tan(math.rad(14))),
				box.Position
			) -- 0.5 -> 0.4: the items fill the tile
			cam.Parent = vf
			vf.CurrentCamera = cam
			vf.Parent = tile
			art = vf
		else
			art = ShopSkin.art(tile, EventState.SKIN, EventState.ROWS.Art[item.Kind], "🎃", 26)
		end
		art.AnchorPoint = Vector2.new(0.5, 0.5)
		art.Position = UDim2.fromScale(0.5, 0.5)
		art.Size = UDim2.fromScale(0.86, 0.86)
		local textX = tileSize + EventState.GEAR.TilePad * 2 + 10
		local textWidth = UDim2.new(1, -(EventState.B.ButtonSize.X + 28 + textX), 0.5, -4)
		textLabel(labelTemplate, frame, item.Name, UDim2.new(0, textX, 0, 4), textWidth)
		textLabel(labelTemplate, frame, item.Info, UDim2.new(0, textX, 0.5, 0), textWidth, EventState.GEAR.InfoColor)
		local tagDef = EventState.ROWS.Tag
		local limited = Instance.new("Frame")
		limited.Name = "Limited"
		limited.AnchorPoint = Vector2.new(0, 0.5)
		limited.Position = UDim2.fromOffset(-2, 2)
		limited.Size = UDim2.fromOffset(tagDef.Width, tagDef.Height)
		limited.BackgroundColor3 = Color3.new(1, 1, 1)
		limited.BorderSizePixel = 0
		limited.Rotation = tagDef.Rotation
		limited.ZIndex = 3
		limited.Parent = frame
		local limitedCorner = Instance.new("UICorner")
		limitedCorner.CornerRadius = UDim.new(0, 5)
		limitedCorner.Parent = limited
		local limitedStroke = Instance.new("UIStroke")
		limitedStroke.Color = EventState.SKIN.Ink
		limitedStroke.Thickness = 2
		limitedStroke.Parent = limited
		local limitedGradient = Instance.new("UIGradient")
		limitedGradient.Rotation = 90
		limitedGradient.Color = ColorSequence.new(tagDef.Colors[1], tagDef.Colors[2])
		limitedGradient.Parent = limited
		local limitedText = ShopSkin.text(limited, EventState.SKIN, tagDef.Text, nil, 14)
		limitedText.Size = UDim2.fromScale(1, 1)
		limitedText.ZIndex = 4
		local action: GuiButton
		local al: TextLabel
		if item.Robux then -- the blue Robux button (ShopSkin.priceButton + setPrice, as in the shop / Backpack)
			local b, l = ShopSkin.priceButton(frame, EventState.SKIN, function()
				EventShop.onShopClick(item)
			end)
			action, al = b, l
			action.Name = "Action"
			action.AnchorPoint = Vector2.new(1, 0.5)
			action.Position = UDim2.new(1, -8, 0.5, 0)
			action.Size = UDim2.fromOffset(EventState.B.ButtonSize.X, EventState.B.ButtonSize.Y)
			if item.Kind == "Bundle" then
				limitedText.Text = "BEST DEAL!"
			end
		else
			action = buttonTemplate:Clone()
			action.Name = "Action"
			action.AnchorPoint = Vector2.new(1, 0.5)
			action.Position = UDim2.new(1, -8, 0.5, 0)
			action.Size = UDim2.fromOffset(EventState.B.ButtonSize.X, EventState.B.ButtonSize.Y)
			action.LayoutOrder = 0
			action.Visible = true
			action.Parent = frame
			al = action:WaitForChild("Label") :: TextLabel
			al.Visible = true
			UiKit.Press(action, function()
				EventShop.onShopClick(item)
			end)
		end
		table.insert(EventState.shopRows, { item = item, button = action, label = al, stroke = stroke })
	end

	-- HUNT
	local hunt = makeList(content, listTop, "List_Hunt")
	EventState.tabs.Hunt.list = hunt
	local totalCard = card(hunt, 0, 44)
	EventState.huntTotal =
		textLabel(labelTemplate, totalCard, "", UDim2.new(0, 12, 0, 6), UDim2.new(1, -24, 1, -12), EventState.ORANGE)
	for i, area in ipairs(EventState.H.HuntAreas) do
		local frame = card(hunt, i, 40)
		EventState.huntLines[area] =
			textLabel(labelTemplate, frame, area, UDim2.new(0, 12, 0, 6), UDim2.new(1, -24, 1, -12))
	end
	local tipCard = card(hunt, 100, 56)
	local tip = textLabel(
		labelTemplate,
		tipCard,
		EventState.UI.HuntTip,
		UDim2.new(0, 12, 0, 4),
		UDim2.new(1, -24, 1, -8),
		EventState.B.InfoColor
	)
	tip.TextWrapped = true

	-- INFO
	local info = makeList(content, listTop, "List_Info")
	EventState.tabs.Info.list = info
	for i, line in ipairs(EventState.UI.Info) do
		local frame = card(info, i, 56)
		local l = textLabel(labelTemplate, frame, line, UDim2.new(0, 12, 0, 4), UDim2.new(1, -24, 1, -8))
		l.TextWrapped = true
	end

	FrameManager.Register("Event", window)
	UiKit.Press(button, function()
		FrameManager.Toggle("Event")
	end)
	window:GetPropertyChangedSignal("Visible"):Connect(function()
		if window.Visible then
			EventShop.refreshWindow()
		end
	end)
	EventShop.selectTab("Shop")
end

return EventWindow
