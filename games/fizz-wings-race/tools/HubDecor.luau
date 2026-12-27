--!strict
-- Life on the floor of every tier hub cave, on top of CaveBuilder's rock (no rebuild):
-- World 1 (crystal cave) glowing mushroom clusters, World 2 (sandstone + oasis) palm trees round the
-- oasis and dry bushes, World 3 (toy room) giant crayons, block stacks and balls. Kept off the lake,
-- the air vents, the warp pads and the paths under the floating start islands' launch lines. Numbers:
-- Config.Flight.Caves.HubDecor.
--   HubDecor.Build(worldId?) -> parts     (Edit; every world when worldId is nil). Safe to re-run: replaces the hub's "HubDecor".
-- Also upgrades the old thin-stick crystals of the hub and its levels to chunky clusters (CaveBuilder.UpgradeCrystals).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local HD: any = F.Caves.HubDecor

local HubDecor = {}

local function sub(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- the floor under (x, z): a ray down onto the hub's rock (Studio), else the hub's flat FloorY (simulator)
local function floorAt(hub: Instance, world: any, x: number, z: number): number?
	local rock = hub:FindFirstChild("Rock")
	local ok, result = pcall(function()
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { rock or hub }
		return Workspace:Raycast(Vector3.new(x, world.FloorY + 30, z), Vector3.new(0, -60, 0), params)
	end)
	if ok and result then
		local y = (result :: RaycastResult).Position.Y
		if math.abs(y - world.FloorY) > 8 then
			return nil -- a rock bump or the wall: skip this spot
		end
		return y
	end
	return world.FloorY
end

-- is (x, z) a good spot: inside the floor ellipse, off the lake / vents / warp pads / launch lines
local function freeSpot(world: any, x: number, z: number, margin: number): boolean
	local c: Vector3 = world.Center
	local hx, hz = world.Half.X * HD.FloorFraction, world.Half.Z * HD.FloorFraction
	if ((x - c.X) / hx) ^ 2 + ((z - c.Z) / hz) ^ 2 > 1 then
		return false
	end
	if math.abs(x - c.X) < (HD.AisleHalfWidth or 0) + margin then
		return false -- the middle strip stays open
	end
	local lake = world.Lake
	if lake and (Vector2.new(x - lake.X, z - lake.Z)).Magnitude < lake.R + margin + 4 then
		return false
	end
	for _, v in ipairs(world.Vents or {}) do
		if (Vector2.new(x - v[1], z - v[2])).Magnitude < v[3] + margin + 4 then
			return false
		end
	end
	for _, pad in ipairs({ world.UpPad, world.HallPad }) do
		if pad and (Vector2.new(x - pad.Position.X, z - pad.Position.Z)).Magnitude < pad.Size + margin + 6 then
			return false
		end
	end
	return true
end

-- World 1: glowing mushrooms (studded caps, neon gills underneath, white spots)
local function mushroom(
	parent: Instance,
	base: Vector3,
	s: number,
	cap: Color3,
	glow: Color3,
	rng: Random,
	light: boolean
)
	local stemH = 3.5 * s
	K.Part(
		parent,
		{
			Name = "MushStem",
			Size = Vector3.new(1.8, stemH, 1.8) * Vector3.new(s, 1, s),
			CFrame = CFrame.new(base + Vector3.new(0, stemH / 2, 0))
				* CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(rng:NextNumber(-6, 6))),
			Color = HD.Stem,
		}
	)
	local capCF = CFrame.new(base + Vector3.new(0, stemH + 1.1 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
	K.RoundBox(parent, capCF, Vector3.new(7, 2.2, 7) * s, cap, 0.9 * s, "MushCap")
	local gills = K.Deco(
		parent,
		{
			Name = "MushGlow",
			Size = Vector3.new(5.4 * s, 0.4, 5.4 * s),
			CFrame = capCF * CFrame.new(0, -1.2 * s, 0),
			Color = glow,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	for k = 1, 3 do
		local a = k * 2.1 + rng:NextNumber(-0.4, 0.4)
		K.Deco(
			parent,
			{
				Name = "MushSpot",
				Size = Vector3.new(1, 0.4, 1) * s,
				CFrame = capCF * CFrame.new(math.cos(a) * 1.8 * s, 1.15 * s, math.sin(a) * 1.8 * s),
				Color = Color3.new(1, 1, 1),
			}
		)
	end
	if light then
		local l = Instance.new("PointLight")
		l.Color = glow
		l.Brightness = HD.Light.Brightness
		l.Range = HD.Light.Range
		l.Shadows = false
		l.Parent = gills
	end
end

local function buildMushrooms(m: Model, hub: Instance, world: any, spec: any, rng: Random)
	local lights = 0
	local placed, tries = 0, 0
	while placed < spec.Count and tries < 400 do
		tries += 1
		local c: Vector3 = world.Center
		local x = c.X + rng:NextNumber(-world.Half.X, world.Half.X)
		local z = c.Z + rng:NextNumber(-world.Half.Z, world.Half.Z)
		if freeSpot(world, x, z, 8) then
			local y = floorAt(hub, world, x, z)
			if y then
				local cap = spec.Caps[rng:NextInteger(1, #spec.Caps)]
				local n = rng:NextInteger(2, 4)
				for k = 1, n do
					local s = if k == 1 then rng:NextNumber(1.3, 1.9) else rng:NextNumber(0.6, 1.1)
					local off = if k == 1
						then Vector3.zero
						else Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6))
					mushroom(m, Vector3.new(x, y, z) + off, s, cap, spec.Glow, rng, k == 1 and lights < spec.Lights)
					if k == 1 and lights < spec.Lights then
						lights += 1
					end
				end
				placed += 1
			end
		end
	end
end

-- World 2: palms round the oasis, dry bushes
local function palm(parent: Instance, base: Vector3, s: number, rng: Random)
	local trunk, trunkB = HD.PalmTrunk, K.Shade(HD.PalmTrunk, -0.12)
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * 0.9
	local p = base
	for k = 1, 6 do
		local h = 3.2 * s
		K.Part(
			parent,
			{
				Name = "PalmTrunk",
				Size = Vector3.new(2.2 * s, h, 2.2 * s),
				CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)),
				Color = if k % 2 == 0 then trunk else trunkB,
			}
		)
		p += Vector3.new(0, h, 0) + lean * (k * 0.25)
	end
	local top = p
	K.Part(
		parent,
		{
			Name = "PalmCrown",
			Size = Vector3.new(3, 2, 3) * s,
			CFrame = CFrame.new(top + Vector3.new(0, s, 0)),
			Color = HD.PalmLeaf,
		}
	)
	for k = 0, 5 do
		local a = k * math.pi / 3 + rng:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local leafCF = CFrame.lookAt(top + Vector3.new(0, 1.4 * s, 0), top + Vector3.new(0, 1.4 * s, 0) + dir)
			* CFrame.Angles(math.rad(-18), 0, 0)
		K.Deco(
			parent,
			{
				Name = "PalmLeaf",
				Size = Vector3.new(2.6 * s, 0.6 * s, 7 * s),
				CFrame = leafCF * CFrame.new(0, 0, -3.5 * s),
				Color = if k % 2 == 0 then HD.PalmLeaf else K.Shade(HD.PalmLeaf, -0.1),
			}
		)
		K.Deco(
			parent,
			{
				Name = "PalmLeaf",
				Size = Vector3.new(2 * s, 0.6 * s, 3 * s),
				CFrame = leafCF * CFrame.new(0, -1.2 * s, -7.5 * s) * CFrame.Angles(math.rad(-25), 0, 0),
				Color = HD.PalmLeaf,
			}
		)
	end
	for k = 1, 3 do
		K.Deco(
			parent,
			{
				Name = "Coconut",
				Size = Vector3.new(1.2, 1.2, 1.2) * s,
				CFrame = CFrame.new(top + Vector3.new(math.cos(k * 2) * 1.2 * s, -0.2, math.sin(k * 2) * 1.2 * s)),
				Color = Color3.fromRGB(110, 72, 40),
			}
		)
	end
end

local function buildPalms(m: Model, hub: Instance, world: any, spec: any, rng: Random)
	local lake = world.Lake
	-- palms on a ring round the oasis
	for k = 1, spec.Count do
		local a = (k / spec.Count) * 2 * math.pi + rng:NextNumber(-0.25, 0.25)
		local r = (if lake then lake.R else 30) + rng:NextNumber(5, 12)
		local x = (if lake then lake.X else world.Center.X) + math.cos(a) * r
		local z = (if lake then lake.Z else world.Center.Z) + math.sin(a) * r
		local okVents = true
		for _, v in ipairs(world.Vents or {}) do
			if (Vector2.new(x - v[1], z - v[2])).Magnitude < v[3] + 6 then
				okVents = false
			end
		end
		if okVents then
			local y = floorAt(hub, world, x, z)
			if y then
				palm(m, Vector3.new(x, y, z), rng:NextNumber(0.9, 1.3), rng)
			end
		end
	end
	-- dry bushes scattered
	local placed, tries = 0, 0
	while placed < spec.Bushes and tries < 300 do
		tries += 1
		local x = world.Center.X + rng:NextNumber(-world.Half.X, world.Half.X)
		local z = world.Center.Z + rng:NextNumber(-world.Half.Z, world.Half.Z)
		if freeSpot(world, x, z, 4) then
			local y = floorAt(hub, world, x, z)
			if y then
				K.RoundBox(
					m,
					CFrame.new(x, y + 1.6, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
					Vector3.new(5, 3.2, 4),
					HD.DryBush,
					0.6,
					"DryBush"
				)
				placed += 1
			end
		end
	end
end

-- World 3: giant crayons, block stacks, balls
local function crayon(parent: Instance, base: Vector3, color: Color3, rng: Random, k: number)
	local len = rng:NextNumber(14, 20) * k
	local cf = CFrame.new(base)
		* CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		* CFrame.Angles(math.rad(rng:NextNumber(55, 80)), 0, 0)
	K.Part(
		parent,
		{
			Name = "Crayon",
			Size = Vector3.new(3, len, 3) * Vector3.new(k, 1, k),
			CFrame = cf * CFrame.new(0, len / 2, 0),
			Color = color,
		}
	)
	K.Part(
		parent,
		{
			Name = "CrayonWrap",
			Size = Vector3.new(3.3 * k, len * 0.55, 3.3 * k),
			CFrame = cf * CFrame.new(0, len * 0.45, 0),
			Color = K.Shade(color, 0.45),
		}
	)
	K.Part(
		parent,
		{ Name = "CrayonTip", Size = Vector3.new(2, 2, 2) * k, CFrame = cf * CFrame.new(0, len + k, 0), Color = color }
	)
	K.Part(
		parent,
		{
			Name = "CrayonTip",
			Size = Vector3.new(1, 1.2, 1) * k,
			CFrame = cf * CFrame.new(0, len + 2.6 * k, 0),
			Color = color,
		}
	)
end

local function buildToys(m: Model, hub: Instance, world: any, spec: any, rng: Random)
	local sc = spec.Scale or 1 -- (bigger toys read as a giant's room from the start islands)
	local placed, tries = 0, 0
	while placed < spec.Count and tries < 400 do
		tries += 1
		local x = world.Center.X + rng:NextNumber(-world.Half.X, world.Half.X)
		local z = world.Center.Z + rng:NextNumber(-world.Half.Z, world.Half.Z)
		if freeSpot(world, x, z, 10 * sc) then
			local y = floorAt(hub, world, x, z)
			if y then
				local kind = placed % 3
				local base = Vector3.new(x, y, z)
				if kind == 0 then
					crayon(m, base, spec.Colors[rng:NextInteger(1, #spec.Colors)], rng, sc)
				elseif kind == 1 then
					local h = 0
					for k = 1, rng:NextInteger(2, 4) do
						local size = rng:NextNumber(5, 8) * sc
						K.Part(
							m,
							{
								Name = "ToyBlock",
								Size = Vector3.new(size, size, size),
								CFrame = CFrame.new(
									base
										+ Vector3.new(
											rng:NextNumber(-0.8, 0.8),
											h + size / 2,
											rng:NextNumber(-0.8, 0.8)
										)
								) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
								Color = spec.Colors[((k + placed) % #spec.Colors) + 1],
							}
						)
						h += size
					end
				else
					local d = rng:NextNumber(7, 11) * sc
					local ball = Instance.new("Part")
					ball.Name = "ToyBall"
					ball.Shape = Enum.PartType.Ball
					ball.Anchored = true
					ball.Size = Vector3.new(d, d, d)
					ball.CFrame = CFrame.new(base + Vector3.new(0, d / 2, 0))
					ball.Color = spec.Colors[rng:NextInteger(1, #spec.Colors)]
					ball.Material = Enum.Material.SmoothPlastic
					ball.Parent = m
					local stripe = Instance.new("Part")
					stripe.Name = "ToyBallStripe"
					stripe.Shape = Enum.PartType.Cylinder
					stripe.Anchored = true
					stripe.CanCollide = false
					stripe.Size = Vector3.new(d * 0.22, d * 1.01, d * 1.01)
					stripe.CFrame = ball.CFrame * CFrame.Angles(0, rng:NextNumber(0, 3), math.rad(70))
					stripe.Color = Color3.new(1, 1, 1)
					stripe.Material = Enum.Material.SmoothPlastic
					stripe.Parent = m
				end
				placed += 1
			end
		end
	end
end

-- API
function HubDecor.BuildWorld(worldId: string): number
	local world = F.Worlds[worldId]
	local root = Workspace:FindFirstChild("FlightCourses")
	local hub = root and root:FindFirstChild(worldId)
	local spec = HD and HD[worldId]
	if not (world and hub and spec) then
		return 0
	end
	local old = hub:FindFirstChild("HubDecor")
	if old then
		old:Destroy()
	end
	local m = sub(hub, "HubDecor")
	local rng = Random.new(HD.Seed + #worldId * 31 + string.byte(worldId, 2))
	if spec.Kind == "Mushrooms" then
		buildMushrooms(m, hub, world, spec, rng)
	elseif spec.Kind == "Palms" then
		buildPalms(m, hub, world, spec, rng)
	elseif spec.Kind == "Toys" then
		buildToys(m, hub, world, spec, rng)
	end
	local parts = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return parts
end

function HubDecor.Build(worldId: string?): string
	local out = {}
	local CaveBuilder = require(script.Parent.CaveBuilder)
	local root = Workspace:FindFirstChild("FlightCourses")
	for id, world in pairs(F.Worlds) do
		if worldId == nil or worldId == id then
			local n = HubDecor.BuildWorld(id)
			table.insert(out, `{id}: {n} decor parts`)
			-- old thin crystals -> clusters, in the hub and in its levels
			if root then
				for _, name in ipairs({ id, table.unpack(world.Levels or {}) }) do
					local model = root:FindFirstChild(name)
					if model then
						local groups, removed, added = CaveBuilder.UpgradeCrystals(model)
						if groups > 0 then
							table.insert(out, `  {name}: {groups} crystal clusters ({removed} sticks -> {added} parts)`)
						end
					end
				end
			end
		end
	end
	local text = table.concat(out, "\n")
	print("[HubDecor]\n" .. text)
	return text
end

return HubDecor
