--!strict
-- Small pills and price badges.

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)

local Badges = {}

-- Light rounded plate with a coloured outline (Offline Earnings amount); the caller puts the icon and text in it.
function Badges.pill(parent: Instance, ui: any, colors: { Color3 }, strokeColor: Color3?): Frame
	local f = Instance.new("Frame")
	f.Name = "Pill"
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.Parent = parent
	Basics.corner(f, ui.ButtonCorner)
	Basics.outline(f, strokeColor or ui.Ink, 3)
	Basics.gradient(f, colors[1], colors[2], 90)
	return f
end

-- Tilted green R$ badge for the corner of a big button (CLAIM 10X; the same look as the SKIP REBIRTH badge). The caller sets the text through
-- Skin.setPrice(badge, label, "R$ 29") and places the badge.
function Badges.priceBadge(parent: Instance, ui: any, width: number, height: number): (Frame, TextLabel)
	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.Size = UDim2.fromOffset(width, height)
	badge.BackgroundColor3 = Color3.new(1, 1, 1)
	badge.BorderSizePixel = 0
	badge.ZIndex = 3
	badge.Parent = parent
	Basics.corner(badge, ui.ButtonCorner)
	Basics.outline(badge, ui.Ink, 2)
	Basics.gradient(badge, ui.BuyColors[1], ui.BuyColors[2], 90)
	local coin = Cards.coin(ui)
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0, 6, 0.5, 0)
	coin.Size = UDim2.fromScale(0.5, 0.8)
	coin.Visible = false
	coin.ZIndex = 4
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = coin
	coin.Parent = badge
	local price = Basics.text(badge, ui, "", nil, 20)
	price.ZIndex = 4
	return badge, price
end

return Badges
