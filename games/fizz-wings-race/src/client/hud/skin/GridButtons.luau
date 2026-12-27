--!strict
-- The buttons on the left.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local ShopSkin = require(script.Parent.Parent.Parent.shop.ShopSkin)

local SkinBasics = require(script.Parent.SkinBasics)

local GridButtons = {}

-- Left grid
local function skinGridButton(button: GuiButton, def: any)
	button.LayoutOrder = def.Order
	button.ClipsDescendants = false
	SkinBasics.setGradient(button, def.Colors, def.Rotation or 90)
	SkinBasics.frameTile(button, def.Colors[1])

	local icon = button:FindFirstChild("Icon")
	if icon and icon:IsA("GuiObject") then
		icon.Visible = false -- the emoji; the big icon below replaces it
	end
	local art =
		ShopSkin.art(button, SkinBasics.UI, def.Art, if icon and icon:IsA("TextLabel") then icon.Text else "", 60)
	art.Name = "SkinArt"
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, SkinBasics.S.Icon.Y)
	art.Size = UDim2.fromScale(SkinBasics.S.Icon.Size, SkinBasics.S.Icon.Size)
	SkinBasics.setZ(art, 2)

	local caption = button:FindFirstChild("Caption")
	if caption and caption:IsA("TextLabel") then
		caption.AnchorPoint = Vector2.new(0.5, 0.5)
		caption.Position = UDim2.fromScale(0.5, SkinBasics.S.Caption.Y)
		caption.Size = UDim2.fromScale(1.12, SkinBasics.S.Caption.Height)
		caption.TextScaled = true
		caption.TextColor3 = SkinBasics.WHITE
		SkinBasics.cap(caption, SkinBasics.S.Caption.Max)
		local st = caption:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = SkinBasics.S.Caption.Stroke
			st.Color = SkinBasics.UI.Ink
		end
		SkinBasics.setZ(caption, 3)
	end

	if def.New then
		local tag = SkinBasics.bigText(button, SkinBasics.S.NewTag.Text, SkinBasics.S.NewTag.Max, 3.5)
		tag.Name = "SkinNew"
		tag.TextColor3 = SkinBasics.S.NewTag.Color
		tag.AnchorPoint = Vector2.zero
		tag.Position = UDim2.fromOffset(-10, -11)
		tag.Size = UDim2.fromOffset(SkinBasics.S.NewTag.Width, SkinBasics.S.NewTag.Height)
		tag.Rotation = SkinBasics.S.NewTag.Rotation
		SkinBasics.setZ(tag, 4)
	end

	local pct = button:FindFirstChild("Pct")
	if pct and pct:IsA("TextLabel") then
		pct.Size = UDim2.new(1, 0, 0, SkinBasics.S.Pct.Height)
		pct.Position = UDim2.new(0, 0, 0, -SkinBasics.S.Pct.Height + 8)
		pct.TextScaled = true
		SkinBasics.cap(pct, SkinBasics.S.Pct.Max)
		local st = pct:FindFirstChildOfClass("UIStroke")
		if st then
			st.Thickness = 3
		end
		SkinBasics.setZ(pct, 4)
	end
	local badge = button:FindFirstChild("Badge")
	if badge and badge:IsA("GuiObject") then
		SkinBasics.setZ(badge, 5)
	end
end

function GridButtons.skinLeft(left: Frame)
	local grid = left:WaitForChild("Grid") :: Frame
	local layout = grid:FindFirstChildOfClass("UIGridLayout")
	local rows = 0
	local count = 0
	for name, def in pairs(SkinBasics.S.Buttons) do
		local button = grid:FindFirstChild(name)
		if button and button:IsA("GuiButton") then
			skinGridButton(button, def)
			count += 1
		end
	end
	for _, hide in ipairs(SkinBasics.S.Hidden or {}) do -- Pets (Backpack tab now) and Daily (retired) are gone from the grid; HudController may flip Visible back, so keep them off
		local gone = grid:FindFirstChild(hide)
		if gone and gone:IsA("GuiObject") then
			gone.Visible = false
			gone:GetPropertyChangedSignal("Visible"):Connect(function()
				if gone.Visible then
					gone.Visible = false
				end
			end)
		end
	end
	rows = math.ceil(count / 2)
	local counters = left:WaitForChild("Counters") :: Frame
	local C = SkinBasics.S.Counters
	-- Everything on a tile (icon, caption, NEW!, 96%) follows it.
	local function relayout()
		local L = SkinBasics.S.Left
		local cell, gap = SkinBasics.S.Cell, SkinBasics.S.Gap
		local hud = left:FindFirstAncestorOfClass("ScreenGui")
		local ui = if hud then hud:FindFirstChildOfClass("UIScale") else nil
		if L.TileFraction and hud and ui and hud.AbsoluteSize.Y > 0 and ui.Scale > 0 then
			cell = math.floor(math.clamp(L.TileFraction * hud.AbsoluteSize.Y / ui.Scale, L.CellMin, L.CellMax) + 0.5)
			gap = math.floor(cell * L.GapFraction + 0.5)
		end
		local k = cell / SkinBasics.S.Cell
		local pctH = math.floor(SkinBasics.S.Pct.Height * k + 0.5)
		if layout then
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.CellSize = UDim2.fromOffset(cell, cell)
			layout.CellPadding = UDim2.fromOffset(gap, gap)
		end
		local gridW = cell * 2 + gap
		local gridH = rows * cell + (rows - 1) * gap
		grid.Position = UDim2.fromOffset(4, pctH) -- room for the "96%" over Rebirth
		grid.Size = UDim2.fromOffset(gridW, gridH)
		for _, b in ipairs(grid:GetChildren()) do -- text and tags follow the tile
			local caption = b:FindFirstChild("Caption")
			if caption and caption:IsA("TextLabel") then
				SkinBasics.cap(caption, SkinBasics.S.Caption.Max * k)
			end
			local pct = b:FindFirstChild("Pct")
			if pct and pct:IsA("TextLabel") then
				pct.Size = UDim2.new(1, 0, 0, pctH)
				pct.Position = UDim2.new(0, 0, 0, -pctH + 8)
				SkinBasics.cap(pct, SkinBasics.S.Pct.Max * k)
			end
			local tag = b:FindFirstChild("SkinNew")
			if tag and tag:IsA("GuiObject") then
				tag.Size = UDim2.fromOffset(SkinBasics.S.NewTag.Width * k, SkinBasics.S.NewTag.Height * k)
				tag.Position = UDim2.fromOffset(-10 * k, -11 * k)
				local t = tag :: TextLabel
				SkinBasics.cap(t, SkinBasics.S.NewTag.Max * k)
			end
		end
		-- counters: our own two big lines on top of the stack, mirroring the hidden originals
		local top = pctH + gridH + C.Top
		counters.Position = UDim2.fromOffset(4, top)
		counters.Size = UDim2.fromOffset(gridW + 60, C.Wins + C.Rebirths + C.Small * 4)
		left.Size = UDim2.fromOffset(gridW + 70, top + C.Wins + C.Rebirths + C.Small * 2)
	end
	relayout()
	local hudGui = left:FindFirstAncestorOfClass("ScreenGui")
	if hudGui then -- HudController re-scales on the same signal: run after it
		hudGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(relayout)
		end)
		local hudScale = hudGui:FindFirstChildOfClass("UIScale")
		if hudScale then
			hudScale:GetPropertyChangedSignal("Scale"):Connect(relayout)
		end
	end
	-- icon = uploaded picture (ShopUiConfig.HudIcons) shown left of the number instead of the emoji at the start of the text
	local function mirror(sourceName: string, height: number, order: number, icon: string?)
		local source = counters:WaitForChild(sourceName) :: TextLabel
		local row = Instance.new("Frame")
		row.Name = "Skin" .. sourceName
		row.BackgroundTransparency = 1
		row.LayoutOrder = order
		row.Size = UDim2.new(1, 0, 0, height)
		row.Parent = counters
		local big = SkinBasics.bigText(row, source.Text, C.Max, C.Stroke)
		big.Name = "Value"
		big.Size = UDim2.fromScale(1, 1)
		big.TextXAlignment = Enum.TextXAlignment.Left
		big.TextColor3 = SkinBasics.WHITE
		local hasIcon = icon ~= nil and icon ~= ""
		if hasIcon then
			local image = Instance.new("ImageLabel")
			image.Name = "Icon"
			image.BackgroundTransparency = 1
			image.Image = icon :: string
			image.ScaleType = Enum.ScaleType.Fit
			image.Size = UDim2.fromOffset(height * 1.15, height * 1.15)
			image.AnchorPoint = Vector2.new(0, 0.5)
			image.Position = UDim2.new(0, -4, 0.5, 0)
			image.Parent = row
			big.Position = UDim2.fromOffset(height * 1.15 + 4, 0)
			big.Size = UDim2.new(1, -(height * 1.15 + 4), 1, 0)
		end
		local function sync()
			local text = source.Text
			if hasIcon then
				text = (string.gsub(text, "^[^%w]+", "")) -- drop the leading emoji (+ space); the picture shows instead
			end
			big.Text = text
		end
		source:GetPropertyChangedSignal("Text"):Connect(sync)
		sync()
		source.Visible = false
		return row
	end
	local icons = ShopUiConfig.HudIcons
	for _, hide in ipairs(C.Hide) do
		local line = counters:FindFirstChild(hide)
		if line and line:IsA("GuiObject") then
			line.Visible = false
			line:GetPropertyChangedSignal("Visible"):Connect(function()
				if line.Visible then
					line.Visible = false
				end
			end)
		end
	end
	mirror("WinsCount", C.Wins, -20, icons.Trophy)
	mirror(
		"RebirthCount",
		C.Rebirths,
		-19,
		if ShopUiConfig.Images.Rebirth ~= "" then ShopUiConfig.Images.Rebirth else icons.Rebirth
	)

	-- top-anchored under the settings button (centred, 4 rows would run into it on short screens)
	left.AnchorPoint = Vector2.zero
	left.Position = UDim2.fromOffset(SkinBasics.S.Left.X, SkinBasics.S.Left.Y)
	relayout()
end

return GridButtons
