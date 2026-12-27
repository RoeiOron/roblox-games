--!strict
-- How a window looks: studs, header, scrolling list, sections and grids.

local Basics = require(script.Parent.Basics)

local WindowStyle = {}

-- Window, list, sections

-- Faint Lego-stud pattern on the header strip: one small circle per stud, built once with the shop
-- (about 46 frames). Optional heightPx / look ({ Size, Gap, Alpha }) for scale-sized things like the
-- Offline popup buttons; the header strip passes neither.
function WindowStyle.studs(bar: Frame, ui: any, width: number, heightPx: number?, look: any?)
	local studSize: number = if look then look.Size else ui.StudSize
	local studGap: number = if look then look.Gap else ui.StudGap
	local studAlpha: number = if look then look.Alpha else ui.StudAlpha
	local pitch = studSize + studGap
	local height = heightPx or bar.Size.Y.Offset
	local holder = Instance.new("Frame")
	holder.Name = "Studs"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder.ZIndex = 0 -- The stud texture always sits BEHIND the fonts (every sibling is at ZIndex >= 1)
	holder.Parent = bar
	local cols = math.floor(width / pitch)
	local rows = math.max(1, math.floor(height / pitch))
	local x0 = (width - cols * pitch + studGap) / 2
	local y0 = (height - rows * pitch + studGap) / 2
	for r = 0, rows - 1 do
		for c = 0, cols - 1 do
			local s = Instance.new("Frame")
			s.Name = "Stud"
			s.BackgroundColor3 = Color3.new(1, 1, 1)
			s.BackgroundTransparency = studAlpha
			s.BorderSizePixel = 0
			s.Size = UDim2.fromOffset(studSize, studSize)
			s.Position = UDim2.fromOffset(x0 + c * pitch, y0 + r * pitch)
			Basics.corner(s, ui.StudCorner)
			s.Parent = holder
		end
	end
end
function WindowStyle.styleWindow(window: Frame, ui: any)
	if window:GetAttribute("ShopSkinned") then
		return
	end
	window:SetAttribute("ShopSkinned", true)
	window.BackgroundColor3 = ui.WindowBody
	window.BackgroundTransparency = ui.BodyAlpha or 0 -- See-through, the world behind is blurred (MenuBlurController)
	local wg = window:FindFirstChildOfClass("UIGradient")
	if wg then
		wg.Enabled = false -- the HUD panel gradient would tint the dark body
	end
	local wc = window:FindFirstChildOfClass("UICorner")
	if wc then
		wc.CornerRadius = UDim.new(0, ui.Corner)
	end
	local ws = window:FindFirstChildOfClass("UIStroke")
	if ws then
		ws.Color = ui.WindowStroke
		ws.Thickness = ui.WindowStrokeThickness
	end

	local bar = window:FindFirstChild("TitleBar")
	if not (bar and bar:IsA("Frame")) then
		return
	end
	bar.BackgroundColor3 = Color3.new(1, 1, 1)
	local bg = bar:FindFirstChildOfClass("UIGradient")
	if bg then
		bg.Color = ColorSequence.new(ui.HeaderTop, ui.HeaderBottom)
		bg.Rotation = 90
	end
	local bc = bar:FindFirstChildOfClass("UICorner")
	if bc then
		bc.CornerRadius = UDim.new(0, ui.Corner)
	end
	local bs = bar:FindFirstChildOfClass("UIStroke")
	if bs then
		bs.Enabled = false
	end
	-- flat bottom edge: square filler under the rounded header + a dark divider line
	local filler = Instance.new("Frame")
	filler.Name = "HeaderFill"
	filler.BackgroundColor3 = Color3.new(1, 1, 1)
	filler.BorderSizePixel = 0
	filler.Size = UDim2.new(1, 0, 0, ui.Corner * 2)
	filler.Position = UDim2.new(0, 0, 1, -ui.Corner * 2)
	Basics.gradient(filler, ui.HeaderBottom, ui.HeaderBottom, 90)
	filler.Parent = bar
	local divider = Instance.new("Frame")
	divider.Name = "HeaderDivider"
	divider.BackgroundColor3 = ui.WindowStroke
	divider.BorderSizePixel = 0
	divider.Size = UDim2.new(1, 0, 0, ui.HeaderDivider)
	divider.Position = UDim2.new(0, 0, 1, 0)
	divider.Parent = bar
	WindowStyle.studs(bar, ui, math.max(window.Size.X.Offset, 640)) -- clipped to the strip, so a wide pattern fits every window

	-- title: white, thick dark stroke; the big header icon overlaps the strip's top-left corner
	local title = bar:FindFirstChild("Title")
	if title and title:IsA("TextLabel") then
		title.Text = (string.gsub(title.Text, "^[^%w]+", "")) -- the emoji moves to the overlapping icon
		title.Position = UDim2.new(0, ui.HeaderIconSize, 0, 8)
		title.Size = UDim2.new(1, -(ui.HeaderIconSize + 70), 0, 40)
		title.ZIndex = 2
		local ts = title:FindFirstChildOfClass("UIStroke")
		if ts then
			ts.Color = ui.Ink
			ts.Thickness = 3
		end
	end
	local icon = Basics.art(bar, ui, ui.HeaderArt, ui.HeaderIcon, 64)
	icon.Name = "HeaderIcon"
	icon.Size = UDim2.fromOffset(ui.HeaderIconSize, ui.HeaderIconSize)
	icon.Position = UDim2.fromOffset(6, -22)
	icon.Rotation = -8
	icon.ZIndex = 3

	local close = bar:FindFirstChild("Close")
	if close and close:IsA("TextButton") then
		close.BackgroundColor3 = Color3.new(1, 1, 1)
		local cg = close:FindFirstChildOfClass("UIGradient")
		if cg then
			cg.Color = ColorSequence.new(ui.CloseTop, ui.CloseBottom)
			cg.Rotation = 90
		end
		local cc = close:FindFirstChildOfClass("UICorner")
		if cc then
			cc.CornerRadius = UDim.new(0, ui.ButtonCorner)
		end
		close.ZIndex = 4
	end
end

-- Another HUD window (Teleport, Rebirth, Daily, ...) in the shop's frame: def = { Theme, Art?, Icon?, Title? } (ShopUiConfig.Windows).
-- The theme (ShopUiConfig.Themes) gives the header colours and the dark body; the window's own Content is left alone.
function WindowStyle.dress(window: Frame, ui: any, def: any)
	local theme = ui.Themes[def.Theme] or ui.Themes.Blue
	local themed = setmetatable({
		HeaderTop = theme.HeaderTop,
		HeaderBottom = theme.HeaderBottom,
		WindowBody = theme.Body,
		HeaderArt = def.Art,
		HeaderIcon = def.Icon or "",
	}, { __index = ui })
	WindowStyle.styleWindow(window, themed)
	if def.Title then
		local bar = window:FindFirstChild("TitleBar")
		local title = if bar then bar:FindFirstChild("Title") else nil
		if title and title:IsA("TextLabel") then
			title.Text = def.Title
		end
	end
end

function WindowStyle.scroll(content: Frame, ui: any): ScrollingFrame
	local list = Instance.new("ScrollingFrame")
	list.Name = "ShopList"
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Size = UDim2.fromScale(1, 1)
	list.ScrollBarThickness = ui.ScrollBar
	list.ScrollBarImageColor3 = ui.ScrollBarColor
	list.ScrollingDirection = Enum.ScrollingDirection.Y
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = content
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, ui.SectionGap)
	layout.Parent = list
	local pad = Instance.new("UIPadding") -- room for the card strokes and the scroll bar
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.PaddingLeft = UDim.new(0, 4)
	pad.PaddingRight = UDim.new(0, ui.ScrollBar + 6)
	pad.Parent = list
	return list
end

function WindowStyle.section(parent: Instance, ui: any, emoji: string, title: string, order: number): TextLabel
	local text = if emoji == "" then title else string.format("%s %s %s", emoji, title, emoji) -- no emoji = plain title
	local t = Basics.text(parent, ui, text, nil, ui.SectionTextSize)
	t.Name = "Section_" .. title
	t.Size = UDim2.new(1, 0, 0, ui.SectionHeight)
	t.LayoutOrder = order
	return t
end

function WindowStyle.grid(parent: Instance, ui: any, order: number, columns: number, height: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Grid"
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = order
	f.Parent = parent
	local g = Instance.new("UIGridLayout")
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.CellPadding = UDim2.fromOffset(ui.GridGap, ui.GridGap)
	g.CellSize = UDim2.new(1 / columns, -math.ceil(ui.GridGap * (columns - 1) / columns) - 1, 0, height)
	g.HorizontalAlignment = Enum.HorizontalAlignment.Left
	g.Parent = f
	return f
end

function WindowStyle.stack(parent: Instance, ui: any, order: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Stack"
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, 0, 0, 0)
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.LayoutOrder = order
	f.Parent = parent
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, ui.GridGap)
	l.Parent = f
	return f
end

return WindowStyle
