--!strict
-- Drinks and what they do.

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local Drinks = {}

-- ITEMS: drinks you keep in your bag (Items window) and drink when YOU want.
-- Each one gives a short x2 boost. One boost of a kind at a time (no stacking 30 min).
-- Saved in the "Items" data key as "CashShake:2,ClimbSoda:1".
Drinks.Items = {
	CashShake = { Name = "Cash Shake", Icon = "🥤", Boost = "Cash", Minutes = 3, Color = rgb(255, 160, 30) },
	MegaCashShake = { Name = "Mega Cash Shake", Icon = "🥤", Boost = "Cash", Minutes = 5, Color = rgb(255, 205, 40) },
	ClimbSoda = { Name = "Climb Soda", Icon = "🍹", Boost = "Climb", Minutes = 3, Color = rgb(150, 70, 235) },
	MegaClimbSoda = {
		Name = "Mega Climb Soda",
		Icon = "🍹",
		Boost = "Climb",
		Minutes = 5,
		Color = rgb(190, 110, 255),
	},
}
Drinks.ItemOrder = { "CashShake", "MegaCashShake", "ClimbSoda", "MegaClimbSoda" }
Drinks.MaxItemStack = 99

return Drinks
