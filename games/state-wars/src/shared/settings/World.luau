--!strict
-- Name, save name and where the two maps sit in the world.

local World = {}

World.GameName = "State Conquest"
World.DataStoreName = "StateConquest_v1"

-- World / sim
World.MapY = 300 -- battle map plane (client-only parts)
World.OverviewY = 900 -- menu world-map plane (client-only parts)
World.TickRate = 0.1 -- server sim + snapshot interval (s)

return World
