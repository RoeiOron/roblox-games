--!strict
-- Cards for passes, boosts, bundles and the server boost.

export type Card = { frame: Frame, sub: TextLabel?, button: TextButton, label: TextLabel }
export type ArtDef = { Kind: string, Color: Color3?, N: number?, Image: string? } -- 3D icon (ShopArt); Tile.Art stays the emoji fallback
export type Tile = { Label: string, Art: string, ArtDef: ArtDef?, Value: string, Tier: string }

export type PassData = { Name: string, Icon: string, Art: ArtDef?, Tier: string, Tag: string? }

export type BoostData = { Label: string, Icon: string, Art: ArtDef?, Tier: string, Brackets: boolean? }

export type BundleData = { Name: string, Tag: string, Tier: string, Tiles: { Tile }, New: boolean, Ribbon: string? }

export type ServerData = { Name: string, Line: string, Mid: string, Art: ArtDef?, Tier: string }

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)
local Prices = require(script.Parent.Prices)
local Ribbons = require(script.Parent.Ribbons)

local PassCards = {}

-- Pass card: big icon bottom-left (sunburst behind it, sticking out over the corner), title, one-line description, price button.
function PassCards.passCard(parent: Instance, ui: any, d: PassData, order: number, onBuy: () -> ()): Card
	local f = Cards.card(parent, ui, d.Tier, UDim2.fromOffset(240, ui.Heights.Pass), order)
	Ribbons.rays(f, ui, 0.15, 0.68, ui.RaySize.Pass)
	local art = Basics.art(f, ui, d.Art, d.Icon, 62)
	Basics.place(art, -0.03, 0.20, 0.38, 0.78)
	local name = Basics.text(f, ui, d.Name, nil, 24)
	Basics.place(name, 0.05, 0.04, 0.90, 0.22)
	Basics.left(name)
	local sub = Basics.text(f, ui, "", ui.SubText, 15)
	sub.TextWrapped = true
	Basics.place(sub, 0.36, 0.28, 0.61, 0.30)
	Basics.left(sub)
	local button, label = Prices.priceButton(f, ui, onBuy)
	Basics.place(button, 0.38, 0.64, 0.58, 0.30)
	if d.Tag and d.Tag ~= "" then
		Ribbons.tag(f, ui, d.Tag, ui.TagGreen)
	end
	return { frame = f, sub = sub, button = button, label = label }
end

-- Boost / pack card: label on top, icon centre on a sunburst, one small line, full-width price button.
function PassCards.boostCard(parent: Instance, ui: any, d: BoostData, order: number, onBuy: () -> ()): Card
	local f = Cards.card(parent, ui, d.Tier, UDim2.fromOffset(160, ui.Heights.Boost), order)
	Ribbons.rays(f, ui, 0.5, 0.42, ui.RaySize.Boost)
	if d.Brackets then
		Ribbons.brackets(f, ui)
	end
	local label = Basics.text(f, ui, d.Label, nil, 24)
	Basics.place(label, 0.03, 0.04, 0.94, 0.15)
	local art = Basics.art(f, ui, d.Art, d.Icon, 54)
	Basics.place(art, 0.06, 0.16, 0.88, 0.54)
	local sub = Basics.text(f, ui, "", ui.TagYellow, 18)
	sub.TextWrapped = true
	Basics.place(sub, 0.04, 0.68, 0.92, 0.11)
	local button, priceLabel = Prices.priceButton(f, ui, onBuy)
	Basics.place(button, 0.07, 0.80, 0.86, 0.17)
	return { frame = f, sub = sub, button = button, label = priceLabel }
end

-- Bundle row: name, tag, description and price on the left; reward tiles joined by "+" on the right.
function PassCards.bundleRow(parent: Instance, ui: any, d: BundleData, order: number, onBuy: () -> ()): Card
	local f = Cards.card(parent, ui, d.Tier, UDim2.new(1, 0, 0, ui.Heights.Bundle), order)
	local name = Basics.text(f, ui, d.Name, nil, 28)
	Basics.place(name, 0.03, 0.05, 0.37, 0.20)
	Basics.left(name)
	local tag = Basics.text(f, ui, d.Tag, ui.TagMagenta, 18)
	Basics.place(tag, 0.03, 0.26, 0.37, 0.13)
	Basics.left(tag)
	local sub = Basics.text(f, ui, "", ui.SubText, 14)
	sub.TextWrapped = true
	Basics.place(sub, 0.03, 0.41, 0.37, 0.18)
	Basics.left(sub)
	local button, label = Prices.priceButton(f, ui, onBuy)
	Basics.place(button, 0.03, 0.64, 0.34, 0.28)

	local tiles = Instance.new("Frame")
	tiles.Name = "Tiles"
	tiles.BackgroundTransparency = 1
	Basics.place(tiles, 0.42, 0.08, 0.56, 0.84)
	tiles.Parent = f
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 4)
	list.Parent = tiles
	local n = #d.Tiles
	local plusWidth = 12
	local fixed = (n - 1) * plusWidth + math.max(0, 2 * n - 2) * 4
	for i, t in ipairs(d.Tiles) do
		local tile = Cards.card(tiles, ui, t.Tier, UDim2.new(1 / n, -math.ceil(fixed / n), 1, 0), i * 2 - 1)
		tile.Name = "Tile"
		local l = Basics.text(tile, ui, t.Label, nil, 16)
		Basics.place(l, 0.04, 0.04, 0.92, 0.17)
		local a = Basics.art(tile, ui, t.ArtDef, t.Art, 40)
		Basics.place(a, 0.02, 0.20, 0.96, 0.48)
		local v = Basics.text(tile, ui, t.Value, ui.TagYellow, 20)
		Basics.place(v, 0.04, 0.68, 0.92, 0.26)
		if i < n then
			local plus = Basics.text(tiles, ui, "+", nil, 28)
			plus.Name = "Plus"
			plus.Size = UDim2.fromOffset(plusWidth, 30)
			plus.LayoutOrder = i * 2
		end
	end
	if d.New then
		Ribbons.tag(f, ui, "NEW!", nil)
	end
	if d.Ribbon then
		Ribbons.ribbon(f, ui, d.Ribbon)
	end
	return { frame = f, sub = sub, button = button, label = label }
end

-- SERVER BOOST: plain centred title on top, big "1x -> 2x" in the middle over a faint globe, price
-- bottom-left with "Lasts 15 min!" beside it (Card.sub = that line) and our one-line explanation
-- bottom-right.
function PassCards.serverCard(parent: Instance, ui: any, d: ServerData, order: number, onBuy: () -> ()): Card
	local f = Cards.card(parent, ui, d.Tier, UDim2.new(1, 0, 0, ui.Heights.Server), order)
	Ribbons.rays(f, ui, 0.5, 0.5, ui.RaySize.Server)
	local watermark = Basics.art(f, ui, d.Art, "", 90, 0.45) -- big faint icon behind the "1x -> 2x" text
	Basics.place(watermark, 0.27, -0.10, 0.46, 1.20)
	local name = Basics.text(f, ui, d.Name, nil, 30)
	Basics.place(name, 0.2, 0.03, 0.6, 0.26)
	local mid = Basics.text(f, ui, d.Mid, ui.TagYellow, 56)
	Basics.place(mid, 0.24, 0.28, 0.52, 0.40)
	local button, label = Prices.priceButton(f, ui, onBuy)
	Basics.place(button, 0.03, 0.68, 0.27, 0.27)
	local lasts = Basics.text(f, ui, "", ui.SubText, 30)
	Basics.place(lasts, 0.32, 0.66, 0.5, 0.30)
	Basics.left(lasts)
	local line = Basics.text(f, ui, d.Line, ui.SubText, 14)
	line.TextWrapped = true
	Basics.place(line, 0.58, 0.68, 0.39, 0.27)
	Basics.right(line)
	return { frame = f, sub = lasts, button = button, label = label }
end

return PassCards
