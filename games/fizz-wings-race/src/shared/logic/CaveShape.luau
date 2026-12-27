--!strict
-- Shape of the natural cave levels, shared by CaveBuilder (server tool) and FlightController
-- (out-of-bounds + smooth wall normals). Pure math.
--   Size(cave, d) -> W, H        half width / half height at distance d (Cave.Size keyframes { D, W, H }, smoothstepped)
--   IsOpen(cave, d) -> boolean   canyon section (Cave.Open = { { From, To } }): no roof
--   Normal(cave, l) -> Vector3   smooth inward wall normal in path-local space (x, y, 0) for wall scrapes

local CaveShape = {}

function CaveShape.Size(cave: any, d: number): (number, number)
	local keys = cave.Size
	if d <= keys[1][1] then
		return keys[1][2], keys[1][3]
	end
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if d <= b[1] then
			local t = (d - a[1]) / math.max(1e-6, b[1] - a[1])
			t = t * t * (3 - 2 * t)
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	local last = keys[#keys]
	return last[2], last[3]
end

function CaveShape.IsOpen(cave: any, d: number): boolean
	for _, r in ipairs(cave.Open or {}) do
		if d >= r[1] and d <= r[2] then
			return true
		end
	end
	return false
end

-- margin: Config.Flight.Tunnel.CaveOut (ellipse factor) and RoomMargin
function CaveShape.Out(
	course: any,
	l: Vector3,
	pos: Vector3,
	caveOut: number,
	roomMargin: number,
	length: number
): boolean
	local cave, room = course.Cave, course.Room
	if l.Z > length + 40 then
		return true
	end
	if room and l.Z > (cave and cave.CaveTo or 0) then
		local lo, hi = room.Min - Vector3.one * roomMargin, room.Max + Vector3.one * roomMargin
		return pos.X < lo.X or pos.Y < lo.Y or pos.Z < lo.Z or pos.X > hi.X or pos.Y > hi.Y or pos.Z > hi.Z
	end
	if not cave or l.Z < 0 then
		return false -- before the mouth = still in the world's cave
	end
	local W, H = CaveShape.Size(cave, l.Z)
	if CaveShape.IsOpen(cave, l.Z) and l.Y > 0 then
		return math.abs(l.X) > W * caveOut or l.Y > H * 2.5
	end
	return (l.X / W) ^ 2 + (l.Y / H) ^ 2 > caveOut * caveOut
end

function CaveShape.Normal(cave: any, l: Vector3): Vector3
	local W, H = CaveShape.Size(cave, l.Z)
	if l.Y < -H * (cave.Floor or 0.72) + 3 then
		return Vector3.yAxis -- the flat floor
	end
	local g = Vector3.new(-l.X / (W * W), -l.Y / (H * H), 0)
	if g.Magnitude < 1e-6 then
		return Vector3.yAxis
	end
	return g.Unit
end

return CaveShape
