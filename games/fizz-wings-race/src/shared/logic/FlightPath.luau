--!strict
-- Course coordinates for flight courses (pure math, used by FlightService, FlightController and CourseBuilder).
-- Every course object is placed in course-local (R, Y, D): R = right, Y = up, D = distance along the course.
--   Straight course (no course.Path):  CF = course.Origin * CFrame.new(R, Y, -D)       (the F1 Test course)
--   Path course (course.Path):         a Catmull-Rom spline through Path.Points ({R, Y, D} in Path.Origin's frame),
--                                       resampled every Path.Sample studs of arc length. frame(D) looks along the path
--                                       (world up, plus Path.Roll = { {D, degrees}, ... } interpolated, for twisting
--                                       tunnels); CF = frame(D) * CFrame.new(R, Y, 0). Beyond the ends it goes straight on.
-- API
--   FlightPath.For(course) -> path      (built once per course table, cached)
--   path:CF(r, y, d) -> CFrame          looking down the course at d, offset r right / y up
--   path:Local(p, hint?) -> Vector3     (r, y, d) of a world point; hint = a recent d (searches only near it)
--   path.Length                         arc length in studs (straight courses: math.huge)
--   path.IsPath                         true for spline courses

local FlightPath = {}
FlightPath.__index = FlightPath

local cache: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

local function catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local t2, t3 = t * t, t * t * t
	return (p1 * 2 + (p2 - p0) * t + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * t2 + (p1 * 3 - p0 - p2 * 3 + p3) * t3) * 0.5
end

local function rollAt(rolls: any, d: number): number
	if type(rolls) ~= "table" or #rolls == 0 then
		return 0
	end
	if d <= rolls[1][1] then
		return rolls[1][2]
	end
	for i = 2, #rolls do
		local a, b = rolls[i - 1], rolls[i]
		if d <= b[1] then
			local t = (d - a[1]) / math.max(1e-6, b[1] - a[1])
			return a[2] + (b[2] - a[2]) * t
		end
	end
	return rolls[#rolls][2]
end

local function buildSpline(course: any): any
	local spec = course.Path
	local origin: CFrame = spec.Origin or course.Origin
	local pts: { Vector3 } = {}
	for _, v in ipairs(spec.Points) do
		table.insert(pts, origin:PointToWorldSpace(Vector3.new(v[1], v[2], -v[3])))
	end
	-- dense polyline through the control points
	local dense: { Vector3 } = { pts[1] }
	for i = 1, #pts - 1 do
		local p1, p2 = pts[i], pts[i + 1]
		local p0 = if i > 1 then pts[i - 1] else p1 * 2 - p2
		local p3 = if i + 2 <= #pts then pts[i + 2] else p2 * 2 - p1
		local n = math.max(4, math.ceil((p2 - p1).Magnitude))
		for k = 1, n do
			table.insert(dense, catmull(p0, p1, p2, p3, k / n))
		end
	end
	-- resample by arc length
	local h = spec.Sample or 2
	local samples: { Vector3 } = { dense[1] }
	local travelled, nextS = 0, h
	for i = 2, #dense do
		local a, b = dense[i - 1], dense[i]
		local seg = (b - a).Magnitude
		while seg > 0 and travelled + seg >= nextS do
			table.insert(samples, a:Lerp(b, (nextS - travelled) / seg))
			nextS += h
		end
		travelled += seg
	end
	local frames: { CFrame } = table.create(#samples)
	for i, p in ipairs(samples) do
		local a = samples[math.max(1, i - 1)]
		local b = samples[math.min(#samples, i + 1)]
		local tangent = (b - a).Unit
		local roll = rollAt(spec.Roll, (i - 1) * h)
		frames[i] = CFrame.lookAt(p, p + tangent, Vector3.yAxis) * CFrame.Angles(0, 0, math.rad(roll))
	end
	return setmetatable({
		IsPath = true,
		step = h,
		frames = frames,
		Length = (#frames - 1) * h,
	}, FlightPath)
end

function FlightPath.For(course: any): any
	local path = cache[course]
	if path then
		return path
	end
	if course.Path then
		path = buildSpline(course)
	else
		path = setmetatable({ IsPath = false, origin = course.Origin, Length = math.huge }, FlightPath)
	end
	cache[course] = path
	return path
end

function FlightPath.frameAt(self: any, d: number): CFrame
	local frames = self.frames
	local n = #frames
	if d <= 0 then
		return frames[1] * CFrame.new(0, 0, -d)
	elseif d >= self.Length then
		return frames[n] * CFrame.new(0, 0, -(d - self.Length))
	end
	local x = d / self.step
	local i = math.floor(x) + 1
	return frames[i]:Lerp(frames[math.min(n, i + 1)], x - (i - 1))
end

function FlightPath.CF(self: any, r: number, y: number, d: number): CFrame
	if not self.IsPath then
		return (self.origin :: CFrame) * CFrame.new(r, y, -d)
	end
	return self:frameAt(d) * CFrame.new(r, y, 0)
end

function FlightPath.Local(self: any, p: Vector3, hint: number?): Vector3
	if not self.IsPath then
		local o = (self.origin :: CFrame):PointToObjectSpace(p)
		return Vector3.new(o.X, o.Y, -o.Z)
	end
	local frames = self.frames
	local n = #frames
	local first, last = 1, n
	if hint then
		local c = math.clamp(math.floor(hint / self.step) + 1, 1, n)
		first, last = math.max(1, c - 60), math.min(n, c + 60)
	end
	local best, bestDist = first, math.huge
	for i = first, last do
		local dist = (frames[i].Position - p).Magnitude
		if dist < bestDist then
			best, bestDist = i, dist
		end
	end
	local d = (best - 1) * self.step - frames[best]:PointToObjectSpace(p).Z
	local lp = self:frameAt(d):PointToObjectSpace(p) -- refine with the frame at d
	return Vector3.new(lp.X, lp.Y, d - lp.Z)
end

return FlightPath
