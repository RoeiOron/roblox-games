--!strict
-- The card of a training pad.

export type Card = { frame: Frame, sub: TextLabel?, button: TextButton, label: TextLabel }
export type ArtDef = { Kind: string, Color: Color3?, N: number?, Image: string? } -- 3D icon (ShopArt); Tile.Art stays the emoji fallback

export type GymData = {
	Name: string,
	Mult: string,
	Icon: string,
	Art: ArtDef?,
	Tier: string,
	Tag: string?,
	Wide: boolean?,
}

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)
local Prices = require(script.Parent.Prices)
local Ribbons = require(script.Parent.Ribbons)

local GymCards = {}

-- Fountain card: art left (sunburst behind it, sticking out over the card edge), name + multiplier right, price bottom-right.
-- Wide = full-width card for the top (rainbow) tier.
function GymCards.gymCard(parent: Instance, ui: any, d: GymData, order: number, onBuy: () -> ()): Card
	local wide = d.Wide == true
	local size = if wide then UDim2.new(1, 0, 0, ui.Heights.GymWide) else UDim2.fromOffset(240, ui.Heights.Gym)
	local f = Cards.card(parent, ui, d.Tier, size, order)
	Ribbons.rays(f, ui, if wide then 0.13 else 0.22, 0.5, ui.RaySize.Gym)
	local art = Basics.art(f, ui, d.Art, d.Icon, 68)
	local name = Basics.text(f, ui, d.Name, nil, 26)
	local mult = Basics.text(f, ui, d.Mult, ui.TagYellow, 30)
	local button, label = Prices.priceButton(f, ui, onBuy)
	if wide then
		Basics.place(art, 0.01, -0.12, 0.20, 1.24)
		Basics.place(name, 0.24, 0.10, 0.38, 0.36)
		Basics.place(mult, 0.24, 0.50, 0.38, 0.36)
		Basics.place(button, 0.65, 0.24, 0.32, 0.52)
	else
		Basics.place(art, -0.05, -0.08, 0.50, 1.12)
		Basics.place(name, 0.45, 0.05, 0.52, 0.24)
		Basics.place(mult, 0.45, 0.29, 0.52, 0.26)
		Basics.place(button, 0.46, 0.60, 0.50, 0.31)
	end
	if wide then
		Basics.left(name)
		Basics.left(mult)
	else
		Basics.right(name)
		Basics.right(mult)
	end
	if d.Tag and d.Tag ~= "" then
		Ribbons.tag(f, ui, d.Tag, ui.TagGreen)
	end
	return { frame = f, sub = nil, button = button, label = label }
end

return GymCards
