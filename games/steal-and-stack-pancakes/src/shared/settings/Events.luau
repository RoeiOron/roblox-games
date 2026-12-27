--!strict
-- Things that happen to the whole server on a timer.

local EventSettings = {}

EventSettings.RESTOCK_INTERVAL = 600
EventSettings.RESTOCK_LUCK_DURATION = 60
EventSettings.SERVER_LUCK_DURATION = 600 -- the Server Luck product
EventSettings.LUCK_MULT = 3 -- how much more often mutations appear during luck

-- Guaranteed spawns. The first legendary comes after half an interval so it never meets the mythic.
EventSettings.LEGENDARY_INTERVAL = 900
EventSettings.LEGENDARY_OPEN = 80 -- one lap of the belt
EventSettings.MYTHIC_INTERVAL = 1800
EventSettings.MYTHIC_OPEN = 80

return EventSettings
