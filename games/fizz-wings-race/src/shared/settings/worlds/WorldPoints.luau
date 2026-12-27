--!strict
-- Helpers and shared points for placing things in the world.

local LobbyPoints = require(script.Parent.LobbyPoints)

local WorldPoints = {}

-- Flight. FlightService (server) + FlightController (client). Placeholder numbers until the Step 6
-- simulation. Course geometry is in course-local coordinates: { R = right of the course axis, Y =
-- world height, D = distance along the course } from Courses.<Id>.Origin.
WorldPoints.FLIGHT_GRASS = { Color3.fromRGB(116, 204, 80), Color3.fromRGB(102, 190, 70) }
WorldPoints.FLIGHT_SAND = { Color3.fromRGB(240, 214, 140), Color3.fromRGB(226, 196, 120) }
WorldPoints.FLIGHT_SNOW = { Color3.fromRGB(226, 240, 255), Color3.fromRGB(205, 225, 248) }
-- Tunnel Lobby: a hall on top of a lego cliff north of the hub; door i's tube starts at
-- (TUNNEL_DOOR_X0 + (i - 1) * TUNNEL_DOOR_SPACING, TUNNEL_DOOR_Y, TUNNEL_DOOR_Z) and heads north (-Z),
-- diving down.
WorldPoints.TUNNEL_DOOR_Y = 292
WorldPoints.TUNNEL_DOOR_Z = -376
function WorldPoints.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
-- World levels (caves / rooms) are authored in WORLD coordinates: Path.Origin = identity, so a Path point { R, Y, D } is
-- the world point (R, Y, -D). WP(x, y, z) writes it from a world position.
function WorldPoints.WP(x: number, y: number, z: number): { number }
	return { x, y, -z }
end
-- Keep circles { dx, dz, r } (world offsets from the landmark) that together cover a w (world X) x d (world Z) rectangle centred on it,
-- `pad` studs wider: random trees / flower beds / clouds stay off a big square landmark without wasting the ground round it.
function WorldPoints.rectKeep(w: number, d: number, pad: number): { { number } }
	local nx, nz = math.max(1, math.ceil(w / 80)), math.max(1, math.ceil(d / 80))
	local cw, cd = w / nx, d / nz
	local r = math.ceil(math.sqrt(cw * cw + cd * cd) / 2 + pad)
	local out: { { number } } = {}
	for i = 1, nx do
		for j = 1, nz do
			table.insert(
				out,
				{ math.floor(-w / 2 + cw * (i - 0.5) + 0.5), math.floor(-d / 2 + cd * (j - 0.5) + 0.5), r }
			)
		end
	end
	return out
end
-- Every tier hub has a high ARRIVAL TOWER (tools/HubTowers, Config.Flight.Worlds.<id>.Tower) near its south wall.
-- You arrive standing on its top (tier gate, UP pad, end of a level) facing the hub, walk off the diving board and open your wings.
WorldPoints.TOWER_TOP = 186 -- y of the tower deck (the start platforms are at 96 .. 128)
WorldPoints.TOWER_Z = -388
local function towerArrive(x: number): CFrame
	local at = Vector3.new(x, WorldPoints.TOWER_TOP + 3, WorldPoints.TOWER_Z + 4)
	return CFrame.lookAt(at, at + Vector3.new(0, 0, -100))
end
WorldPoints.W1_ARRIVE = towerArrive(2000) -- on World 1's arrival tower
WorldPoints.W2_ARRIVE = towerArrive(6000)
WorldPoints.W3_ARRIVE = towerArrive(10000)
-- Main lobby: a floating island far west of everything. Lobby-local coordinates (x right, y up from
-- the floor top, z north = the way the spawn faces) + LOBBY_CENTER = world.
WorldPoints.LOBBY_ARRIVE = CFrame.lookAt(
	LobbyPoints.LOBBY_CENTER + LobbyPoints.SPAWN_PAD + Vector3.new(0, 4, 0),
	LobbyPoints.LOBBY_CENTER + LobbyPoints.SPAWN_PAD + Vector3.new(0, 4, 60)
) -- spawn + return after a level

return WorldPoints
