--!strict
-- F1: builds flight courses from Config.Flight.Courses into Workspace.FlightCourses.<CourseId>, in the
-- LegoKit style, plus the plaza teleporter pad that takes you to the course start. Run from the
-- Command Bar in Edit mode, then save: require(script.Parent.CourseBuilder).Build Safe to re-run
-- (deletes and rebuilds the course folder). Nothing here touches Workspace.Map (MapBuilder).
--
-- Course-local coordinates (R, Y, D): R = right of the course axis, Y = world height, D = distance along the course.
--   world CFrame = Course.Origin * CFrame.new(R, Y, -D)   (looks down the course)
-- What FlightService / FlightController read from the built course:
--   Start.Pad      Part tagged Config.Tags.FlightPad, attributes FlightCourse, PadIndex, WorldId
--   Teleporter     invisible Part tagged Config.Flight.TeleportTag, attribute FlightCourse
--   Rings.Ring_i / BoostRings.Boost_i   visuals only (CanQuery false); positions come from Config
--   House          brick Model, attributes FlightBreakable = true, BreakSlow
--   Water          Part, attribute FlightWater = true
-- Everything else is solid lego (spherecast hits it).
--
-- Tunnel levels are built by BuildTunnel(id): a voxel tube of Tube.Staves blocks per ring, one ring
-- every Tunnels.Step studs along Shared.FlightPath, themed per section (Tunnels.Themes: clean "Tube"
-- with a neon floor stripe + window rows, or a rough biome "Cave" with decorations), a neon band where
-- a section starts, obstacles (Bar / VBar / Half / Break), rings, checkpoint + finish bands, a finish
-- room and lego support pillars. All tunnel parts have CastShadow = false so the inside stays sunlit.
-- BuildTunnelLobby builds the cliff, the hall with the 10 doors (pads, lock fences, signs), the ground
-- under the tubes and the plaza teleporter.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local K = require(ServerStorage.StyleKit.LegoKit)

local F = Config.Flight
local T = F.Tunnels
local P = K.Palette

local CourseBuilder = {}

local function UiFill(text: string, values: { [string]: string }): string
	return (string.gsub(text, "{(%w+)}", function(k)
		return values[k] or ("{" .. k .. "}")
	end))
end

local GOLD = Color3.fromRGB(255, 205, 50)
local BOOST = Color3.fromRGB(70, 170, 255)
local CHECK = Color3.fromRGB(90, 230, 110)
local PAD = Color3.fromRGB(255, 140, 30)
local SLALOM = { Color3.fromRGB(245, 72, 72), Color3.fromRGB(255, 246, 225) }
local HOUSE_WALL = { Color3.fromRGB(255, 236, 205), Color3.fromRGB(240, 214, 180) }
local HOUSE_ROOF = Color3.fromRGB(220, 70, 60)
local WATER = Color3.fromRGB(70, 170, 240)

local function folder(parent: Instance, name: string): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Square lego ring: 4 bars around an opening of 2 * radius (visual only)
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
	-- small corner studs so the square reads rounder (pixel-rounded corners)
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
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	m.Parent = parent
	return m
end

local function groundY(course: any, d: number): number
	local y = -1000
	for _, g in ipairs(course.Ground) do
		if d >= g.From and d <= g.To then
			y = math.max(y, g.Y)
		end
	end
	for _, b in ipairs(course.Blocks) do
		if d >= b.From and d <= b.To then
			y = math.max(y, b.Top)
		end
	end
	return y
end

local function house(parent: Instance, cf: CFrame, size: Vector3, roof: number): Model
	local m = Instance.new("Model")
	m.Name = "House"
	local w, h, d = size.X, size.Y, size.Z
	local t = 2
	-- walls: two tones in horizontal bands of 4 (lego courses)
	local bands = math.max(1, math.floor(h / 4))
	local bh = h / bands
	for i = 0, bands - 1 do
		local c = HOUSE_WALL[(i % 2) + 1]
		local y = bh * (i + 0.5)
		K.Part(
			m,
			{ Name = "Wall", Size = Vector3.new(w, bh, t), CFrame = cf * CFrame.new(0, y, d / 2 - t / 2), Color = c }
		)
		K.Part(
			m,
			{ Name = "Wall", Size = Vector3.new(w, bh, t), CFrame = cf * CFrame.new(0, y, -d / 2 + t / 2), Color = c }
		)
		K.Part(
			m,
			{
				Name = "Wall",
				Size = Vector3.new(t, bh, d - 2 * t),
				CFrame = cf * CFrame.new(w / 2 - t / 2, y, 0),
				Color = c,
			}
		)
		K.Part(
			m,
			{
				Name = "Wall",
				Size = Vector3.new(t, bh, d - 2 * t),
				CFrame = cf * CFrame.new(-w / 2 + t / 2, y, 0),
				Color = c,
			}
		)
	end
	-- windows and a door on the side facing the player (dark blocks set into the wall)
	for s = -1, 1, 2 do
		K.Part(
			m,
			{
				Name = "Window",
				Size = Vector3.new(6, 6, t + 0.2),
				CFrame = cf * CFrame.new(s * 8, h * 0.62, d / 2 - t / 2),
				Color = Color3.fromRGB(110, 190, 240),
			}
		)
	end
	K.Part(
		m,
		{
			Name = "Door",
			Size = Vector3.new(6, 10, t + 0.2),
			CFrame = cf * CFrame.new(0, 5, d / 2 - t / 2),
			Color = P.WoodDark,
		}
	)
	-- stepped roof
	local steps = 3
	for i = 0, steps - 1 do
		local shrink = i * (w / (steps * 2.4))
		K.Part(m, {
			Name = "Roof",
			Size = Vector3.new(w + 4 - shrink * 2, roof / steps, d + 4 - shrink * 2),
			CFrame = cf * CFrame.new(0, h + roof / steps * (i + 0.5), 0),
			Color = if i % 2 == 0 then HOUSE_ROOF else K.Shade(HOUSE_ROOF, -0.12),
		})
	end
	K.Part(
		m,
		{
			Name = "Chimney",
			Size = Vector3.new(4, 6, 4),
			CFrame = cf * CFrame.new(w / 4, h + roof + 1, 0),
			Color = P.StoneB,
		}
	)
	return m
end

function CourseBuilder.BuildCourse(courseId: string): Model
	local course = F.Courses[courseId]
	assert(course, `No Config.Flight.Courses.{courseId}`)
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	local old = root:FindFirstChild(courseId)
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = courseId
	model:SetAttribute("FlightCourse", courseId)

	local O: CFrame = course.Origin
	local function CF(r: number, y: number, d: number): CFrame
		return O * CFrame.new(r, y, -d)
	end
	local function Pt(r: number, y: number, d: number): Vector3
		return CF(r, y, d).Position
	end
	local half = course.HalfWidth

	-- ground: big checker tiles
	local ground = Instance.new("Model")
	ground.Name = "Ground"
	for _, g in ipairs(course.Ground) do
		K.Floor(ground, CF(0, g.Y, (g.From + g.To) / 2), Vector2.new(half * 2, g.To - g.From), {
			ColorA = g.Colors[1],
			ColorB = g.Colors[2],
			Tile = g.Tile,
			Thick = 4,
		})
	end
	-- plateaus / cliffs: checker blocks with a cap and drips facing the player
	for i, b in ipairs(course.Blocks) do
		local mid = (b.From + b.To) / 2
		local block = K.Wall(ground, Pt(-half, b.Bottom, mid), Pt(half, b.Bottom, mid), {
			Height = b.Top - b.Bottom,
			Thick = b.To - b.From,
			ColorA = b.Colors[1],
			ColorB = b.Colors[2],
			Top = b.TopColor,
			DripSide = -(b.Drip or 0), -- Wall DripSide 1 = the face toward -D
			Drips = (b.Drip or 0) ~= 0,
			Cell = 20,
			Seed = 100 + i,
		})
		block.Name = "Block" .. i
		if b.To - b.From >= 40 then
			K.Floor(ground, CF(0, b.Top + 0.05, mid), Vector2.new(half * 2, b.To - b.From), {
				ColorA = b.TopColor,
				ColorB = K.Shade(b.TopColor, -0.07),
				Tile = 40,
				Thick = 2,
			})
		end
	end
	ground.Parent = model

	-- water under the gap
	if course.Water then
		local w = course.Water
		local water = K.Part(model, {
			Name = "Water",
			Size = Vector3.new(half * 2 + 240, 2, w.To - w.From + 20),
			CFrame = CF(0, w.Y - 1, (w.From + w.To) / 2),
			Color = WATER,
			Transparency = 0.15,
		})
		water:SetAttribute("FlightWater", true)
	end

	-- start tower + flight pad + sign
	local st = course.Start
	local start = Instance.new("Model")
	start.Name = "Start"
	local ts = st.TowerSize
	K.Wall(start, Pt(-ts / 2, 0, st.D), Pt(ts / 2, 0, st.D), {
		Height = st.Tower,
		Thick = ts,
		Top = P.Grass,
		DripSide = 0,
		Cell = 10,
		Seed = 7,
	})
	local pad = K.Part(start, {
		Name = "Pad",
		Size = st.PadSize,
		CFrame = CF(0, st.Tower + st.PadSize.Y / 2, st.D),
		Color = PAD,
	})
	pad:SetAttribute("FlightCourse", courseId)
	pad:SetAttribute("PadIndex", 100 + 1)
	pad:SetAttribute("WorldId", 1)
	CollectionService:AddTag(pad, Config.Tags.FlightPad)
	local signAt = Pt(-12, st.Tower, st.D + 3)
	K.Sign(
		start,
		CFrame.lookAt(signAt, signAt - CF(0, 0, 0).LookVector),
		"✈️ " .. string.upper(course.Name),
		{ Width = 8, Height = 4, Lift = 2 }
	)
	local arrive = Instance.new("Part")
	arrive.Name = "Arrive"
	arrive.Anchored = true
	arrive.CanCollide = false
	arrive.CanQuery = false
	arrive.CanTouch = false
	arrive.Transparency = 1
	arrive.Size = Vector3.new(2, 1, 2)
	arrive.CFrame = CF(0, st.Tower + 0.5, st.ArriveD)
	arrive.Parent = start
	start.Parent = model

	-- rings
	local rings = folder(model, "Rings")
	for i, r in ipairs(course.Rings) do
		ring(rings, "Ring_" .. i, CF(r[1], r[2], r[3]), course.RingRadius, GOLD)
	end
	local boosts = folder(model, "BoostRings")
	for i, r in ipairs(course.BoostRings) do
		ring(boosts, "Boost_" .. i, CF(r[1], r[2], r[3]), course.BoostRingRadius, BOOST)
	end
	require(script.Parent.CaveBuilder).RefuelRings(model, course) -- green refuel rings (lazy: CaveBuilder is built on this module)

	-- checkpoints + finish (gates span the course; posts are solid)
	local gates = folder(model, "Gates")
	for i, c in ipairs(course.Checkpoints) do
		local g = K.Gate(
			gates,
			CF(c.R, c.Y, c.D),
			{ Width = c.Width, Height = c.Height - 4, Color = P.StoneA, Style = "Field", Field = CHECK }
		)
		g.Name = "Checkpoint_" .. i
		local field = g:FindFirstChild("Field")
		if field and field:IsA("BasePart") then
			field.Transparency = 0.75
			field.CanQuery = false
		end
	end
	local fin = course.Finish
	local finish = K.Gate(
		gates,
		CF(fin.R, fin.Y, fin.D),
		{ Width = fin.Width, Height = fin.Height - 4, Color = P.White, Style = "Field", Field = GOLD }
	)
	finish.Name = "Finish"
	local finishField = finish:FindFirstChild("Field")
	if finishField and finishField:IsA("BasePart") then
		finishField.Transparency = 0.7
		finishField.CanQuery = false
	end
	local finSignAt = Pt(fin.R, fin.Y, fin.D - 2)
	K.Sign(
		finish,
		CFrame.lookAt(finSignAt, finSignAt - CF(0, 0, 0).LookVector),
		"🏁 FINISH",
		{ Width = 22, Height = 6, Posts = false, Lift = fin.Height + 8 }
	)

	-- slalom pillars
	local pillars = folder(model, "Pillars")
	for _, p in ipairs(course.Pillars) do
		K.Pillar(
			pillars,
			CF(p[1], groundY(course, p[2]), p[2]),
			{ Width = p[3], Height = p[4], ColorA = SLALOM[1], ColorB = SLALOM[2], Cap = SLALOM[1] }
		)
	end

	-- tunnel through a grassy hill
	local tn = course.Tunnel
	if tn then
		local tunnel = Instance.new("Model")
		tunnel.Name = "Tunnel"
		local len = tn.To - tn.From
		local mid = (tn.From + tn.To) / 2
		local inner = tn.Width / 2 + 4
		local hillHalf = inner + 22
		local hillH = tn.Height + 16
		K.Wall(
			tunnel,
			Pt(-hillHalf, tn.Y, mid),
			Pt(-inner, tn.Y, mid),
			{ Height = hillH, Thick = len, Top = P.Grass, DripSide = 0, Cell = 20, Seed = 31 }
		)
		K.Wall(
			tunnel,
			Pt(inner, tn.Y, mid),
			Pt(hillHalf, tn.Y, mid),
			{ Height = hillH, Thick = len, Top = P.Grass, DripSide = 0, Cell = 20, Seed = 32 }
		)
		K.Wall(
			tunnel,
			Pt(-inner, tn.Y + tn.Height + 4, mid),
			Pt(inner, tn.Y + tn.Height + 4, mid),
			{ Height = hillH - tn.Height - 4, Thick = len, Top = P.Grass, DripSide = 0, Cell = 20, Seed = 33 }
		)
		local d = tn.From
		while d < tn.To - 0.5 do
			local l = math.min(tn.Module, tn.To - d)
			K.Tunnel(tunnel, CF(0, tn.Y, d), { Width = tn.Width, Height = tn.Height, Length = l, Thick = 4 })
			d += l
		end
		K.Arch(tunnel, CF(0, tn.Y, tn.From - 1), { Width = tn.Width, Height = tn.Height, Thick = 3, Depth = 2 })
		K.Arch(tunnel, CF(0, tn.Y, tn.To + 1), { Width = tn.Width, Height = tn.Height, Thick = 3, Depth = 2 })
		tunnel.Parent = model
	end

	-- breakable house (bricks)
	local h = course.House
	if h then
		local raw = house(model, CF(h.R, h.Y, h.D), h.Size, h.Roof) -- door side (+Z) faces the player
		local bricks = K.Brickify(raw, { Module = 2, MaxBricks = 900 })
		raw:Destroy()
		bricks.Name = "House"
		bricks:SetAttribute("FlightBreakable", true)
		bricks:SetAttribute("BreakSlow", F.BreakSlow)
		bricks.Parent = model
	end

	-- scenery trees
	local scenery = folder(model, "Scenery")
	for i, t in ipairs(course.Scenery) do
		local y = groundY(course, t[2])
		if y > -1000 then
			K.Tree(scenery, CF(t[1], y, t[2]), { Scale = 1.4, Seed = i * 13 })
		end
	end

	model.Parent = root
	return model
end

-- The plaza pad that takes you to a course start (invisible trigger + glowing pad + sign)
function CourseBuilder.BuildTeleporter(courseId: string): Model
	local course = F.Courses[courseId]
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	local name = "Teleporter_" .. courseId
	local old = root:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local tp = course.Teleporter
	local m = Instance.new("Model")
	m.Name = name
	K.Pad(m, tp.Position, { Radius = tp.Size / 2, Color = BOOST, Glow = true })
	local trigger = Instance.new("Part")
	trigger.Name = "Trigger"
	trigger.Anchored = true
	trigger.CanCollide = false
	trigger.CanQuery = false
	trigger.CanTouch = false
	trigger.Transparency = 1
	trigger.Size = Vector3.new(tp.Size, 8, tp.Size)
	trigger.Position = tp.Position + Vector3.new(0, 4, 0)
	trigger:SetAttribute("FlightCourse", courseId)
	CollectionService:AddTag(trigger, F.TeleportTag)
	trigger.Parent = m
	local signAt = tp.Position + Vector3.new(0, 0, -tp.Size / 2 - 3)
	K.Sign(m, CFrame.lookAt(signAt, signAt + Vector3.new(1, 0, 0)), "✈️ FLIGHT TEST", { Width = 14, Height = 5 })
	m.Parent = root
	return m
end

-- Tunnel levels
local OBSTACLE_RED = Color3.fromRGB(236, 64, 60)
local OBSTACLE_WHITE = Color3.fromRGB(248, 248, 248)

local function sectionAt(course: any, d: number): any
	for _, s in ipairs(course.Sections) do
		if d >= s.From and d < s.To then
			return s
		end
	end
	return course.Sections[#course.Sections]
end

local function radiusAt(course: any, d: number): number
	return sectionAt(course, d).Radius or course.Tube.Radius
end

local function noShadow(model: Instance)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = false
		end
	end
end

-- Decoration on the cave wall at angle theta (0 = right, pi/2 = ceiling, -pi/2 = floor), pointing to the centre
local function caveDeco(parent: Instance, frame: CFrame, theta: number, rad: number, theme: any, rng: Random)
	local base = frame * CFrame.Angles(0, 0, theta) -- local X runs from the centre out to the wall
	local kind = theme.Deco
	if kind == "Vines" then
		local len = rng:NextNumber(3, 7)
		K.Deco(
			parent,
			{
				Name = "Vine",
				Size = Vector3.new(len, 0.8, 0.8),
				CFrame = base * CFrame.new(rad - len / 2, 0, 0),
				Color = theme.DecoColor,
			}
		)
		K.Deco(
			parent,
			{
				Name = "Leaf",
				Size = Vector3.new(1.6, 1.8, 1.8),
				CFrame = base * CFrame.new(rad - len, 0, 0),
				Color = K.Shade(theme.DecoColor, 0.12),
			}
		)
	elseif kind == "Icicles" then
		local len = rng:NextNumber(2.5, 6)
		K.Deco(
			parent,
			{
				Name = "Icicle",
				Size = Vector3.new(len, 1.6, 1.6),
				CFrame = base * CFrame.new(rad - len / 2, 0, 0),
				Color = theme.DecoColor,
			}
		)
		K.Deco(
			parent,
			{
				Name = "Tip",
				Size = Vector3.new(len * 0.5, 0.8, 0.8),
				CFrame = base * CFrame.new(rad - len * 1.25, 0, 0),
				Color = Color3.new(1, 1, 1),
			}
		)
	elseif kind == "Cactus" then
		local h = rng:NextNumber(3, 5)
		K.Deco(
			parent,
			{
				Name = "Cactus",
				Size = Vector3.new(h, 1.6, 1.6),
				CFrame = base * CFrame.new(rad - h / 2, 0, 0),
				Color = theme.DecoColor,
			}
		)
		K.Deco(
			parent,
			{
				Name = "Arm",
				Size = Vector3.new(1, 2.6, 1),
				CFrame = base * CFrame.new(rad - h * 0.6, 1.3, 0),
				Color = theme.DecoColor,
			}
		)
	elseif kind == "Lava" then
		K.Deco(
			parent,
			{
				Name = "Ember",
				Size = Vector3.new(1, 1.4, 1.4),
				CFrame = base * CFrame.new(rad - 0.5, 0, 0),
				Color = theme.DecoColor,
				Material = Enum.Material.Neon,
			}
		)
	end
end

local function buildTube(model: Model, course: any, path: any)
	local tube = course.Tube
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	local deco = Instance.new("Model")
	deco.Name = "Deco"
	local n = tube.Staves
	local rng = Random.new(#course.Name * 7919)
	local windowA, windowB = math.floor(n * 3 / 8 + 0.5), math.floor(n * 5 / 8 + 0.5)
	local i = 0
	local lastTheme: string? = nil
	local d = 0
	while d < path.Length - 0.01 do
		local len = math.min(T.Step, path.Length - d)
		local mid = d + len / 2
		local sec = sectionAt(course, mid)
		local theme = T.Themes[sec.Theme]
		local R = sec.Radius or tube.Radius
		local frame = path:CF(0, 0, mid)
		local band = lastTheme ~= nil and lastTheme ~= sec.Theme -- neon band where a new section starts
		lastTheme = sec.Theme
		for k = 0, n - 1 do
			local theta = (k / n) * 2 * math.pi - math.pi / 2 -- k = 0 is the floor
			local rad = R
			local color: Color3
			local neon = false
			if theme.Kind == "Cave" then
				local nz = math.noise(i * 0.23, k * 0.61, 3.7)
				rad = R - math.max(0, nz) * 2 * T.CaveRough
				color = theme.Colors[1 + ((i * 3 + k * 5 + math.floor((nz + 1) * 3)) % #theme.Colors)]
				if theme.Deco == "Lava" and (i * 7 + k * 3) % 13 == 0 then
					color, neon = theme.DecoColor, true -- glowing lava cracks
				end
			else
				color = if (i + k) % 2 == 0 then theme.A else theme.B
				if k == 0 then
					color, neon = theme.Stripe, true -- the racing line on the floor
				elseif i % T.WindowEvery == 0 and (k == windowA or k == windowB) then
					color, neon = theme.Window, true -- glowing window rows
				end
			end
			if band then
				color, neon = theme.Accent or theme.Stripe, true
			end
			local width = 2 * math.pi * (rad + T.Thick / 2) / n + 0.5
			K.Part(walls, {
				Name = "Wall",
				Size = Vector3.new(T.Thick, width, len + T.Overlap),
				CFrame = frame * CFrame.Angles(0, 0, theta) * CFrame.new(rad + T.Thick / 2, 0, 0),
				Color = color,
				Material = if neon then Enum.Material.Neon else nil,
				CastShadow = false,
			})
		end
		if theme.Kind == "Cave" and i % 2 == 0 then
			for _ = 1, 2 do
				local theta = if theme.Deco == "Cactus"
					then -math.pi / 2 + rng:NextNumber(-0.9, 0.9)
					else math.pi / 2 + rng:NextNumber(-1.1, 1.1)
				caveDeco(deco, frame, theta, R - 0.2, theme, rng)
			end
		end
		i += 1
		d += T.Step
	end
	noShadow(deco)
	walls.Parent = model
	deco.Parent = model
end

local function buildObstacles(model: Model, course: any, path: any)
	local folder = folder(model, "Obstacles")
	for i, o in ipairs(course.Obstacles or {}) do
		local sec = sectionAt(course, o.D)
		local R = sec.Radius or course.Tube.Radius
		local frame = path:CF(0, 0, o.D)
		local W = 2 * R + T.Thick -- reaches into the wall
		local color = if sec.Theme == "Red"
				or sec.Theme == "Lava"
				or sec.Theme == "Pink"
			then OBSTACLE_WHITE
			else OBSTACLE_RED
		if o.Kind == "Break" then
			local raw = Instance.new("Model")
			K.Part(raw, { Name = "Wall", Size = Vector3.new(2 * R, 2 * R, 2), CFrame = frame, Color = color })
			local bricks = K.Brickify(raw, { Module = 2, MaxBricks = 260 })
			raw:Destroy()
			bricks.Name = "Break_" .. i
			bricks:SetAttribute("FlightBreakable", true)
			bricks:SetAttribute("BreakSlow", F.BreakSlow)
			noShadow(bricks)
			bricks.Parent = folder
		else
			local h = R + 1 + T.Thick / 2 -- a half plate runs from the wall to 1 stud past the centre
			local size: Vector3, offset: CFrame
			if o.Kind == "Bar" then
				size, offset = Vector3.new(W, 3, 3), CFrame.new(0, o.Y or 0, 0)
			elseif o.Kind == "VBar" then
				size, offset = Vector3.new(3, W, 3), CFrame.new(o.R or 0, 0, 0)
			elseif o.Side == "Bottom" then
				size, offset = Vector3.new(W, h, 3), CFrame.new(0, 1 - h / 2, 0)
			elseif o.Side == "Top" then
				size, offset = Vector3.new(W, h, 3), CFrame.new(0, -1 + h / 2, 0)
			elseif o.Side == "Left" then
				size, offset = Vector3.new(h, W, 3), CFrame.new(1 - h / 2, 0, 0)
			else
				size, offset = Vector3.new(h, W, 3), CFrame.new(-1 + h / 2, 0, 0)
			end
			K.Part(
				folder,
				{ Name = o.Kind .. "_" .. i, Size = size, CFrame = frame * offset, Color = color, CastShadow = false }
			)
			-- glowing face toward the player so it reads at speed
			K.Deco(folder, {
				Name = "Glow",
				Size = Vector3.new(math.max(1, size.X - 1.2), math.max(1, size.Y - 1.2), 0.3),
				CFrame = frame * offset * CFrame.new(0, 0, 1.6),
				Color = K.Shade(color, 0.08),
				Material = Enum.Material.Neon,
				CastShadow = false,
			})
		end
	end
end

-- Neon band all round the tube + a see-through disc (checkpoints, finish)
local function tubeGate(parent: Instance, name: string, frame: CFrame, R: number, color: Color3): Model
	local m = Instance.new("Model")
	m.Name = name
	local n = 20
	for k = 0, n - 1 do
		K.Deco(m, {
			Name = "Band",
			Size = Vector3.new(1.2, 2 * math.pi * R / n + 0.4, 2),
			CFrame = frame * CFrame.Angles(0, 0, k / n * 2 * math.pi) * CFrame.new(R - 0.4, 0, 0),
			Color = color,
			Material = Enum.Material.Neon,
			CastShadow = false,
		})
	end
	local field = K.Deco(
		m,
		{
			Name = "Field",
			Size = Vector3.new(0.3, 2 * R, 2 * R),
			CFrame = frame * CFrame.Angles(0, math.pi / 2, 0),
			Color = color,
			Transparency = 0.82,
			CastShadow = false,
		}
	)
	field.Shape = Enum.PartType.Cylinder
	m.Parent = parent
	return m
end

-- Level room after the tube end (floor flush with the tube floor), with a sign on the back wall
local function endRoom(model: Model, course: any, path: any)
	local R = radiusAt(course, path.Length)
	local o = R + T.Thick
	local tip = path:CF(0, 0, path.Length)
	local flat = Vector3.new(tip.LookVector.X, 0, tip.LookVector.Z).Unit
	local cf = CFrame.lookAt(tip.Position, tip.Position + flat)
	local S = T.EndRoom
	local floorY = -R
	local last = T.Themes[sectionAt(course, path.Length).Theme]
	local ca = if last.Kind == "Tube" then last.A else last.Colors[1]
	local cb = if last.Kind == "Tube" then last.B else last.Colors[2]
	local room = Instance.new("Model")
	room.Name = "EndRoom"
	K.Floor(
		room,
		cf * CFrame.new(0, floorY, -S.Z / 2),
		Vector2.new(S.X, S.Z),
		{ ColorA = Color3.fromRGB(255, 255, 255), ColorB = Color3.fromRGB(40, 40, 46), Tile = 4, Thick = 2 }
	)
	local top = floorY + S.Y
	K.Part(
		room,
		{
			Name = "Back",
			Size = Vector3.new(S.X + 4, S.Y, 2),
			CFrame = cf * CFrame.new(0, floorY + S.Y / 2, -S.Z - 1),
			Color = ca,
		}
	)
	for s = -1, 1, 2 do
		K.Part(
			room,
			{
				Name = "Side",
				Size = Vector3.new(2, S.Y, S.Z),
				CFrame = cf * CFrame.new(s * (S.X / 2 + 1), floorY + S.Y / 2, -S.Z / 2),
				Color = cb,
			}
		)
		K.Part(
			room,
			{
				Name = "Front",
				Size = Vector3.new(S.X / 2 - o, S.Y, 2),
				CFrame = cf * CFrame.new(s * (S.X / 2 + o) / 2, floorY + S.Y / 2, 1),
				Color = ca,
			}
		)
	end
	K.Part(
		room,
		{
			Name = "FrontTop",
			Size = Vector3.new(2 * o, top - o, 2),
			CFrame = cf * CFrame.new(0, (o + top) / 2, 1),
			Color = ca,
		}
	)
	K.Part(
		room,
		{
			Name = "Roof",
			Size = Vector3.new(S.X + 4, 2, S.Z + 4),
			CFrame = cf * CFrame.new(0, top + 1, -S.Z / 2),
			Color = cb,
		}
	)
	local signAt = cf * CFrame.new(0, floorY + S.Y * 0.4, -S.Z + 0.2)
	K.Sign(
		room,
		CFrame.lookAt(signAt.Position, signAt.Position - cf.LookVector),
		"🏁 " .. string.upper(course.Short) .. " CLEAR!",
		{ Width = 26, Height = 6, Posts = false }
	)
	noShadow(room)
	room.Parent = model
	-- a pillar under the room
	local c = cf * CFrame.new(0, floorY - 2, -S.Z / 2)
	if c.Y - T.Ground.Y > 8 then
		K.Pillar(model, CFrame.new(c.X, T.Ground.Y, c.Z), { Width = T.PillarWidth + 4, Height = c.Y - T.Ground.Y })
	end
end

function CourseBuilder.BuildTunnel(courseId: string): Model
	local course = F.Courses[courseId]
	assert(course and course.Path, `No tunnel course {courseId}`)
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	local old = root:FindFirstChild(courseId)
	if old then
		old:Destroy()
	end
	local path = FlightPath.For(course)
	local model = Instance.new("Model")
	model.Name = courseId
	model:SetAttribute("FlightCourse", courseId)
	buildTube(model, course, path)
	buildObstacles(model, course, path)
	local rings = folder(model, "Rings")
	for i, r in ipairs(course.Rings) do
		ring(rings, "Ring_" .. i, path:CF(r[1], r[2], r[3]), course.RingRadius, GOLD)
	end
	local boosts = folder(model, "BoostRings")
	for i, r in ipairs(course.BoostRings) do
		ring(boosts, "Boost_" .. i, path:CF(r[1], r[2], r[3]), course.BoostRingRadius, BOOST)
	end
	require(script.Parent.CaveBuilder).RefuelRings(model, course) -- green refuel rings
	local gates = folder(model, "Gates")
	for i, c in ipairs(course.Checkpoints) do
		tubeGate(gates, "Checkpoint_" .. i, path:CF(0, 0, c.D), radiusAt(course, c.D), CHECK)
	end
	tubeGate(gates, "Finish", path:CF(0, 0, course.Finish.D), radiusAt(course, course.Finish.D), GOLD)
	endRoom(model, course, path)
	-- lego support pillars under the tube (out past the cliff)
	local pillars = folder(model, "Pillars")
	local dd = T.PillarEvery / 2
	while dd < path.Length do
		local c = path:CF(0, 0, dd).Position
		local top = c.Y - radiusAt(course, dd) - T.Thick
		if top - T.Ground.Y > 12 and c.Z < T.Cliff.BackZ - 30 then
			K.Pillar(
				pillars,
				CFrame.new(c.X, T.Ground.Y, c.Z),
				{ Width = T.PillarWidth, Height = top - T.Ground.Y + 1 }
			)
		end
		dd += T.PillarEvery
	end
	model.Parent = root
	return model
end

-- The plaza pad that takes you to the Tunnel Lobby (or the lobby pad back to the plaza)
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

function CourseBuilder.BuildTunnelLobby(): Model
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	for _, name in ipairs({ "TunnelLobby", "Teleporter_Tunnels" }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local m = Instance.new("Model")
	m.Name = "TunnelLobby"
	-- the cliff (front face + drips toward the hub)
	local cl = T.Cliff
	local midZ = (cl.FrontZ + cl.BackZ) / 2
	K.Wall(m, Vector3.new(cl.MinX, 0, midZ), Vector3.new(cl.MaxX, 0, midZ), {
		Height = cl.Top,
		Thick = cl.FrontZ - cl.BackZ,
		ColorA = Color3.fromRGB(176, 110, 62),
		ColorB = Color3.fromRGB(150, 92, 52),
		Top = P.Grass,
		DripSide = 1,
		Cell = 20,
		Seed = 77,
	})
	local titleAt = Vector3.new(0, cl.Top - 60, cl.FrontZ + 1)
	K.Sign(
		m,
		CFrame.lookAt(titleAt, titleAt + Vector3.new(0, 0, 1)),
		T.Ui.Title,
		{ Width = 70, Height = 18, Posts = false }
	)
	-- the hall
	local h = T.Hall
	local y0 = h.Floor
	local depth = h.FrontZ - h.BackZ
	local hz = (h.FrontZ + h.BackZ) / 2
	local W = h.HalfWidth
	local top = y0 + h.Height
	K.Floor(
		m,
		Vector3.new(0, y0, hz),
		Vector2.new(W * 2, depth),
		{ ColorA = Color3.fromRGB(252, 252, 252), ColorB = Color3.fromRGB(214, 222, 240), Tile = 12, Thick = 1 }
	)
	local wallA, wallB = Color3.fromRGB(110, 190, 255), Color3.fromRGB(255, 120, 190)
	for s = -1, 1, 2 do
		K.Part(
			m,
			{
				Name = "Side",
				Size = Vector3.new(h.Wall, h.Height, depth + h.Wall * 2),
				CFrame = CFrame.new(s * (W + h.Wall / 2), y0 + h.Height / 2, hz),
				Color = wallA,
			}
		)
	end
	K.Part(
		m,
		{
			Name = "Roof",
			Size = Vector3.new(W * 2 + h.Wall * 2 + 4, 3, depth + h.Wall * 2 + 4),
			CFrame = CFrame.new(0, top + 1.5, hz),
			Color = wallB,
			CastShadow = false,
		}
	)
	-- front wall: posts + glass looking at the hub
	local x = -W
	while x < W - 0.5 do
		K.Part(
			m,
			{
				Name = "Post",
				Size = Vector3.new(4, h.Height, h.Wall),
				CFrame = CFrame.new(x + 2, y0 + h.Height / 2, h.FrontZ + h.Wall / 2),
				Color = wallB,
			}
		)
		local pane = math.min(24, W - x - 4)
		if pane > 0.5 then
			K.Part(
				m,
				{
					Name = "Sill",
					Size = Vector3.new(pane, 6, h.Wall),
					CFrame = CFrame.new(x + 4 + pane / 2, y0 + 3, h.FrontZ + h.Wall / 2),
					Color = wallA,
				}
			)
			K.Part(
				m,
				{
					Name = "Glass",
					Size = Vector3.new(pane, h.Height - 12, 0.6),
					CFrame = CFrame.new(x + 4 + pane / 2, y0 + 6 + (h.Height - 12) / 2, h.FrontZ + h.Wall / 2),
					Color = Color3.fromRGB(190, 230, 255),
					Material = Enum.Material.Glass,
					Transparency = 0.6,
					CastShadow = false,
				}
			)
			K.Part(
				m,
				{
					Name = "Lintel",
					Size = Vector3.new(pane, 6, h.Wall),
					CFrame = CFrame.new(x + 4 + pane / 2, top - 3, h.FrontZ + h.Wall / 2),
					Color = wallA,
				}
			)
		end
		x += 28
	end
	-- back wall with the doors
	local D = T.Doors
	local hole = D.Hole
	local bz = h.BackZ - h.Wall / 2
	K.Part(
		m,
		{
			Name = "Beam",
			Size = Vector3.new(W * 2, top - (D.Y + hole), h.Wall),
			CFrame = CFrame.new(0, (top + D.Y + hole) / 2, bz),
			Color = wallB,
		}
	)
	local function column(x1: number, x2: number)
		if x2 - x1 > 0.1 then
			K.Part(
				m,
				{
					Name = "Column",
					Size = Vector3.new(x2 - x1, D.Y + hole - y0, h.Wall),
					CFrame = CFrame.new((x1 + x2) / 2, (y0 + D.Y + hole) / 2, bz),
					Color = wallA,
				}
			)
		end
	end
	column(-W, D.X0 - hole)
	for i = 1, D.Count do
		local dx = D.X0 + (i - 1) * D.Spacing
		column(dx + hole, if i < D.Count then dx + D.Spacing - hole else W)
		local worldId = T.Worlds[i]
		local world = worldId and F.Worlds[worldId]
		local signText: string
		if world then
			local th = F.Caves.Themes[world.Theme]
			local accent = (th.Crystals and th.Crystals[1]) or th.Rock[1]
			-- colourful collar round the opening (also covers the square hole's corners)
			local ringN = 24
			local inner = hole - 3
			for k = 0, ringN - 1 do
				local th2 = k / ringN * 2 * math.pi
				K.Part(m, {
					Name = "Collar",
					Size = Vector3.new(D.Collar, 2 * math.pi * (inner + D.Collar / 2) / ringN + 0.4, h.Wall + 1),
					CFrame = CFrame.new(dx, D.Y, bz)
						* CFrame.Angles(0, 0, th2)
						* CFrame.new(inner + D.Collar / 2, 0, 0),
					Color = if k % 2 == 0 then accent else Color3.new(1, 1, 1),
				})
			end
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					K.Part(
						m,
						{
							Name = "Corner",
							Size = Vector3.new(6, 6, h.Wall),
							CFrame = CFrame.new(dx + sx * (hole - 3), D.Y + sy * (hole - 3), bz),
							Color = wallA,
						}
					)
				end
			end
			-- threshold: the opening's bottom up to the hall floor, then the diving board out over the cliff's back
			K.Part(
				m,
				{
					Name = "Threshold",
					Size = Vector3.new(2 * inner, y0 - (D.Y - inner), h.Wall + 2),
					CFrame = CFrame.new(dx, (y0 + D.Y - inner) / 2, bz),
					Color = wallA,
				}
			)
			local bd = T.Board
			local bz0 = h.BackZ - h.Wall
			K.Part(
				m,
				{
					Name = "Board",
					Size = Vector3.new(bd.Width, 2, bd.Length),
					CFrame = CFrame.new(dx, y0 - 1, bz0 - bd.Length / 2),
					Color = Color3.fromRGB(70, 170, 255),
				}
			)
			K.Part(
				m,
				{
					Name = "BoardTip",
					Size = Vector3.new(bd.Width, 2.4, 3),
					CFrame = CFrame.new(dx, y0 - 0.8, bz0 - bd.Length + 1.5),
					Color = Color3.fromRGB(255, 205, 50),
				}
			)
			for s = -1, 1, 2 do
				K.Part(
					m,
					{
						Name = "Rail",
						Size = Vector3.new(1, 4, bd.Length * 0.5),
						CFrame = CFrame.new(dx + s * (bd.Width / 2 - 0.5), y0 + 2, bz0 - bd.Length * 0.25),
						Color = Color3.new(1, 1, 1),
					}
				)
			end
			K.Pillar(m, CFrame.new(dx, T.Cliff.Top - 40, bz0 - 6), { Width = 6, Height = y0 - 2 - (T.Cliff.Top - 40) })
			local jumpAt = Vector3.new(dx, y0 + 4, bz0 - bd.Length + 3)
			K.Sign(m, CFrame.lookAt(jumpAt, jumpAt + Vector3.zAxis), T.Ui.Jump, { Width = 14, Height = 4 })
			-- the portal below: fall through it into the world's cave
			local pt = T.Portal
			local pc = Vector3.new(dx, y0 - pt.Drop, h.BackZ - pt.Ahead)
			local N = 32
			for k = 0, N - 1 do
				local ang = k / N * 2 * math.pi
				local p = pc + Vector3.new(math.cos(ang) * pt.Radius, 0, math.sin(ang) * pt.Radius)
				K.Deco(
					m,
					{
						Name = "Portal",
						Size = Vector3.new(3, 2, 2 * math.pi * pt.Radius / N + 0.6),
						CFrame = CFrame.lookAt(p, pc) * CFrame.Angles(0, math.pi / 2, 0),
						Color = if k % 2 == 0 then accent else Color3.new(1, 1, 1),
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
			end
			local disc = K.Deco(
				m,
				{
					Name = "PortalField",
					Size = Vector3.new(0.6, pt.Radius * 2, pt.Radius * 2),
					CFrame = CFrame.new(pc) * CFrame.Angles(0, 0, math.pi / 2),
					Color = accent,
					Transparency = 0.5,
					Material = Enum.Material.Neon,
					CastShadow = false,
				}
			)
			disc.Shape = Enum.PartType.Cylinder
			local trigger = Instance.new("Part")
			trigger.Name = "PortalTrigger"
			trigger.Anchored = true
			trigger.CanCollide = false
			trigger.CanQuery = false
			trigger.CanTouch = false
			trigger.Transparency = 1
			trigger.Size = Vector3.new(pt.Radius * 2 + 4, 26, pt.Radius * 2 + 4)
			trigger.Position = pc - Vector3.new(0, 4, 0)
			trigger:SetAttribute("TeleportTo", worldId)
			CollectionService:AddTag(trigger, F.TeleportTag)
			trigger.Parent = m
			signText = UiFill(T.Ui.World, { n = tostring(i), name = world.Name })
		else
			K.Part(
				m,
				{
					Name = "Plug",
					Size = Vector3.new(hole * 2, D.Y + hole - y0, h.Wall),
					CFrame = CFrame.new(dx, (y0 + D.Y + hole) / 2, bz),
					Color = Color3.fromRGB(150, 156, 170),
				}
			)
			signText = `{i} · {T.Ui.Soon}`
		end
		local signAt = Vector3.new(dx, D.Y + hole + 1, h.BackZ + 0.1)
		local sign = K.Sign(
			m,
			CFrame.lookAt(signAt, signAt + Vector3.zAxis),
			signText,
			{ Width = 28, Height = 5, Posts = false }
		)
		sign.Name = "DoorSign_" .. i
		sign:SetAttribute("Door", i)
		sign:SetAttribute("World", worldId or "")
	end
	noShadow(m)
	-- back to the plaza
	local bp = T.BackPad
	warpPad(
		m,
		"BackPad",
		Vector3.new(bp.Position.X, y0, bp.Position.Z),
		bp.Size,
		"Hub",
		T.Ui.Back,
		GOLD,
		Vector3.new(0, 0, -1)
	)
	m.Parent = root
	-- plaza teleporter
	local tp = T.Teleporter
	warpPad(
		root,
		"Teleporter_Tunnels",
		tp.Position,
		tp.Size,
		"Lobby",
		T.Ui.Title,
		Color3.fromRGB(170, 100, 255),
		Vector3.new(0, 0, 1)
	)
	if T.Retired then -- the hall is unused and hid the Sky Meadow from the plaza: kept as a backup only
		local backups = ServerStorage:FindFirstChild("Backups") or folder(ServerStorage, "Backups")
		local prev = backups:FindFirstChild("TunnelLobby_Retired")
		if prev then
			prev:Destroy()
		end
		m.Name = "TunnelLobby_Retired"
		m.Parent = backups
	end
	return m
end

-- Sky Meadow: the free-fly field under the tunnels (Config.Flight.Meadow, ground = Tunnels.Ground)
local function island(parent: Instance, pos: Vector3, r: number, top: Color3, rng: Random)
	local m = Instance.new("Model")
	m.Name = "Island"
	K.RoundBox(m, CFrame.new(pos), Vector3.new(2 * r, 3, 2 * r), top, nil, "Top")
	local dirtA, dirtB = Color3.fromRGB(176, 110, 62), Color3.fromRGB(150, 92, 52)
	for j = 1, 4 do
		local k = 1 - 0.2 * j
		K.RoundBox(
			m,
			CFrame.new(pos - Vector3.new(0, 3 * j, 0)),
			Vector3.new(2 * r * k, 3, 2 * r * k),
			if j % 2 == 1 then dirtA else dirtB,
			nil,
			"Dirt"
		)
	end
	-- grass drips over the edge
	for a = 0, 7 do
		local th = a / 8 * 2 * math.pi + rng:NextNumber(-0.2, 0.2)
		local len = rng:NextInteger(2, 5)
		K.Deco(
			m,
			{
				Name = "Drip",
				Size = Vector3.new(3, len, 3),
				CFrame = CFrame.new(
					pos + Vector3.new(math.cos(th) * (r - 1.2), -1.5 - len / 2, math.sin(th) * (r - 1.2))
				),
				Color = top,
			}
		)
	end
	local deck = pos + Vector3.new(0, 1.5, 0)
	if r >= 18 then
		K.Tree(
			m,
			deck + Vector3.new(rng:NextNumber(-r / 3, r / 3), 0, rng:NextNumber(-r / 3, r / 3)),
			{ Scale = 1.1, Seed = rng:NextInteger(1, 999) }
		)
	end
	local flowers = F.Meadow.Flowers
	for _ = 1, math.floor(r / 2) do
		local at = deck + Vector3.new(rng:NextNumber(-r * 0.6, r * 0.6), 0.6, rng:NextNumber(-r * 0.6, r * 0.6))
		K.Deco(
			m,
			{
				Name = "Flower",
				Size = Vector3.new(1.4, 1.2, 1.4),
				CFrame = CFrame.new(at),
				Color = flowers[rng:NextInteger(1, #flowers)],
			}
		)
	end
	m.Parent = parent
	return m
end

function CourseBuilder.BuildMeadow(): Model
	local root = Workspace:FindFirstChild("FlightCourses") or folder(Workspace, "FlightCourses")
	for _, name in ipairs({ "SkyMeadow", "Teleporter_Meadow" }) do
		local old = root:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local M = F.Meadow
	local g = T.Ground
	local rng = Random.new(2026)
	local m = Instance.new("Model")
	m.Name = "SkyMeadow"
	-- patchwork grass
	local ground = Instance.new("Model")
	ground.Name = "Ground"
	local nx = math.floor((g.MaxX - g.MinX) / g.Tile + 0.5)
	local nz = math.floor((g.NearZ - g.FarZ) / g.Tile + 0.5)
	local tw, tl = (g.MaxX - g.MinX) / nx, (g.NearZ - g.FarZ) / nz
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			local c =
				M.Grass[1 + ((ix * 7 + iz * 3 + math.floor(math.noise(ix * 0.3, iz * 0.3, 1.7) * 4 + 4)) % #M.Grass)]
			K.Part(
				ground,
				{
					Name = "Tile",
					Size = Vector3.new(tw, 4, tl),
					CFrame = CFrame.new(g.MinX + tw * (ix + 0.5), g.Y - 2, g.NearZ - tl * (iz + 0.5)),
					Color = c,
				}
			)
		end
	end
	ground.Parent = m
	-- ponds
	local ponds = M.Ponds
	for _, p in ipairs(ponds) do
		K.RoundBox(
			m,
			CFrame.new(p[1], g.Y + 0.15, p[2]),
			Vector3.new(p[3] * 2 + 6, 0.3, p[3] * 2 + 6),
			Color3.fromRGB(240, 220, 150),
			nil,
			"PondEdge"
		)
		K.RoundBox(
			m,
			CFrame.new(p[1], g.Y + 0.35, p[2]),
			Vector3.new(p[3] * 2, 0.3, p[3] * 2),
			Color3.fromRGB(80, 180, 245),
			nil,
			"Pond"
		)
	end
	local function free(x: number, z: number): boolean
		for _, p in ipairs(ponds) do
			if (Vector2.new(x, z) - Vector2.new(p[1], p[2])).Magnitude < p[3] + 12 then
				return false
			end
		end
		for _, lm in ipairs(M.Landmarks) do -- the big landmarks (MeadowScenery) keep their ground clear
			for _, k in ipairs(lm.Keep or { { 0, 0, lm.R } }) do
				if k[3] > 0 and (Vector2.new(x, z) - Vector2.new(lm.X + k[1], lm.Z + k[2])).Magnitude < k[3] + 10 then
					return false
				end
			end
		end
		return (Vector2.new(x, z) - Vector2.new(M.Arrive.X, M.Arrive.Z)).Magnitude > 40
	end
	-- flower beds
	local beds = Instance.new("Model")
	beds.Name = "Flowers"
	for _ = 1, M.FlowerBeds do
		local x, z = rng:NextNumber(g.MinX + 20, g.MaxX - 20), rng:NextNumber(g.FarZ + 20, g.NearZ - 20)
		if free(x, z) then
			local color = M.Flowers[rng:NextInteger(1, #M.Flowers)]
			for _ = 1, rng:NextInteger(6, 12) do
				local at = Vector3.new(x + rng:NextNumber(-7, 7), g.Y, z + rng:NextNumber(-7, 7))
				K.Deco(
					beds,
					{
						Name = "Stem",
						Size = Vector3.new(0.6, 1.6, 0.6),
						CFrame = CFrame.new(at + Vector3.new(0, 0.8, 0)),
						Color = Color3.fromRGB(60, 160, 60),
					}
				)
				K.Deco(
					beds,
					{
						Name = "Bloom",
						Size = Vector3.new(1.6, 1.2, 1.6),
						CFrame = CFrame.new(at + Vector3.new(0, 2.2, 0)),
						Color = color,
					}
				)
			end
		end
	end
	beds.Parent = m
	-- trees
	local trees = Instance.new("Model")
	trees.Name = "Trees"
	for _ = 1, M.Trees do
		local x, z = rng:NextNumber(g.MinX + 30, g.MaxX - 30), rng:NextNumber(g.FarZ + 30, g.NearZ - 30)
		if free(x, z) then
			K.Tree(trees, Vector3.new(x, g.Y, z), { Scale = rng:NextNumber(1.3, 2.2), Seed = rng:NextInteger(1, 999) })
		end
	end
	trees.Parent = m
	-- floating islands
	local islands = Instance.new("Model")
	islands.Name = "Islands"
	for i, s in ipairs(M.Islands) do
		island(islands, Vector3.new(s[1], s[2], s[3]), s[4], M.IslandTops[(i - 1) % #M.IslandTops + 1], rng)
	end
	islands.Parent = m
	-- spiral of floating platforms (rainbow)
	local pl = M.Platforms
	local plats = Instance.new("Model")
	plats.Name = "Platforms"
	for i = 1, pl.Count do
		local a = i / pl.Count * 2 * math.pi * 1.5
		local at = pl.Center + Vector3.new(math.cos(a) * pl.Radius, pl.Rise * i, math.sin(a) * pl.Radius)
		K.Part(
			plats,
			{ Name = "Platform", Size = pl.Size, CFrame = CFrame.new(at), Color = M.Flowers[(i - 1) % #M.Flowers + 1] }
		)
	end
	plats.Parent = m
	-- invisible walls + a ceiling round the meadow (players and free-fly only; course flights ignore them). The ceiling sits far above
	-- the top island and the tallest landmark (WallHeight), so the free fly is never capped by the top block.
	local walls = Instance.new("Model")
	walls.Name = "Walls"
	local H = M.WallHeight
	local cx, cz = (g.MinX + g.MaxX) / 2, (g.NearZ + g.FarZ) / 2
	local sx, sz = g.MaxX - g.MinX, g.NearZ - g.FarZ
	local gap = if T.Retired then nil else M.NorthGap -- (no hall behind the south wall any more, so no gap in it)
	local list = {
		{ Vector3.new(cx, H / 2, g.FarZ - 1), Vector3.new(sx, H, 2) },
		{ Vector3.new(g.MinX - 1, H / 2, cz), Vector3.new(2, H, sz) },
		{ Vector3.new(g.MaxX + 1, H / 2, cz), Vector3.new(2, H, sz) },
		{ Vector3.new(cx, H + 1, cz), Vector3.new(sx + 4, 2, sz + 4) }, -- the ceiling
	}
	if gap then
		table.insert(
			list,
			{ Vector3.new((g.MinX + gap.MinX) / 2, H / 2, g.NearZ + 1), Vector3.new(gap.MinX - g.MinX, H, 2) }
		)
		table.insert(
			list,
			{ Vector3.new((gap.MaxX + g.MaxX) / 2, H / 2, g.NearZ + 1), Vector3.new(g.MaxX - gap.MaxX, H, 2) }
		)
		table.insert(
			list,
			{
				Vector3.new((gap.MinX + gap.MaxX) / 2, gap.Bottom / 2, g.NearZ + 1),
				Vector3.new(gap.MaxX - gap.MinX, gap.Bottom, 2),
			}
		)
		table.insert(
			list,
			{
				Vector3.new((gap.MinX + gap.MaxX) / 2, (gap.Top + H) / 2, g.NearZ + 1),
				Vector3.new(gap.MaxX - gap.MinX, H - gap.Top, 2),
			}
		) -- walled again above the gap
	else
		table.insert(list, { Vector3.new(cx, H / 2, g.NearZ + 1), Vector3.new(sx, H, 2) })
	end
	if M.NoWalls then
		list = {} -- open air all round the meadow
	end
	for _, w in ipairs(list) do
		local p = Instance.new("Part")
		p.Name = "Edge"
		p.Anchored = true
		p.Transparency = 1
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Position = w[1]
		p.Size = w[2]
		p.Parent = walls
	end
	walls.Parent = m
	-- landmarks, giant trees, clouds, balloons (own random seed, so the meadow above keeps its layout)
	require(script.Parent.MeadowScenery).Build(m)
	-- pads: back to the plaza, up to the tunnel hall
	warpPad(m, "HubPad", M.HubPad.Position, M.HubPad.Size, "Hub", T.Ui.Back, GOLD, Vector3.new(0, 0, -1))
	warpPad(
		m,
		"LobbyPad",
		M.LobbyPad.Position,
		M.LobbyPad.Size,
		"Lobby",
		T.Ui.Title,
		Color3.fromRGB(170, 100, 255),
		Vector3.new(0, 0, -1)
	)
	m.Parent = root
	if not Config.Flight.Lobby.Bridges then -- soft launch: the plaza pad to the Meadow is gone, the lobby bridge leads there
		warpPad(
			root,
			"Teleporter_Meadow",
			M.Teleporter.Position,
			M.Teleporter.Size,
			"Meadow",
			T.Ui.Meadow,
			Color3.fromRGB(90, 220, 120),
			Vector3.new(0, 0, -1)
		)
	end
	return m
end

function CourseBuilder.Build()
	for courseId, course in pairs(F.Courses) do
		if course.World then
			continue -- built with its world (CaveBuilder.BuildWorld)
		elseif course.Path then
			CourseBuilder.BuildTunnel(courseId)
		else
			CourseBuilder.BuildCourse(courseId)
			if not course.RaceOnly then -- the race map has no plaza teleporter: the race event sends people there
				CourseBuilder.BuildTeleporter(courseId)
			end
		end
	end
	CourseBuilder.BuildTunnelLobby()
	CourseBuilder.BuildMeadow()
	local CaveBuilder = require(script.Parent.CaveBuilder)
	for _, worldId in ipairs(F.Tunnels.Worlds) do
		CaveBuilder.BuildWorld(worldId)
	end
	require(script.Parent.LobbyBuilder).Build() -- the main spawn lobby (tier gates, Launch Lane / Sky Meadow gates)
	print("[CourseBuilder] Flight courses built")
end

return CourseBuilder
