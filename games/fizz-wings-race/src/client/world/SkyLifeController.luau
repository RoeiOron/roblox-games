--!strict
-- Sky Meadow life (Fuel1): flocks of blocky birds, Lego airplanes with contrails and slow blimps circle over the meadow, and the
-- Meadow's turning parts (models tagged Config.Tags.MeadowSpin: windmill blades, the lighthouse beam) turn. CLIENT ONLY: nothing
-- here is replicated, nothing collides. Everything is created when you enter the meadow (the field of Config.Flight.Tunnels.Ground)
-- and destroyed when you leave, so it costs nothing in the lobby, lane or caves. Phones / "Reduce effects" get fewer flocks and planes.
-- All parts of all creatures are moved with ONE Workspace:BulkMoveTo per frame. Numbers: Config.Flight.Meadow.Sky.
-- Orbits never pass through the scenery: when you enter the meadow the solid pieces (landmarks, mountains, towers, giant trees, clouds,
-- balloons, islands, the spiral) are read once as boxes, and every flock / plane / blimp draws random orbits until one stays clear of
-- all of them (height wobble and body size included); if none fits at its height it flies a small circle above everything.
-- Test hooks: SkyLifeController.IsActive() -> boolean, SkyLifeController.Counts() -> { birds, planes, blimps, spinners, parts },
-- SkyLifeController.Orbits() -> { { kind, y, rx, rz } } (the orbit each flock / plane / blimp ended up with).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config: any = require(ReplicatedStorage.Shared.settings)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)

local SkyLifeController = { Priority = 90 }

local M: any = Config.Flight.Meadow
local S: any = M.Sky
local G: any = Config.Flight.Tunnels.Ground
local TAU = 2 * math.pi

local localPlayer = Players.LocalPlayer

type Flock = {
	cx: number,
	cz: number,
	rx: number,
	rz: number,
	y: number,
	omega: number,
	dir: number,
	phase: number,
	bob: number,
	count: number,
	first: number,
	hz: number,
}
type Plane = {
	cx: number,
	cz: number,
	rx: number,
	rz: number,
	y: number,
	omega: number,
	dir: number,
	phase: number,
	climb: number,
	first: number,
}
type Blimp = {
	cx: number,
	cz: number,
	rx: number,
	rz: number,
	y: number,
	omega: number,
	dir: number,
	phase: number,
	first: number,
}
type Spinner = { model: Model, base: CFrame, axis: string, rpm: number }

local active = false
local folder: Folder? = nil
local parts: { BasePart } = {}
local cfs: { CFrame } = {}
local flocks: { Flock } = {}
local planes: { Plane } = {}
local blimps: { Blimp } = {}
local spinners: { Spinner } = {}
local birdCount = 0
local rng = Random.new(S.Seed)
local startedAt = 0
local accumulator = 0

-- Building blocks
local function lowFx(): boolean
	return SettingsController.Get("lowFx") == true
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

local function mk(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
	return p
end

-- registers a part for the per-frame BulkMoveTo; returns its index
local function add(p: BasePart): number
	table.insert(parts, p)
	table.insert(cfs, p.CFrame)
	return #parts
end

local function pickRange(r: NumberRange): number
	return rng:NextNumber(r.Min, r.Max)
end

-- an orbit that stays inside the field: centre + radii
local function orbit(radius: number, squash: number): (number, number, number, number)
	local rx, rz = radius, radius * squash
	local cx = rng:NextNumber(math.min(G.MinX + rx, G.MaxX - rx), math.max(G.MinX + rx, G.MaxX - rx))
	local cz = rng:NextNumber(math.min(G.FarZ + rz, G.NearZ - rz), math.max(G.FarZ + rz, G.NearZ - rz))
	return cx, cz, rx, rz
end

-- Obstacles: the solid scenery as axis-aligned boxes { x, z, half x, half z, bottom y, top y }
local obstacles: { { number } } = {}
local highest = 0

local function addObstacle(inst: Instance)
	if not inst:IsA("Model") then
		return
	end
	local cf, size = inst:GetBoundingBox()
	-- world box of the (yawed) bounding box
	local r, l = cf.RightVector, cf.LookVector
	local ax = (math.abs(r.X) * size.X + math.abs(l.X) * size.Z) / 2
	local az = (math.abs(r.Z) * size.X + math.abs(l.Z) * size.Z) / 2
	table.insert(obstacles, { cf.X, cf.Z, ax, az, cf.Y - size.Y / 2, cf.Y + size.Y / 2 })
	highest = math.max(highest, cf.Y + size.Y / 2)
end

local function scanObstacles()
	table.clear(obstacles)
	highest = 0
	local courses = Workspace:FindFirstChild("FlightCourses")
	local meadow = courses and courses:FindFirstChild("SkyMeadow")
	if not meadow then
		return
	end
	local scenery = meadow:FindFirstChild("Scenery")
	if scenery then
		for _, child in ipairs(scenery:GetChildren()) do
			if child.Name == "GiantTrees" or child.Name == "Clouds" or child.Name == "Balloons" then
				for _, item in ipairs(child:GetChildren()) do
					addObstacle(item)
				end
			else
				addObstacle(child)
			end
		end
	end
	local islands = meadow:FindFirstChild("Islands")
	if islands then
		for _, island in ipairs(islands:GetChildren()) do
			addObstacle(island)
		end
	end
	local pl = M.Platforms -- the rainbow spiral counts as one column
	local top = pl.Rise * pl.Count + pl.Size.Y
	local reach = pl.Radius + pl.Size.X
	table.insert(obstacles, { pl.Center.X, pl.Center.Z, reach, reach, 0, top })
	highest = math.max(highest, top)
end

-- 48 points round an orbit (unit circle)
local ORBIT_COS: { number } = {}
local ORBIT_SIN: { number } = {}
for k = 1, 48 do
	ORBIT_COS[k] = math.cos(k / 48 * TAU)
	ORBIT_SIN[k] = math.sin(k / 48 * TAU)
end

-- true when something solid comes within `margin` studs of the orbit (a bobbing height band of +-amp around y)
local function orbitBlocked(
	cx: number,
	cz: number,
	rx: number,
	rz: number,
	y: number,
	amp: number,
	margin: number
): boolean
	local lo, hi = y - amp - margin, y + amp + margin
	for _, o in ipairs(obstacles) do
		if hi > o[5] and lo < o[6] then
			local ox, oz, hx, hz = o[1], o[2], o[3] + margin, o[4] + margin
			for k = 1, 48 do
				if math.abs(cx + rx * ORBIT_COS[k] - ox) < hx and math.abs(cz + rz * ORBIT_SIN[k] - oz) < hz then
					return true
				end
			end
		end
	end
	return false
end

-- centre, radii and height of a clear orbit: random tries, the circles getting smaller (down to `minShrink` x the usual radius) as the
-- tries run out; the last resort is that smallest circle above everything
local function pickOrbit(
	radius: NumberRange,
	squash: number,
	yMin: number,
	yMax: number,
	amp: number,
	margin: number,
	minShrink: number
): (number, number, number, number, number)
	for attempt = 1, 140 do
		local shrink = if attempt <= 40 then 1 else math.max(minShrink, 1 - (attempt - 40) / 100 * (1 - minShrink))
		local rx = pickRange(radius) * shrink
		local cx, cz, _, rz = orbit(rx, squash)
		local y = rng:NextNumber(yMin, yMax)
		if not orbitBlocked(cx, cz, rx, rz, y, amp, margin) then
			return cx, cz, rx, rz, y
		end
	end
	local rx = radius.Min * minShrink
	local cx, cz, _, rz = orbit(rx, squash)
	return cx, cz, rx, rz, math.min(highest + amp + margin + 10, M.WallHeight - 100)
end

-- Birds
local BIRD_COLORS = {
	Color3.fromRGB(250, 250, 250),
	Color3.fromRGB(80, 160, 255),
	Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(235, 90, 90),
	Color3.fromRGB(110, 220, 110),
}
local BEAK = Color3.fromRGB(255, 140, 30)

local function makeBird(color: Color3): number
	local first = add(mk("Body", Vector3.new(1.6, 1.5, 3.4), color))
	add(mk("Head", Vector3.new(1.3, 1.3, 1.3), color))
	add(mk("Beak", Vector3.new(0.5, 0.4, 1), BEAK))
	local wing = color:Lerp(Color3.new(0, 0, 0), 0.12)
	add(mk("WingL", Vector3.new(3.6, 0.35, 2), wing))
	add(mk("WingR", Vector3.new(3.6, 0.35, 2), wing))
	birdCount += 1
	return first
end

local function makeFlock()
	local cfg = S.Birds
	local cx, cz, rx, rz, y = pickOrbit(cfg.Radius, 0.75, cfg.MinY, cfg.MaxY, 14, 26, 0.35)
	local speed = pickRange(cfg.Speed)
	local color = BIRD_COLORS[rng:NextInteger(1, #BIRD_COLORS)]
	local count = cfg.PerFlock
	local first = 0
	for k = 1, count do
		local at = makeBird(color)
		if k == 1 then
			first = at
		end
	end
	table.insert(flocks, {
		cx = cx,
		cz = cz,
		rx = rx,
		rz = rz,
		y = y,
		omega = speed / ((rx + rz) / 2),
		dir = if rng:NextNumber() < 0.5 then 1 else -1,
		phase = rng:NextNumber(0, TAU),
		bob = rng:NextNumber(0, TAU),
		count = count,
		first = first,
		hz = cfg.FlapHz * rng:NextNumber(0.9, 1.1),
	})
end

local function updateFlock(f: Flock, t: number)
	local a = f.phase + f.dir * f.omega * t
	local pos = Vector3.new(f.cx + f.rx * math.cos(a), f.y + 10 * math.sin(0.35 * t + f.bob), f.cz + f.rz * math.sin(a))
	local tangent = Vector3.new(-f.rx * math.sin(a), 0, f.rz * math.cos(a)) * f.dir
	local frame = CFrame.lookAt(pos, pos + tangent)
	local flap = math.rad(S.Birds.FlapAngle)
	for k = 0, f.count - 1 do
		local row = math.ceil(k / 2)
		local side = if k % 2 == 0 then -1 else 1
		local offset = Vector3.new(side * row * 3.6, 0.9 * math.sin(t * 1.7 + k) - row * 0.2, row * 3.4)
		local body = frame * CFrame.new(offset)
		local i = f.first + k * 5
		local ang = math.sin(t * TAU * f.hz + k * 0.7) * flap
		cfs[i] = body
		cfs[i + 1] = body * CFrame.new(0, 0.35, -2.3)
		cfs[i + 2] = body * CFrame.new(0, 0.25, -3.2)
		cfs[i + 3] = body * CFrame.new(-0.8, 0.3, 0) * CFrame.Angles(0, 0, -ang) * CFrame.new(-1.8, 0, 0)
		cfs[i + 4] = body * CFrame.new(0.8, 0.3, 0) * CFrame.Angles(0, 0, ang) * CFrame.new(1.8, 0, 0)
	end
end

-- Airplanes (red / yellow / green Lego planes with a white contrail)
local PLANE_COLORS = {
	{ Color3.fromRGB(240, 240, 245), Color3.fromRGB(235, 60, 60) },
	{ Color3.fromRGB(255, 220, 60), Color3.fromRGB(60, 120, 235) },
	{ Color3.fromRGB(240, 240, 245), Color3.fromRGB(90, 200, 90) },
	{ Color3.fromRGB(96, 214, 255), Color3.fromRGB(255, 140, 30) },
}
local GLASS = Color3.fromRGB(150, 215, 255)
local DARKGREY = Color3.fromRGB(60, 60, 75)

local function makePlane(index: number): number
	local colors = PLANE_COLORS[(index - 1) % #PLANE_COLORS + 1]
	local body, accent = colors[1], colors[2]
	local fuselage = mk("Fuselage", Vector3.new(3, 3, 16), body)
	local first = add(fuselage)
	add(mk("Nose", Vector3.new(3.4, 3.4, 3), accent)) -- +1
	add(mk("Cockpit", Vector3.new(2.2, 1.6, 4.5), GLASS, Enum.Material.SmoothPlastic)) -- +2
	add(mk("Wings", Vector3.new(24, 0.8, 5.5), accent)) -- +3
	add(mk("Fin", Vector3.new(0.8, 5, 3.2), body)) -- +4
	add(mk("Tailplane", Vector3.new(9, 0.6, 2.8), accent)) -- +5
	add(mk("Hub", Vector3.new(1.2, 1.2, 1.2), DARKGREY)) -- +6
	add(mk("Blade", Vector3.new(0.5, 6.5, 0.9), DARKGREY)) -- +7
	-- contrail: a ribbon between two attachments at the tail
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, 0.6, 8), Vector3.new(0, -0.6, 8)
	a0.Parent, a1.Parent = fuselage, fuselage
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = S.Planes.TrailSeconds
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 1) })
	trail.LightEmission = 0.3
	trail.MinLength = 0.5
	trail.FaceCamera = true
	trail.Parent = fuselage
	return first
end

local function makePlaneFlight(index: number)
	local cfg = S.Planes
	local cx, cz, rx, rz, y = pickOrbit(cfg.Radius, 0.7, cfg.MinY, cfg.MaxY, 46, 30, 0.7)
	local speed = pickRange(cfg.Speed)
	table.insert(planes, {
		cx = cx,
		cz = cz,
		rx = rx,
		rz = rz,
		y = y,
		omega = speed / ((rx + rz) / 2),
		dir = if index % 2 == 0 then 1 else -1,
		phase = rng:NextNumber(0, TAU),
		climb = rng:NextNumber(0, TAU),
		first = makePlane(index),
	})
end

local function updatePlane(p: Plane, t: number)
	local a = p.phase + p.dir * p.omega * t
	local y = p.y + 40 * math.sin(0.12 * t + p.climb)
	local pos = Vector3.new(p.cx + p.rx * math.cos(a), y, p.cz + p.rz * math.sin(a))
	local tangent = Vector3.new(-p.rx * math.sin(a), 0, p.rz * math.cos(a)) * p.dir
	local rise = 40 * 0.12 * math.cos(0.12 * t + p.climb) -- studs/s up
	local speed = p.omega * (p.rx + p.rz) / 2
	local forward = (tangent.Unit * speed + Vector3.new(0, rise, 0)).Unit
	-- bank into the turn: roll toward the orbit centre
	local roll = math.rad(S.Planes.Bank) * -p.dir
	local frame = CFrame.lookAt(pos, pos + forward) * CFrame.Angles(0, 0, roll)
	local i = p.first
	cfs[i] = frame
	cfs[i + 1] = frame * CFrame.new(0, 0, -9.2)
	cfs[i + 2] = frame * CFrame.new(0, 1.9, -1.5)
	cfs[i + 3] = frame * CFrame.new(0, -0.2, -1)
	cfs[i + 4] = frame * CFrame.new(0, 3.2, 7)
	cfs[i + 5] = frame * CFrame.new(0, 0.6, 7.5)
	cfs[i + 6] = frame * CFrame.new(0, 0, -11)
	cfs[i + 7] = frame * CFrame.new(0, 0, -11.2) * CFrame.Angles(0, 0, t * 38)
end

-- Blimps
local function makeBlimp(index: number)
	local cfg = S.Blimps
	local color = if index % 2 == 0 then Color3.fromRGB(235, 60, 60) else Color3.fromRGB(60, 120, 235)
	local first = add(mk("Hull", Vector3.new(28, 16, 60), color))
	add(mk("Hull", Vector3.new(22, 24, 52), color)) -- +1
	add(mk("Hull", Vector3.new(16, 28, 40), color)) -- +2
	add(mk("Stripe", Vector3.new(28.4, 16.4, 8), Color3.new(1, 1, 1))) -- +3
	add(mk("Gondola", Vector3.new(8, 5, 18), DARKGREY)) -- +4
	add(mk("FinTop", Vector3.new(1.6, 14, 12), color)) -- +5
	add(mk("FinBottom", Vector3.new(1.6, 14, 12), color)) -- +6
	add(mk("FinSide", Vector3.new(30, 1.6, 12), color)) -- +7
	local cx, cz, rx, rz, y = pickOrbit(cfg.Radius, 0.8, cfg.MinY, cfg.MaxY, 8, 42, 0.55)
	local speed = pickRange(cfg.Speed)
	table.insert(blimps, {
		cx = cx,
		cz = cz,
		rx = rx,
		rz = rz,
		y = y,
		omega = speed / ((rx + rz) / 2),
		dir = if index % 2 == 0 then -1 else 1,
		phase = rng:NextNumber(0, TAU),
		first = first,
	})
end

local function updateBlimp(b: Blimp, t: number)
	local a = b.phase + b.dir * b.omega * t
	local pos = Vector3.new(b.cx + b.rx * math.cos(a), b.y + 6 * math.sin(0.2 * t + b.phase), b.cz + b.rz * math.sin(a))
	local tangent = Vector3.new(-b.rx * math.sin(a), 0, b.rz * math.cos(a)) * b.dir
	local frame = CFrame.lookAt(pos, pos + tangent)
	local i = b.first
	cfs[i] = frame
	cfs[i + 1] = frame * CFrame.new(0, 0, 4)
	cfs[i + 2] = frame * CFrame.new(0, 0, -2)
	cfs[i + 3] = frame * CFrame.new(0, 0, -14)
	cfs[i + 4] = frame * CFrame.new(0, -15, 0)
	cfs[i + 5] = frame * CFrame.new(0, 13, 25)
	cfs[i + 6] = frame * CFrame.new(0, -13, 25)
	cfs[i + 7] = frame * CFrame.new(0, 0, 25)
end

-- Turning parts (windmill blades, lighthouse beam)
local function collectSpinners()
	table.clear(spinners)
	for _, inst in ipairs(CollectionService:GetTagged(Config.Tags.MeadowSpin)) do
		if inst:IsA("Model") then
			local axis = inst:GetAttribute("Axis")
			local rpm = inst:GetAttribute("Rpm")
			table.insert(
				spinners,
				{
					model = inst,
					base = inst:GetPivot(),
					axis = if type(axis) == "string" then axis else "Y",
					rpm = if type(rpm) == "number" then rpm else 3,
				}
			)
		end
	end
end

local function spinFrame(s: Spinner, t: number): CFrame
	local angle = math.rad(s.rpm * 6 * t) -- rpm x 360 / 60 deg per second
	if s.axis == "X" then
		return s.base * CFrame.Angles(angle, 0, 0)
	elseif s.axis == "Z" then
		return s.base * CFrame.Angles(0, 0, angle)
	end
	return s.base * CFrame.Angles(0, angle, 0)
end

-- Lifecycle
local function build()
	local f = Instance.new("Folder")
	f.Name = "SkyLife"
	f.Parent = Workspace
	folder = f
	rng = Random.new(S.Seed)
	birdCount = 0
	scanObstacles()
	local factor = if lowFx() then S.LowFxFactor else 1
	for _ = 1, math.max(1, math.floor(S.Birds.Flocks * factor + 0.5)) do
		makeFlock()
	end
	for i = 1, math.max(1, math.floor(S.Planes.Count * factor + 0.5)) do
		makePlaneFlight(i)
	end
	for i = 1, math.max(1, math.floor(S.Blimps.Count * factor + 0.5)) do
		makeBlimp(i)
	end
	collectSpinners()
	startedAt = os.clock()
end

local function destroy()
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(parts)
	table.clear(cfs)
	table.clear(flocks)
	table.clear(planes)
	table.clear(blimps)
	for _, s in ipairs(spinners) do
		if s.model.Parent then
			s.model:PivotTo(s.base) -- leave the blades where they were built
		end
	end
	table.clear(spinners)
	birdCount = 0
end

local function inMeadow(): boolean
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local pos: Vector3? = if root and root:IsA("BasePart") then root.Position else nil
	if not pos then
		return false
	end
	return pos.X >= G.MinX
		and pos.X <= G.MaxX
		and pos.Z >= G.FarZ
		and pos.Z <= G.NearZ
		and pos.Y >= G.Y - 40
		and pos.Y <= M.WallHeight + 50
end

local function onHeartbeat(dt: number)
	accumulator += dt
	if accumulator >= 0.5 then
		accumulator = 0
		local inside = inMeadow()
		if inside and not active then
			active = true
			build()
		elseif not inside and active then
			active = false
			destroy()
		end
	end
	if not active then
		return
	end
	local t = os.clock() - startedAt
	for _, f in ipairs(flocks) do
		updateFlock(f, t)
	end
	for _, p in ipairs(planes) do
		updatePlane(p, t)
	end
	for _, b in ipairs(blimps) do
		updateBlimp(b, t)
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	for _, s in ipairs(spinners) do
		if s.model.Parent then
			s.model:PivotTo(spinFrame(s, t))
		end
	end
end

function SkyLifeController.IsActive(): boolean
	return active
end

function SkyLifeController.Counts(): { [string]: number }
	return { birds = birdCount, planes = #planes, blimps = #blimps, spinners = #spinners, parts = #parts }
end

function SkyLifeController.Orbits(): { { kind: string, y: number, rx: number, rz: number } }
	local out: { { kind: string, y: number, rx: number, rz: number } } = {}
	for _, f in ipairs(flocks) do
		table.insert(out, { kind = "flock", y = f.y, rx = f.rx, rz = f.rz })
	end
	for _, p in ipairs(planes) do
		table.insert(out, { kind = "plane", y = p.y, rx = p.rx, rz = p.rz })
	end
	for _, b in ipairs(blimps) do
		table.insert(out, { kind = "blimp", y = b.y, rx = b.rx, rz = b.rz })
	end
	return out
end

function SkyLifeController:Start()
	if S.Enabled ~= true then
		return
	end
	RunService.Heartbeat:Connect(onHeartbeat)
end

return SkyLifeController
