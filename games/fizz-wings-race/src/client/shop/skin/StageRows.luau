--!strict
-- Rows of the Travel window: one per stage, with a picture and a GO button.

local UiKit = require(script.Parent.Parent.Parent.ui.UiKit)
export type ArtDef = { Kind: string, Color: Color3?, N: number?, Image: string? } -- 3D icon (ShopArt); Tile.Art stays the emoji fallback
export type Tile = { Label: string, Art: string, ArtDef: ArtDef?, Value: string, Tier: string }

-- Teleport / world row: dark row, square icon tile, small caption over a big name, round GO pill. The
-- whole row is the button. d.Caption / d.Name can be changed later through the returned labels; the
-- pill (a Frame with a UIGradient) is recoloured by the caller.
export type GoRowData = { Caption: string, Name: string, Emoji: string, Art: ArtDef?, Go: string, GoColors: { Color3 } }
export type GoRow = { frame: TextButton, pill: Frame, label: TextLabel, title: TextLabel, sub: TextLabel }

-- Teleport / world stage row: the row is tinted (our colour instead of their zone photo) with a soft
-- shine, our icon on the left, a small caption over a big name in the row's (lightened) colour, an
-- optional gold chip (here the pad's Fizz multiplier) and the right-hand button: green GO, or the
-- purple price button for a locked pad. The whole row is the button. Caption / name change later
-- through the returned labels, the pill (a Frame with a UIGradient) is recoloured by the caller.
export type StageRowData = {
	Caption: string,
	Name: string,
	Tint: Color3,
	Art: ArtDef?,
	Emoji: string,
	Chip: string?, -- gold chip text; nil = no chip
	Go: string,
	GoColors: { Color3 },
	Image: string?, -- faded scene picture behind the row; nil = pastel gradient
}
export type StageRow = { frame: TextButton, pill: Frame, label: TextLabel, title: TextLabel, sub: TextLabel }

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)
local Prices = require(script.Parent.Prices)

local StageRows = {}

function StageRows.goRow(parent: Instance, ui: any, d: GoRowData, order: number, onGo: () -> ()): GoRow
	local g = ui.GoRow
	local row = Instance.new("TextButton")
	row.Name = "Row"
	row.Text = ""
	row.AutoButtonColor = false
	row.BackgroundColor3 = Color3.new(1, 1, 1)
	row.BorderSizePixel = 0
	row.Size = UDim2.new(1, 0, 0, g.Height)
	row.LayoutOrder = order
	row.Parent = parent
	Basics.corner(row, ui.Corner)
	Basics.outline(row, ui.Ink, g.Stroke)
	Basics.gradient(row, g.RowTop, g.RowBottom, 90)

	local tileSize = g.Height - g.Pad * 2
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.AnchorPoint = Vector2.new(0, 0.5)
	tile.Position = UDim2.new(0, g.Pad, 0.5, 0)
	tile.Size = UDim2.fromOffset(tileSize, tileSize)
	tile.BackgroundColor3 = g.TileColor
	tile.BorderSizePixel = 0
	tile.Parent = row
	Basics.corner(tile, ui.ButtonCorner)
	Basics.outline(tile, g.TileStroke, 2)
	local art = Basics.art(tile, ui, d.Art, d.Emoji, 30)
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.5, 0.5)
	art.Size = UDim2.fromScale(0.86, 0.86)

	local textX = g.Pad * 2 + tileSize + 4
	local textW = UDim2.new(1, -(textX + g.PillWidth + g.Pad * 2), 0.34, 0)
	local caption = Basics.text(row, ui, d.Caption, g.CaptionColor, 16)
	caption.Name = "Caption"
	caption.Position = UDim2.new(0, textX, 0.08, 0)
	caption.Size = textW
	Basics.left(caption)
	local name = Basics.text(row, ui, d.Name, nil, 30)
	name.Name = "Name"
	name.Position = UDim2.new(0, textX, 0.4, 0)
	name.Size = UDim2.new(1, -(textX + g.PillWidth + g.Pad * 2), 0.52, 0)
	Basics.left(name)

	local pill = Instance.new("Frame")
	pill.Name = "Go"
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -g.Pad, 0.5, 0)
	pill.Size = UDim2.fromOffset(g.PillWidth, tileSize - 6)
	pill.BackgroundColor3 = Color3.new(1, 1, 1)
	pill.BorderSizePixel = 0
	pill.Parent = row
	Basics.corner(pill, ui.ButtonCorner)
	Basics.outline(pill, ui.Ink, 3)
	Basics.gradient(pill, d.GoColors[1], d.GoColors[2], 90)
	local label = Basics.text(pill, ui, d.Go, nil, 28)
	label.Name = "Label"
	label.Size = UDim2.new(1, -10, 1, -8)
	label.Position = UDim2.fromOffset(5, 4)

	UiKit.Press(row, onGo)
	return { frame = row, pill = pill, label = label, title = name, sub = caption }
end

function StageRows.stageRow(parent: Instance, ui: any, d: StageRowData, order: number, onGo: () -> ()): StageRow
	local g = ui.StageRow
	local white = Color3.new(1, 1, 1)
	local black = Color3.new(0, 0, 0)
	local row = Instance.new("TextButton")
	row.Name = "Row"
	row.Text = ""
	row.AutoButtonColor = false
	row.BackgroundColor3 = white
	row.BorderSizePixel = 0
	row.ClipsDescendants = true
	row.Size = UDim2.new(1, 0, 0, g.Height)
	row.LayoutOrder = order
	row.Parent = parent
	Basics.corner(row, ui.Corner)
	Basics.outline(row, ui.Ink, g.Stroke)
	if g.Pastel then
		local P = g.Pastel
		Basics.gradient(row, d.Tint:Lerp(white, P.LightTop), d.Tint:Lerp(white, P.LightBottom), 90)
		if d.Image and d.Image ~= "" then
			local pic = Instance.new("ImageLabel")
			pic.Name = "Scene"
			pic.BackgroundTransparency = 1
			pic.Image = d.Image
			pic.ScaleType = Enum.ScaleType.Crop
			pic.ImageTransparency = P.ImageAlpha
			pic.Size = UDim2.fromScale(1, 1)
			pic.Parent = row
		end
		local pool = Instance.new("Frame") -- row colour rising from the bottom edge
		pool.Name = "Pool"
		pool.BackgroundColor3 = d.Tint
		pool.BorderSizePixel = 0
		pool.Size = UDim2.fromScale(1, 1)
		pool.Parent = row
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.55, P.PoolTop),
			NumberSequenceKeypoint.new(1, P.PoolBottom),
		})
		fade.Parent = pool
	else
		Basics.gradient(row, d.Tint:Lerp(black, g.DarkLeft), d.Tint:Lerp(black, g.DarkRight), 0)
	end

	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.42, 0.5)
	shine.Size = UDim2.new(0, g.ShineWidth, 2, 0)
	shine.Rotation = g.ShineAngle
	shine.BackgroundColor3 = white
	shine.BackgroundTransparency = g.ShineAlpha
	shine.BorderSizePixel = 0
	shine.Parent = row

	local artSize = if g.NoIcon then 0 else g.Height - 8
	if not g.NoIcon then
		local art = Basics.art(row, ui, d.Art, d.Emoji, 30)
		art.AnchorPoint = Vector2.new(0, 0.5)
		art.Position = UDim2.new(0, g.Pad - 2, 0.5, 0)
		art.Size = UDim2.fromOffset(artSize, artSize)
	end

	local buttonH = g.Height - g.Pad * 2 + 2
	local chipW = if d.Chip then g.ChipWidth + g.Gap else 0
	local textX = if g.NoIcon then g.Pad + 10 else g.Pad + artSize + 2
	local rightW = g.Pad + g.ButtonWidth + chipW + g.Gap
	local caption = Basics.text(row, ui, d.Caption, g.CaptionColor, 16)
	caption.Name = "Caption"
	caption.Position = UDim2.new(0, textX, 0.07, 0)
	caption.Size = UDim2.new(1, -(textX + rightW), 0.3, 0)
	Basics.left(caption)
	local name =
		Basics.text(row, ui, d.Name, if g.NameColor then g.NameColor(d.Tint) else d.Tint:Lerp(white, g.NameLighten), 30)
	name.Name = "Name"
	name.Position = UDim2.new(0, textX, 0.36, 0)
	name.Size = UDim2.new(1, -(textX + rightW), 0.58, 0)
	Basics.left(name)

	if d.Chip then
		local chip = Instance.new("Frame")
		chip.Name = "Chip"
		chip.AnchorPoint = Vector2.new(1, 0.5)
		chip.Position = UDim2.new(1, -(g.Pad + g.ButtonWidth + g.Gap), 0.5, 0)
		chip.Size = UDim2.fromOffset(g.ChipWidth, buttonH)
		chip.BackgroundColor3 = white
		chip.BorderSizePixel = 0
		chip.Parent = row
		Basics.corner(chip, ui.ButtonCorner)
		Basics.outline(chip, ui.Ink, 3)
		Basics.gradient(chip, g.ChipColors[1], g.ChipColors[2], 90)
		if g.ChipTrophy then
			local ghost = Basics.text(chip, ui, g.ChipTrophy, nil, 30) -- faint trophy at the chip's right end
			ghost.Name = "Ghost"
			ghost.TextTransparency = g.ChipTrophyAlpha
			ghost.AnchorPoint = Vector2.new(1, 0.5)
			ghost.Position = UDim2.new(1, -4, 0.5, 0)
			ghost.Size = UDim2.new(0.36, 0, 0.9, 0)
			local st = ghost:FindFirstChildOfClass("UIStroke")
			if st then
				st.Enabled = false
			end
		end
		local chipLabel = Basics.text(chip, ui, d.Chip, nil, 24)
		chipLabel.Name = "Label"
		chipLabel.Size = if g.ChipTrophy then UDim2.new(0.66, -4, 1, -8) else UDim2.new(1, -8, 1, -8)
		chipLabel.Position = UDim2.fromOffset(4, 4)
	end

	local pill = Instance.new("Frame")
	pill.Name = "Go"
	pill.AnchorPoint = Vector2.new(1, 0.5)
	pill.Position = UDim2.new(1, -g.Pad, 0.5, 0)
	pill.Size = UDim2.fromOffset(g.ButtonWidth, buttonH)
	pill.BackgroundColor3 = white
	pill.BorderSizePixel = 0
	pill.Parent = row
	Basics.corner(pill, ui.ButtonCorner)
	Basics.outline(pill, ui.Ink, 3)
	Basics.gradient(pill, d.GoColors[1], d.GoColors[2], 90)
	local label = Basics.text(pill, ui, d.Go, nil, 26)
	label.Name = "Label"
	label.Size = UDim2.new(1, -8, 1, -8)
	label.Position = UDim2.fromOffset(4, 4)
	-- "R$29" -> coin + 29; any other text (Go) stays as it is
	local coin = Cards.coin(ui)
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0, 6, 0.5, 0)
	coin.Size = UDim2.fromOffset(buttonH - 12, buttonH - 12)
	coin.Visible = false
	coin.Parent = pill
	local function priceLook()
		local amount = string.match(label.Text, "^R%$%s*(.+)$")
		if amount then
			coin.Visible = true
			Prices.flatPrice(pill, true)
			label.Position = UDim2.new(0, buttonH - 4, 0, 4)
			label.Size = UDim2.new(1, -buttonH, 1, -8)
			label.Text = amount
		elseif not string.match(label.Text, "^[%d,%.KkMm]+$") then
			coin.Visible = false
			Prices.flatPrice(pill, false)
			label.Position = UDim2.fromOffset(4, 4)
			label.Size = UDim2.new(1, -8, 1, -8)
		end
	end
	label:GetPropertyChangedSignal("Text"):Connect(priceLook)
	priceLook()

	UiKit.Press(row, onGo)
	return { frame = row, pill = pill, label = label, title = name, sub = caption }
end

return StageRows
