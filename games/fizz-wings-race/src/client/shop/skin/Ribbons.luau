--!strict
-- Tags, rays, brackets and ribbons on a card.

local Basics = require(script.Parent.Basics)

local Ribbons = {}

-- Tilted corner tag: NEW!, DEAL, ...
function Ribbons.tag(parent: Instance, ui: any, text: string, color: Color3?): TextLabel
	local t = Basics.text(parent, ui, text, color or ui.TagYellow, 22)
	t.Name = "Tag"
	t.Size = UDim2.fromOffset(70, 26)
	t.Position = UDim2.fromOffset(-8, -10)
	t.Rotation = -12
	t.ZIndex = 6
	return t
end

-- Soft sunburst behind a card's art: four faint squares turned 22.5 degrees apart overlap into a 16-point star (clipped to the card).
function Ribbons.rays(card: Frame, ui: any, cx: number, cy: number, size: number)
	local holder = Instance.new("Frame")
	holder.Name = "Rays"
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Size = UDim2.fromScale(1, 1)
	holder.ClipsDescendants = true
	holder.Parent = card
	for i = 0, 3 do
		local r = Instance.new("Frame")
		r.Name = "Ray"
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(cx, cy)
		r.Size = UDim2.fromOffset(size, size)
		r.Rotation = i * 22.5
		r.BackgroundColor3 = Color3.new(1, 1, 1)
		r.BackgroundTransparency = ui.RayAlpha
		r.BorderSizePixel = 0
		r.Parent = holder
	end
end

-- Gold L-shaped brackets in the four corners (the top boost of a ladder).
function Ribbons.brackets(card: Frame, ui: any)
	local length, thick, inset = 16, 4, 4
	for _, corner in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		local x, y = corner[1], corner[2]
		for _, horizontal in ipairs({ true, false }) do
			local f = Instance.new("Frame")
			f.Name = "Bracket"
			f.BackgroundColor3 = ui.BracketColor
			f.BorderSizePixel = 0
			f.AnchorPoint = Vector2.new(x, y)
			f.Position = UDim2.new(x, if x == 0 then inset else -inset, y, if y == 0 then inset else -inset)
			f.Size = if horizontal then UDim2.fromOffset(length, thick) else UDim2.fromOffset(thick, length)
			f.ZIndex = 5
			local s = Instance.new("UIStroke")
			s.Color = ui.Ink
			s.Thickness = 1.5
			s.Parent = f
			f.Parent = card
		end
	end
end

-- Magenta "47% OFF" ribbon on the top-right corner of a bundle row.
function Ribbons.ribbon(card: Frame, ui: any, text: string): TextLabel
	local r = Basics.text(card, ui, text, ui.TagYellow, 20)
	r.Name = "Ribbon"
	r.BackgroundTransparency = 0
	r.BackgroundColor3 = ui.TagMagenta
	r.AnchorPoint = Vector2.new(1, 0)
	r.Position = UDim2.new(1, 6, 0, -8)
	r.Size = UDim2.fromOffset(88, 26)
	r.Rotation = 8
	r.ZIndex = 6
	Basics.corner(r, ui.ButtonCorner)
	Basics.outline(r, ui.Ink, 2.5)
	return r
end

return Ribbons
