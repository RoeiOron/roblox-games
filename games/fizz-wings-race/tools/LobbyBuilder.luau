--!strict
-- MAIN LOBBY: the spawn island. You spawn on the gold pad facing a giant bottle monument and three big
-- tier gates (Stone Caves, Sandstone Canyons, Giant Toy Room); stepping into a gate drops you into
-- that tier's cave (FlightService.checkTeleporters: trigger attr TeleportTo = world id ->
-- Flight.Worlds.<id>.Arrive). A smaller gate leads to the launch lane (the plaza, TeleportTo "Farm");
-- a VERY big light-blue portal gate right behind the spawn leads to the Sky Meadow.
-- LobbyBuilder.BuildMeadowGate adds / rebuilds just that gate in a built lobby.
-- Run (Command Bar, Edit):  require(script.Parent.LobbyBuilder).Build()   (CourseBuilder.Build() calls it too)
-- Safe to re-run (deletes and rebuilds Workspace.FlightCourses.MainLobby). Config: Config.Flight.Lobby.
-- Lobby-local coordinates: x right, y up from the floor top, z north (the way the spawn faces); world = Lobby.Center + local.
-- Build() also turns the old plaza spawn off (Map.Lobby.LobbySpawn.Enabled = false) and moves the SpawnPoint "Spawn" (HUD
-- teleport panel "SPAWN") to the lobby.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)
local LobbyScenery = require(script.Parent.LobbyScenery)
local PortalLine = require(script.Parent.PortalLine)
local LobbyBridges = require(script.Parent.LobbyBridges) -- soft launch: bridges to the Sky Meadow and the Launch Lane
local TierPortals = require(script.Parent.TierPortals) -- soft launch: the 5 big rebirth-gated tier portals (Gates rows with .Rebirths)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)

local F: any = Config.Flight
local L: any = F.Lobby
local P = K.Palette

local LobbyBuilder = {}

local GOLD = Color3.fromRGB(255, 205, 50)
local DARK = Color3.fromRGB(22, 24, 34)
local WATER = Color3.fromRGB(80, 184, 248)
local WHITE = Color3.new(1, 1, 1)

local function W(v: Vector3): Vector3
	return L.Center + v
end

local function sub(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function emitter(parent: Instance, color: Color3, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Rate = 20
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Speed = NumberRange.new(2, 4)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, 1.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function invisible(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- Roblox clamps a part to 2048 studs per axis, so a taller invisible wall is stacked from segments (SkyWall is 3000).
local MAX_SEGMENT = 2000

local function barrier(parent: Instance, center: Vector3, size: Vector3)
	local count = math.max(1, math.ceil(size.Y / MAX_SEGMENT))
	local segment = size.Y / count
	for i = 1, count do
		local p = Instance.new("Part")
		p.Name = "Edge"
		p.Anchored = true
		p.Transparency = 1
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Size = Vector3.new(size.X, segment, size.Z)
		p.Position = center + Vector3.new(0, -size.Y / 2 + (i - 0.5) * segment, 0)
		p.Parent = parent
	end
end

-- gate positions on the arc (lobby-local) and the frame a gate stands in: at floor level, looking at the arc centre
-- (= toward the people looking at it); local +Z = behind the gate
local function arcPoint(angle: number): Vector3
	local a = math.rad(angle)
	return L.ArcCenter + Vector3.new(math.sin(a), 0, math.cos(a)) * L.ArcRadius
end

-- a gate row with.At stands on that lobby-local point (and looks at.Face), the others on the arc
local function gatePoint(g: any): Vector3
	if g.At then
		return Vector3.new(g.At.X, 0, g.At.Z)
	end
	return arcPoint(g.Angle)
end

local function gateCF(g: any): CFrame -- a gate row, or just an angle on the arc
	if type(g) == "number" then
		g = { Angle = g }
	end
	local p = W(gatePoint(g))
	local c = W(g.Face or L.ArcCenter)
	return CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z))
end

local function segDist(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- where scenery must not stand: the fountain plaza, the spawn corridor, the paths, the gates and their hills
local function blocked(x: number, z: number, margin: number): boolean
	local p = Vector3.new(x, 0, z)
	local f = L.Fountain
	local hubR = if L.Hub then 34 else 42 -- Hub: the spawn is the middle of the arc and nothing stands within 34 studs of it
	if math.abs(x - f.X) < hubR + margin and math.abs(z - f.Z) < hubR + margin then
		return true
	end
	if math.abs(x - L.SpawnAt.X) < (if L.Hub then 20 else 16) + margin and z < f.Z then
		return true
	end
	local J = L.Junction
	if J and segDist(p, f, J.At) < 18 + margin then -- the trunk road north of the spawn
		return true
	end
	for _, g in ipairs(L.Gates) do
		local gp = gatePoint(g)
		local from = if J and (not g.At or g.Junction) then J.At else f
		if (p - gp).Magnitude < 66 + margin or segDist(p, from, gp) < 12 + margin then
			return true
		end
	end
	for _, g in ipairs(L.SideGates) do
		local gp = arcPoint(g.Angle)
		if (p - gp).Magnitude < 28 + margin or segDist(p, f, gp) < 10 + margin then
			return true
		end
	end
	local mg = L.MeadowGate
	if mg and (p - mg.At).Magnitude < mg.Clear + margin then
		return true
	end
	local Bg = L.Bridges
	if Bg then -- the bridge mouths, and the boxes of the moved training block / number-pad stand
		local bw = (Bg.Meadow.Width or Bg.Width) / 2 + 12 + margin
		local fw = Bg.Width / 2 + 12 + margin
		if math.abs(x) < bw and z < -L.Size.Y / 2 + 40 then
			return true
		end
		if not Bg.Farm.Off and x > (if L.Hub then 0 else L.Size.X / 2 - 40) and math.abs(z - Bg.Farm.Z) < fw then
			return true
		end
		for _, r in ipairs(Bg.Reserved) do
			if math.abs(x - r.X) < r.HX + margin and math.abs(z - r.Z) < r.HZ + margin then
				return true
			end
		end
	end
	if PortalLayout.OnAvenue(x, z, margin) then -- the Portal Line's avenue
		return true
	end
	return false
end

-- island, paths, fountain, spawn
local function buildIsland(m: Model)
	local sx, sz = L.Size.X, L.Size.Y
	-- the island grows to the north under the ridge (LobbyScenery); ext = 0 without it
	local ext: number = if L.Look and L.Look.Enabled then L.Look.NorthExtend else 0
	-- the darker checker tile
	local grassB: Color3 = (L.Look and L.Look.Enabled and L.Look.Ground and L.Look.Ground.GrassB) or P.GrassB
	local floor = K.Floor(m, W(Vector3.zero), L.Size, { ColorA = P.GrassA, ColorB = grassB, Tile = 20, Thick = 4 })
	floor.Name = "Floor"
	if ext > 0 then
		local north = K.Floor(
			m,
			W(Vector3.new(0, 0, sz / 2 + ext / 2)),
			Vector2.new(sx, ext),
			{ ColorA = grassB, ColorB = P.GrassA, Tile = 20, Thick = 4 }
		)
		north.Name = "FloorNorth"
	end
	-- earth under the grass, shrinking like a floating island
	local earth = sub(m, "Earth")
	local y = -4
	for j = 1, 5 do
		local k = 1 - 0.14 * j
		K.RoundBox(
			earth,
			CFrame.new(W(Vector3.new(0, y - 5, ext / 2))),
			Vector3.new(sx * k, 10, (sz + ext) * k),
			if j % 2 == 1 then P.DirtA else P.DirtB,
			2,
			"Dirt"
		)
		y -= 10
	end
	-- grass drips over the edge
	local rng = Random.new(11)
	local drips = sub(m, "Drips")
	local function drip(x: number, z: number)
		local len = rng:NextInteger(2, 6)
		K.Deco(
			drips,
			{
				Name = "Drip",
				Size = Vector3.new(4, len, 4),
				CFrame = CFrame.new(W(Vector3.new(x, -2 - len / 2, z))),
				Color = P.Grass,
			}
		)
	end
	local x = -sx / 2 + 6
	while x <= sx / 2 - 6 do
		drip(x, -sz / 2 + 1)
		drip(x, sz / 2 + ext - 1)
		x += 12
	end
	local z = -sz / 2 + 6
	while z <= sz / 2 + ext - 6 do
		drip(-sx / 2 + 1, z)
		drip(sx / 2 - 1, z)
		z += 12
	end
	-- invisible walls (players only) + a ceiling: the free fly has no height cap (Fuel1), so these reach far into the sky
	local edges = sub(m, "Edges")
	local H: number = L.SkyWall
	local zc = ext / 2 -- centre of the (extended) island along z
	if PortalLayout.Enabled() then
		-- the north wall opens onto the Portal Line's causeway; the causeway gets its own walls, end wall and ceiling
		local hw: number = F.PortalLine.HalfWidth + 1
		local zn = sz / 2 + ext + 1
		local zEnd = PortalLayout.EndZ() + 7
		local side = (sx + 4) / 2 - hw
		for s = -1, 1, 2 do
			barrier(edges, W(Vector3.new(s * (hw + side / 2), H / 2, zn)), Vector3.new(side, H, 2))
			barrier(edges, W(Vector3.new(s * hw, H / 2, (zn + zEnd) / 2)), Vector3.new(2, H, zEnd - zn))
		end
		barrier(edges, W(Vector3.new(0, H / 2, zEnd)), Vector3.new(hw * 2 + 2, H, 2))
		barrier(edges, W(Vector3.new(0, H + 1, (zn + zEnd) / 2)), Vector3.new(hw * 2 + 2, 2, zEnd - zn))
	else
		barrier(edges, W(Vector3.new(0, H / 2, sz / 2 + ext + 1)), Vector3.new(sx + 4, H, 2))
	end
	local Bg = L.Bridges
	if Bg then -- soft launch: the south and east walls have an opening for each bridge (LobbyBridges walls the bridge itself)
		local gap = (Bg.Meadow.Width or Bg.Width) / 2 + 0.6 -- the south opening (Meadow bridge)
		local side = (sx + 4) / 2 - gap
		for s = -1, 1, 2 do
			barrier(edges, W(Vector3.new(s * (gap + side / 2), H / 2, -sz / 2 - 1)), Vector3.new(side, H, 2))
		end
		gap = Bg.Width / 2 + 0.6 -- the east opening (Launch Lane bridge)
		local z0, z1 = zc - (sz + ext + 4) / 2, zc + (sz + ext + 4) / 2
		if Bg.Farm.Off then -- no east bridge any more: one solid wall
			barrier(edges, W(Vector3.new(sx / 2 + 1, H / 2, zc)), Vector3.new(2, H, sz + ext + 4))
		else
			local fz = Bg.Farm.Z
			barrier(edges, W(Vector3.new(sx / 2 + 1, H / 2, (z0 + fz - gap) / 2)), Vector3.new(2, H, fz - gap - z0))
			barrier(edges, W(Vector3.new(sx / 2 + 1, H / 2, (fz + gap + z1) / 2)), Vector3.new(2, H, z1 - fz - gap))
		end
	else
		barrier(edges, W(Vector3.new(0, H / 2, -sz / 2 - 1)), Vector3.new(sx + 4, H, 2))
		barrier(edges, W(Vector3.new(sx / 2 + 1, H / 2, zc)), Vector3.new(2, H, sz + ext + 4))
	end
	local LPw = L.LaunchPath
	if LPw then -- the west wall has an opening onto the Launch Lane
		local wz0, wz1 = zc - (sz + ext + 4) / 2, zc + (sz + ext + 4) / 2
		barrier(
			edges,
			W(Vector3.new(-sx / 2 - 1, H / 2, (wz0 + LPw.Z - LPw.Gap) / 2)),
			Vector3.new(2, H, LPw.Z - LPw.Gap - wz0)
		)
		barrier(
			edges,
			W(Vector3.new(-sx / 2 - 1, H / 2, (LPw.Z + LPw.Gap + wz1) / 2)),
			Vector3.new(2, H, wz1 - LPw.Z - LPw.Gap)
		)
	else
		barrier(edges, W(Vector3.new(-sx / 2 - 1, H / 2, zc)), Vector3.new(2, H, sz + ext + 4))
	end
	barrier(edges, W(Vector3.new(0, H + 1, zc)), Vector3.new(sx + 4, 2, sz + ext + 4))
end

local function strip(parent: Instance, a: Vector3, b: Vector3, width: number)
	local d = b - a
	local len = d.Magnitude
	if len < 2 then
		return
	end
	local from = W((a + b) / 2) + Vector3.new(0, 0.3, 0)
	K.Floor(
		parent,
		CFrame.lookAt(from, from + d.Unit),
		Vector2.new(width, len),
		{ ColorA = P.PathA, ColorB = P.PathB, Tile = 7, Thick = 0.6 }
	)
end

local function buildPaths(m: Model)
	local paths = sub(m, "Paths")
	local Bg = L.Bridges
	if L.Hub and Bg then
		-- Hub: one round sand disc round the spawn, and every path starts at its rim (so no two paths overlap
		-- and flicker): the 5 portals, the Sky Meadow bridge (south) and the Launch Lane bridge (east)
		local c: Vector3 = L.SpawnAt
		local R0 = 42
		LobbyScenery.Disc(paths, W(c), R0, 0.65, 0.7, P.PathA, P.PathB, 4, "HubDisc")
		local function spoke(target: Vector3, width: number)
			local dir = Vector3.new(target.X - c.X, 0, target.Z - c.Z).Unit
			strip(paths, c + dir * (R0 - 8), target, width) -- starts well inside the (stair-stepped, so smaller) disc: no grass slivers at the rim; the disc top is 0.05 above the strips, so no flicker
		end
		spoke(Vector3.new(c.X, 0, -L.Size.Y / 2), 28)
		if not Bg.Farm.Off then
			spoke(Vector3.new(L.Size.X / 2, 0, Bg.Farm.Z), 16)
		end
		-- W1 / W2: short side branches beside the spawn; W3 / W4 / W5: a trunk road north to a round junction,
		-- then a path to each
		local J = L.Junction
		if J then
			strip(paths, c + Vector3.new(0, 0, R0 - 8), J.At, 28)
			LobbyScenery.Disc(paths, W(J.At), J.R, 0.65, 0.7, P.PathA, P.PathB, 4, "HubJunction")
		end
		for _, g in ipairs(L.Gates) do
			if J and (not g.At or g.Junction) then
				local gp = gatePoint(g)
				local dir = Vector3.new(gp.X - J.At.X, 0, gp.Z - J.At.Z).Unit
				strip(paths, J.At + dir * (J.R - 6), gp, 16)
			else
				spoke(gatePoint(g), 16)
			end
		end
		local LP = L.LaunchPath
		if LP then
			local w = LP.Width
			strip(paths, Vector3.new(-14, 0, LP.SouthZ), Vector3.new(LP.TurnX - w / 2, 0, LP.SouthZ), w)
			strip(paths, Vector3.new(LP.TurnX, 0, LP.SouthZ + w / 2), Vector3.new(LP.TurnX, 0, LP.Z - w / 2), w)
			strip(paths, Vector3.new(LP.TurnX + w / 2, 0, LP.Z), Vector3.new(-L.Size.X / 2, 0, LP.Z), w)
		end
		return
	end
	strip(paths, L.SpawnAt, L.Fountain, 16)
	for _, g in ipairs(L.Gates) do
		strip(paths, L.Fountain, arcPoint(g.Angle), 16)
	end
	for _, g in ipairs(L.SideGates) do
		strip(paths, L.Fountain, arcPoint(g.Angle), 12)
	end
end

local function buildFountain(m: Model)
	if L.Hub then
		return -- Hub: no fountain, the area round the spawn stays clean
	end
	local f = sub(m, "Fountain")
	local c: Vector3 = L.Fountain
	if not (L.Look and L.Look.Enabled) then -- LobbyScenery builds a round plaza instead
		K.Floor(
			f,
			W(c) + Vector3.new(0, 0.5, 0),
			Vector2.new(72, 72),
			{ ColorA = P.StoneLight, ColorB = P.Cream, Tile = 12, Thick = 1, Border = P.PathEdge, BorderWidth = 2 }
		)
	end
	if L.Look and L.Look.Enabled then
		LobbyScenery.Fountain(f, W(c), WATER) -- a pixel-round tiered fountain
	else
		K.RoundBox(f, CFrame.new(W(c) + Vector3.new(0, 3.5, 0)), Vector3.new(44, 6, 44), P.StoneA, 2, "Basin")
		for s = -1, 1, 2 do
			K.Part(
				f,
				{
					Name = "Rim",
					Size = Vector3.new(44, 1.6, 3),
					CFrame = CFrame.new(W(c) + Vector3.new(0, 6.8, s * 20.5)),
					Color = P.StoneLight,
				}
			)
			K.Part(
				f,
				{
					Name = "Rim",
					Size = Vector3.new(3, 1.6, 38),
					CFrame = CFrame.new(W(c) + Vector3.new(s * 20.5, 6.8, 0)),
					Color = P.StoneLight,
				}
			)
		end
		K.Deco(
			f,
			{
				Name = "Water",
				Size = Vector3.new(38, 0.8, 38),
				CFrame = CFrame.new(W(c) + Vector3.new(0, 6.5, 0)),
				Color = WATER,
			}
		)
		K.RoundBox(f, CFrame.new(W(c) + Vector3.new(0, 9.5, 0)), Vector3.new(14, 6, 14), P.StoneLight, 2, "Pedestal")
		K.RoundBox(f, CFrame.new(W(c) + Vector3.new(0, 14, 0)), Vector3.new(9, 3, 9), P.StoneA, 1.2, "Pedestal")
	end
	-- soda geyser in the middle (particles only, so the gates behind it stay visible). Out of the bottle's mouth,
	-- a low cyan fizz (a tall one hid the first Portal Line arch from the spawn)
	local Fo = L.Look and L.Look.Enabled and L.Look.Fountain
	if Fo then
		local spray = invisible(f, "Spray", CFrame.new(W(c) + Vector3.new(0, Fo.Mouth, 0)), Vector3.new(2, 1, 2))
		emitter(
			spray,
			Fo.Spray,
			{
				Rate = 60,
				Speed = NumberRange.new(9, 13),
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(0.9, 1.3),
				SpreadAngle = Vector2.new(26, 26),
				EmissionDirection = Enum.NormalId.Top,
			}
		)
		emitter(
			spray,
			WHITE,
			{
				Rate = 30,
				Speed = NumberRange.new(7, 11),
				Acceleration = Vector3.new(0, -26, 0),
				Lifetime = NumberRange.new(0.8, 1.2),
				SpreadAngle = Vector2.new(34, 34),
				EmissionDirection = Enum.NormalId.Top,
			}
		)
	else
		local noz = W(c) + Vector3.new(0, 17, 0)
		local spray = invisible(f, "Spray", CFrame.new(noz), Vector3.new(2, 1, 2))
		emitter(
			spray,
			Color3.fromRGB(255, 170, 70),
			{
				Rate = 80,
				Speed = NumberRange.new(22, 30),
				Acceleration = Vector3.new(0, -34, 0),
				Lifetime = NumberRange.new(1.4, 2),
				SpreadAngle = Vector2.new(14, 14),
				EmissionDirection = Enum.NormalId.Top,
			}
		)
		emitter(
			spray,
			WHITE,
			{
				Rate = 36,
				Speed = NumberRange.new(18, 26),
				Acceleration = Vector3.new(0, -30, 0),
				Lifetime = NumberRange.new(1.2, 1.8),
				SpreadAngle = Vector2.new(20, 20),
				EmissionDirection = Enum.NormalId.Top,
			}
		)
	end
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local jet = invisible(f, "Jet", CFrame.new(W(c) + Vector3.new(sx * 15, 7, sz * 15)), Vector3.new(1, 1, 1))
			emitter(
				jet,
				WATER,
				{
					Rate = 30,
					Speed = NumberRange.new(16, 22),
					Acceleration = Vector3.new(0, -40, 0),
					Lifetime = NumberRange.new(1, 1.4),
					SpreadAngle = Vector2.new(10, 10),
					EmissionDirection = Enum.NormalId.Top,
				}
			)
		end
	end
end

-- the rocket bottle, big, on a stepped pedestal (decor, no collision on the bottle)
local function monument(parent: Instance, base: Vector3, scale: number)
	K.RoundBox(parent, CFrame.new(base + Vector3.new(0, 3, 0)), Vector3.new(16, 6, 16), P.StoneLight, 2, "Pedestal")
	K.RoundBox(parent, CFrame.new(base + Vector3.new(0, 7, 0)), Vector3.new(11, 3, 11), P.StoneA, 1.2, "Pedestal")
	local models = ServerStorage:FindFirstChild("BottleModels")
	local src = models and models:FindFirstChild("RainbowRocket")
	if not src then
		warn("[LobbyBuilder] ServerStorage.BottleModels.RainbowRocket missing: no monument")
		return
	end
	local b = src:Clone()
	for _, d in ipairs(b:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	b:ScaleTo(scale)
	local cf, size = b:GetBoundingBox()
	local top = base + Vector3.new(0, 8.5, 0)
	b:PivotTo(
		b:GetPivot() + Vector3.new(top.X - cf.Position.X, top.Y + size.Y / 2 - cf.Position.Y, top.Z - cf.Position.Z)
	)
	b.Name = "Monument"
	b.Parent = parent
	local spray = invisible(parent, "Spray", CFrame.new(top.X, top.Y + size.Y, top.Z), Vector3.new(2, 1, 2))
	emitter(
		spray,
		Color3.fromRGB(255, 170, 70),
		{
			Rate = 40,
			Speed = NumberRange.new(14, 20),
			Acceleration = Vector3.new(0, -30, 0),
			Lifetime = NumberRange.new(1.2, 1.8),
			SpreadAngle = Vector2.new(14, 14),
			EmissionDirection = Enum.NormalId.Top,
		}
	)
end

local function buildSpawn(m: Model)
	local at = W(L.SpawnAt)
	local SP = L.Look and L.Look.Enabled and L.Look.SpawnPad
	if SP then
		K.Pad(m, at, { Radius = SP.Radius, Color = SP.Color, Rim = SP.Rim })
		local top = at + Vector3.new(0, 1.8, 0)
		for _, a in ipairs({ 0, 90 }) do
			K.Deco(
				m,
				{
					Name = "PadStar",
					Size = Vector3.new(SP.Radius * 1.3, 0.2, 1.4),
					CFrame = CFrame.new(top) * CFrame.Angles(0, math.rad(a), 0),
					Color = SP.Star,
				}
			)
		end
		K.Deco(
			m,
			{
				Name = "PadStar",
				Size = Vector3.new(2.6, 0.2, 2.6),
				CFrame = CFrame.new(top) * CFrame.Angles(0, math.rad(45), 0),
				Color = SP.Star,
			}
		)
	else
		K.Pad(m, at, { Radius = 9, Color = GOLD, Glow = not (L.Look and L.Look.Enabled) }) -- no neon (it blew out at night)
	end
	local sp = Instance.new("SpawnLocation")
	sp.Name = "MainSpawn"
	sp.Anchored = true
	sp.Neutral = true
	sp.Duration = 0
	sp.Size = Vector3.new(10, 1, 10)
	sp.CFrame = CFrame.lookAt(at + Vector3.new(0, 2.2, 0), at + Vector3.new(0, 2.2, 40))
	sp.Transparency = 1
	sp.CanCollide = false
	sp.CanQuery = false
	sp.CanTouch = false
	sp.Parent = m
	-- the hint beside the path, a little ahead (keeps the spawn's foreground clear)
	if L.Hub then
		-- Hub: no hint arch in front of the spawn
	elseif L.Look and L.Look.Enabled then
		-- the hint is a banner arch over the spawn path where it enters the plaza (text on both sides)
		local base = W(Vector3.new(0, 0, L.Fountain.Z - L.Look.Plaza.Radius - 8))
		local cf = CFrame.lookAt(base, base - Vector3.new(0, 0, 1)) -- the front faces the spawn
		local H = L.Look.Hint -- high enough that you look under it at the fountain and the caves
		local banner = K.Sign(
			m,
			cf,
			L.Ui.Hint,
			{
				Width = H.Width,
				Height = H.Height,
				Lift = H.Lift,
				Posts = false,
				Color = Color3.fromRGB(40, 150, 255),
				Frame = Color3.fromRGB(20, 80, 160),
				TextColor = WHITE,
			}
		)
		banner.Name = "HintBanner"
		for s = -1, 1, 2 do
			-- white / blue stripes like the Portal Line's first arch
			K.Pillar(
				banner,
				cf * CFrame.new(s * H.PillarX, 0, 0.5),
				{ Width = 3, Height = H.PillarHeight, ColorA = H.PillarA, ColorB = H.PillarB, Cap = P.Gold }
			)
		end
		local board = banner:FindFirstChild("Board")
		local frame = banner:FindFirstChild("Frame")
		local sg = board and board:FindFirstChildOfClass("SurfaceGui")
		if sg and frame then
			local back = sg:Clone()
			back.Face = Enum.NormalId.Back
			back.Parent = frame
		end
	else
		local hint = at + Vector3.new(26, 0, 12)
		K.Sign(
			m,
			CFrame.lookAt(hint, hint + Vector3.new(-0.5, 0, -0.8)),
			L.Ui.Hint,
			{ Width = 30, Height = 5, Lift = 2 }
		)
	end
	if not (L.Look and L.Look.Enabled and L.Look.SpawnMonuments == false) then
		local mon = sub(m, "Monuments")
		for s = -1, 1, 2 do
			monument(mon, at + Vector3.new(s * 38, 0, 6), 7)
		end
	end
	-- the billboard behind the gates (LobbyScenery puts the title on the ridge instead)
	if not (L.Look and L.Look.Enabled) then
		local bb = W(Vector3.new(0, 0, L.Size.Y / 2 - 12))
		K.Sign(
			m,
			CFrame.lookAt(bb, bb + Vector3.new(0, 0, -1)),
			L.Ui.Title,
			{
				Width = 84,
				Height = 14,
				Lift = 62,
				Color = Color3.fromRGB(40, 150, 255),
				Frame = Color3.fromRGB(20, 80, 160),
				TextColor = WHITE,
			}
		)
	end
end

-- gates
local function crystalCluster(parent: Instance, base: CFrame, colors: { Color3 }, rng: Random)
	for _ = 1, 6 do
		local h = rng:NextNumber(6, 16)
		K.Deco(parent, {
			Name = "Crystal",
			Size = Vector3.new(1.8, h, 1.8),
			CFrame = base
				* CFrame.new(rng:NextNumber(-5, 5), h / 2 - 0.5, rng:NextNumber(-5, 5))
				* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
			Color = colors[rng:NextInteger(1, #colors)],
			Material = Enum.Material.Neon,
		})
	end
end

local function cactus(parent: Instance, base: CFrame, color: Color3, scale: number)
	local h = 12 * scale
	K.Deco(
		parent,
		{
			Name = "Cactus",
			Size = Vector3.new(3 * scale, h, 3 * scale),
			CFrame = base * CFrame.new(0, h / 2, 0),
			Color = color,
			CanCollide = true,
		}
	)
	for s = -1, 1, 2 do
		K.Deco(
			parent,
			{
				Name = "Arm",
				Size = Vector3.new(5 * scale, 2.4 * scale, 2.4 * scale),
				CFrame = base * CFrame.new(s * 3.2 * scale, h * 0.55, 0),
				Color = color,
			}
		)
		K.Deco(
			parent,
			{
				Name = "Arm",
				Size = Vector3.new(2.4 * scale, 5 * scale, 2.4 * scale),
				CFrame = base * CFrame.new(s * 5.2 * scale, h * 0.55 + 2.4 * scale, 0),
				Color = color,
			}
		)
	end
end

local function toyBlock(parent: Instance, cf: CFrame, size: number, color: Color3, letter: string?): Part
	local p = K.Part(parent, { Name = "ToyBlock", Size = Vector3.new(size, size, size), CFrame = cf, Color = color })
	if letter then
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 20
		sg.LightInfluence = 0
		sg.MaxDistance = 300
		sg.Parent = p
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = letter
		l.TextColor3 = WHITE
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.Color = P.Ink
		st.Parent = l
		l.Parent = sg
	end
	return p
end

-- rock mass round a cave mouth: two wings + a lintel + crowns, opening = the gate opening
local function rockMass(parent: Instance, cf: CFrame, T: any, rng: Random, open: number, GH: number)
	local depth, wing, height = 28, 36, GH + 20
	local function col(): Color3
		return T.Rock[rng:NextInteger(1, #T.Rock)]
	end
	for s = -1, 1, 2 do
		K.RoundBox(
			parent,
			cf * CFrame.new(s * (open + wing / 2), height / 2, 4 + depth / 2),
			Vector3.new(wing, height, depth),
			col(),
			2,
			"Rock"
		)
		K.RoundBox(
			parent,
			cf * CFrame.new(s * (open + wing * 0.38), height + 4, 4 + depth * 0.5),
			Vector3.new(wing * 0.7, 10, depth * 0.8),
			col(),
			2,
			"Rock"
		)
		K.RoundBox(
			parent,
			cf * CFrame.new(s * (open + wing * 0.2), height + 12, 4 + depth * 0.5),
			Vector3.new(wing * 0.4, 8, depth * 0.6),
			col(),
			2,
			"Rock"
		)
	end
	K.RoundBox(
		parent,
		cf * CFrame.new(0, GH + 4 + 9, 4 + depth / 2),
		Vector3.new(2 * open + 2, 18, depth),
		col(),
		2,
		"Rock"
	)
	K.RoundBox(
		parent,
		cf * CFrame.new(0, height + 6, 4 + depth * 0.6),
		Vector3.new(2 * open + wing, 14, depth * 0.7),
		col(),
		2,
		"Rock"
	)
end

-- a wall of toy blocks round the mouth (columns of random height, letters on the front layer)
local function toyMass(parent: Instance, cf: CFrame, T: any, rng: Random, open: number, GH: number)
	local c = 13
	local letters: string = T.Letters
	local function color(): Color3
		return T.Blocks[rng:NextInteger(1, #T.Blocks)]
	end
	local function letter(): string?
		if rng:NextNumber() < 0.6 then
			local i = rng:NextInteger(1, #letters)
			return string.sub(letters, i, i)
		end
		return nil
	end
	for s = -1, 1, 2 do
		for col = 0, 2 do
			local rows = rng:NextInteger(3, 5)
			for layer = 0, 1 do
				for row = 0, rows - 1 do
					local at = cf * CFrame.new(s * (open + c / 2 + col * c), c / 2 + row * c, 4 + c / 2 + layer * c)
					toyBlock(parent, at, c, color(), if layer == 0 then letter() else nil)
				end
			end
		end
	end
	-- lintel: two columns of cubes over the opening
	for col = 0, 1 do
		for row = 0, 1 do
			local at = cf * CFrame.new(-open + c / 2 + col * c, GH + 4 + c / 2 + row * c, 4 + c / 2)
			toyBlock(parent, at, c, color(), letter())
		end
	end
	-- a big ball and loose cubes in front
	local ball = Instance.new("Part")
	ball.Name = "Ball"
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.Size = Vector3.new(16, 16, 16)
	ball.CFrame = cf * CFrame.new(open + 62, 8, -8)
	ball.Color = Color3.fromRGB(255, 90, 90)
	ball.Material = Enum.Material.SmoothPlastic
	ball.Parent = parent
	-- (closer to the gate, the right-hand waterfall's pool and stream are further out)
	toyBlock(parent, cf * CFrame.new(-open - 30, 5, -14) * CFrame.Angles(0, 0.5, 0), 10, color(), "A")
	toyBlock(parent, cf * CFrame.new(-open - 40, 5, -8) * CFrame.Angles(0, -0.3, 0), 10, color(), "B")
	toyBlock(parent, cf * CFrame.new(-open - 35, 15, -11) * CFrame.Angles(0, 0.2, 0), 10, color(), "C")
end

local function fieldEffects(gate: Model, color: Color3)
	local field = gate:FindFirstChild("Field")
	if field and field:IsA("BasePart") then
		field.Transparency = 0.55
		emitter(field, color, {
			Rate = 45,
			Speed = NumberRange.new(1, 3),
			Lifetime = NumberRange.new(2, 3.5),
			Acceleration = Vector3.new(0, 4, 0),
			Shape = Enum.ParticleEmitterShape.Box,
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.3, 2.4),
				NumberSequenceKeypoint.new(1, 0),
			}),
		})
		local light = Instance.new("PointLight")
		light.Color = color
		light.Brightness = 3
		light.Range = 46
		light.Parent = field
	end
end

local function trigger(parent: Instance, cf: CFrame, width: number, height: number, goTo: string): Part
	local t = invisible(parent, "Trigger", cf * CFrame.new(0, height / 2, 0), Vector3.new(width, height, 6))
	t:SetAttribute("TeleportTo", goTo)
	CollectionService:AddTag(t, F.TeleportTag)
	return t
end

local function gateSign(parent: Instance, cf: CFrame, text: string, width: number, color: Color3, height: number): Model
	return K.Sign(parent, cf * CFrame.new(0, height + 10.5, -5), text, {
		Width = width,
		Height = 8,
		Posts = false,
		Lift = 0,
		Color = K.Shade(color, -0.55),
		Frame = K.Shade(color, -0.7),
		TextColor = WHITE,
	})
end

local function buildTierGate(m: Model, i: number, g: any)
	local GW, GH = L.GateWidth, L.GateHeight
	local open = GW / 2
	local T = L.Themes[g.Theme]
	local rng = Random.new(100 + i)
	local cf = gateCF(g)
	local parent = sub(m, "TierGate_" .. i)
	local world = F.Worlds[g.World]
	local gate = K.Gate(
		parent,
		cf,
		{ Width = GW, Height = GH, Color = T.Pillar, Style = if world then "Field" else "Open", Field = g.Color }
	)
	gate.Name = "Gate"
	-- the mountain / toy wall the mouth is cut into
	if g.Theme == "Toy" then
		toyMass(parent, cf, T, rng, open, GH)
	else
		rockMass(parent, cf, T, rng, open, GH)
	end
	-- dark inside
	K.Deco(
		parent,
		{
			Name = "Mouth",
			Size = Vector3.new(GW, GH + 4, 0.6),
			CFrame = cf * CFrame.new(0, (GH + 4) / 2, 4 + 26),
			Color = DARK,
			CastShadow = false,
		}
	)
	K.Floor(
		parent,
		cf * CFrame.new(0, 0.2, 4 + 13),
		Vector2.new(GW, 26),
		{ ColorA = DARK, ColorB = K.Shade(DARK, 0.06), Tile = 6, Thick = 0.4 }
	)
	-- theme dressing
	if g.Theme == "Stone" then
		for s = -1, 1, 2 do
			-- (on the +X side the description sign spans open + 3 .. open + 29, so the crystals and the rock go past it)
			local cx, rx = if s > 0 then open + 40 else open + 14, if s > 0 then open + 54 else open + 30
			crystalCluster(parent, cf * CFrame.new(s * cx, 0, -12), T.Crystals, rng)
			K.Rock(
				parent,
				cf * CFrame.new(s * rx, 0, -10) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
				{ Scale = 1.8, Color = T.Rock[1], Seed = i * 10 + s + 5 }
			)
		end
		for _ = 1, 7 do
			local len = rng:NextNumber(3, 8)
			K.Deco(
				parent,
				{
					Name = "Stalactite",
					Size = Vector3.new(1.8, len, 1.8),
					CFrame = cf * CFrame.new(rng:NextNumber(-open + 2, open - 2), GH + 4 - len / 2, 6),
					Color = T.Drip,
				}
			)
		end
	elseif g.Theme == "Sand" then
		for k = 1, 3 do
			for s = -1, 1, 2 do
				K.Deco(
					parent,
					{
						Name = "Band",
						Size = Vector3.new(36, 2.4, 0.8),
						CFrame = cf * CFrame.new(s * (open + 18), 12 * k, 3.6),
						Color = T.Band,
					}
				)
			end
		end
		for s = -1, 1, 2 do
			cactus(parent, cf * CFrame.new(s * (open + 24), 0, -10), T.Cactus, 1.3)
			K.RoundBox(parent, cf * CFrame.new(s * (open + 60), 3, 8), Vector3.new(44, 6, 30), T.Rock[2], 2, "Dune")
		end
		-- stepped pyramid on the crown
		local py = GH + 20 + 14
		for k = 0, 3 do
			local w = 30 - k * 8
			K.Part(
				parent,
				{
					Name = "Pyramid",
					Size = Vector3.new(w, 6, w),
					CFrame = cf * CFrame.new(0, py + 3 + k * 6, 4 + 18),
					Color = if k == 3 then T.Cap else T.Rock[1 + k % 2],
				}
			)
		end
	end
	-- signs: door sign (progress text is set per player by TunnelLobbyController), a little description beside the gate
	local name = if world then world.Name else L.Ui.Soon
	local text = string.format("%d · %s", i, name)
	local sign = gateSign(parent, cf, text, 44, g.Color, GH)
	sign.Name = "DoorSign_" .. i
	sign:SetAttribute("Door", i)
	sign:SetAttribute("World", if world then g.World else "")
	K.Sign(parent, cf * CFrame.new(open + 16, 0, -14), g.Sub, { Width = 26, Height = 5 })
	if world then
		fieldEffects(gate, g.Color)
		trigger(parent, cf, GW - 2, GH, g.World)
	else
		K.Part(
			parent,
			{
				Name = "Plug",
				Size = Vector3.new(GW, GH + 4, 1.2),
				CFrame = cf * CFrame.new(0, (GH + 4) / 2, 1),
				Color = K.Shade(g.Color, -0.5),
				Material = Enum.Material.SmoothPlastic,
			}
		)
	end
end

local function buildSideGate(m: Model, g: any)
	local GW, GH = L.SideGateWidth, L.SideGateHeight
	local cf = gateCF(g)
	local parent = sub(m, "SideGate_" .. g.Goto)
	local gate = K.Gate(parent, cf, { Width = GW, Height = GH, Color = P.StoneLight, Style = "Field", Field = g.Color })
	gate.Name = "Gate"
	fieldEffects(gate, g.Color)
	local t = trigger(parent, cf, GW - 2, GH, g.Goto)
	if g.Goto == "Farm" then
		CollectionService:AddTag(t, Config.Tags.TutorialGate) -- the first tutorial arrow points here
	end
	gateSign(parent, cf, g.Label, L.SideGateSignWidth or 32, g.Color, GH).Name = "GateSign_" .. g.Goto
	K.Sign(parent, cf * CFrame.new(GW / 2 + 12, 0, -10), g.Sub, { Width = 26, Height = 5 })
end

-- the Sky Meadow gate: two massive pillars, an oval light-blue portal (neon rim + glowing field), the words on top, clouds
local function buildMeadowGate(m: Model): Model?
	local g = L.MeadowGate
	if not g then
		return nil
	end
	local parent = sub(m, "MeadowGate")
	local base = W(g.At)
	local cf = CFrame.lookAt(base, base + Vector3.new(0, 0, 1)) -- facing the spawn (north); local +Z = behind the gate
	local GW, GH, PW = g.Width, g.Height, g.Pillar
	local a, b = GW / 2, GH / 2 -- the oval's half axes
	local cy = b + 2 -- oval centre above the ground
	-- pillars: stacked white / ice-blue Lego blocks on a stepped base
	for s = -1, 1, 2 do
		local x = s * (a + PW / 2 + 1)
		K.RoundBox(parent, cf * CFrame.new(x, 2, 0), Vector3.new(PW + 6, 4, PW + 6), g.Accent, 1, "Base") -- step 1 (step 2 made a 0-high block)
		local y, j = 4, 0
		while y < GH + 8 do
			local h = math.min(6, GH + 8 - y)
			K.Part(
				parent,
				{
					Name = "Pillar",
					Size = Vector3.new(PW, h, PW),
					CFrame = cf * CFrame.new(x, y + h / 2, 0),
					Color = if j % 2 == 0 then g.Color else K.Shade(g.Accent, 0.35),
				}
			)
			y += h
			j += 1
		end
		K.RoundBox(parent, cf * CFrame.new(x, GH + 10, 0), Vector3.new(PW + 4, 4, PW + 4), g.Accent, 2, "Cap")
	end
	-- the beam over the top and the words
	K.Part(
		parent,
		{
			Name = "Beam",
			Size = Vector3.new(GW + PW * 2 + 6, 6, PW),
			CFrame = cf * CFrame.new(0, GH + 15, 0),
			Color = g.Color,
		}
	)
	K.Deco(
		parent,
		{
			Name = "Trim",
			Size = Vector3.new(GW + PW * 2 + 6, 1, 1),
			CFrame = cf * CFrame.new(0, GH + 12.5, -PW / 2 - 0.3),
			Color = g.Accent,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	K.Sign(
		parent,
		cf * CFrame.new(0, GH + 18, -1),
		g.Label,
		{
			Width = GW + 8,
			Height = 12,
			Posts = false,
			Lift = 0,
			Color = K.Shade(g.Accent, -0.45),
			Frame = K.Shade(g.Accent, -0.65),
			TextColor = WHITE,
		}
	).Name =
		"GateSign_Meadow"
	K.Sign(
		parent,
		cf * CFrame.new(0, GH + 31, -1),
		g.Sub,
		{
			Width = 26,
			Height = 6,
			Posts = false,
			Lift = 0,
			Color = K.Shade(g.Accent, -0.2),
			Frame = K.Shade(g.Accent, -0.5),
			TextColor = WHITE,
		}
	).Name =
		"GateSub_Meadow"
	for _, nm in ipairs({ "GateSign_Meadow", "GateSub_Meadow" }) do
		local sign = parent:FindFirstChild(nm)
		local board = sign and sign:FindFirstChild("Board")
		local frame = sign and sign:FindFirstChild("Frame")
		local sg = board and board:FindFirstChildOfClass("SurfaceGui")
		if sg and frame then
			local back = sg:Clone()
			back.Face = Enum.NormalId.Back
			back.Parent = frame
		end
	end
	-- the oval portal: a neon rim of blocks and a glowing see-through field (no collision)
	local n = 32
	for i = 0, n - 1 do
		local t0, t1 = i / n * 2 * math.pi, (i + 1) / n * 2 * math.pi
		local p0 = Vector3.new(math.cos(t0) * a, cy + math.sin(t0) * b, 0)
		local p1 = Vector3.new(math.cos(t1) * a, cy + math.sin(t1) * b, 0)
		local mid = (p0 + p1) / 2
		K.Deco(
			parent,
			{
				Name = "Rim",
				Size = Vector3.new((p1 - p0).Magnitude + 1.4, 3, 3),
				CFrame = cf * CFrame.new(mid) * CFrame.Angles(0, 0, math.atan2(p1.Y - p0.Y, p1.X - p0.X)),
				Color = if i % 2 == 0 then g.Accent else WHITE,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	local field = K.Deco(
		parent,
		{
			Name = "Field",
			Size = Vector3.new(0.6, GH, GW),
			CFrame = cf * CFrame.new(0, cy, 0) * CFrame.Angles(0, math.pi / 2, 0),
			Color = g.Field,
			Material = Enum.Material.Neon,
			Transparency = 0.4,
			CastShadow = false,
		}
	)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Cylinder
	mesh.Parent = field
	emitter(field, g.Field, {
		Rate = 60,
		Speed = NumberRange.new(1, 4),
		Lifetime = NumberRange.new(2, 3.5),
		Acceleration = Vector3.new(0, 5, 0),
		Shape = Enum.ParticleEmitterShape.Box,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, 3),
			NumberSequenceKeypoint.new(1, 0),
		}),
	})
	local light = Instance.new("PointLight")
	light.Color = g.Field
	light.Brightness = 1.2
	light.Range = 22
	light.Parent = field
	-- walking into the portal = the Sky Meadow
	local t = trigger(parent, cf * CFrame.new(0, 2, 0), GW - 6, GH - 6, "Meadow")
	t.Name = "Trigger"
	-- clouds round the feet
	local rng = Random.new(77)
	for _ = 1, 10 do
		local s = if rng:NextNumber() < 0.5 then -1 else 1
		local x = s * rng:NextNumber(a - 4, a + PW + 14)
		K.RoundBox(
			parent,
			cf * CFrame.new(x, rng:NextNumber(1, 4), rng:NextNumber(-8, 8)),
			Vector3.new(rng:NextNumber(8, 14), rng:NextNumber(4, 7), rng:NextNumber(8, 12)),
			WHITE,
			2,
			"Cloud"
		)
	end
	return parent
end

-- Edit-time: add / rebuild the Sky Meadow gate in the built lobby (old side gate + scenery in the way -> ServerStorage.Backups)
function LobbyBuilder.BuildMeadowGate(): number
	local root = Workspace:FindFirstChild("FlightCourses")
	local m = root and root:FindFirstChild("MainLobby")
	if not (m and m:IsA("Model")) then
		warn("[LobbyBuilder] MainLobby not found")
		return 0
	end
	local backups = ServerStorage:FindFirstChild("Backups") or Instance.new("Folder")
	backups.Name = "Backups"
	backups.Parent = ServerStorage
	local old = Instance.new("Folder")
	old.Name = "MeadowGate_Old"
	local prevOld = backups:FindFirstChild("MeadowGate_Old")
	if prevOld then
		prevOld:Destroy()
	end
	old.Parent = backups
	local side = m:FindFirstChild("SideGate_Meadow")
	if side then
		side.Parent = old -- the old small side gate (its trigger goes with it)
	end
	local prev = m:FindFirstChild("MeadowGate")
	if prev then
		prev:Destroy()
	end
	local g = L.MeadowGate
	local centre = W(g.At)
	local scenery = m:FindFirstChild("Scenery")
	local moved = 0
	if scenery then
		for _, child in ipairs(scenery:GetChildren()) do
			local pos: Vector3? = if child:IsA("Model")
				then child:GetPivot().Position
				elseif child:IsA("BasePart") then child.Position
				else nil
			if pos and Vector3.new(pos.X - centre.X, 0, pos.Z - centre.Z).Magnitude < g.Clear then
				child.Parent = old
				moved += 1
			end
		end
	end
	local gate = buildMeadowGate(m)
	local parts = 0
	for _, d in ipairs(gate and gate:GetDescendants() or {}) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(
		`[LobbyBuilder] Sky Meadow gate built ({parts} parts); old side gate + {moved} scenery pieces -> ServerStorage.Backups.MeadowGate_Old`
	)
	return parts
end

-- scenery
local function buildScenery(m: Model)
	local rng = Random.new(2027)
	local sx, sz = L.Size.X, L.Size.Y
	local scenery = sub(m, "Scenery")
	local placed, tries = 0, 0
	while placed < L.Trees and tries < 800 do
		tries += 1
		local x, z = rng:NextNumber(-sx / 2 + 14, sx / 2 - 14), rng:NextNumber(-sz / 2 + 14, sz / 2 - 14)
		local edge = math.abs(x) > sx / 2 - 38 or z < -sz / 2 + 34
		if edge and not blocked(x, z, 8) and not LobbyScenery.OnRidge(x, z, 10) then
			K.Tree(
				scenery,
				W(Vector3.new(x, 0, z)),
				{ Scale = rng:NextNumber(1.1, 1.6), Seed = rng:NextInteger(1, 999) }
			)
			placed += 1
		end
	end
	placed, tries = 0, 0
	while placed < 10 and tries < 400 do
		tries += 1
		local x, z = rng:NextNumber(-sx / 2 + 12, sx / 2 - 12), rng:NextNumber(-sz / 2 + 12, sz / 2 - 12)
		if not blocked(x, z, 6) and not LobbyScenery.OnRidge(x, z, 8) and not LobbyScenery.Taken(x, z, 4) then
			K.Rock(
				scenery,
				CFrame.new(W(Vector3.new(x, 0, z))) * CFrame.Angles(0, rng:NextNumber(0, 6), 0),
				{ Scale = rng:NextNumber(0.7, 1.2), Seed = rng:NextInteger(1, 999) }
			)
			placed += 1
		end
	end
	local flowers = {
		Color3.fromRGB(255, 120, 190),
		Color3.fromRGB(255, 230, 80),
		Color3.fromRGB(190, 120, 255),
		WHITE,
		Color3.fromRGB(255, 150, 70),
		Color3.fromRGB(110, 200, 255),
	}
	placed, tries = 0, 0
	while placed < 90 and tries < 900 do
		tries += 1
		local x, z = rng:NextNumber(-sx / 2 + 8, sx / 2 - 8), rng:NextNumber(-sz / 2 + 8, sz / 2 - 8)
		if not blocked(x, z, 2) and not LobbyScenery.OnRidge(x, z, 4) and not LobbyScenery.Taken(x, z, 2) then
			K.Deco(
				scenery,
				{
					Name = "Stem",
					Size = Vector3.new(0.6, 1.6, 0.6),
					CFrame = CFrame.new(W(Vector3.new(x, 0.8, z))),
					Color = Color3.fromRGB(60, 160, 60),
				}
			)
			K.Deco(
				scenery,
				{
					Name = "Bloom",
					Size = Vector3.new(1.6, 1.2, 1.6),
					CFrame = CFrame.new(W(Vector3.new(x, 2.2, z))),
					Color = flowers[rng:NextInteger(1, #flowers)],
				}
			)
			placed += 1
		end
	end
end

-- old plaza spawn off, "Spawn" SpawnPoint (HUD teleport panel) into the lobby
local function moveSpawns()
	local map = Workspace:FindFirstChild("Map")
	local plaza = map and map:FindFirstChild("Lobby")
	local old = plaza and plaza:FindFirstChild("LobbySpawn")
	if old and old:IsA("SpawnLocation") then
		old.Enabled = false
	end
	for _, inst in ipairs(CollectionService:GetTagged(Config.Tags.SpawnPoint)) do
		if
			inst:IsA("BasePart")
			and inst:IsDescendantOf(Workspace)
			and inst:GetAttribute("Name") == Config.SpawnPoints.Spawn
		then
			local at = W(L.SpawnAt) + Vector3.new(0, 1.5, 0)
			inst.CFrame = CFrame.lookAt(at, at + Vector3.new(0, 0, 40))
		end
	end
end

function LobbyBuilder.Build(): Model
	local t0 = os.clock()
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		local f = Instance.new("Folder")
		f.Name = "FlightCourses"
		f.Parent = Workspace
		root = f
	end
	local old = (root :: Instance):FindFirstChild("MainLobby")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "MainLobby"
	m:SetAttribute("Lobby", true)
	buildIsland(m)
	buildPaths(m)
	buildFountain(m)
	buildSpawn(m)
	for i, g in ipairs(L.Gates) do
		if g.Rebirths ~= nil then
			TierPortals.Build(
				m,
				i,
				g,
				{ gateCF = gateCF, sub = sub, gateSign = gateSign, crystalCluster = crystalCluster, cactus = cactus }
			)
		else
			buildTierGate(m, i, g)
		end
	end
	for _, g in ipairs(L.SideGates) do
		buildSideGate(m, g)
	end
	if not L.Bridges then
		buildMeadowGate(m) -- (soft launch: the Meadow bridge's disc replaces the oval gate)
	end
	LobbyBridges.Build(m, { W = W, sub = sub, barrier = barrier, emitter = emitter }) -- soft launch: the two bridges (nothing without Lobby.Bridges)
	LobbyScenery.Build(m, blocked) -- (Config.Flight.Lobby.Look): ridge, plaza, lamps, pond, rim, sky
	PortalLine.Build(m) -- the Portal Line (Config.Flight.PortalLine; nothing when it is off)
	buildScenery(m)
	m.Parent = root
	moveSpawns()
	local parts = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(string.format("[LobbyBuilder] MainLobby built: %d parts (%.1fs)", parts, os.clock() - t0))
	return m
end

return LobbyBuilder
