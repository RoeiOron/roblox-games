--!strict
-- How long a shift is.

local DayLength = {}

-- Day / night
DayLength.DayLength = 240 -- Seconds the station is open (in-game 8 AM -> 8 PM); halved for Roblox pacing
DayLength.OpenHour, DayLength.CloseHour = 8, 20

return DayLength
