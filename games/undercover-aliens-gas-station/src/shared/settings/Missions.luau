--!strict
-- Story chapter three: spy missions and the lab raid.

local Missions = {}

-- OPERATION EARTH: Command wants intel on Earth. From day 2 the daily goals are 2 spy missions + 1
-- "keep your cover" money goal. Spy actions are on key F (hold): eavesdrop on a customer, plant a
-- tracker on a car at the pump.
Missions.IntelGoal = 100 -- Intel to unlock Invasion Stage 1 (2 missions x 15 + cover 10 = 40 a day -> about 3 days)
Missions.MissionIntel = 15 -- per spy mission
Missions.CoverIntel = 10 -- for the "keep your cover" money goal
Missions.MissionApBase = 40 -- Alien Points per spy mission = base + perDay x day, at most max (day 2: 60, day 5: 90)
Missions.MissionApPerDay = 10
Missions.MissionApMax = 150
Missions.SpyNoticeChance = 0.2 -- the human notices you spying: they complain and suspicion goes up
Missions.SpyNoticeSuspicion = 8
Missions.LabRaidCash = 50000 -- cents: the lab raid (Invasion Stage 1 finale) pays $500
Missions.LabRaidAp = 500

return Missions
