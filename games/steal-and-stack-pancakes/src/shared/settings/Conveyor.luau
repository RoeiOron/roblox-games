--!strict
-- The belt that sells pancakes: its shape, its speed and what comes out of the oven.

local ConveyorSettings = {}

-- Shape
ConveyorSettings.RADIUS = 98
ConveyorSettings.WIDTH = 7
ConveyorSettings.TOP = 1 -- height of the belt surface
ConveyorSettings.SEGMENTS = 48 -- straight pieces that make the ring
ConveyorSettings.OVEN_HALF_LENGTH = 10
ConveyorSettings.OVEN_ANGLE = math.pi / 2 -- where the oven sits on the ring

-- Movement
ConveyorSettings.SPEED = 8 -- studs per second, one lap takes about 77 seconds
ConveyorSettings.PANCAKES = 18 -- most pancakes on the belt at once
ConveyorSettings.REFILL = 4 -- seconds between new pancakes
ConveyorSettings.NEW_BATCH_EVERY = 180

-- Odds
ConveyorSettings.TIER_WEIGHTS = { 34, 26, 17, 11, 6, 4, 2 } -- Plain .. Galaxy
ConveyorSettings.MUTATION_CHANCE =
	{ S = 0.08, F = 0.07, N = 0.06, G = 0.04, D = 0.01, R = 0.004, V = 0.001, X = 0.0002 }
ConveyorSettings.LEGENDARY_CHANCE = 0.002 -- luck never changes this one or the next
ConveyorSettings.SECRET_CHANCE = 0.00025

return ConveyorSettings
