--!strict
-- Where the lobby is and where players appear in it.

local LobbyPoints = {}

-- Main lobby anchor (the spawn). Defined first because Config.Map (the SpawnPoint "Spawn") and Config.Flight (Lobby) both use it.
LobbyPoints.LOBBY_CENTER = Vector3.new(-2800, 0, 900)
LobbyPoints.SPAWN_PAD = Vector3.new(0, 0, -130) -- lobby-local: where players spawn / return = the middle of the south road (LOBBY_SPAWN stays the hub centre the layout is built round)
LobbyPoints.LOBBY_SPAWN = Vector3.new(0, 0, -24) -- lobby-local: the gold spawn pad. Soft launch: the HUB, in the middle of the 5-portal arc (= ArcCenter); training pads left, upgrade pads right

return LobbyPoints
