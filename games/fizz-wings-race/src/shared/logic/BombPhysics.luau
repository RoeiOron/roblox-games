--!strict
-- Bomb flight maths shared by server and client, and the "can't be queried" scenery lookup.
-- Physics queries (raycasts, GetPartBoundsInRadius) skip parts with CanQuery = false, and Touched skips CanTouch = false: that is
-- most of the meadow's islands, trees and walls. So those parts (collidable, anchored) are put in a grid and tested by point.

local BO: any = require(script.Parent.Parent.settings.worlds.Bombs)
local GRID = BO.Grid

local BombPhysics = {}

local cells: { [number]: { BasePart } } = {}
local built = false

local function cellKey(ix: number, iy: number, iz: number): number
	return ((ix + 512) * 1024 + (iy + 512)) * 1024 + (iz + 512)
end

local function cellOf(v: number): number
	return math.floor(v / GRID.Cell)
end

local function aabb(part: BasePart): (Vector3, Vector3)
	local cf, s = part.CFrame, part.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return cf.Position,
		Vector3.new(
			(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2,
			(math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2,
			(math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		)
end

local function insert(part: BasePart)
	local c, h = aabb(part)
	local x0, x1 = cellOf(c.X - h.X), cellOf(c.X + h.X)
	local y0, y1 = cellOf(c.Y - h.Y), cellOf(c.Y + h.Y)
	local z0, z1 = cellOf(c.Z - h.Z), cellOf(c.Z + h.Z)
	if (x1 - x0 + 1) * (y1 - y0 + 1) * (z1 - z0 + 1) > GRID.MaxCellsPerPart then
		return
	end
	for ix = x0, x1 do
		for iy = y0, y1 do
			for iz = z0, z1 do
				local key = cellKey(ix, iy, iz)
				local list = cells[key]
				if not list then
					list = {}
					cells[key] = list
				end
				table.insert(list, part)
			end
		end
	end
end

local function inside(part: BasePart, p: Vector3, extra: number): boolean
	local lp = part.CFrame:PointToObjectSpace(p)
	local s = part.Size
	if part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		return lp.Magnitude <= s.X / 2 + extra
	end
	local k = if part:IsA("Part") then 1 else GRID.MeshShrink
	return math.abs(lp.X) <= s.X / 2 * k + extra
		and math.abs(lp.Y) <= s.Y / 2 * k + extra
		and math.abs(lp.Z) <= s.Z / 2 * k + extra
end

function BombPhysics.Rebuild()
	cells = {}
	built = true
	local courses = workspace:FindFirstChild("FlightCourses")
	local meadow = courses and courses:FindFirstChild("SkyMeadow")
	if not meadow then
		return
	end
	for _, d in ipairs(meadow:GetDescendants()) do
		if d:IsA("BasePart") and d.Anchored and d.CanCollide and not d.CanQuery then
			insert(d)
		end
	end
end

function BombPhysics.Ensure()
	if not built then
		BombPhysics.Rebuild()
	end
end

-- gravity a bomb feels
function BombPhysics.Gravity(): number
	return workspace.Gravity * BO.GravityScale
end

function BombPhysics.Velocity(aim: Vector3, throwerVelocity: Vector3): Vector3
	return aim * BO.Speed + Vector3.yAxis * (BO.Up * BO.Speed) + throwerVelocity * BO.InheritVelocity
end

function BombPhysics.PositionAt(origin: Vector3, velocity: Vector3, t: number): Vector3
	return origin + velocity * t - Vector3.yAxis * (0.5 * BombPhysics.Gravity() * t * t)
end

-- First thing a bomb flying from p0 to p1 runs into: (position, normal, part) or nil.
function BombPhysics.Segment(p0: Vector3, p1: Vector3, params: RaycastParams): (Vector3?, Vector3?, BasePart?)
	local delta = p1 - p0
	local len = delta.Magnitude
	if len < 1e-4 then
		return nil, nil, nil
	end
	local dir = delta / len
	local bestDist = math.huge
	local bestPos: Vector3? = nil
	local bestNormal: Vector3? = nil
	local bestPart: BasePart? = nil
	local result = workspace:Raycast(p0, delta, params)
	if result then
		bestDist = (result.Position - p0).Magnitude
		bestPos, bestNormal, bestPart = result.Position, result.Normal, result.Instance :: BasePart
	end
	BombPhysics.Ensure()
	local span = math.min(len, bestDist)
	local n = math.max(1, math.ceil(span / 1.2))
	local lastKey = -1
	for i = 1, n do
		local p = p0 + dir * (span * i / n)
		local key = cellKey(cellOf(p.X), cellOf(p.Y), cellOf(p.Z))
		if key ~= lastKey then
			lastKey = key
			local list = cells[key]
			if list then
				for _, part in ipairs(list) do
					if part.Parent and inside(part, p, 0.3) then
						return p, -dir, part
					end
				end
			end
		end
	end
	return bestPos, bestNormal, bestPart
end

-- Flight of a bomb: returns (hitTime, hitPosition, hitNormal) or nil when it flies past maxTime without hitting anything.
function BombPhysics.Trace(
	origin: Vector3,
	velocity: Vector3,
	params: RaycastParams,
	dt: number,
	maxTime: number
): (number?, Vector3?, Vector3?)
	local previous = origin
	local steps = math.ceil(maxTime / dt)
	for k = 1, steps do
		local t = k * dt
		local p = BombPhysics.PositionAt(origin, velocity, t)
		local hitPos, hitNormal = BombPhysics.Segment(previous, p, params)
		if hitPos then
			local travelled = (hitPos - previous).Magnitude
			local whole = (p - previous).Magnitude
			return (k - 1) * dt + dt * (if whole > 1e-4 then travelled / whole else 0), hitPos, hitNormal
		end
		previous = p
	end
	return nil, nil, nil
end

-- Hashed (CanQuery = false) parts whose box touches the sphere.
function BombPhysics.Near(position: Vector3, radius: number): { BasePart }
	BombPhysics.Ensure()
	local out: { BasePart } = {}
	local seen: { [BasePart]: boolean } = {}
	for ix = cellOf(position.X - radius), cellOf(position.X + radius) do
		for iy = cellOf(position.Y - radius), cellOf(position.Y + radius) do
			for iz = cellOf(position.Z - radius), cellOf(position.Z + radius) do
				local list = cells[cellKey(ix, iy, iz)]
				if list then
					for _, part in ipairs(list) do
						if not seen[part] and part.Parent then
							seen[part] = true
							local c, h = aabb(part)
							local q = Vector3.new(
								math.max(math.abs(position.X - c.X) - h.X, 0),
								math.max(math.abs(position.Y - c.Y) - h.Y, 0),
								math.max(math.abs(position.Z - c.Z) - h.Z, 0)
							)
							if q.Magnitude <= radius then
								table.insert(out, part)
							end
						end
					end
				end
			end
		end
	end
	return out
end

return BombPhysics
