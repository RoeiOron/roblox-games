--!strict
-- Launch-lane props (Fuel1): Lego trees, bushes, houses, towers, lamps, palms, pines, snowmen, clouds and balloons standing IN the
-- flight corridor of the farm lane (the old +1 Fat launch lane, Config.Map.LaneOrigins). A launch flies a fixed arc, so
-- LaneFxController (client) works out which props the arc passes through and breaks them into flying bricks. Everything here is
-- decoration: anchored, no collision, not queryable, no shadows. Each prop is a Model tagged Config.Tags.LaneProp.
-- Run (Command Bar, Edit):  require(script.Parent.LaneProps).Build()      (MapBuilder.Build() calls it too)
-- Safe to re-run (replaces Workspace.Map.Generated.<Config.LaneProps.Folder>). Numbers: Config.LaneProps.
-- A prop faces -Z (toward the pads): doors and windows are on its -Z side.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local LP: any = Config.LaneProps
local MAP: any = Config.Map
local P = K.Palette

local LaneProps = {}

type Ctx = { rng: Random, zone: any, height: number? }

local WHITE = Color3.fromRGB(255, 255, 255)
local SNOW = Color3.fromRGB(244, 248, 255)
local GLASS = Color3.fromRGB(150, 215, 255)
local DARK = Color3.fromRGB(35, 35, 45)
local ORANGE = Color3.fromRGB(255, 140, 30)
local RED = Color3.fromRGB(235, 60, 60)
local BRICK = Color3.fromRGB(205, 90, 75)
local LAMP = Color3.fromRGB(255, 240, 160)
local BALLOONS = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 230, 90),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(190, 110, 255),
	Color3.fromRGB(110, 220, 110),
}

local function pick(rng: Random, list: { any }): any
	return list[rng:NextInteger(1, #list)]
end

local function newModel(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function box(m: Instance, name: string, cf: CFrame, size: Vector3, color: Color3, material: Enum.Material?): Part
	local props: { [string]: any } = { Name = name, Size = size, CFrame = cf, Color = color }
	if material then
		props.Material = material
	end
	return K.Deco(m, props)
end

-- Kinds. (parent, cf = ground-level centre of the prop, ctx) -> Model
local function tree(parent: Instance, cf: CFrame, c: Ctx): Model
	local s = c.rng:NextNumber(1.0, 1.5)
	return K.Tree(
		parent,
		cf * CFrame.Angles(0, c.rng:NextNumber(0, 6.28), 0),
		{ Scale = s, Leaf = pick(c.rng, c.zone.Leaf), Seed = c.rng:NextInteger(1, 9999) }
	)
end

local function bush(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Bush")
	local s = c.rng:NextNumber(0.9, 1.4)
	local leaf: Color3 = pick(c.rng, c.zone.Leaf)
	K.RoundBox(m, cf * CFrame.new(0, 2.5 * s, 0), Vector3.new(9, 5, 8) * s, leaf, s * 0.8, "Leaves")
	box(m, "Leaves", cf * CFrame.new(-1.5 * s, 6 * s, 0.5 * s), Vector3.new(5, 3, 5) * s, K.Shade(leaf, 0.08))
	local berry: Color3 = pick(c.rng, { P.Gold, Color3.fromRGB(255, 90, 120), Color3.fromRGB(190, 110, 255) })
	box(m, "Berry", cf * CFrame.new(2 * s, 5.2 * s, -2.8 * s), Vector3.new(1.2, 1.2, 1.2) * s, berry)
	box(m, "Berry", cf * CFrame.new(-2.5 * s, 4.4 * s, -3.6 * s), Vector3.new(1.2, 1.2, 1.2) * s, berry)
	return m
end

local function house(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "House")
	local rng = c.rng
	local w, d, h = rng:NextInteger(14, 19), rng:NextInteger(12, 16), rng:NextInteger(9, 13)
	local wall: Color3 = pick(rng, c.zone.Wall)
	local roof: Color3 = pick(rng, c.zone.Roof)
	box(m, "Walls", cf * CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), wall)
	-- stepped roof (the ridge runs along Z): every layer is 4 studs narrower
	local layers = math.max(2, math.floor(w / 4) - 1)
	for i = 0, layers - 1 do
		box(m, "Roof", cf * CFrame.new(0, h + 1 + i * 2, 0), Vector3.new(w + 2 - i * 4, 2, d + 2), roof)
	end
	local front = -d / 2 - 0.2
	box(m, "Door", cf * CFrame.new(0, 3, front), Vector3.new(3.4, 6, 0.6), K.Shade(roof, -0.15))
	for _, side in ipairs({ -1, 1 }) do
		box(m, "Window", cf * CFrame.new(side * w * 0.3, h * 0.62, front), Vector3.new(3.4, 3.4, 0.6), GLASS)
	end
	box(m, "Chimney", cf * CFrame.new(w * 0.25, h + 4, d * 0.2), Vector3.new(2.4, 5, 2.4), BRICK)
	return m
end

local function tower(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Tower")
	local rng = c.rng
	local h = c.height or rng:NextInteger(40, 70)
	local w = math.clamp(math.floor(h * 0.22), 12, 26)
	local d = w - rng:NextInteger(0, 3)
	local wall: Color3 = pick(rng, c.zone.Wall)
	box(m, "Body", cf * CFrame.new(0, h / 2, 0), Vector3.new(w, h, d), wall)
	-- window bands wrap all four faces (one slightly bigger slab per floor group)
	local step = math.max(9, h / 12)
	local y = 7
	while y < h - 4 do
		box(m, "Windows", cf * CFrame.new(0, y, 0), Vector3.new(w + 0.8, 2.6, d + 0.8), GLASS)
		y += step
	end
	box(m, "Door", cf * CFrame.new(0, 3, -d / 2 - 0.2), Vector3.new(4.4, 6, 0.6), DARK)
	box(m, "Cap", cf * CFrame.new(0, h + 1, 0), Vector3.new(w + 2, 2, d + 2), K.Shade(wall, -0.2))
	box(m, "Crown", cf * CFrame.new(0, h + 3.5, 0), Vector3.new(w * 0.5, 3, d * 0.5), K.Shade(wall, -0.1))
	box(m, "Antenna", cf * CFrame.new(0, h + 9, 0), Vector3.new(0.8, 10, 0.8), P.Iron)
	return m
end

local function lamp(parent: Instance, cf: CFrame, _c: Ctx): Model
	local m = newModel(parent, "Lamp")
	box(m, "Base", cf * CFrame.new(0, 0.75, 0), Vector3.new(3, 1.5, 3), P.Iron)
	box(m, "Pole", cf * CFrame.new(0, 8, 0), Vector3.new(1.2, 14, 1.2), P.Iron)
	box(m, "Arm", cf * CFrame.new(0, 15.2, -1.5), Vector3.new(1, 1, 4), P.Iron)
	box(m, "Bulb", cf * CFrame.new(0, 14.4, -3.2), Vector3.new(2.6, 1.6, 2.6), LAMP, Enum.Material.Neon)
	return m
end

local function pine(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Pine")
	local s = c.rng:NextNumber(1.0, 1.5)
	local leaf: Color3 = pick(c.rng, c.zone.Leaf)
	box(m, "Trunk", cf * CFrame.new(0, 3 * s, 0), Vector3.new(2.6, 6, 2.6) * s, P.Trunk)
	local tiers = { { 16, 5.5 }, { 12.5, 5.5 }, { 9, 5.5 }, { 5.5, 5 } }
	local y = 5 * s
	for i, t in ipairs(tiers) do
		local size = Vector3.new(t[1], t[2], t[1]) * s
		K.RoundBox(
			m,
			cf * CFrame.new(0, y + size.Y / 2, 0),
			size,
			if i % 2 == 0 then K.Shade(leaf, 0.06) else leaf,
			s,
			"Needles"
		)
		box(m, "Snow", cf * CFrame.new(0, y + size.Y + 0.2 * s, 0), Vector3.new(t[1] * 0.7, 1.2, t[1] * 0.7) * s, SNOW)
		y += size.Y - 1.5 * s
	end
	return m
end

local function palm(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Palm")
	local rng = c.rng
	local s = rng:NextNumber(1.0, 1.4)
	local lean = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))
	lean = (if lean.Magnitude > 0.1 then lean.Unit else Vector3.xAxis) * 1.4 * s
	for i = 0, 4 do
		box(
			m,
			"Trunk",
			cf * CFrame.new(lean * i + Vector3.new(0, (i + 0.5) * 4.2 * s, 0)),
			Vector3.new(2.4, 4.4, 2.4) * s,
			if i % 2 == 0 then P.Trunk else P.TrunkDark
		)
	end
	local top = cf * CFrame.new(lean * 5 + Vector3.new(0, 5 * 4.2 * s, 0))
	local leaf: Color3 = pick(rng, c.zone.Leaf)
	for k = 0, 5 do
		local frond = top
			* CFrame.Angles(0, k / 6 * 2 * math.pi + rng:NextNumber(-0.2, 0.2), 0)
			* CFrame.new(5 * s, -0.5 * s, 0)
			* CFrame.Angles(0, 0, -math.rad(22))
		box(m, "Frond", frond, Vector3.new(11, 0.9, 3.4) * s, if k % 2 == 0 then leaf else K.Shade(leaf, -0.08))
	end
	box(m, "Coconut", top * CFrame.new(1 * s, -1.4 * s, 0.8 * s), Vector3.new(1.8, 1.8, 1.8) * s, P.TrunkDark)
	box(m, "Coconut", top * CFrame.new(-1 * s, -1.4 * s, -0.8 * s), Vector3.new(1.8, 1.8, 1.8) * s, P.TrunkDark)
	return m
end

local function snowman(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Snowman")
	local s = c.rng:NextNumber(1.0, 1.4)
	box(m, "Ball", cf * CFrame.new(0, 3.5 * s, 0), Vector3.new(8, 7, 8) * s, SNOW)
	box(m, "Ball", cf * CFrame.new(0, 9 * s, 0), Vector3.new(6, 6, 6) * s, SNOW)
	box(m, "Head", cf * CFrame.new(0, 14 * s, 0), Vector3.new(4.6, 4.6, 4.6) * s, SNOW)
	box(m, "Scarf", cf * CFrame.new(0, 11.6 * s, 0), Vector3.new(6.4, 1.4, 6.4) * s, RED)
	box(m, "Brim", cf * CFrame.new(0, 16.4 * s, 0), Vector3.new(6, 0.8, 6) * s, DARK)
	box(m, "Hat", cf * CFrame.new(0, 18 * s, 0), Vector3.new(4, 2.6, 4) * s, DARK)
	box(m, "Nose", cf * CFrame.new(0, 14 * s, -3 * s), Vector3.new(0.9, 0.9, 2.4) * s, ORANGE)
	return m
end

local function cloud(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Cloud")
	local s = c.rng:NextNumber(1.0, 1.8)
	box(m, "Puff", cf, Vector3.new(26, 7, 15) * s, WHITE)
	box(m, "Puff", cf * CFrame.new(-3 * s, 5 * s, 0), Vector3.new(15, 6, 11) * s, WHITE)
	box(m, "Puff", cf * CFrame.new(9 * s, 4 * s, 1 * s), Vector3.new(11, 5, 9) * s, K.Shade(WHITE, -0.04))
	box(m, "Puff", cf * CFrame.new(-11 * s, 2 * s, -1 * s), Vector3.new(10, 5, 10) * s, K.Shade(WHITE, -0.04))
	return m
end

local function balloon(parent: Instance, cf: CFrame, c: Ctx): Model
	local m = newModel(parent, "Balloon")
	local s = c.rng:NextNumber(0.9, 1.3)
	local color: Color3 = pick(c.rng, BALLOONS)
	K.RoundBox(m, cf, Vector3.new(11, 13, 11) * s, color, 1.5 * s, "Envelope")
	box(m, "Stripe", cf, Vector3.new(11.2, 2, 11.2) * s, WHITE)
	box(m, "Basket", cf * CFrame.new(0, -10.5 * s, 0), Vector3.new(3.4, 2.6, 3.4) * s, P.Wood)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			box(
				m,
				"Rope",
				cf * CFrame.new(sx * 1.3 * s, -6.2 * s, sz * 1.3 * s),
				Vector3.new(0.4, 5.4, 0.4) * s,
				P.WoodDark
			)
		end
	end
	return m
end

local BUILD: { [string]: (Instance, CFrame, Ctx) -> Model } = {
	Tree = tree,
	Bush = bush,
	House = house,
	Tower = tower,
	Lamp = lamp,
	Pine = pine,
	Palm = palm,
	Snowman = snowman,
	Cloud = cloud,
	Balloon = balloon,
}

local FLYING: { [string]: boolean } = { Cloud = true, Balloon = true }

-- Layout
-- decoration only: nothing collides, nothing is hit by a raycast, no shadows
local function flatten(m: Instance)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
end

local function place(parent: Instance, kind: string, cf: CFrame, ctx: Ctx, zoneIndex: number): Model?
	local fn = BUILD[kind]
	if not fn then
		warn(`[LaneProps] unknown kind "{kind}" (zone {zoneIndex})`)
		return nil
	end
	local m = fn(parent, cf, ctx)
	m.Name = kind
	m:SetAttribute("Kind", kind)
	m:SetAttribute("Zone", zoneIndex)
	flatten(m)
	CollectionService:AddTag(m, Config.Tags.LaneProp)
	return m
end

function LaneProps.Build(): Folder?
	local map = Workspace:FindFirstChild("Map")
	local generated = map and map:FindFirstChild("Generated")
	if not generated then
		warn("[LaneProps] Workspace.Map.Generated not found: run MapBuilder.Build() first")
		return nil
	end
	local old = generated:FindFirstChild(LP.Folder)
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = LP.Folder
	local rng = Random.new(LP.Seed)
	local zoneLength: number = Config.Launch.ZoneLength
	local cellW = 2 * LP.HalfWidth / LP.PerRow
	local props = 0

	for worldId, origin in pairs(MAP.LaneOrigins) do
		local world = Config.Worlds[worldId]
		if not (world and world.Built) then
			continue
		end
		local laneFolder = Instance.new("Folder")
		laneFolder.Name = "Lane" .. worldId
		laneFolder.Parent = root
		for zi, _zone in ipairs(world.Zones) do
			local zcfg = LP.Zones[zi]
			if not zcfg then
				continue
			end
			local zoneFolder = Instance.new("Folder")
			zoneFolder.Name = "Zone" .. zi
			zoneFolder.Parent = laneFolder
			local z0: number = origin.Z + (zi - 1) * zoneLength
			local row = LP.FirstRow
			while row < zoneLength - 6 do
				-- one landmark tower in an outer cell of this row?
				local tallCell = 0
				if zcfg.Tall and rng:NextNumber() < zcfg.Tall.Chance then
					local outer = {}
					for ci = 1, LP.PerRow do
						if math.abs(-LP.HalfWidth + (ci - 0.5) * cellW) >= LP.CenterClear then
							table.insert(outer, ci)
						end
					end
					tallCell = outer[rng:NextInteger(1, #outer)]
				end
				for ci = 1, LP.PerRow do
					local cx = -LP.HalfWidth + (ci - 0.5) * cellW
					local x = origin.X + cx + rng:NextNumber(-LP.Jitter, LP.Jitter) * cellW
					local z = z0 + row + rng:NextNumber(-0.25, 0.25) * LP.RowSpacing
					local kind: string = pick(rng, zcfg.Kinds)
					local ctx: Ctx = { rng = rng, zone = zcfg, height = nil }
					if ci == tallCell then
						kind = "Tower"
						ctx.height = rng:NextInteger(zcfg.Tall.Min, zcfg.Tall.Max)
					elseif kind == "Tower" and math.abs(cx) < LP.CenterClear then
						ctx.height = rng:NextInteger(24, LP.CenterTall) -- the middle stays low: the zone signs hang there
					end
					local y: number = MAP.GroundY
					if FLYING[kind] then
						local float = zcfg.Float or { Min = 30, Max = 120 }
						y += rng:NextNumber(float.Min, float.Max)
					end
					if place(zoneFolder, kind, CFrame.new(x, y, z), ctx, zi) then
						props += 1
					end
				end
				row += LP.RowSpacing
			end
		end
	end

	root.Parent = generated
	local parts = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	print(`[LaneProps] {props} props, {parts} parts`)
	if parts > LP.MaxParts then
		warn(
			`[LaneProps] {parts} parts is more than Config.LaneProps.MaxParts ({LP.MaxParts}): thin the rows for phones`
		)
	end
	return root
end

return LaneProps
