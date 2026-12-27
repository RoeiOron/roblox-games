--!strict
-- Run (Command Bar, Edit, fresh Config):  require(script.Parent.CourseBuilder).Build()  (calls BuildWorld)
--
-- How the rock is made: space is a world-aligned grid of Config.Flight.Caves.Cell-stud cells. A flood
-- fill from the cave centres walks every cell that is INSIDE one of the world's volumes (the hub cave
-- = a rounded box with a flat floor and a lake; each level = Shared.CaveShape around its FlightPath,
-- rough with noise; canyon parts open to the sky = VOID). Every SOLID cell that touches an inside cell
-- becomes rock: coloured by its volume's theme (palette patches, a floor stream, light rows, sandstone
-- strata), then merged into boxes (greedy) and built with LegoKit (studs).
-- Extras: stalactites / stalagmites, crystals, pillars, rings, checkpoint bands, the platforms with their flight pads,
-- big neon level numbers, lock cages, the arrival portal and the floor pads. Rock parts live in <model>.Rock
-- (FlightController uses the cave's smooth normal there for wall scrapes); pillars / dripstone in <model>.Obstacles.
-- Levels with a Room (L3) get their room from ToyRoomBuilder after the rock.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local K = require(ServerStorage.StyleKit.LegoKit)

local F = Config.Flight
local CV = F.Caves
local CELL: number = CV.Cell
local INSIDE, SOLID, VOID = 1, 2, 3
local OFF = 4096
local GOLD = Color3.fromRGB(255, 205, 50)
local BOOST = Color3.fromRGB(70, 170, 255)
local CHECK = Color3.fromRGB(90, 230, 110)

local CaveBuilder = {}

local function key(ix: number, iy: number, iz: number): number
	return ((ix + OFF) * 8192 + (iy + OFF)) * 8192 + (iz + OFF)
end
local function unkey(k: number): (number, number, number)
	local iz = k % 8192
	k = (k - iz) / 8192
	local iy = k % 8192
	local ix = (k - iy) / 8192
	return ix - OFF, iy - OFF, iz - OFF
end
local function centre(ix: number, iy: number, iz: number): Vector3
	return Vector3.new((ix + 0.5) * CELL, (iy + 0.5) * CELL, (iz + 0.5) * CELL)
end
local function cellOf(p: Vector3): (number, number, number)
	return math.floor(p.X / CELL), math.floor(p.Y / CELL), math.floor(p.Z / CELL)
end
local function hash(ix: number, iy: number, iz: number, salt: number): number
	local h = math.sin(ix * 12.9898 + iy * 78.233 + iz * 37.719 + salt * 4.581) * 43758.5453
	return h - math.floor(h)
end

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end
local function model(parent: Instance, name: string): Model
	local f = Instance.new("Model")
	f.Name = name
	f.Parent = parent
	return f
end

-- Volumes
type Vol = any

local function hubVolume(world: any): Vol
	local half: Vector3 = world.Half
	local v: Vol = {
		kind = "hub",
		theme = CV.Themes[world.Theme],
		C = world.Center,
		half = half,
		k = world.Shape or 2.4,
		floorY = world.FloorY,
		lake = world.Lake,
		lo = world.Center - half * 1.3,
		hi = world.Center + half * 1.3,
		seed = 5,
	}
	function v.inside(_self: Vol, p: Vector3, _hint: number?): (number, number, number, number, number)
		local q = p - v.C
		local n = math.noise(p.X / 30, p.Y / 30, p.Z / 30 + v.seed) * 0.8
			+ math.noise(p.X / 11, p.Y / 11, p.Z / 11 + v.seed) * 0.1
		if p.Y < v.floorY then
			local lake = v.lake
			if
				lake
				and p.Y >= v.floorY - lake.Depth
				and Vector2.new(p.X - lake.X, p.Z - lake.Z).Magnitude < lake.R * (1 + 0.15 * n)
			then
				return INSIDE, 0, q.X, q.Y, 0
			end
			return SOLID, 0, q.X, q.Y, 0
		end
		local kk = v.k
		local e = (math.abs(q.X / v.half.X) ^ kk + math.abs(q.Y / v.half.Y) ^ kk + math.abs(q.Z / v.half.Z) ^ kk)
			^ (1 / kk)
		if e < 1 + 0.16 * n then
			return INSIDE, 0, q.X, q.Y, 0
		end
		return SOLID, 0, q.X, q.Y, 0
	end
	return v
end

local function pathVolume(id: string, course: any): Vol
	local cave = course.Cave
	local path = FlightPath.For(course)
	local frames: { CFrame } = path.frames
	local n = #frames
	local step: number = path.step
	local len: number = path.Length
	local maxDim = 0
	for _, s in ipairs(cave.Size) do
		maxDim = math.max(maxDim, s[2], s[3] * (if cave.Open then 1.6 else 1))
	end
	local reach = maxDim * 1.4 + 2 * CELL
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	local limit = if cave.CaveTo then math.floor(cave.CaveTo / step) + 4 else n
	for i = 1, math.min(n, limit) do
		local p = frames[i].Position
		lo = lo:Min(p)
		hi = hi:Max(p)
	end
	lo -= Vector3.one * reach
	hi += Vector3.one * reach
	-- coarse buckets -> closest frame index (start of the hill climb for points without a hint)
	local B = 24
	local best: { [number]: number } = {}
	local bestD: { [number]: number } = {}
	local r = math.ceil(reach / B)
	for i = 1, math.min(n, limit), 2 do
		local p = frames[i].Position
		local bx, by, bz = math.floor(p.X / B), math.floor(p.Y / B), math.floor(p.Z / B)
		for dx = -r, r do
			for dy = -r, r do
				for dz = -r, r do
					local c = Vector3.new((bx + dx + 0.5) * B, (by + dy + 0.5) * B, (bz + dz + 0.5) * B)
					local dist = (c - p).Magnitude
					if dist <= reach + B then
						local kk = key(bx + dx, by + dy, bz + dz)
						if dist < (bestD[kk] or math.huge) then
							bestD[kk] = dist
							best[kk] = i
						end
					end
				end
			end
		end
	end
	local v: Vol = {
		kind = "path",
		id = id,
		course = course,
		cave = cave,
		theme = CV.Themes[cave.Theme],
		path = path,
		len = len,
		lo = lo,
		hi = hi,
		seed = cave.Seed or 1,
	}
	function v.inside(_self: Vol, p: Vector3, hint: number?): (number, number, number, number, number)
		local i = hint
		if not i then
			i = best[key(math.floor(p.X / B), math.floor(p.Y / B), math.floor(p.Z / B))]
			if not i then
				return SOLID, 0, 0, 0, -1
			end
		end
		local ii = i :: number
		local dBest = (frames[ii].Position - p).Magnitude
		for _ = 1, 400 do
			local moved = false
			if ii > 1 then
				local d2 = (frames[ii - 1].Position - p).Magnitude
				if d2 < dBest then
					ii, dBest, moved = ii - 1, d2, true
				end
			end
			if not moved and ii < n then
				local d2 = (frames[ii + 1].Position - p).Magnitude
				if d2 < dBest then
					ii, dBest, moved = ii + 1, d2, true
				end
			end
			if not moved then
				break
			end
		end
		local lp = frames[ii]:PointToObjectSpace(p)
		local d = (ii - 1) * step - lp.Z
		if d < -6 or d > len + 4 then
			return SOLID, ii, 0, 0, d
		end
		local q = path:frameAt(d):PointToObjectSpace(p)
		local x, y = q.X, q.Y
		if cave.CaveTo and d > cave.CaveTo then
			return VOID, ii, x, y, d
		end
		local W, H = CaveShape.Size(cave, d)
		if y < -H * cave.Floor then
			return SOLID, ii, x, y, d
		end
		local nz = (
			math.noise(p.X / 26, p.Y / 26, p.Z / 26 + v.seed) * 0.8
			+ math.noise(p.X / 10, p.Y / 10, p.Z / 10 + v.seed * 2) * 0.12
		) * (cave.Rough or 0.3)
		if CaveShape.IsOpen(cave, d) and y > 0 then
			if y > H * 1.5 then
				return VOID, ii, x, y, d -- above the canyon rim
			end
			if math.abs(x) < W * (1 + nz) then
				return INSIDE, ii, x, y, d
			end
			return SOLID, ii, x, y, d
		end
		if math.sqrt((x / W) ^ 2 + (y / H) ^ 2) < 1 + nz then
			return INSIDE, ii, x, y, d
		end
		return SOLID, ii, x, y, d
	end
	return v
end

local function inBox(v: Vol, p: Vector3): boolean
	return p.X >= v.lo.X and p.Y >= v.lo.Y and p.Z >= v.lo.Z and p.X <= v.hi.X and p.Y <= v.hi.Y and p.Z <= v.hi.Z
end

-- Flood fill
-- returns shell = { [key] = { vol, x, y, d, flags } } and state map
local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
-- flags bit (2^(dir-1)) set on a solid cell = the inside neighbour is in direction -DIRS[dir] from it, i.e. we came from
-- an inside cell at (cell - DIRS[dir]). bit 3 (+Y move) = inside cell BELOW (ceiling rock); bit 4 (-Y move) = inside ABOVE (floor rock)

local function flood(vols: { Vol }, seeds: { { any } }): (any, any)
	local state: { [number]: number } = {}
	local shell: { [number]: any } = {}
	local qk: { number } = {}
	local qv: { Vol } = {}
	local qi: { number } = {}
	local head, tail = 1, 0
	local function classify(p: Vector3, hv: Vol?, hi: number?): (number, Vol?, number, number, number, number)
		local void = false
		local sx, sy, sd, sv = 0, 0, 0, hv
		if hv and inBox(hv, p) then
			local st, idx, x, y, d = hv:inside(p, if hv.kind == "path" then hi else nil)
			if st == INSIDE then
				return INSIDE, hv, idx, x, y, d
			end
			void = st == VOID
			sx, sy, sd = x, y, d
		end
		for _, v in ipairs(vols) do
			if v ~= hv and inBox(v, p) then
				local st, idx, x, y, d = v:inside(p, nil)
				if st == INSIDE then
					return INSIDE, v, idx, x, y, d
				elseif st == VOID then
					void = true
				end
				if sv == nil then
					sv, sx, sy, sd = v, x, y, d
				end
			end
		end
		return if void then VOID else SOLID, sv, 0, sx, sy, sd
	end
	for _, s in ipairs(seeds) do
		local p: Vector3, v: Vol, idx: number = s[1], s[2], s[3]
		local ix, iy, iz = cellOf(p)
		local k = key(ix, iy, iz)
		local st, v2, i2 = classify(centre(ix, iy, iz), v, idx)
		if st == INSIDE and not state[k] then
			state[k] = INSIDE
			tail += 1
			qk[tail], qv[tail], qi[tail] = k, v2 :: Vol, i2
		end
	end
	local count = 0
	while head <= tail do
		local k, v, idx = qk[head], qv[head], qi[head]
		head += 1
		count += 1
		if count > 700000 then
			error("[CaveBuilder] flood runaway (check the volumes)")
		end
		if count % 20000 == 0 then
			task.wait()
		end
		local ix, iy, iz = unkey(k)
		for di, dd in ipairs(DIRS) do
			local nx, ny, nzz = ix + dd[1], iy + dd[2], iz + dd[3]
			local nk = key(nx, ny, nzz)
			local st = state[nk]
			if st == nil then
				local s2, v2, i2, x, y, d = classify(centre(nx, ny, nzz), v, idx)
				st = s2
				state[nk] = st
				if st == INSIDE then
					tail += 1
					qk[tail], qv[tail], qi[tail] = nk, v2 :: Vol, i2
				elseif st == SOLID then
					shell[nk] = { vol = v2 or v, x = x, y = y, d = d, flags = 0 }
				end
			end
			if st == SOLID then
				local sh = shell[nk]
				sh.flags = bit32.bor(sh.flags, 2 ^ (di - 1))
			end
		end
	end
	return shell, state
end

-- Colours
-- A calm hub palette by zone (theme.Hub): plank floor, wallpaper walls with a few accent
-- bricks and a light ceiling, so the hub's toys stand out. Used by the shell colouring (cells) and by
-- CaveBuilder.RecolorHub (built parts, in place).
local function hubZoneColour(HP: any, centreY: number, halfY: number, p: Vector3, isFloor: boolean): Color3
	local ix, iy, iz = math.floor(p.X / CELL), math.floor(p.Y / CELL), math.floor(p.Z / CELL)
	if isFloor then
		return HP.Floor[1 + (math.floor(p.X / (CELL * 2)) % #HP.Floor)] -- planks: stripes two cells wide
	end
	if p.Y > centreY + halfY * HP.CeilingFrom then
		return HP.Ceiling[1 + math.floor(hash(ix, iy, iz, 21) * #HP.Ceiling)]
	end
	if hash(ix, iy, iz, 22) < HP.AccentChance then
		return HP.Accent[1 + math.floor(hash(ix, iy, iz, 23) * #HP.Accent)]
	end
	return HP.Wall[1 + math.floor(hash(ix, iy, iz, 24) * #HP.Wall)]
end

local function colourOf(k: number, sh: any): (Color3, boolean)
	local ix, iy, iz = unkey(k)
	local p = centre(ix, iy, iz)
	local v = sh.vol
	local th = v.theme
	local rock = th.Rock
	local nz = math.noise(p.X / 60, p.Y / 60, p.Z / 60 + 9.1)
	local pick = math.floor(((nz + 1) * 0.5 * #rock * 1.6 + (if hash(ix, iy, iz, 1) < 0.08 then 1 else 0))) % #rock + 1
	local base = rock[pick]
	local floorRock = bit32.band(sh.flags, 8) ~= 0 -- inside cell above
	local sideRock = bit32.band(sh.flags, 1 + 2 + 16 + 32) ~= 0
	if v.kind == "hub" and th.Hub then
		return hubZoneColour(th.Hub, v.C.Y, v.half.Y, p, floorRock), false
	end
	if v.kind == "hub" and th.Band and sideRock and not floorRock and (math.floor(p.Y / 8) % 4 == 0) then
		return th.Band, false -- sandstone strata on the hub walls
	end
	if v.kind == "path" then
		local cave = v.cave
		local W, H = CaveShape.Size(cave, math.max(0, sh.d))
		local x, y, d = sh.x, sh.y, sh.d
		if floorRock and cave.Stream and math.abs(x) < cave.Stream and d > 2 then
			return th.Stream, th.StreamNeon == true
		end
		local side = bit32.band(sh.flags, 1 + 2 + 16 + 32) ~= 0
		if
			th.Light
			and cave.Light
			and side
			and not floorRock
			and not CaveShape.IsOpen(cave, d)
			and math.abs(y - cave.Light * H) < CELL * 0.5
			and math.abs(x) > W * 0.45
			and math.floor(d / CELL) % CV.LightEvery < 2
		then
			return th.Light, th.LightNeon ~= false -- (plain light bricks in the bright themes)
		end
		if th.Band and side and (math.floor(p.Y / 8) % 4 == 0) then
			return th.Band, false
		end
	end
	return base, false
end

-- Greedy merge of same-coloured shell cells into boxes
-- Boxes may also grow into unknown cells (never touched by the flood = solid rock behind the wall or empty space
-- outside it): nobody inside can see them, and it merges the stepped walls into far fewer parts. Rooms are kept clear.
local function buildShell(shell: any, models: { [Vol]: Instance }, state: any, keepOut: { { Vector3 } })
	local colourId: { [string]: number } = {}
	local colours: { { any } } = {}
	local cid: { [number]: number } = {}
	local owner: { [number]: Vol } = {}
	local keys: { number } = {}
	for k, sh in pairs(shell) do
		local c, neon = colourOf(k, sh)
		local name = string.format(
			"%d_%d_%d_%s",
			math.floor(c.R * 255 + 0.5),
			math.floor(c.G * 255 + 0.5),
			math.floor(c.B * 255 + 0.5),
			tostring(neon)
		)
		local id = colourId[name]
		if not id then
			table.insert(colours, { c, neon })
			id = #colours
			colourId[name] = id
		end
		cid[k] = id
		owner[k] = sh.vol
		table.insert(keys, k)
	end
	table.sort(keys)
	local used: { [number]: boolean } = {}
	local MAXRUN = 24
	local built = 0
	for _, k in ipairs(keys) do
		if used[k] then
			continue
		end
		local id, vol = cid[k], owner[k]
		local ix, iy, iz = unkey(k)
		local function ok(x: number, y: number, z: number): boolean
			local kk = key(x, y, z)
			if used[kk] then
				return false
			end
			if state[kk] == nil then
				local c = centre(x, y, z)
				for _, b in ipairs(keepOut) do
					if
						c.X > b[1].X
						and c.Y > b[1].Y
						and c.Z > b[1].Z
						and c.X < b[2].X
						and c.Y < b[2].Y
						and c.Z < b[2].Z
					then
						return false
					end
				end
				return true
			end
			return cid[kk] == id and owner[kk] == vol
		end
		-- grow a box along three axes in each of 4 orders, keep the biggest
		local function grow(order: { number }): (number, number, number)
			local L = { 1, 1, 1 }
			local function fits(axis: number): boolean
				local e = { L[1], L[2], L[3] }
				e[axis] += 1
				local s = { 0, 0, 0 }
				local r1 = if axis == 1 then { e[1] - 1, e[1] - 1 } else { 0, e[1] - 1 }
				local r2 = if axis == 2 then { e[2] - 1, e[2] - 1 } else { 0, e[2] - 1 }
				local r3 = if axis == 3 then { e[3] - 1, e[3] - 1 } else { 0, e[3] - 1 }
				for x = r1[1], r1[2] do
					for y = r2[1], r2[2] do
						for zz = r3[1], r3[2] do
							if not ok(ix + x, iy + y, iz + zz) then
								return false
							end
						end
					end
				end
				return true
			end
			for _, axis in ipairs(order) do
				while L[axis] < MAXRUN and fits(axis) do
					L[axis] += 1
				end
			end
			return L[1], L[2], L[3]
		end
		local lx, ly, lz = 1, 1, 1
		for _, order in ipairs({ { 3, 2, 1 }, { 1, 2, 3 }, { 1, 3, 2 }, { 2, 3, 1 } }) do
			local ax, ay, az = grow(order)
			if ax * ay * az > lx * ly * lz then
				lx, ly, lz = ax, ay, az
			end
		end
		for x = 0, lx - 1 do
			for y = 0, ly - 1 do
				for z = 0, lz - 1 do
					used[key(ix + x, iy + y, iz + z)] = true
				end
			end
		end
		local c = colours[id]
		local size = Vector3.new(lx * CELL, ly * CELL, lz * CELL)
		local pos = Vector3.new(ix * CELL, iy * CELL, iz * CELL) + size / 2
		K.Part(models[vol], {
			Name = "Rock",
			Size = size,
			CFrame = CFrame.new(pos),
			Color = c[1],
			Material = if c[2] then Enum.Material.Neon else nil,
			CastShadow = false,
		})
		built += 1
		if built % 1500 == 0 then
			task.wait()
		end
	end
	return built
end

-- Decorations
local function insideAt(state: any, p: Vector3): boolean
	local ix, iy, iz = cellOf(p)
	return state[key(ix, iy, iz)] == INSIDE
end

local function dripstone(parent: Instance, top: Vector3, down: number, segs: number, colours: { Color3 })
	-- hangs (down = -1) or stands (down = 1) from the face at `top`
	local y = top.Y
	for i = 0, segs - 1 do
		local w = CELL * (({ 0.9, 0.6, 0.38, 0.25 })[i + 1] or 0.25)
		local h = CELL * (if i == segs - 1 then 0.9 else 1)
		K.Part(parent, {
			Name = "Drip",
			Size = Vector3.new(w, h, w),
			CFrame = CFrame.new(top.X, y + down * h / 2, top.Z),
			Color = colours[(i % #colours) + 1],
			CastShadow = false,
		})
		y += down * h
	end
end

-- A chunky crystal cluster growing from `base` along `dir` (instead of three thin sticks):
-- one big crystal (3 x 3, a stepped tip) and two smaller ones leaning out of it. Neon, no shadow, no
-- collision.
local function crystalCluster(parent: Instance, base: Vector3, dir: Vector3, col: Color3, seed: number)
	local rng = Random.new(seed)
	local frame = CFrame.lookAt(base, base + dir)
	local specs = {
		{ w = 3, len = rng:NextNumber(7, 12), off = Vector3.zero, ax = 0, az = 0 },
		{
			w = 2,
			len = rng:NextNumber(4, 7.5),
			off = Vector3.new(2.2, 0.6, 0),
			ax = rng:NextNumber(-0.25, 0.25),
			az = 0.45,
		},
		{
			w = 1.8,
			len = rng:NextNumber(3, 6),
			off = Vector3.new(-2, -0.8, 0),
			ax = rng:NextNumber(-0.25, 0.25),
			az = -0.4,
		},
	}
	for _, sp in ipairs(specs) do
		local cf = frame * CFrame.new(sp.off) * CFrame.Angles(sp.az, sp.ax, 0)
		K.Deco(
			parent,
			{
				Name = "Crystal",
				Size = Vector3.new(sp.w, sp.w, sp.len),
				CFrame = cf * CFrame.new(0, 0, -sp.len / 2 + 0.5),
				Color = col,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			parent,
			{
				Name = "CrystalTip",
				Size = Vector3.new(sp.w * 0.55, sp.w * 0.55, sp.w * 0.9),
				CFrame = cf * CFrame.new(0, 0, -sp.len - sp.w * 0.45 + 0.5),
				Color = col,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
end
CaveBuilder.CrystalCluster = crystalCluster

-- In Edit, on an already built world: every old thin-stick crystal triple (3 "Crystal" parts sharing a base) under `root`
-- becomes one chunky cluster (same base, direction and colour). Returns (groups, parts removed, parts added).
function CaveBuilder.UpgradeCrystals(root: Instance): (number, number, number)
	local sticks: { BasePart } = {}
	for _, d in ipairs(root:GetDescendants()) do
		if
			d:IsA("BasePart")
			and d.Name == "Crystal"
			and d.Material == Enum.Material.Neon
			and math.abs(d.Size.X - 1.6) < 0.05
		then
			table.insert(sticks, d)
		end
	end
	-- group by the base point (the end of the stick nearest the wall) and parent
	local groups: { { parts: { BasePart }, base: Vector3, dir: Vector3 } } = {}
	local cellOfBase: { [string]: number } = {}
	for _, p in ipairs(sticks) do
		local baseP = (p.CFrame * CFrame.new(0, 0, p.Size.Z / 2)).Position
		local key = string.format(
			"%s_%d_%d_%d",
			p.Parent and p.Parent:GetFullName() or "?",
			math.floor(baseP.X / 6),
			math.floor(baseP.Y / 6),
			math.floor(baseP.Z / 6)
		)
		local gi = cellOfBase[key]
		if not gi then
			table.insert(groups, { parts = {}, base = Vector3.zero, dir = Vector3.zero })
			gi = #groups
			cellOfBase[key] = gi
		end
		local g = groups[gi]
		table.insert(g.parts, p)
		g.base += baseP
		g.dir += p.CFrame.LookVector
	end
	local removed, added = 0, 0
	for i, g in ipairs(groups) do
		local n = #g.parts
		local base = g.base / n
		local dir = if g.dir.Magnitude > 0.01 then g.dir.Unit else Vector3.yAxis
		local first = g.parts[1]
		local parent = first.Parent
		local col = first.Color
		if parent then
			local before = #parent:GetChildren()
			crystalCluster(parent, base, dir, col, i * 7919)
			added += #parent:GetChildren() - before
		end
		for _, p in ipairs(g.parts) do
			p:Destroy()
			removed += 1
		end
		if i % 200 == 0 then
			task.wait()
		end
	end
	return #groups, removed, added
end

local function decorate(shell: any, state: any, obstacles: { [Vol]: Instance }, decos: { [Vol]: Instance })
	for k, sh in pairs(shell) do
		local v = sh.vol
		local th = v.theme
		local ix, iy, iz = unkey(k)
		local c = centre(ix, iy, iz)
		local r = hash(ix, iy, iz, 7)
		local ceiling = bit32.band(sh.flags, 4) ~= 0
		local floorRock = bit32.band(sh.flags, 8) ~= 0
		local drip = if v.kind == "path" then v.cave.Drip or 0 else v.drip or 0
		local mites = if v.kind == "path" then v.cave.Mites or 0 else v.drip * 0.5
		if ceiling and r < drip then
			local segs = 0
			for s = 1, 4 do
				if
					insideAt(state, c - Vector3.new(0, CELL * s, 0))
					and insideAt(state, c - Vector3.new(0, CELL * (s + 1), 0))
				then
					segs = s
				else
					break
				end
			end
			segs = math.min(segs, 1 + math.floor(hash(ix, iy, iz, 3) * 3))
			if v.kind == "path" and segs > 0 then
				local W, H = CaveShape.Size(v.cave, math.max(0, sh.d))
				local tipY = sh.y - CELL * 0.5 - segs * CELL
				while segs > 0 and tipY < H * 0.42 do
					segs -= 1
					tipY += CELL
				end
			end
			if segs > 0 then
				dripstone(obstacles[v], c - Vector3.new(0, CELL / 2, 0), -1, segs, th.Drip)
			end
		elseif floorRock and r > 1 - mites then
			local okHere = true
			if v.kind == "path" then
				local W = CaveShape.Size(v.cave, math.max(0, sh.d))
				okHere = math.abs(sh.x) > W * 0.4
			end
			if okHere and insideAt(state, c + Vector3.new(0, CELL * 2, 0)) then
				dripstone(
					obstacles[v],
					c + Vector3.new(0, CELL / 2, 0),
					1,
					1 + math.floor(hash(ix, iy, iz, 4) * 2),
					th.Drip
				)
			end
		end
		-- crystals (hub) and cactus (sand canyon floor)
		local crystalDensity: number = if v.kind == "hub" then (v.crystals or 0) else (v.cave.Crystals or 0)
		if th.Crystals and crystalDensity > 0 and hash(ix, iy, iz, 11) < crystalDensity then
			local dir = if floorRock then Vector3.yAxis elseif ceiling then -Vector3.yAxis else nil
			if not dir then
				for di, dd in ipairs(DIRS) do
					if bit32.band(sh.flags, 2 ^ (di - 1)) ~= 0 then
						dir = -Vector3.new(dd[1], dd[2], dd[3])
					end
				end
			end
			if dir and hash(ix, iy, iz, 15) < 0.5 then -- half as many spots, each a chunky cluster
				local base = c + (dir :: Vector3) * (CELL / 2)
				local col = th.Crystals[1 + math.floor(hash(ix, iy, iz, 12) * #th.Crystals)]
				crystalCluster(decos[v], base, dir :: Vector3, col, k % 100003)
			end
		end
		if th.Cactus and v.kind == "hub" and floorRock and hash(ix, iy, iz, 13) < 0.006 then
			local free = true
			for _, cl in ipairs(v.clear or {}) do
				if (Vector2.new(c.X - cl[1], c.Z - cl[2])).Magnitude < cl[3] then
					free = false
					break
				end
			end
			if free then
				local b = c + Vector3.new(0, CELL / 2, 0)
				local s = 1.6 + hash(ix, iy, iz, 14) * 1.4
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(2 * s, 7 * s, 2 * s),
						CFrame = CFrame.new(b + Vector3.new(0, 3.5 * s, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(3 * s, 1.4 * s, 1.4 * s),
						CFrame = CFrame.new(b + Vector3.new(1.8 * s, 4 * s, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(1.4 * s, 3 * s, 1.4 * s),
						CFrame = CFrame.new(b + Vector3.new(2.8 * s, 5.5 * s, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(3 * s, 1.4 * s, 1.4 * s),
						CFrame = CFrame.new(b + Vector3.new(-1.8 * s, 2.6 * s, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(1.4 * s, 2.6 * s, 1.4 * s),
						CFrame = CFrame.new(b + Vector3.new(-2.8 * s, 3.6 * s, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
			end
		end
		if th.Cactus and v.kind == "path" and floorRock and hash(ix, iy, iz, 13) < 0.012 then
			local W = CaveShape.Size(v.cave, math.max(0, sh.d))
			if math.abs(sh.x) > W * 0.45 then
				local b = c + Vector3.new(0, CELL / 2, 0)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(2, 7, 2),
						CFrame = CFrame.new(b + Vector3.new(0, 3.5, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(3, 1.4, 1.4),
						CFrame = CFrame.new(b + Vector3.new(1.8, 4, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
				K.Part(
					obstacles[v],
					{
						Name = "Cactus",
						Size = Vector3.new(1.4, 3, 1.4),
						CFrame = CFrame.new(b + Vector3.new(2.8, 5.5, 0)),
						Color = th.Cactus,
						CastShadow = false,
					}
				)
			end
		end
	end
end

-- floor-to-ceiling rock column at path (R, D)
local function pillar(parent: Instance, v: Vol, state: any, spec: { number })
	local d, r, w = spec[1], spec[2], spec[3] or 8
	local p0 = v.path:CF(r, 0, d).Position
	local lo, hi = p0.Y, p0.Y
	for _ = 1, 40 do
		if insideAt(state, Vector3.new(p0.X, lo - CELL, p0.Z)) then
			lo -= CELL
		else
			break
		end
	end
	for _ = 1, 40 do
		if insideAt(state, Vector3.new(p0.X, hi + CELL, p0.Z)) then
			hi += CELL
		else
			break
		end
	end
	local bottom = (math.floor(lo / CELL)) * CELL
	local top = (math.floor(hi / CELL) + 1) * CELL
	local rock = v.theme.Rock
	local y, i = bottom, 0
	while y < top - 0.1 do
		local h = math.min(CELL, top - y)
		K.Part(
			parent,
			{
				Name = "Pillar",
				Size = Vector3.new(w, h, w),
				CFrame = CFrame.new(p0.X, y + h / 2, p0.Z),
				Color = rock[(i % #rock) + 1],
				CastShadow = false,
			}
		)
		y += h
		i += 1
	end
	-- a wider foot + cap
	K.Part(
		parent,
		{
			Name = "Pillar",
			Size = Vector3.new(w + 4, CELL, w + 4),
			CFrame = CFrame.new(p0.X, bottom + CELL / 2, p0.Z),
			Color = rock[2],
			CastShadow = false,
		}
	)
	K.Part(
		parent,
		{
			Name = "Pillar",
			Size = Vector3.new(w + 4, CELL, w + 4),
			CFrame = CFrame.new(p0.X, top - CELL / 2, p0.Z),
			Color = rock[3] or rock[1],
			CastShadow = false,
		}
	)
end

-- Square lego ring (visual only), same as CourseBuilder's
local function ring(parent: Instance, name: string, cf: CFrame, radius: number, color: Color3): Model
	local m = Instance.new("Model")
	m.Name = name
	local t = 2
	local outer = radius * 2 + t * 2
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Bar",
				Size = Vector3.new(outer, t, t),
				CFrame = cf * CFrame.new(0, s * (radius + t / 2), 0),
				Color = color,
			}
		)
		K.Deco(
			m,
			{
				Name = "Bar",
				Size = Vector3.new(t, radius * 2, t),
				CFrame = cf * CFrame.new(s * (radius + t / 2), 0, 0),
				Color = color,
			}
		)
	end
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			K.Deco(
				m,
				{
					Name = "Corner",
					Size = Vector3.new(t, t, t),
					CFrame = cf * CFrame.new(sx * (radius - t / 2), sy * (radius - t / 2), 0),
					Color = K.Shade(color, -0.12),
				}
			)
		end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
	m.Parent = parent
	return m
end

-- neon band round the cave at d (checkpoints / finish): an ellipse cut by the flat floor
local function caveBand(parent: Instance, name: string, path: any, cave: any, d: number, color: Color3)
	local m = model(parent, name)
	local W, H = CaveShape.Size(cave, d)
	W, H = W * 0.92, H * 0.92
	local fl = -H * (cave.Floor or 0.72) / 0.92
	local frame = path:CF(0, 0, d)
	local pts = {}
	local N = 28
	for i = 0, N do
		local a = i / N * 2 * math.pi
		table.insert(pts, Vector3.new(W * math.cos(a), math.max(fl + 1, H * math.sin(a)), 0))
	end
	for i = 1, N do
		local a, b = pts[i], pts[i + 1]
		local mid = (a + b) / 2
		local len = (b - a).Magnitude
		if len > 0.2 then
			local cf = frame * CFrame.lookAt(mid, mid + (b - a)) * CFrame.new(0, 0, 0)
			K.Deco(
				m,
				{
					Name = "Band",
					Size = Vector3.new(1.4, 1.4, len + 1),
					CFrame = cf,
					Color = color,
					Material = Enum.Material.Neon,
					CastShadow = false,
				}
			)
		end
	end
	return m
end

-- rectangle gate outline (room levels): the gate box Width x Height at (R, Y, D)
local function rectBand(parent: Instance, name: string, path: any, g: any, color: Color3)
	local m = model(parent, name)
	local frame = path:CF(g.R, g.Y + g.Height / 2, g.D)
	local w, h = g.Width, g.Height
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Band",
				Size = Vector3.new(w + 2, 1.6, 1.6),
				CFrame = frame * CFrame.new(0, s * h / 2, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "Band",
				Size = Vector3.new(1.6, h, 1.6),
				CFrame = frame * CFrame.new(s * w / 2, 0, 0),
				Color = color,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	return m
end

-- the green refuel rings (course.RefuelRings, Config.Flight.RefuelRing): a full tank. Edit-time: CaveBuilder.RefuelRings(level model,
-- course) rebuilds just them (folder RefuelRings, Refuel_i) in a built level
function CaveBuilder.RefuelRings(parent: Instance, course: any)
	local old = parent:FindFirstChild("RefuelRings")
	if old then
		old:Destroy()
	end
	local list = course.RefuelRings
	if not (list and #list > 0) then
		return
	end
	local RR = Config.Flight.RefuelRing
	local path = FlightPath.For(course)
	local f = folder(parent, "RefuelRings")
	for i, r in ipairs(list) do
		local cf = path:CF(r[1], r[2], r[3])
		local m = ring(f, "Refuel_" .. i, cf, RR.Radius, RR.Color)
		-- a fuel can in the middle top bar's face, so it reads as fuel (not one more boost ring)
		K.Deco(
			m,
			{
				Name = "Can",
				Size = Vector3.new(2.6, 3.2, 1.6),
				CFrame = cf * CFrame.new(0, RR.Radius + 3.6, 0),
				Color = Color3.fromRGB(228, 52, 52),
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "CanCap",
				Size = Vector3.new(1, 0.8, 1),
				CFrame = cf * CFrame.new(0.6, RR.Radius + 5.6, 0),
				Color = Color3.fromRGB(250, 250, 250),
				CastShadow = false,
			}
		)
	end
end

local function courseObjects(parent: Instance, course: any)
	local path = FlightPath.For(course)
	local rings = folder(parent, "Rings")
	for i, r in ipairs(course.Rings) do
		ring(rings, "Ring_" .. i, path:CF(r[1], r[2], r[3]), course.RingRadius, GOLD)
	end
	local boosts = folder(parent, "BoostRings")
	for i, r in ipairs(course.BoostRings) do
		ring(boosts, "Boost_" .. i, path:CF(r[1], r[2], r[3]), course.BoostRingRadius, BOOST)
	end
	CaveBuilder.RefuelRings(parent, course)
	local gates = folder(parent, "Gates")
	local caveTo = course.Cave and (course.Cave.CaveTo or math.huge) or 0
	for i, c in ipairs(if F.UseCheckpoints == false then {} else course.Checkpoints) do -- Checkpoints OFF
		if c.D <= caveTo then
			caveBand(gates, "Checkpoint_" .. i, path, course.Cave, c.D, CHECK)
		else
			rectBand(gates, "Checkpoint_" .. i, path, c, CHECK)
		end
	end
	local fin = course.Finish
	if fin.D <= caveTo then
		caveBand(gates, "Finish", path, course.Cave, fin.D, GOLD)
		local signAt = path:CF(0, 0, path.Length - 3)
		K.Sign(
			parent,
			CFrame.lookAt(signAt.Position, signAt.Position - signAt.LookVector),
			"🏁 " .. string.upper(course.Short) .. " CLEAR!",
			{ Width = 30, Height = 7, Posts = false }
		)
	end
end

-- Hub cave furniture
local DIGITS = {
	["1"] = { "..#..", ".##..", "..#..", "..#..", "..#..", "..#..", ".###." },
	["2"] = { ".###.", "#...#", "....#", "...#.", "..#..", ".#...", "#####" },
	["3"] = { "####.", "....#", "....#", ".###.", "....#", "....#", "####." },
	["4"] = { "...#.", "..##.", ".#.#.", "#..#.", "#####", "...#.", "...#." },
	["5"] = { "#####", "#....", "####.", "....#", "....#", "#...#", ".###." },
	["6"] = { ".###.", "#....", "#....", "####.", "#...#", "#...#", ".###." },
	["7"] = { "#####", "....#", "...#.", "..#..", ".#...", ".#...", ".#..." },
	["8"] = { ".###.", "#...#", "#...#", ".###.", "#...#", "#...#", ".###." },
	["9"] = { ".###.", "#...#", "#...#", ".####", "....#", "....#", ".###." },
}

local function bigDigit(parent: Instance, ch: string, cf: CFrame, px: number, color: Color3)
	local rows = DIGITS[ch]
	if not rows then
		return
	end
	local m = model(parent, "Digit_" .. ch)
	for r, row in ipairs(rows) do
		for c = 1, 5 do
			if string.sub(row, c, c) == "#" then
				-- (the viewer stands on the LookVector side, so column 1 goes to local +X = the viewer's left; the old
				-- (c - 3) drew every number mirrored)
				local at = cf * CFrame.new((3 - c) * px, (4 - r) * px, 0)
				K.Deco(
					m,
					{
						Name = "Pixel",
						Size = Vector3.new(px, px, px * 0.8),
						CFrame = at,
						Color = color,
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
				K.Deco(
					m,
					{
						Name = "Back",
						Size = Vector3.new(px + 0.6, px + 0.6, px * 0.4),
						CFrame = at * CFrame.new(0, 0, px * 0.55),
						Color = Color3.new(1, 1, 1),
						CastShadow = false,
					}
				)
			end
		end
	end
end

CaveBuilder.BigDigit = bigDigit -- (LevelDecor.GlobalDigits renumbers the built hubs with it)

local function warpPad(
	parent: Instance,
	name: string,
	at: Vector3,
	size: number,
	goTo: string,
	label: string,
	color: Color3,
	signDir: Vector3
)
	local m = Instance.new("Model")
	m.Name = name
	K.Pad(m, at, { Radius = size / 2, Color = color, Glow = true })
	local trigger = Instance.new("Part")
	trigger.Name = "Trigger"
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanQuery = false
	trigger.CanTouch = false
	trigger.Transparency = 1
	trigger.Size = Vector3.new(size, 8, size)
	trigger.Position = at + Vector3.new(0, 4, 0)
	trigger:SetAttribute("TeleportTo", goTo)
	CollectionService:AddTag(trigger, F.TeleportTag)
	trigger.Parent = m
	local signAt = at - signDir * (size / 2 + 3)
	K.Sign(m, CFrame.lookAt(signAt, signAt + signDir), label, { Width = 14, Height = 5 })
	m.Parent = parent
	return m
end

local function platforms(hub: Model, world: any, _worldId: string, _state: any)
	-- Floating start platforms in the middle of the tier, no start signs
	-- (tools/HubStarts)
	local HubStarts = require(script.Parent.HubStarts) :: any
	for i, pl in ipairs(world.Platforms) do
		local m = HubStarts.BuildPlatform(hub, world, i, pl)
		m:SetAttribute("Floating", true)
		-- big neon number above the cave mouth (the old wall-side pad position), facing the hub: the level's number on the
		-- Portal Line (W2 = 4 5 6, W3 = 7 8 9; every hub showed 1 2 3 before)
		local face: Vector3 = pl.Face
		local numAt = (pl.Mouth or pl.Pad) + face * 12 + Vector3.new(0, 36, 0)
		bigDigit(hub, tostring(PortalLayout.NumberOf(pl.Level) or i), CFrame.lookAt(numAt, numAt - face), 4, pl.Color)
	end
end

local function portal(parent: Instance, name: string, centre: Vector3, radius: number, color: Color3): Model
	local m = model(parent, name)
	local N = 32
	for i = 0, N - 1 do
		local a = i / N * 2 * math.pi
		local p = centre + Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius)
		K.Deco(
			m,
			{
				Name = "Ring",
				Size = Vector3.new(3, 2, 2 * math.pi * radius / N + 0.6),
				CFrame = CFrame.lookAt(p, centre) * CFrame.Angles(0, math.pi / 2, 0),
				Color = if i % 2 == 0 then color else Color3.new(1, 1, 1),
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	local disc = K.Deco(
		m,
		{
			Name = "Field",
			Size = Vector3.new(0.6, radius * 2, radius * 2),
			CFrame = CFrame.new(centre) * CFrame.Angles(0, 0, math.pi / 2),
			Color = color,
			Transparency = 0.55,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	disc.Shape = Enum.PartType.Cylinder
	local att = Instance.new("Attachment")
	att.Parent = disc
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	e.Rate = 25
	e.Lifetime = NumberRange.new(1, 2)
	e.Speed = NumberRange.new(2, 6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new(1.2, 0)
	e.LightEmission = 0.8
	e.Parent = att
	return m
end

-- Air booster look: streaks stretched along their way up, soft rising puffs, a brighter column and a
-- light. base = the round neon pad (a cylinder lying on its side: its local +X points UP), col = the
-- "Updraft" column.
function CaveBuilder.VentFx(base: BasePart, col: BasePart)
	local VC = F.Vent
	for _, d in ipairs(base:GetChildren()) do
		if d:IsA("ParticleEmitter") or d:IsA("PointLight") then
			d:Destroy()
		end
	end
	local h = (col:GetAttribute("Height") :: number?) or 150
	local lift = (col:GetAttribute("Lift") :: number?) or 60
	col.Transparency = VC.ColumnTransparency or 0.7
	local speed = lift * 0.9
	local st: any = VC.Streaks or {}
	local streaks = Instance.new("ParticleEmitter")
	streaks.Name = "AirStreaks"
	streaks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	streaks.Color = ColorSequence.new(Color3.new(1, 1, 1), VC.Color)
	streaks.Rate = st.Rate or 70
	streaks.Speed = NumberRange.new(speed * 0.85, speed * 1.15)
	streaks.Lifetime = NumberRange.new((st.LifetimeOfRise or 1) * h / speed * 0.8, (st.LifetimeOfRise or 1) * h / speed)
	streaks.EmissionDirection = Enum.NormalId.Right -- the base lies on its side: local +X is world up
	streaks.Shape = Enum.ParticleEmitterShape.Box
	streaks.SpreadAngle = Vector2.new(2, 2)
	streaks.Orientation = Enum.ParticleOrientation.VelocityParallel
	streaks.Squash = NumberSequence.new(st.Squash or 3)
	streaks.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.15, st.Size or 1.1),
		NumberSequenceKeypoint.new(1, 0),
	})
	streaks.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, st.Transparency or 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	streaks.LightEmission = 1
	streaks.Parent = base
	local pf: any = VC.Puffs or {}
	local puffs = Instance.new("ParticleEmitter")
	puffs.Name = "AirPuffs"
	puffs.Texture = "rbxasset://textures/particles/smoke_main.dds"
	puffs.Color = ColorSequence.new(VC.Color)
	puffs.Rate = pf.Rate or 14
	puffs.Speed = NumberRange.new(lift * (pf.Speed or 0.45))
	puffs.Lifetime = NumberRange.new(h / (lift * (pf.Speed or 0.45)) * 0.7, h / (lift * (pf.Speed or 0.45)))
	puffs.EmissionDirection = Enum.NormalId.Right
	puffs.Shape = Enum.ParticleEmitterShape.Box
	puffs.SpreadAngle = Vector2.new(4, 4)
	puffs.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, pf.Size or 4) })
	puffs.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, pf.Transparency or 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	puffs.RotSpeed = NumberRange.new(-40, 40)
	puffs.Rotation = NumberRange.new(0, 360)
	puffs.LightEmission = 0.4
	puffs.Parent = base
	local light = Instance.new("PointLight")
	light.Color = VC.Color
	light.Brightness = (VC.Light and VC.Light.Brightness) or 2
	light.Range = (VC.Light and VC.Light.Range) or 30
	light.Parent = base
	-- The pad in a deep colour (it glows cyan; the pale neon disc read as a white hole) under
	-- a dark metal rim (a ring of tangent blocks) and grate bars. Decoration only (no collision /
	-- queries). Re-running replaces it.
	if VC.PadColor then
		base.Color = VC.PadColor
	end
	local G: any = VC.Grate
	local parent = base.Parent
	if G and parent then
		local old = parent:FindFirstChild(base.Name .. "Grate")
		if old then
			old:Destroy()
		end
		local m = Instance.new("Model")
		m.Name = base.Name .. "Grate"
		local r = base.Size.Y / 2
		local c = base.Position
		local bottom, top = c.Y - base.Size.X / 2, c.Y + base.Size.X / 2 -- the cylinder lies on its side: Size.X is its height
		local rimH = top - bottom + G.Height - 1
		local n = 20
		local rr = r + G.Rim / 2
		for i = 0, n - 1 do
			local a = (i + 0.5) / n * 2 * math.pi
			local at = Vector3.new(c.X + math.cos(a) * rr, bottom + rimH / 2, c.Z + math.sin(a) * rr)
			K.Deco(
				m,
				{
					Name = "Rim",
					Size = Vector3.new(G.Rim, rimH, 2 * rr * math.sin(math.pi / n) + 1),
					CFrame = CFrame.lookAt(at, Vector3.new(c.X, at.Y, c.Z)) * CFrame.Angles(0, math.pi / 2, 0),
					Color = if i % 2 == 0 then G.Metal else K.Shade(G.Metal, 0.12),
				}
			)
		end
		for i = 1, G.Bars do
			local x = -r + (i - 0.5) * (2 * r / G.Bars)
			local len = 2 * math.sqrt(math.max(0, r * r - x * x))
			K.Deco(
				m,
				{
					Name = "Bar",
					Size = Vector3.new(G.Bar, 0.8, len),
					CFrame = CFrame.new(c.X + x, top + 0.4, c.Z),
					Color = G.Metal,
					CastShadow = false,
				}
			)
		end
		K.Deco(
			m,
			{
				Name = "Hub",
				Size = Vector3.new(7, 1.4, 7),
				CFrame = CFrame.new(c.X, top + 0.7, c.Z),
				Color = K.Shade(G.Metal, -0.15),
			}
		)
		m.Parent = parent
	end
end

-- Edit-time: recolour a built hub's rock by zone with its theme's Hub palette (no rebuild; neon is left alone)
function CaveBuilder.RecolorHub(worldId: string): number
	local world = F.Worlds[worldId]
	local th = world and CV.Themes[world.Theme]
	local HP = th and th.Hub
	local root = Workspace:FindFirstChild("FlightCourses")
	local hub = root and root:FindFirstChild(worldId)
	local rock = hub and hub:FindFirstChild("Rock")
	if not (HP and rock) then
		return 0
	end
	local n = 0
	for _, part in ipairs(rock:GetDescendants()) do
		if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
			local isFloor = part.Position.Y + part.Size.Y / 2 <= world.FloorY + CELL * 0.5 + 0.01
			part.Color = hubZoneColour(HP, world.Center.Y, world.Half.Y, part.Position, isFloor)
			n += 1
		end
	end
	print(`[CaveBuilder] {worldId}: {n} hub rock parts recoloured (theme {world.Theme}.Hub)`)
	return n
end

-- Edit-time: give the air boosters already built in the hubs the current look (CaveBuilder.VentFx), without a rebuild
function CaveBuilder.RestyleVents(): number
	local CS = game:GetService("CollectionService")
	local columns = CS:GetTagged("Updraft")
	local n = 0
	for _, base in ipairs(Workspace:GetDescendants()) do
		if base:IsA("BasePart") and string.match(base.Name, "^Vent%d+$") then
			local best: BasePart? = nil
			local bestD = math.huge
			for _, c in ipairs(columns) do
				if c:IsA("BasePart") then
					local d = Vector3.new(c.Position.X - base.Position.X, 0, c.Position.Z - base.Position.Z).Magnitude
					if d < bestD then
						best, bestD = c, d
					end
				end
			end
			if best and bestD < 2 then
				CaveBuilder.VentFx(base, best)
				n += 1
			end
		end
	end
	print(`[CaveBuilder] {n} air boosters restyled`)
	return n
end

-- BuildWorld
function CaveBuilder.BuildWorld(worldId: string): Model
	local world = F.Worlds[worldId]
	assert(world, `No Config.Flight.Worlds.{worldId}`)
	local t0 = os.clock()
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	for _, name in ipairs({ worldId, table.unpack(world.Levels) }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local hubModel = Instance.new("Model")
	hubModel.Name = worldId
	hubModel:SetAttribute("World", worldId)
	local hub = hubVolume(world)
	hub.drip = world.Drip or 0
	hub.crystals = world.Crystals or 0
	hub.clear = {}
	for _, pl in ipairs(world.Platforms) do
		table.insert(hub.clear, { pl.Pad.X, pl.Pad.Z, 22 })
	end
	for _, v in ipairs(world.Vents or {}) do
		table.insert(hub.clear, { v[1], v[2], v[3] + 14 })
	end
	table.insert(hub.clear, { world.UpPad.Position.X, world.UpPad.Position.Z, 16 })
	table.insert(hub.clear, { world.HallPad.Position.X, world.HallPad.Position.Z, 16 })
	local vols: { Vol } = { hub }
	local models: { [Vol]: Instance } = {}
	local obstacles: { [Vol]: Instance } = {}
	local decos: { [Vol]: Instance } = {}
	local levelModels: { [string]: Model } = {}
	models[hub] = model(hubModel, "Rock")
	obstacles[hub] = model(hubModel, "Obstacles")
	decos[hub] = model(hubModel, "Deco")
	local seeds = { { world.Center, hub, 0 } }
	for _, id in ipairs(world.Levels) do
		local course = F.Courses[id]
		local lm = Instance.new("Model")
		lm.Name = id
		lm:SetAttribute("FlightCourse", id)
		levelModels[id] = lm
		if course.Cave then
			local v = pathVolume(id, course)
			table.insert(vols, v)
			models[v] = model(lm, "Rock")
			obstacles[v] = model(lm, "Obstacles")
			decos[v] = model(lm, "Deco")
			local path = v.path
			local s = math.floor(20 / path.step) + 1
			table.insert(seeds, { path.frames[s].Position, v, s })
		end
	end
	local shell, state = flood(vols, seeds)
	local nShell = 0
	for _ in pairs(shell) do
		nShell += 1
	end
	local keepOut = {}
	for _, id in ipairs(world.Levels) do
		local room = F.Courses[id].Room
		if room then
			table.insert(
				keepOut,
				{ room.Min - Vector3.one * (room.Wall + CELL * 2), room.Max + Vector3.one * (room.Wall + CELL * 2) }
			)
		end
	end
	local built = buildShell(shell, models, state, keepOut)
	decorate(shell, state, obstacles, decos)
	for _, v in ipairs(vols) do
		if v.kind == "path" then
			for _, spec in ipairs(v.cave.Pillars or {}) do
				pillar(obstacles[v], v, state, spec)
			end
		end
	end
	-- hub furniture
	local th = CV.Themes[world.Theme]
	if world.Lake then
		local lk = world.Lake
		local water = K.Deco(
			decos[hub],
			{
				Name = "Lake",
				Size = Vector3.new(1, lk.R * 2 + 6, lk.R * 2 + 6),
				CFrame = CFrame.new(lk.X, world.FloorY - 1.5, lk.Z) * CFrame.Angles(0, 0, math.pi / 2),
				Color = th.Lake,
				Transparency = 0.25,
				Material = Enum.Material.Glass,
				CastShadow = false,
			}
		)
		water.Shape = Enum.PartType.Cylinder
	end
	platforms(hubModel, world, worldId, state)
	local arrive: Vector3 = world.Arrive.Position
	portal(hubModel, "ArrivePortal", arrive + Vector3.new(0, 16, 0), 14, Color3.fromRGB(190, 110, 255))
	local up, hall = world.UpPad, world.HallPad
	warpPad(
		hubModel,
		"UpPad",
		up.Position,
		up.Size,
		worldId,
		F.Tunnels.Ui.Up,
		Color3.fromRGB(190, 110, 255),
		Vector3.new(0, 0, 1)
	)
	warpPad(hubModel, "HallPad", hall.Position, hall.Size, "Lobby", F.Tunnels.Ui.Lobby, GOLD, Vector3.new(0, 0, 1))
	-- level objects
	local ToyRoomBuilder = require(script.Parent.ToyRoomBuilder)
	for _, id in ipairs(world.Levels) do
		local course = F.Courses[id]
		local lm = levelModels[id]
		if course.Room then
			ToyRoomBuilder.Build(id, lm)
		end
		courseObjects(lm, course)
		lm.Parent = root
	end
	-- air boosters (updraft vents): tag "Updraft", read by HubFlyController
	if world.Vents then
		local VC = F.Vent
		local CS = game:GetService("CollectionService")
		for i, v in ipairs(world.Vents) do
			local x, z, r, h, lift = v[1], v[2], v[3], v[4], v[5]
			local y0 = world.FloorY
			local base = Instance.new("Part")
			base.Name = "Vent" .. i
			base.Shape = Enum.PartType.Cylinder
			base.Size = Vector3.new(2, r * 2, r * 2)
			base.CFrame = CFrame.new(x, y0 + 1, z) * CFrame.Angles(0, 0, math.rad(90))
			base.Anchored = true
			base.Material = Enum.Material.Neon
			base.Color = VC.Color
			base.Parent = hubModel
			local col = Instance.new("Part")
			col.Name = "VentColumn"
			col.Shape = Enum.PartType.Cylinder
			col.Size = Vector3.new(h, r * 1.7, r * 1.7)
			col.CFrame = CFrame.new(x, y0 + h / 2, z) * CFrame.Angles(0, 0, math.rad(90))
			col.Anchored = true
			col.CanCollide = false
			col.CanQuery = false
			col.CanTouch = false
			col.Material = Enum.Material.ForceField
			col.Color = VC.Color
			col.Transparency = 0.7
			col:SetAttribute("Radius", r)
			col:SetAttribute("Height", h)
			col:SetAttribute("Lift", lift)
			col.Parent = hubModel
			CS:AddTag(col, "Updraft")
			CaveBuilder.VentFx(base, col)
		end
	end
	hubModel.Parent = root
	local parts = 0
	for _, d in ipairs(hubModel:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local summary = { `[CaveBuilder] {worldId}: {nShell} rock cells -> {built} boxes, hub {parts} parts` }
	for _, id in ipairs(world.Levels) do
		local n = 0
		for _, d in ipairs(levelModels[id]:GetDescendants()) do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		table.insert(summary, `{id} {n}`)
	end
	print(table.concat(summary, " · "), string.format("(%.1fs)", os.clock() - t0))
	return hubModel
end

-- rebuild ONE level of a world (Config.Flight.LevelStretch) without touching the hub or the other
-- levels: the whole world is flooded as in BuildWorld (so the rock wraps every volume the same way),
-- but only the rock cells of this level (plus every non-level cell within MouthKeep studs of its
-- mouth, so the joint to the hub stays closed) are built. The old level model is moved to
-- ServerStorage.Backups.<id>_PreStretch. Run FinishPlatforms.Build and the LevelDecor level steps
-- afterwards.
function CaveBuilder.RebuildLevel(levelId: string): Model
	local course = F.Courses[levelId]
	assert(course and course.Cave, `{levelId} is not a cave level`)
	local worldId = course.World
	local world = F.Worlds[worldId]
	local t0 = os.clock()
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	local old = root:FindFirstChild(levelId)
	if old then
		local backups = ServerStorage:FindFirstChild("Backups") or folder(ServerStorage, "Backups")
		local prev = backups:FindFirstChild(levelId .. "_PreStretch")
		if prev then
			old:Destroy() -- an earlier rebuild of this session; the first original is kept
		else
			old.Name = levelId .. "_PreStretch"
			old.Parent = backups
		end
	end
	local hub = hubVolume(world)
	hub.drip = world.Drip or 0
	hub.crystals = world.Crystals or 0
	hub.clear = {}
	for _, pl in ipairs(world.Platforms) do
		table.insert(hub.clear, { pl.Pad.X, pl.Pad.Z, 22 })
	end
	for _, v in ipairs(world.Vents or {}) do
		table.insert(hub.clear, { v[1], v[2], v[3] + 14 })
	end
	table.insert(hub.clear, { world.UpPad.Position.X, world.UpPad.Position.Z, 16 })
	table.insert(hub.clear, { world.HallPad.Position.X, world.HallPad.Position.Z, 16 })
	local vols: { Vol } = { hub }
	local models: { [Vol]: Instance } = {}
	local obstacles: { [Vol]: Instance } = {}
	local decos: { [Vol]: Instance } = {}
	local seeds = { { world.Center, hub, 0 } }
	local lm = Instance.new("Model")
	lm.Name = levelId
	lm:SetAttribute("FlightCourse", levelId)
	local target: Vol? = nil
	local mouth = Vector3.zero
	for _, id in ipairs(world.Levels) do
		local c = F.Courses[id]
		if c.Cave then
			local v = pathVolume(id, c)
			table.insert(vols, v)
			local path = v.path
			local s = math.floor(20 / path.step) + 1
			table.insert(seeds, { path.frames[s].Position, v, s })
			if id == levelId then
				target = v
				mouth = path.frames[1].Position
				models[v] = model(lm, "Rock")
				obstacles[v] = model(lm, "Obstacles")
				decos[v] = model(lm, "Deco")
			end
		end
	end
	assert(target, "no volume")
	local shell, state = flood(vols, seeds)
	local mine = {}
	local n = 0
	for k, sh in pairs(shell) do
		local keep = sh.vol == target
		if not keep and sh.vol.kind ~= "path" then
			local ix, iy, iz = unkey(k)
			keep = (centre(ix, iy, iz) - mouth).Magnitude < (CV.MouthKeep or 70)
			if keep then
				sh.vol = target -- built (and coloured) with the level
			end
		end
		if keep then
			mine[k] = sh
			n += 1
		end
	end
	local keepOut = {}
	if course.Room then
		local room = course.Room
		table.insert(
			keepOut,
			{ room.Min - Vector3.one * (room.Wall + CELL * 2), room.Max + Vector3.one * (room.Wall + CELL * 2) }
		)
	end
	local built = buildShell(mine, models, state, keepOut)
	decorate(mine, state, obstacles, decos)
	for _, spec in ipairs((target :: any).cave.Pillars or {}) do
		pillar(obstacles[target :: any], target :: any, state, spec)
	end
	if course.Room then
		require(script.Parent.ToyRoomBuilder).Build(levelId, lm)
	end
	courseObjects(lm, course)
	lm.Parent = root
	print(
		string.format(
			"[CaveBuilder] RebuildLevel %s: %d rock cells -> %d boxes (%.1fs)",
			levelId,
			n,
			built,
			os.clock() - t0
		)
	)
	return lm
end
return CaveBuilder
