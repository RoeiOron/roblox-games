--!strict
-- Lobby tuning. Single source of truth for the lobby place.

local LobbyConfig = {}

LobbyConfig.GameTitle = "Undercover Aliens Gas Station"

-- The station runs in this same place (reserved servers). 0 = this place; set an id only if
-- the station ever moves to its own place.
LobbyConfig.StationPlaceId = 0

LobbyConfig.CrewSize = 4 -- max players per station (also the bus size)
LobbyConfig.BusCountdown = 20 -- seconds after the first rider boards
LobbyConfig.BusFullCountdown = 3 -- seconds once the bus is full
LobbyConfig.SoloHoldTime = 2 -- seconds standing on the solo pad before leaving
LobbyConfig.InviteTtl = 45 -- seconds an in-lobby party invite stays valid
LobbyConfig.QueueLeaveGrace = 8 -- seconds a Quick Match rider can step out of the stall and still keep their spot

return LobbyConfig
