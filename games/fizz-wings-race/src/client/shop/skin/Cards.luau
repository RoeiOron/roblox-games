--!strict
-- The plain card and the coin on it.

export type Card = { frame: Frame, sub: TextLabel?, button: TextButton, label: TextLabel }

local Basics = require(script.Parent.Basics)
local RainbowBorder = require(script.Parent.RainbowBorder)

local Cards = {}

-- Cards
function Cards.shine(card: Frame, ui: any)
	local s = Instance.new("Frame")
	s.Name = "Shine"
	s.BackgroundColor3 = Color3.new(1, 1, 1)
	s.BorderSizePixel = 0
	s.Size = UDim2.fromScale(1, 0.5)
	Basics.corner(s, ui.Corner)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Transparency = NumberSequence.new(ui.ShineAlpha or 0.86, 1)
	g.Parent = s
	s.Parent = card
end

function Cards.card(parent: Instance, ui: any, tier: string, size: UDim2, order: number): Frame
	local f = Instance.new("Frame")
	f.Name = "Card"
	f.Size = size
	f.LayoutOrder = order
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	Basics.corner(f, ui.Corner)
	Basics.outline(f, ui.Ink, ui.CardStroke)
	if tier == "Rainbow" then
		local g = Instance.new("UIGradient")
		g.Color = RainbowBorder.rainbowSequence(ui)
		g.Rotation = 20
		g.Parent = f
		table.insert(RainbowBorder.rainbows, g)
		RainbowBorder.spinPerStep = ui.RainbowDegreesPerSecond / 15
	else
		local colors = ui.Tier[tier] or ui.Tier.Blue
		Basics.gradient(f, colors[1], colors[2], 60)
	end
	-- bright rim just inside the dark outline
	local top: Color3 = if tier == "Rainbow" then Color3.new(1, 1, 1) else (ui.Tier[tier] or ui.Tier.Blue)[1]
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.BorderSizePixel = 0
	inner.Position = UDim2.fromOffset(ui.InnerInset, ui.InnerInset)
	inner.Size = UDim2.new(1, -ui.InnerInset * 2, 1, -ui.InnerInset * 2)
	inner.Parent = f
	Basics.corner(inner, math.max(2, ui.Corner - 3))
	local rim = Basics.outline(inner, top:Lerp(Color3.new(1, 1, 1), ui.InnerLighten), ui.InnerThickness)
	rim.Transparency = 0.25
	Cards.shine(f, ui)
	if ui.CardShade then -- deep shade along the bottom so the colours feel heavier and richer
		local sh = Instance.new("Frame")
		sh.Name = "Shade"
		sh.BackgroundColor3 = Color3.new(0, 0, 0)
		sh.BorderSizePixel = 0
		sh.AnchorPoint = Vector2.new(0, 1)
		sh.Position = UDim2.fromScale(0, 1)
		sh.Size = UDim2.fromScale(1, ui.CardShadeHeight or 0.45)
		sh.ZIndex = f.ZIndex
		Basics.corner(sh, ui.Corner)
		local sg = Instance.new("UIGradient")
		sg.Rotation = 90
		sg.Transparency = NumberSequence.new(1, ui.CardShade)
		sg.Parent = sh
		sh.Parent = f
	end
	return f
end

-- One hexagon (pointy top) from three rectangles turned 60 degrees apart: each is sqrt(3)/2 x 1/2 of the box, k scales the hexagon.
local function hexLayer(parent: Instance, k: number, color: Color3)
	for i = 0, 2 do
		local r = Instance.new("Frame")
		r.Name = "Hex"
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.fromScale(0.866 * k, 0.5 * k)
		r.Rotation = i * 60
		r.BackgroundColor3 = color
		r.BorderSizePixel = 0
		r.Parent = parent
	end
end

-- Our own price coin (replaces Roblox's built-in Robux image): the green Robux hexagon: inked outline,
-- green rim, dark ring, bright green face, black square in the middle. Frames only, no upload.
-- Colours: ShopUiConfig.Ui.CoinRim / CoinFace / CoinCore.
function Cards.coin(ui: any): Frame
	local f = Instance.new("Frame")
	f.Name = "Robux"
	f.BackgroundTransparency = 1
	hexLayer(f, 1, ui.Ink)
	hexLayer(f, 0.86, ui.CoinRim)
	hexLayer(f, 0.72, ui.CoinRing or ui.Ink)
	hexLayer(f, 0.6, ui.CoinFace)
	local core = Instance.new("Frame")
	core.Name = "Core"
	core.AnchorPoint = Vector2.new(0.5, 0.5)
	core.Position = UDim2.fromScale(0.5, 0.5)
	core.Size = UDim2.fromScale(0.26, 0.26)
	core.BackgroundColor3 = ui.CoinCore or Color3.new(0, 0, 0)
	core.BorderSizePixel = 0
	core.Parent = f
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.18, 0)
	round.Parent = core
	return f
end

return Cards
