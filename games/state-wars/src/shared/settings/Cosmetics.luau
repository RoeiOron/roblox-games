--!strict
-- Army colours and trails.

local Cosmetics = {}

-- Cosmetics (coins)
Cosmetics.Colors = {
	{ id = "Blue", price = 0, c = Color3.fromRGB(64, 160, 235) },
	{ id = "Red", price = 0, c = Color3.fromRGB(235, 80, 70) },
	{ id = "Green", price = 300, c = Color3.fromRGB(70, 190, 100) },
	{ id = "Purple", price = 300, c = Color3.fromRGB(150, 95, 225) },
	{ id = "Orange", price = 300, c = Color3.fromRGB(245, 150, 40) },
	{ id = "Pink", price = 400, c = Color3.fromRGB(240, 100, 170) },
}
Cosmetics.Shapes = {
	{ id = "Circle", price = 0 },
	{ id = "Diamond", price = 150 },
	{ id = "Square", price = 250 },
	{ id = "Hexagon", price = 400 },
	{ id = "Triangle", price = 600 },
}
Cosmetics.Trails = {
	{ id = "Dots", price = 0 },
	{ id = "Big", price = 200 },
	{ id = "Neon", price = 350 },
}

return Cosmetics
