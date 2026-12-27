--!strict
-- A plate is a player's base: how many pancakes it holds, how it locks and how it gets robbed.

local PlateSettings = {}

PlateSettings.RADIUS = 19 -- fits 37 slots in rings of 1 + 6 + 12 + 18

-- Slots
PlateSettings.BASE_SLOTS = 5
PlateSettings.SLOTS_PER_REBIRTH = 1
PlateSettings.SLOT_PANCAKE_SCALE = 1.8 -- how much thicker a pancake looks on a plate than on a head

-- Locking
PlateSettings.JOIN_LOCK = 60 -- a new arrival starts locked, so nobody is robbed while loading
PlateSettings.LOCK_TIME = 60
PlateSettings.LOCK_COOLDOWN = 0
PlateSettings.VIP_LOCK_BONUS = 30
PlateSettings.REMOTE_LOCK_RANGE = 90

-- Stealing
PlateSettings.STEAL_TIME = 1.5 -- seconds on a pancake before it comes off
PlateSettings.STEAL_TOUCH_RANGE = 4.5
PlateSettings.STEAL_COOLDOWN = 3
PlateSettings.STEAL_MIN_PANCAKES = 1

-- Distances from the plate's centre
PlateSettings.NEAR_RANGE = 22 -- close enough to a rival's plate to rob it
PlateSettings.HINT_RANGE = 32 -- close enough to your own plate to see the selling hint

return PlateSettings
