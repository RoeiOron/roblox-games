--!strict
--[[
	BuildScenery — the natural decoration around the map. RE-RUNNABLE builder (Studio only).

	  loadstring(game.ServerStorage.Tools.BuildScenery.Source)().Run()   -- everything
	  ... .Waterfall() / .Cliffs() / .Wedges() / .Horizon()               -- one step

	Everything goes into Workspace.World.Scenery (each step deletes and rebuilds its own folder).
	The cliff RECOLOR edits Workspace.World.Cliffs in place (safe to repeat). The old waterfall is
	backed up in ServerStorage.RemovedStalls.OldWaterfall.

	MOBILE BUDGET (why it's built like this):
	  • every piece is Anchored; small pieces: no collision, no touch, no raycast hits, no shadow
	  • shapes are plain Parts (no meshes/unions to download), a few hundred parts per area
	  • the far horizon is ONE Persistent model of big simple blocks (always loaded, never pops)
	  • moving water streaks are animated on the CLIENT (Scenery), the server never moves parts
	Placement is deterministic (fixed random seed): running it again gives the same map.
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local B = {}

local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local MAT = Enum.Material
local rng = Random.new(20261002)
local TAU = math.pi * 2

local STONE = { rgb(128, 122, 113), rgb(114, 111, 106), rgb(140, 132, 120), rgb(104, 101, 97) }
local LEAF = { rgb(52, 145, 72), rgb(66, 160, 78), rgb(45, 125, 62), rgb(88, 170, 82) }
local WATER = rgb(78, 168, 238)
local DEEP = rgb(40, 110, 190)
local FOAM = rgb(236, 248, 255)
local WOOD = rgb(124, 84, 52)
local FLOWERS = {
	rgb(255, 90, 110),
	rgb(255, 210, 60),
	rgb(180, 120, 255),
	rgb(255, 255, 255),
	rgb(255, 150, 60),
	rgb(110, 180, 255),
}

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end
local function between(a, b)
	return a + rng:NextNumber() * (b - a)
end

-- Part helpers (decor defaults: anchored, ghost, shadow only when big)
local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function part(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	opts: { [string]: any }?
): Part
	opts = opts or {}
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or MAT.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = opts.collide == true
	p.CanTouch = false
	p.CanQuery = opts.collide == true -- solid pieces still stop the camera
	if opts.shadow ~= nil then
		p.CastShadow = opts.shadow
	else
		p.CastShadow = math.max(size.X, size.Y, size.Z) >= 12
	end
	if opts.shape then
		p.Shape = opts.shape
	end
	if opts.transparency then
		p.Transparency = opts.transparency
	end
	if opts.name then
		p.Name = opts.name
	end
	p.Parent = parent
	return p
end

-- vertical cylinder (Roblox cylinders lie along X)
local function cyl(parent, h: number, d: number, pos: Vector3, color: Color3, material: Enum.Material?, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Cylinder
	return part(parent, V(h, d, d), CF(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material, opts)
end

local function ball(parent, d: number, pos: Vector3, color: Color3, material: Enum.Material?, opts)
	opts = opts or {}
	opts.shape = Enum.PartType.Ball
	return part(parent, V(d, d, d), CF(pos), color, material, opts)
end

-- squashed sphere (mushroom caps, bushes, balloons of leaves)
local function blob(parent, size: Vector3, pos: Vector3, color: Color3, opts)
	local p = part(parent, size, CF(pos), color, MAT.SmoothPlastic, opts)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end

-- a chunky rock: tilted block, half in the ground
local function rock(parent, s: number, pos: Vector3, color: Color3?, collide: boolean?)
	local size = V(s * between(0.8, 1.3), s * between(0.6, 1), s * between(0.8, 1.3))
	local cf = CF(pos.X, pos.Y + size.Y * 0.3, pos.Z)
		* CFrame.Angles(math.rad(between(-12, 12)), between(0, TAU), math.rad(between(-12, 12)))
	return part(parent, size, cf, color or pick(STONE), MAT.Slate, { collide = collide })
end

local function flower(parent, pos: Vector3, color: Color3?)
	local h = between(1, 1.8)
	part(parent, V(0.25, h, 0.25), CF(pos + V(0, h / 2, 0)), rgb(70, 150, 60))
	ball(parent, between(0.7, 1.1), pos + V(0, h, 0), color or pick(FLOWERS))
end

local function bush(parent, pos: Vector3, scale: number?)
	local s = scale or 1
	local yaw = CFrame.Angles(0, between(0, TAU), 0)
	part(parent, V(5, 3.6, 5) * s, CF(pos + V(0, 1.6 * s, 0)) * yaw, pick(LEAF))
	part(parent, V(3.2, 2.2, 3.2) * s, CF(pos + V(0.6 * s, 4 * s, -0.4 * s)) * yaw, pick(LEAF))
end

local function reed(parent, pos: Vector3)
	local h = between(3, 4.6)
	local tilt = CFrame.Angles(math.rad(between(-8, 8)), 0, math.rad(between(-8, 8)))
	part(parent, V(0.3, h, 0.3), CF(pos) * tilt * CF(0, h / 2, 0), rgb(80, 150, 60))
	part(parent, V(0.55, 1.1, 0.55), CF(pos) * tilt * CF(0, h - 0.3, 0), rgb(110, 70, 40))
end

-- Map knowledge: plots, paths, cliffs, things already standing
local PLOTS = {}
local function loadPlots()
	PLOTS = {}
	for _, pl in workspace.World.Plots:GetChildren() do
		local c = pl:GetAttribute("Center")
		if c then
			table.insert(PLOTS, { frame = CFrame.lookAt(V(c.X, 0, c.Z), V(0, 0, 0)), center = V(c.X, 0, c.Z) })
		end
	end
end
local function inPlot(pos: Vector3, margin: number): boolean
	for _, p in PLOTS do
		local l = p.frame:PointToObjectSpace(V(pos.X, 0, pos.Z))
		if math.abs(l.X) < 62 + margin and math.abs(l.Z) < 62 + margin then
			return true
		end
	end
	return false
end
-- the 6 paths run from the plaza (r~57) to each plot (r~140); paths are 14 wide
local function nearPath(pos: Vector3, margin: number): boolean
	local q = Vector2.new(pos.X, pos.Z)
	if q.Magnitude < 64 + margin then
		return true
	end
	for _, p in PLOTS do
		local b = Vector2.new(p.center.X, p.center.Z) * (140 / 200)
		local t = math.clamp(q:Dot(b) / b:Dot(b), 0, 1)
		if (q - b * t).Magnitude < 7 + margin then
			return true
		end
	end
	return false
end

local blockers = {}
local function addBlocker(pos: Vector3, r: number)
	table.insert(blockers, { p = Vector2.new(pos.X, pos.Z), r = r })
end
local function collectBlockers()
	blockers = {}
	for _, f in { workspace.World.Nature, workspace.World.Decor } do
		for _, d in f:GetChildren() do
			if d:IsA("Model") then
				local cf, size = d:GetBoundingBox()
				addBlocker(cf.Position, math.max(size.X, size.Z) / 2)
			elseif d:IsA("BasePart") then
				addBlocker(d.Position, math.max(d.Size.X, d.Size.Z) / 2)
			end
		end
	end
end
local function free(pos: Vector3, r: number): boolean
	local q = Vector2.new(pos.X, pos.Z)
	for _, b in blockers do
		if (q - b.p).Magnitude < b.r + r then
			return false
		end
	end
	return true
end

local cliffParams = RaycastParams.new()
cliffParams.FilterType = Enum.RaycastFilterType.Include
local function refreshCliffParams()
	cliffParams.FilterDescendantsInstances = { workspace.World.Cliffs }
end
-- where the cliff wall is in direction `angle` at height y
local function cliffFace(angle: number, y: number): (RaycastResult?, Vector3)
	local dir = V(math.cos(angle), 0, math.sin(angle))
	return workspace:Raycast(dir * 200 + V(0, y, 0), dir * 220, cliffParams), dir
end
-- the top surface of the cliffs at this spot (nil if it isn't a grassy cap)
local function cliffTop(x: number, z: number): RaycastResult?
	local hit = workspace:Raycast(V(x, 420, z), V(0, -440, 0), cliffParams)
	if hit and hit.Instance.Name == "Cap" and hit.Normal.Y > 0.9 then
		return hit
	end
	return nil
end

local root: Folder
local function getRoot(): Folder
	root = workspace.World:FindFirstChild("Scenery")
	if not root then
		root = folder(workspace.World, "Scenery")
	end
	return root
end
local function fresh(name: string): Folder
	local old = getRoot():FindFirstChild(name)
	if old then
		old:Destroy()
	end
	return folder(root, name)
end

local function prepare()
	loadPlots()
	refreshCliffParams()
	getRoot()
	collectBlockers()
	-- what we already built also blocks new placements
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Size.Magnitude > 3 then
			addBlocker(d.Position, math.max(d.Size.X, d.Size.Z) / 2)
		end
	end
end

-- WATERFALL + CREEK (between plot 2 and plot 3, where the old flat waterfall was)
-- The cliff wall has a recess here (x -9..17, face at z 283.4, top at y 69): the falls drop
-- in three steps over stone stairs into a pool, and a creek runs from the pool toward the
-- middle (this gap has no path), ending in a little pond. A wooden bridge crosses it.
local X0 = 4 -- centre of the falls
local WW = 20 -- water width
local POOL = V(X0, 0, 252)
local END_POND = V(0, 0, 132)
local CREEK = { V(X0, 0, 238), V(-4, 0, 216), V(4, 0, 196), V(-3, 0, 176), V(3, 0, 156), V(0, 0, 140) }

local function distToCreek(pos: Vector3): number
	local q = Vector2.new(pos.X, pos.Z)
	local best = math.huge
	for i = 1, #CREEK - 1 do
		local a = Vector2.new(CREEK[i].X, CREEK[i].Z)
		local ab = Vector2.new(CREEK[i + 1].X, CREEK[i + 1].Z) - a
		local t = math.clamp((q - a):Dot(ab) / ab:Dot(ab), 0, 1)
		best = math.min(best, (q - (a + ab * t)).Magnitude)
	end
	return best
end
local function flat(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

-- white streaks sliding down a fall (the CLIENT moves them: tag WaterStreak)
local function streaks(parent, z: number, top: number, bottom: number, n: number)
	for _ = 1, n do
		local len = between(3.5, 7)
		local s = part(
			parent,
			V(between(0.35, 0.6), len, 0.25),
			CF(X0 + between(-WW / 2 + 1, WW / 2 - 1), between(bottom + len / 2, top - len / 2), z),
			FOAM,
			nil,
			{ transparency = 0.2, shadow = false, name = "Streak" }
		)
		s:SetAttribute("Top", top - len / 2)
		s:SetAttribute("Bottom", bottom + len / 2)
		s:SetAttribute("Speed", between(16, 26))
		CollectionService:AddTag(s, "WaterStreak")
	end
end

-- spray where a fall lands: one cheap emitter + a few foam blobs
local function splash(parent, pos: Vector3, width: number)
	local anchor =
		part(parent, V(width, 0.2, 3), CF(pos), FOAM, nil, { transparency = 1, shadow = false, name = "Splash" })
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(FOAM)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1, 1.6)
	e.Rate = 10
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Acceleration = V(0, 1.5, 0)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.LightEmission = 0.2
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = anchor
	for _ = 1, 3 do
		blob(
			parent,
			V(between(3, 5), between(1, 1.6), between(2.5, 3.5)),
			pos + V(between(-width / 2 + 2, width / 2 - 2), 0.3, between(-1, 1)),
			FOAM,
			{ transparency = 0.15, shadow = false }
		)
	end
end

-- old trees / rocks / flowers standing where the water goes: moved aside, meadow bits removed
local function clearWaterway()
	for _, d in workspace.World.Nature:GetChildren() do
		local pos = d:IsA("Model") and d:GetPivot().Position or (d:IsA("BasePart") and d.Position)
		if pos then
			local inPool = flat(pos, POOL) < 27
			if inPool or distToCreek(pos) < 8 or flat(pos, END_POND) < 12 then
				local shift = V((pos.X >= X0 and 1 or -1) * (inPool and 30 or 14), 0, 0)
				if d:IsA("Model") then
					d:PivotTo(d:GetPivot() + shift)
				else
					d.Position += shift
				end
			end
		end
	end
	for _, m in workspace.World.Decor:GetChildren() do
		if m.Name == "Meadow" then
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and (distToCreek(p.Position) < 5.5 or flat(p.Position, POOL) < 21) then
					p:Destroy()
				end
			end
		end
	end
end

function B.Creek(parent: Instance)
	local f = folder(parent, "Creek")
	for i = 1, #CREEK - 1 do
		local a, b = CREEK[i], CREEK[i + 1]
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, b) -- the piece's Z axis runs along the creek
		part(f, V(8, 0.12, len), cf * CF(0, 0.06, 0), DEEP, nil, { shadow = false })
		part(f, V(7.4, 0.3, len), cf * CF(0, 0.2, 0), WATER, nil, { transparency = 0.25, shadow = false })
		local steps = math.max(1, math.floor(len / 4.5))
		for s = 0, steps do -- pebbles on both banks
			for _, side in { -1, 1 } do
				if rng:NextNumber() < 0.7 then
					local p = (cf * CF(side * between(4.3, 5.3), 0, -len / 2 + s * len / steps)).Position
					rock(f, between(0.9, 2.2), V(p.X, 0, p.Z))
				end
			end
		end
	end
	for i = 2, #CREEK - 1 do -- round joints so the bends look smooth
		cyl(f, 0.12, 8, CREEK[i] + V(0, 0.06, 0), DEEP, nil, { shadow = false })
		cyl(f, 0.3, 7.4, CREEK[i] + V(0, 0.2, 0), WATER, nil, { transparency = 0.25, shadow = false })
	end
	-- the little pond at the end
	cyl(f, 0.12, 18, END_POND + V(0, 0.06, 0), DEEP, nil, { shadow = false })
	cyl(f, 0.3, 17.4, END_POND + V(0, 0.2, 0), WATER, nil, { transparency = 0.25, shadow = false })
	for i = 0, 11 do
		local a = i / 12 * TAU
		if math.sin(a) < 0.85 then -- open on the side the creek comes in
			rock(f, between(1.5, 3), END_POND + V(math.cos(a) * 9.3, 0, math.sin(a) * 9.3))
		end
	end
	for _ = 1, 3 do
		local a, r = between(0, TAU), between(2, 6)
		cyl(
			f,
			0.15,
			between(2, 2.8),
			END_POND + V(math.cos(a) * r, 0.4, math.sin(a) * r),
			rgb(70, 160, 70),
			nil,
			{ shadow = false }
		)
	end
	for _ = 1, 16 do -- reeds + flowers on the banks
		local seg = rng:NextInteger(1, #CREEK - 1)
		local a, b = CREEK[seg], CREEK[seg + 1]
		local cf = CFrame.lookAt(a:Lerp(b, rng:NextNumber()), b)
		local p = (cf * CF((rng:NextNumber() < 0.5 and -1 or 1) * between(5.6, 7.5), 0, 0)).Position
		if rng:NextNumber() < 0.6 then
			reed(f, V(p.X, 0, p.Z))
		else
			flower(f, V(p.X, 0, p.Z))
		end
	end
	-- wooden bridge (you can walk over it)
	local bridge = folder(f, "Bridge")
	local bx, bz = -1.6, 180
	local PLANK = rgb(150, 105, 62)
	part(bridge, V(6, 0.6, 5), CF(bx, 1.5, bz), PLANK, MAT.WoodPlanks, { collide = true })
	for _, side in { -1, 1 } do
		part(
			bridge,
			V(5.6, 0.6, 5),
			CF(bx + side * 5.5, 0.85, bz) * CFrame.Angles(0, 0, side * math.rad(-14)),
			PLANK,
			MAT.WoodPlanks,
			{ collide = true }
		)
		for _, zs in { -1, 1 } do
			part(bridge, V(0.6, 3, 0.6), CF(bx + side * 3, 2.9, bz + zs * 2.3), WOOD)
		end
	end
	for _, zs in { -1, 1 } do
		part(bridge, V(7, 0.5, 0.5), CF(bx, 4.2, bz + zs * 2.3), WOOD)
	end
	for _, p in CREEK do
		addBlocker(p, 9)
	end
	addBlocker(END_POND, 13)
end

function B.Waterfall()
	prepare()
	local f = fresh("Waterfall")
	local old = workspace.World.Decor:FindFirstChild("Waterfall")
	if old then -- keep a backup of the flat one
		local bak = ServerStorage:FindFirstChild("RemovedStalls") or folder(ServerStorage, "RemovedStalls")
		local prev = bak:FindFirstChild("OldWaterfall")
		if prev then
			prev:Destroy()
		end
		old.Name = "OldWaterfall"
		old.Parent = bak
	end
	clearWaterway()
	local FACE, TOP = 283.4, 69.1

	-- the spring: water comes out of the rock on top of the front cliff
	part(f, V(WW, 0.4, 9.4), CF(X0, TOP + 0.2, FACE + 4.7), WATER, nil, { transparency = 0.1, shadow = false })
	blob(f, V(WW - 2, 2.2, 2), V(X0, TOP + 1, FACE + 9), FOAM, { transparency = 0.15, shadow = false })
	for _, side in { -1, 1 } do
		rock(f, 6, V(X0 + side * (WW / 2 + 2.5), TOP, FACE + 3))
		rock(f, 4.5, V(X0 + side * (WW / 2 + 1.5), TOP, FACE + 7.5))
	end
	part(f, V(WW + 0.4, 0.7, 1.2), CF(X0, TOP + 0.35, FACE + 0.4), FOAM, nil, { transparency = 0.1, shadow = false })

	-- two stone steps coming out of the wall (tops at y 40 and y 18)
	part(f, V(26, 40, 8), CF(X0, 20, FACE - 4), STONE[1], MAT.Slate, { collide = true })
	part(f, V(30, 18, 9), CF(X0, 9, FACE - 12.5), STONE[3], MAT.Slate, { collide = true })
	for _, side in { -1, 1 } do -- mossy shoulders, rocks and bushes where no water runs
		part(f, V(4.5, 0.6, 7.6), CF(X0 + side * 10.6, 40.3, FACE - 4), LEAF[1])
		part(f, V(6, 0.6, 8.6), CF(X0 + side * 11.8, 18.3, FACE - 12.5), LEAF[2])
		rock(f, 3.5, V(X0 + side * 11, 40.4, FACE - 5))
		bush(f, V(X0 + side * 12.5, 18.4, FACE - 13), 0.7)
	end

	-- the three falls: sheet + moving streaks + spray where it lands
	local tiers = {
		{ top = TOP + 0.2, bottom = 40.1, z = FACE - 0.5 },
		{ top = 40.3, bottom = 18.1, z = FACE - 8.4 },
		{ top = 18.3, bottom = 0.4, z = FACE - 17.4 },
	}
	for i, t in tiers do
		local h = t.top - t.bottom
		-- two layers = depth: a solid darker sheet behind a lighter see-through one
		part(
			f,
			V(WW, h, 0.6),
			CF(X0, t.bottom + h / 2, t.z + 0.3),
			rgb(55, 135, 215),
			nil,
			{ shadow = false, name = "FallBack" }
		)
		part(
			f,
			V(WW - 0.4, h, 0.4),
			CF(X0, t.bottom + h / 2, t.z - 0.2),
			WATER,
			nil,
			{ transparency = 0.35, shadow = false, name = "Fall" }
		)
		for _, side in { -1, 1 } do -- white foam on both edges
			part(
				f,
				V(0.8, h, 0.6),
				CF(X0 + side * (WW / 2 - 0.2), t.bottom + h / 2, t.z - 0.3),
				FOAM,
				nil,
				{ transparency = 0.25, shadow = false }
			)
		end
		streaks(f, t.z - 0.6, t.top, t.bottom, i == 1 and 11 or 10)
		splash(f, V(X0, t.bottom + 0.2, t.z - 1.6), WW)
	end
	-- water running across the steps + foam on their edges
	part(f, V(WW, 0.3, 7.6), CF(X0, 40.15, FACE - 4), WATER, nil, { transparency = 0.1, shadow = false })
	part(f, V(WW + 1, 0.3, 8.6), CF(X0, 18.15, FACE - 12.5), WATER, nil, { transparency = 0.1, shadow = false })
	part(f, V(WW + 0.4, 0.6, 1), CF(X0, 40.4, FACE - 7.9), FOAM, nil, { transparency = 0.1, shadow = false })
	part(f, V(WW + 1.4, 0.6, 1), CF(X0, 18.4, FACE - 16.9), FOAM, nil, { transparency = 0.1, shadow = false })

	-- POOL: three overlapping discs (dark bed + see-through water) = a natural round-ish shape
	for _, dsc in { { POOL, 34 }, { POOL + V(-14, 0, 6), 18 }, { POOL + V(14, 0, 5), 16 } } do
		cyl(f, 0.12, dsc[2], dsc[1] + V(0, 0.06, 0), DEEP, nil, { shadow = false })
		cyl(f, 0.3, dsc[2] - 0.6, dsc[1] + V(0, 0.2, 0), WATER, nil, { transparency = 0.3, shadow = false })
	end
	for i = 0, 22 do -- rim stones: open at the front (creek) and the back (under the falls)
		local a = i / 23 * TAU
		local dir = V(math.cos(a), 0, math.sin(a))
		if dir.Z > -0.92 and not (dir.Z > 0.6 and math.abs(dir.X) < 0.75) then
			rock(f, between(2.5, 5), POOL + dir * (17.5 + (math.abs(dir.X) > 0.55 and 6 or 0)))
		end
	end
	for i = 1, 6 do -- lily pads (one with a flower)
		local a, r = between(0, TAU), between(4, 13)
		local p = POOL + V(math.cos(a) * r, 0.4, math.sin(a) * r)
		cyl(f, 0.15, between(2.4, 3.4), p, rgb(70, 160, 70), nil, { shadow = false })
		if i == 1 then
			ball(f, 0.9, p + V(0, 0.4, 0), rgb(255, 150, 200))
		end
	end
	for _ = 1, 12 do -- reeds around the pool edge (not in front of the creek or under the falls)
		local a = between(0, TAU)
		local dir = V(math.cos(a), 0, math.sin(a))
		if dir.Z > -0.8 and dir.Z < 0.3 then
			reed(f, POOL + dir * between(17, 21) * V(1.3, 1, 1))
		end
	end
	addBlocker(POOL, 30)
	B.Creek(f)
end

-- CLIFFS: stone texture + shades (edited in place), and a natural "skirt" so the wall doesn't
-- meet the grass in a hard line: boulders, bushes and flowers at the foot, vines hanging from
-- the top, small grassy ledges, and more pines on top.
local FALLS_ANGLE = math.atan2(POOL.Z, POOL.X)
local function nearFalls(a: number): boolean
	return math.abs((a - FALLS_ANGLE + math.pi) % TAU - math.pi) < math.rad(9)
end
local function faceCF(pos: Vector3, dir: Vector3): CFrame -- facing the middle of the map
	return CFrame.lookAt(pos, pos - dir)
end

function B.Cliffs()
	prepare()
	-- 1) stone look (colour picked from the position, so every run gives the same result)
	-- warm greys/browns with real contrast, so neighbouring blocks read as different rocks
	local SHADES = {
		rgb(158, 142, 120),
		rgb(132, 124, 112),
		rgb(170, 156, 132),
		rgb(118, 112, 104),
		rgb(145, 130, 108),
		rgb(126, 132, 128),
	}
	local GREENS = { rgb(62, 142, 70), rgb(72, 152, 74), rgb(56, 132, 66) }
	for _, d in workspace.World.Cliffs:GetChildren() do
		if d:IsA("BasePart") then
			local h = math.floor(d.Position.X * 7.13 + d.Position.Z * 3.71 + d.Position.Y)
			if d.Name == "Cliff" then
				d.Material = MAT.Slate
				d.Color = SHADES[h % #SHADES + 1]
			elseif d.Name == "Cap" then
				d.Color = GREENS[h % #GREENS + 1]
			end
		end
	end

	-- 2) the foot of the wall: boulders, bushes, flowers (never inside a plot)
	local skirt = fresh("CliffSkirt")
	local SAMPLES = 84
	for i = 0, SAMPLES - 1 do
		local a = i / SAMPLES * TAU + between(-0.02, 0.02)
		if not nearFalls(a) then
			local hit, dir = cliffFace(a, 3)
			if hit then
				local base = V(hit.Position.X, 0, hit.Position.Z)
				local tangent = V(-dir.Z, 0, dir.X)
				local function spot(inward: number, side: number): Vector3?
					local p = base - dir * inward + tangent * side
					return (not inPlot(p, 1)) and p or nil
				end
				for k = 1, rng:NextInteger(2, 3) do
					-- one big boulder against the wall, smaller ones in front of it
					local s = k == 1 and between(7, 12) or between(3, 6)
					local p = spot(between(s * 0.3, s * 0.3 + 2.5), between(-5, 5))
					if p then
						rock(skirt, s, p, nil, s > 6)
					end
				end
				if rng:NextNumber() < 0.65 then
					local p = spot(between(4, 7), between(-6, 6))
					if p then
						bush(skirt, p, between(0.9, 1.5))
					end
				end
				if rng:NextNumber() < 0.4 then
					for _ = 1, rng:NextInteger(2, 3) do
						local p = spot(between(5, 8), between(-5, 5))
						if p then
							flower(skirt, p)
						end
					end
				end
			end
		end
	end

	-- 3) grass hanging over the top edge (a moss "drape") with a few leafy vines below it
	local vines = fresh("CliffVines")
	for i = 0, 55 do
		local a = i / 56 * TAU + between(-0.03, 0.03)
		if not nearFalls(a) and rng:NextNumber() < 0.7 then
			local hit, dir = cliffFace(a, 8)
			local top = hit and cliffTop(hit.Position.X + dir.X * 1.5, hit.Position.Z + dir.Z * 1.5)
			if hit and top and top.Position.Y > 14 then
				local face = hit.Position - dir * 0.4
				local y0 = top.Position.Y - 0.6
				local dw, dh = between(7, 13), between(2, 3.5)
				local drape = faceCF(V(face.X, y0 - dh / 2, face.Z), dir)
				part(vines, V(dw, dh, 0.8), drape, pick(LEAF))
				for _ = 1, rng:NextInteger(1, 3) do
					local len = math.min(top.Position.Y - 6, between(6, 18))
					local x = between(-dw / 2 + 1, dw / 2 - 1)
					part(vines, V(1.8, len, 0.5), drape * CF(x, -dh / 2 - len / 2 + 0.5, -0.1), pick(LEAF))
					part(
						vines,
						V(2.8, 1.8, 0.9),
						drape * CF(x + between(-0.5, 0.5), -dh / 2 - len + 1, -0.2),
						pick(LEAF)
					)
				end
			end
		end
	end

	-- 4) small grassy ledges sticking out of the wall
	local ledges = fresh("CliffLedges")
	local made = 0
	for _ = 1, 60 do
		if made >= 16 then
			break
		end
		local a = between(0, TAU)
		local y = between(16, 40)
		local hit, dir = cliffFace(a, y)
		local top = hit and cliffTop(hit.Position.X + dir.X * 1.5, hit.Position.Z + dir.Z * 1.5)
		if hit and top and not nearFalls(a) and top.Position.Y > y + 8 and not inPlot(hit.Position - dir * 6, 2) then
			local w, depth = between(8, 14), between(3.5, 5)
			local c = hit.Position - dir * (depth / 2 - 0.4)
			local cf = faceCF(V(c.X, y, c.Z), dir)
			part(ledges, V(w, 2.2, depth), cf, pick(STONE), MAT.Slate)
			part(ledges, V(w + 0.4, 0.6, depth + 0.3), cf * CF(0, 1.4, 0), pick(LEAF))
			bush(ledges, (cf * CF(between(-w / 3, w / 3), 1.7, 0)).Position, 0.5)
			if rng:NextNumber() < 0.6 then
				flower(ledges, (cf * CF(between(-w / 3, w / 3), 1.7, 0.4)).Position)
			end
			made += 1
		end
	end

	-- 5) more pines on top (copies of the map's own LEGO pine, spaced out)
	local tops = fresh("CliffPines")
	local template = workspace.World.Nature:FindFirstChild("Pine")
	local taken = {}
	for _, m in workspace.World.Cliffs:GetChildren() do
		if m:IsA("Model") then
			table.insert(taken, { p = m:GetPivot().Position, r = 15 })
		end
	end
	for _, n in { "GiantMonkey", "Dragon statue" } do -- leave room around the big statues
		local s = workspace.World.Decor:FindFirstChild(n) or workspace:FindFirstChild(n)
		if s then
			table.insert(taken, { p = s:GetPivot().Position, r = 45 })
		end
	end
	local placed = 0
	for _ = 1, 160 do
		if placed >= 26 or not template then
			break
		end
		local a = between(0, TAU)
		local hit = cliffFace(a, 20)
		if hit then
			local r = Vector2.new(hit.Position.X, hit.Position.Z).Magnitude + between(4, 40)
			local top = cliffTop(math.cos(a) * r, math.sin(a) * r)
			local ok = top ~= nil and not nearFalls(a)
			if ok then
				for _, t in taken do
					if flat(t.p, top.Position) < t.r then
						ok = false
						break
					end
				end
			end
			if ok then
				local m = template:Clone()
				m:ScaleTo(between(1.1, 1.7))
				local cf, size = m:GetBoundingBox()
				local offset = m:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2)
				m:PivotTo(CF(top.Position + V(0, offset - 0.2, 0)) * CFrame.Angles(0, between(0, TAU), 0))
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") then
						p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
					end
				end
				m.Parent = tops
				table.insert(taken, { p = top.Position, r = 15 })
				placed += 1
			end
		end
	end
end

-- BETWEEN THE PLOTS: a small themed nature scene in each of the 6 gaps
--   30° birch grove · 90° creek banks · 150° mushroom glade · 210° pond
--   270° autumn grove · 330° flower hill   (+ a few bushes/flowers near the middle)
-- Every piece checks: not in a plot, not on a path, not on top of something else.
local function birch(parent, pos)
	local h = between(11, 16)
	local yaw = CFrame.Angles(0, between(0, TAU), 0)
	part(parent, V(1.6, h, 1.6), CF(pos + V(0, h / 2, 0)) * yaw, rgb(236, 233, 224))
	for _ = 1, 2 do
		part(parent, V(1.7, 0.45, 1.7), CF(pos + V(0, between(2, h - 2), 0)) * yaw, rgb(45, 42, 40))
	end
	part(parent, V(7, 5, 7), CF(pos + V(0, h + 1.5, 0)) * yaw, rgb(140, 200, 90))
	part(parent, V(4.4, 3, 4.4), CF(pos + V(0.5, h + 5, -0.3)) * yaw, rgb(165, 215, 100))
	return 4
end
local function log(parent, pos)
	local len = between(8, 12)
	local cf = CF(pos + V(0, 1.3, 0)) * CFrame.Angles(0, between(0, TAU), 0)
	part(parent, V(len, 2.6, 2.6), cf, WOOD, MAT.Wood, { shape = Enum.PartType.Cylinder })
	for _, s in { -1, 1 } do
		part(
			parent,
			V(0.2, 2.2, 2.2),
			cf * CF(s * len / 2, 0, 0),
			rgb(205, 165, 112),
			nil,
			{ shape = Enum.PartType.Cylinder }
		)
	end
	return len / 2
end
local function stump(parent, pos)
	cyl(parent, 1.6, 3, pos + V(0, 0.8, 0), WOOD, MAT.Wood)
	cyl(parent, 0.2, 2.6, pos + V(0, 1.65, 0), rgb(205, 165, 112))
	return 2
end
local function fern(parent, pos)
	local yaw = between(0, math.pi)
	for k = 0, 1 do
		part(parent, V(3.2, 1.8, 0.2), CF(pos + V(0, 0.9, 0)) * CFrame.Angles(0, yaw + k * math.pi / 2, 0), pick(LEAF))
	end
	return 1.6
end
local function giantMushroom(parent, pos, cap: Color3)
	local h = between(5, 8)
	cyl(parent, h, between(1.4, 2), pos + V(0, h / 2, 0), rgb(245, 235, 215))
	local d = between(6, 9)
	blob(parent, V(d, d * 0.45, d), pos + V(0, h, 0), cap)
	for i = 1, 4 do
		local a = i / 4 * TAU + between(-0.3, 0.3)
		ball(
			parent,
			between(0.8, 1.2),
			pos + V(math.cos(a) * d * 0.28, h + d * 0.16, math.sin(a) * d * 0.28),
			rgb(255, 255, 250)
		)
	end
	return d / 2
end
local function smallMushroom(parent, pos, cap: Color3)
	part(parent, V(0.5, 1, 0.5), CF(pos + V(0, 0.5, 0)), rgb(245, 235, 215))
	blob(parent, V(1.7, 0.8, 1.7), pos + V(0, 1.05, 0), cap)
	return 1
end
local AUTUMN = { rgb(235, 140, 40), rgb(215, 75, 40), rgb(245, 190, 60), rgb(200, 100, 40) }
local function autumnTree(parent, pos)
	local h = between(6, 9)
	local yaw = CFrame.Angles(0, between(0, TAU), 0)
	part(parent, V(2, h, 2), CF(pos + V(0, h / 2, 0)) * yaw, rgb(105, 66, 42))
	part(parent, V(9, 5.5, 9), CF(pos + V(0, h + 2, 0)) * yaw, pick(AUTUMN))
	part(parent, V(6.5, 3.8, 6.5), CF(pos + V(0.6, h + 6.2, -0.4)) * yaw, pick(AUTUMN))
	part(parent, V(4, 2.6, 4), CF(pos + V(-0.4, h + 9, 0.3)) * yaw, pick(AUTUMN))
	return 4.5
end
local function leafPile(parent, pos)
	blob(parent, V(4.5, 1.2, 4), pos + V(0, 0.3, 0), rgb(230, 130, 40))
	blob(parent, V(2.6, 0.9, 2.4), pos + V(1, 0.5, 0.6), rgb(210, 70, 40))
	return 2.5
end
local function pumpkin(parent, pos)
	local s = between(1.8, 2.8)
	blob(parent, V(s * 1.25, s, s * 1.25), pos + V(0, s / 2, 0), rgb(240, 130, 30))
	part(parent, V(0.3, 0.7, 0.3), CF(pos + V(0, s + 0.2, 0)), rgb(70, 120, 40))
	return s * 0.7
end
local function smallPond(parent, pos)
	cyl(parent, 0.12, 16, pos + V(0, 0.06, 0), DEEP, nil, { shadow = false })
	cyl(parent, 0.3, 15.4, pos + V(0, 0.2, 0), WATER, nil, { transparency = 0.25, shadow = false })
	for i = 0, 9 do
		local a = i / 10 * TAU + between(-0.15, 0.15)
		rock(parent, between(1.5, 3.2), pos + V(math.cos(a) * 8.4, 0, math.sin(a) * 8.4))
	end
	for _ = 1, 3 do
		local a, r = between(0, TAU), between(1.5, 5)
		cyl(
			parent,
			0.15,
			between(2, 2.8),
			pos + V(math.cos(a) * r, 0.4, math.sin(a) * r),
			rgb(70, 160, 70),
			nil,
			{ shadow = false }
		)
	end
	for _ = 1, 4 do
		local a = between(0, TAU)
		reed(parent, pos + V(math.cos(a) * 9.6, 0, math.sin(a) * 9.6))
	end
	return 10
end
-- three stacked grass discs = a little LEGO hill you can walk up. Returns its height.
local function stepHill(parent, pos)
	local cols = { rgb(88, 168, 78), rgb(100, 180, 84), rgb(112, 190, 90) }
	local d, y = between(24, 30), 0
	for i = 1, 3 do
		cyl(parent, 2.4, d, pos + V(0, y + 1.2, 0), cols[i], nil, { collide = true })
		y += 2.4
		d *= 0.68
	end
	return y
end
local function cloneTree(parent, name: string, pos: Vector3, scale: number?)
	local t = workspace.World.Nature:FindFirstChild(name)
	if not t then
		return 0
	end
	local m = t:Clone()
	m:ScaleTo(scale or 1)
	local cf, size = m:GetBoundingBox()
	local off = m:GetPivot().Position.Y - (cf.Position.Y - size.Y / 2)
	m:PivotTo(CF(pos + V(0, off, 0)) * CFrame.Angles(0, between(0, TAU), 0))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		end
	end
	m.Parent = parent
	return math.max(size.X, size.Z) / 2
end

-- a free spot in the gap at `angle` (degrees), between radius rMin..rMax
local function findSpot(angle: number, spread: number, rMin: number, rMax: number, radius: number): Vector3?
	for _ = 1, 120 do
		local a = math.rad(angle + between(-spread, spread))
		local hit = cliffFace(a, 3)
		local limit = hit and (Vector2.new(hit.Position.X, hit.Position.Z).Magnitude - 16 - radius) or 250
		local r = between(rMin, math.max(rMin, math.min(rMax, limit)))
		local p = V(math.cos(a) * r, 0, math.sin(a) * r)
		if not inPlot(p, radius + 3) and not nearPath(p, radius + 2) and free(p, radius + 1) then
			return p
		end
	end
	return nil
end
-- `count` things of size `radius` scattered within R of `center`
local function cluster(center: Vector3?, R: number, count: number, radius: number, fn, parent, ...)
	if not center then
		return
	end
	local n = 0
	for _ = 1, count * 8 do
		if n >= count then
			break
		end
		local a, r = between(0, TAU), between(0, R)
		local p = center + V(math.cos(a) * r, 0, math.sin(a) * r)
		if not inPlot(p, radius + 2) and not nearPath(p, radius + 1) and free(p, radius) then
			local used = fn(parent, p, ...) or radius
			addBlocker(p, math.max(used, radius))
			n += 1
		end
	end
end
local function one(fn, parent, center: Vector3?, ...)
	if center then
		local used = fn(parent, center, ...)
		addBlocker(center, used or 3)
	end
end

function B.Wedges()
	prepare()
	local f = fresh("BetweenPlots")

	-- 30°: birch grove with a fallen log, stumps and ferns
	local w = folder(f, "BirchGrove")
	local c = findSpot(30, 22, 125, 258, 6)
	cluster(c, 16, 6, 4, birch, w)
	one(log, w, findSpot(30, 22, 120, 258, 6))
	cluster(c, 20, 2, 2, stump, w)
	cluster(c, 22, 6, 1.6, fern, w)
	cluster(c, 22, 4, 1, flower, w)

	-- 90°: creek banks (the creek itself is built with the waterfall)
	w = folder(f, "CreekBanks")
	cluster(V(0, 0, 200), 28, 4, 3, bush, w)
	cluster(V(0, 0, 165), 26, 5, 1.6, fern, w)
	one(log, w, findSpot(90, 10, 140, 160, 6))

	-- 150°: mushroom glade + a fairy ring
	w = folder(f, "MushroomGlade")
	c = findSpot(150, 22, 125, 258, 6)
	local caps = { rgb(220, 45, 45), rgb(220, 45, 45), rgb(150, 95, 60), rgb(160, 90, 200) }
	if c then
		for i = 1, 3 do
			cluster(c, 12, 1, 4.5, giantMushroom, w, caps[i])
		end
	end
	local ring = findSpot(150, 22, 120, 258, 7)
	if ring then
		for i = 0, 9 do
			local a = i / 10 * TAU
			smallMushroom(w, ring + V(math.cos(a) * 5, 0, math.sin(a) * 5), pick(caps))
		end
		addBlocker(ring, 7)
	end
	cluster(c, 18, 3, 3, function(p, pos)
		local r = rock(p, between(3, 5), pos)
		part(p, V(r.Size.X * 0.8, 0.5, r.Size.Z * 0.8), r.CFrame * CF(0, r.Size.Y / 2, 0), LEAF[2])
		return 3
	end, w)

	-- 210°: small pond, boulders and pines
	w = folder(f, "Pond")
	local pondAt = findSpot(210, 22, 125, 258, 11)
	one(smallPond, w, pondAt)
	cluster(pondAt, 20, 4, 3.5, function(p, pos)
		rock(p, between(4, 8), pos, nil, true)
		return 3.5
	end, w)
	cluster(pondAt, 24, 3, 5, function(p, pos)
		return cloneTree(p, "Pine", pos, between(0.9, 1.3))
	end, w)

	-- 270°: autumn grove, leaf piles and a pumpkin patch
	w = folder(f, "AutumnGrove")
	c = findSpot(270, 22, 125, 258, 6)
	cluster(c, 18, 5, 4.5, autumnTree, w)
	cluster(c, 22, 4, 2.5, leafPile, w)
	local patch = findSpot(270, 22, 120, 258, 6)
	cluster(patch, 6, 5, 1.6, pumpkin, w)

	-- 330°: a stepped flower hill with a tree on top
	w = folder(f, "FlowerHill")
	local hill = findSpot(330, 22, 125, 258, 14)
	if hill then
		local top = stepHill(w, hill)
		cloneTree(w, "RoundTree", hill + V(0, top, 0), 1.1)
		addBlocker(hill, 15)
		for i = 1, 14 do
			local a, r = between(0, TAU), between(9, 13)
			local pos = hill + V(math.cos(a) * r, 0, math.sin(a) * r)
			if not inPlot(pos, 1) and not nearPath(pos, 1) then
				flower(w, pos)
			end
		end
		cluster(hill, 22, 3, 2.5, function(p, pos)
			rock(p, between(2.5, 4), pos)
			return 2.5
		end, w)
	end

	-- near the middle of every gap: a couple of bushes and flowers (meadows + statues are there already)
	w = folder(f, "Inner")
	for _, angle in { 30, 90, 150, 210, 270, 330 } do
		local spot = findSpot(angle, 10, 80, 135, 4)
		cluster(spot, 10, 2, 3, bush, w, 0.8)
		cluster(spot, 12, 3, 1, flower, w)
	end
end

-- HORIZON: what you see over the cliffs when you climb high. Rolling LEGO hills with big pines,
-- and a ring of hazy blue mountains far out that hides the edge of the world.
-- ONE model with Persistent streaming (always loaded on every client, so it never pops in or
-- out), big simple blocks, no collision, no raycast hits, no shadows.
function B.Horizon()
	prepare()
	local old = root:FindFirstChild("Horizon")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Horizon"
	m.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	m.Parent = root
	local HILL = { rgb(76, 150, 66), rgb(86, 160, 72), rgb(96, 170, 78), rgb(70, 140, 62) }
	for i = 0, 35 do -- rolling hills between the cliffs and the mountains
		local a = i / 36 * TAU + between(-0.05, 0.05)
		local D = between(110, 200)
		local c = V(math.cos(a), 0, math.sin(a)) * between(380 + D / 2, 760)
		local y, d = -2, D
		for t = 1, rng:NextInteger(2, 3) do
			local h = between(10, 24) / t
			cyl(m, h, d, V(c.X, y + h / 2, c.Z), pick(HILL), nil, { shadow = false })
			y += h
			local nd = d * between(0.55, 0.7)
			-- next tier slightly off-centre, so hills don't look like perfect wedding cakes
			local slack = (d - nd) * 0.35
			c += V(between(-slack, slack), 0, between(-slack, slack))
			d = nd
		end
		for _ = 1, rng:NextInteger(0, 2) do -- big pines on top
			local aa, off = between(0, TAU), between(0, d * 0.4)
			local p = V(c.X + math.cos(aa) * off, y, c.Z + math.sin(aa) * off)
			local s = between(2.2, 3.2)
			part(m, V(2.3, 6, 2.3) * s, CF(p + V(0, 3 * s, 0)), rgb(100, 64, 40), nil, { shadow = false })
			for k, w in { 11, 8, 5 } do
				part(
					m,
					V(w, 3, w) * s,
					CF(p + V(0, (4.5 + k * 2.8) * s, 0)) * CFrame.Angles(0, between(0, TAU), 0),
					pick(LEAF),
					nil,
					{ shadow = false }
				)
			end
		end
	end
	local MOUNT = { rgb(118, 130, 146), rgb(104, 116, 134), rgb(128, 138, 152) }
	for i = 0, 29 do -- far mountains with snow caps
		local a = i / 30 * TAU + between(-0.04, 0.04)
		local c = V(math.cos(a), 0, math.sin(a)) * between(1000, 1090)
		local H = between(150, 290)
		local yaw = CFrame.Angles(0, between(0, TAU), 0)
		local y, w = -40, between(220, 320)
		for t, frac in { 0.45, 0.35, 0.2 } do
			local h = H * frac + (t == 1 and 40 or 0) -- the first block starts below the ground
			part(
				m,
				V(w, h, w * between(0.8, 1.1)),
				CF(c.X, y + h / 2, c.Z) * yaw,
				MOUNT[t],
				MAT.Slate,
				{ shadow = false }
			)
			y += h
			w *= 0.62
		end
		part(m, V(w * 1.05, 10, w * 1.05), CF(c.X, y + 3, c.Z) * yaw, rgb(245, 248, 255), nil, { shadow = false })
	end
	-- the ground out there matches the hills
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base.Color = rgb(78, 146, 66)
		base.Material = MAT.SmoothPlastic
	end
end

function B.Run()
	B.Waterfall()
	B.Cliffs()
	B.Wedges()
	B.Horizon()
end

return B
