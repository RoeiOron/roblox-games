--!strict
-- The delivery truck, and ending the day early.

local Deliveries = {}

-- Delivery
Deliveries.DeliveryDelay = 0 -- seconds from order to the van setting off
-- truck speeds, studs/s.
-- main road 266 st / 260 + service road 192 st / 160 + line-up 51 st / 160 + reverse 16 st / 40 =
-- about 3 s from the order to parked (walking out of the back room takes ~3 s)
Deliveries.VanSpeedRoad = 260 -- the main road
Deliveries.VanSpeedLane = 160 -- the service road behind the store
Deliveries.VanSpeedReverse = 40 -- backing into the spot
Deliveries.VanSpeedLeave = 160 -- driving off (fast, so a new order isn't kept waiting for it to leave)
Deliveries.MaxOrderQty = 5

-- Ending the day early (Alien Screen END DAY): a crew vote, and only once the store has been open a while
Deliveries.EndDayMinOpen = 0.25 -- fraction of the day that must pass first (0.25 = after 11 AM)
Deliveries.EndDayVoteSecs = 30 -- a vote expires after this long

return Deliveries
