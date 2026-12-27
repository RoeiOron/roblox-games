--!strict
-- Bat, spray and fruit throwing.

local Toys = {}

-- THE BAT + FRUIT THROW (ToyService + Toys): two slots next to the 1-2-3 coil bar (keys 4 /
-- 5). The throwable looks like your CURRENT tree's fruit: a new skin every Evolve.
Toys.Toys = {
	Bat = { Cooldown = 0.5, Reach = 3.5, Radius = 4.5, Push = 75, Up = 40, MaxDist = 13 },
	Throw = {
		Cooldown = 1.0,
		Speed = 80,
		Range = 90,
		Gravity = 110,
		Life = 2.5,
		Size = 1.5,
		HitRadius = 4.5,
		Push = 45,
		Up = 28,
	}, -- (it flies a low arc that lands where you clicked; Range = farthest aim)
}

return Toys
