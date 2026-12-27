--!strict
-- The last station numbers the server sent.

local StationNow: any = {}

-- state
StationNow.snap = { cash = 0, ap = 0, upgrades = {}, day = 1, phase = "Night" }

return StationNow
