--!strict
-- The end of every world level: ONE big portal across the cave at the finish line (course.Finish) and
-- right behind it a landing deck (Config.Flight.FinishPlatform, geometry from Formulas.FinishPlatform)
-- with two platforms to step on
--   LEFT  green "+N · FREE"        step on it = leave (FlightService)
--   RIGHT gold  "+3N · 3x · R$84"  step on it = the WinsTriple prompt; bought = leave with 3x
-- The numbers are on the platforms (top face + a small floating label; the client writes this clear's real Wins in them).
-- Railings on the sides / back / front, an INVISIBLE wall across the cave just behind the deck (no collision for a flyer:
-- characters do not collide while flying; it stops you walking back). The deck is a solid Lego block down to the cave floor
-- (raycast at build time), or a slab on a column when the floor is far below (L9's room). No signs.
-- Replaces the fly-through gates (the "EndGates" model is removed) and the v1 walk-in gates; with checkpoints OFF
-- (Config.Flight.UseCheckpoints) the levels' green checkpoint bands are moved to ServerStorage.Backups.Checkpoints_Old.
-- Run (Command Bar, Edit, fresh Config): require(script.Parent.FinishPlatforms).Build()   (safe to re-run; run it after
-- CaveBuilder.BuildWorld, which rebuilds the levels without it)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local FP: any = F.FinishPlatform
local FinishPlatforms = {}

local WHITE = Color3.fromRGB(255, 255, 255)
local MAX_SKIRT = 14 -- deeper floor than this under the deck = a slab on a column instead of a solid block

local function label(
	parent: Instance,
	name: string,
	text: string,
	y: number,
	height: number,
	width: number,
	stroke: number,
	color: Color3?
)
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = K.Font
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color or WHITE
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Position = UDim2.fromScale(0.5, y)
	l.Size = UDim2.fromScale(width, height)
	local st = Instance.new("UIStroke")
	st.Thickness = stroke
	st.Color = K.Palette.Ink
	st.Parent = l
	l.Parent = parent
end

-- the finish line is ONE flat see-through pink sheet across the whole cave at course.Finish: as wide /
-- tall as the no-return wall (FP.WallWidth x WallHeight + 20), so its edges run into the rock on every
-- side (no gap). No collision, never in a ray; the finish itself is still FlightService's gate check.
local function portal(parent: Instance, path: any, fin: any): Model
	local P = FP.Portal
	local m = Instance.new("Model")
	m.Name = "FinishLine"
	local tall = FP.WallHeight + 60 -- from 40 under the finish ground (deep into the floor) up past the ceiling
	local frame = path:CF(fin.R, fin.Y - 40 + tall / 2, fin.D)
	local sheet = K.Deco(
		m,
		{
			Name = "Field",
			Size = Vector3.new(FP.WallWidth, tall, 0.4),
			CFrame = frame,
			Color = P.Field,
			Material = Enum.Material.Neon,
			Transparency = P.FieldTransparency,
			CastShadow = false,
		}
	)
	sheet.CanQuery = false
	sheet.CanTouch = false
	return m
end

-- one trophy pad: a NEON block on a dark plinth (yellow = FREE, purple = 3x), a faint neon beam,
-- sparkles, and the title floating in the air above it (a billboard: "+N Wins" in the pad colour; the
-- 3x pad has a small "(3X WINS)" line over it). No numbers on the pad itself. The client writes this
-- clear's real Wins into Label.Title.
local function platform(
	parent: Instance,
	name: string,
	cf: CFrame,
	size: number,
	height: number,
	spec: any,
	title: string
)
	local color: Color3 = spec.Color
	local text: Color3 = spec.TextColor or color
	local m = Instance.new("Model")
	m.Name = name
	K.Part(
		m,
		{
			Name = "Plinth",
			Size = Vector3.new(size + 2, 0.5, size + 2),
			CFrame = cf * CFrame.new(0, 0.25, 0),
			Color = Color3.fromRGB(30, 22, 58),
		}
	)
	local top = K.Part(
		m,
		{
			Name = "Top",
			Size = Vector3.new(size, height, size),
			CFrame = cf * CFrame.new(0, height / 2, 0),
			Color = color,
			Material = Enum.Material.Neon,
		}
	)
	local edge = K.Shade(color, 0.65)
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Rim",
				Size = Vector3.new(size + 0.6, 0.6, 0.8),
				CFrame = cf * CFrame.new(0, height, s * size / 2),
				Color = edge,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "Rim",
				Size = Vector3.new(0.8, 0.6, size + 0.6),
				CFrame = cf * CFrame.new(s * size / 2, height, 0),
				Color = edge,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	K.Deco(
		m,
		{
			Name = "Beam",
			Size = Vector3.new(size - 3, 7, size - 3),
			CFrame = cf * CFrame.new(0, height + 3.5, 0),
			Color = color,
			Material = Enum.Material.Neon,
			Transparency = 0.84,
			CastShadow = false,
		}
	)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 26
	light.Brightness = 2.5
	light.Parent = top
	local att = Instance.new("Attachment")
	att.Position = Vector3.new(0, height / 2, 0)
	att.Parent = top
	local e = Instance.new("ParticleEmitter")
	e.Name = "Sparkles"
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color, WHITE)
	e.Rate = 8
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Speed = NumberRange.new(3, 6)
	e.EmissionDirection = Enum.NormalId.Top
	e.SpreadAngle = Vector2.new(25, 25)
	e.Size = NumberSequence.new(1.2, 0)
	e.LightEmission = 0.8
	e.Parent = att
	-- the title, floating mid-air above the pad
	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = UDim2.fromOffset(380, if spec.Sub then 150 else 100)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 11, 0)
	bb.MaxDistance = 500
	bb.LightInfluence = 0
	bb.Parent = top
	if spec.Sub then
		label(bb, "Sub", spec.Sub, 0, 0.32, 1, 3, K.Shade(color, 0.55))
		label(bb, "Title", title, 0.32, 0.68, 1, 4, text)
	else
		label(bb, "Title", title, 0, 1, 1, 4, text)
	end
	m.Parent = parent
	return m
end

-- lowest floor under a set of points (raycast down into the level), nil = nothing within `reach`
local function floorBelow(level: Instance, points: { Vector3 }, reach: number): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { level }
	local lowest: number? = nil
	for _, p in ipairs(points) do
		local hit = Workspace:Raycast(p, Vector3.new(0, -reach, 0), params)
		if hit then
			lowest = if lowest then math.min(lowest, hit.Position.Y) else hit.Position.Y
		else
			return nil
		end
	end
	return lowest
end

local function buildLevel(level: Instance, courseId: string, course: any): number
	local spec = Formulas.FinishPlatform(course)
	if not spec then
		return 0
	end
	local path = FlightPath.For(course)
	local fin = course.Finish

	-- the gates, an older platform / portal, the very old finish band / "CLEAR!" sign / L9 hula hoop
	for _, name in ipairs({ "EndGates", "FinishPlatform", "FinishLine" }) do
		local old = level:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local gates = level:FindFirstChild("Gates")
	local oldFinish = gates and gates:FindFirstChild("Finish")
	if oldFinish then
		oldFinish:Destroy()
	end
	-- checkpoints are OFF: their green bands go to ServerStorage.Backups.Checkpoints_Old
	if F.UseCheckpoints == false and gates then
		local backups = ServerStorage:FindFirstChild("Backups")
		local keep = backups and (backups:FindFirstChild("Checkpoints_Old") or Instance.new("Folder"))
		if keep then
			keep.Name = "Checkpoints_Old"
			keep.Parent = backups
		end
		for _, c in ipairs(gates:GetChildren()) do
			if string.sub(c.Name, 1, 11) == "Checkpoint_" then
				if keep then
					c.Name = courseId .. "_" .. c.Name
					c.Parent = keep
				else
					c:Destroy()
				end
			end
		end
	end
	for _, child in ipairs(level:GetChildren()) do
		if child.Name == "Sign" then
			local l = child:FindFirstChildWhichIsA("TextLabel", true)
			if l and string.find(l.Text, "CLEAR!", 1, true) then
				child:Destroy()
			end
		end
	end
	local hoop = level:FindFirstChild("Hoop", true)
	if hoop and hoop.Parent and hoop.Parent.Name == "Toys" then
		hoop:Destroy()
	end

	-- the cave floor under the deck (before anything new is built)
	local corners: { Vector3 } = {}
	for _, r in ipairs({ -spec.Width / 2 + 1, 0, spec.Width / 2 - 1 }) do
		for _, d in ipairs({ spec.D0 + 1, (spec.D0 + spec.D1) / 2, spec.D1 - 1 }) do
			table.insert(corners, path:CF(spec.R + r, spec.Y + 2, d).Position)
		end
	end
	local floorY = floorBelow(level, corners, 120)

	local line = portal(level, path, fin)
	line.Parent = level

	local m = Instance.new("Model")
	m.Name = "FinishPlatform"
	m:SetAttribute("CourseId", courseId)
	local length = spec.D1 - spec.D0
	local centre = path:CF(spec.R, spec.Y, (spec.D0 + spec.D1) / 2) -- deck top centre, looking down the course

	-- the deck: a cream top plate on a gold block down to the floor (or a slab on a column over a deep floor)
	local deckY = centre.Position.Y -- WORLD height of the deck top
	local depthBelow = if floorY then deckY - floorY else math.huge
	local solid = depthBelow <= MAX_SKIRT
	local bodyH = if solid then math.max(3, depthBelow + 2) else 3
	K.Part(
		m,
		{
			Name = "Deck",
			Size = Vector3.new(spec.Width, 1, length),
			CFrame = centre * CFrame.new(0, -0.5, 0),
			Color = FP.DeckColor,
		}
	)
	K.Part(
		m,
		{
			Name = "Base",
			Size = Vector3.new(spec.Width + 1, bodyH, length + 1),
			CFrame = centre * CFrame.new(0, -1 - bodyH / 2, 0),
			Color = FP.EdgeColor,
		}
	)
	if not solid then
		local colTop = deckY - 4
		local colBottom = if floorY then floorY - 1 else deckY - 60
		local colH = math.max(2, colTop - colBottom)
		local colCF = CFrame.new(centre.Position.X, colBottom + colH / 2, centre.Position.Z) * centre.Rotation
		K.Part(
			m,
			{ Name = "Column", Size = Vector3.new(10, colH, 10), CFrame = colCF, Color = K.Shade(FP.EdgeColor, -0.3) }
		)
	end

	-- railings: back, left, right, front (posts every ~6 studs + a top rail)
	local railY = FP.RailHeight
	local function rail(a: CFrame, along: Vector3, len: number)
		local mid = a * CFrame.new(along * (len / 2))
		local size = Vector3.new(math.abs(along.X) * len + 1, 1, math.abs(along.Z) * len + 1)
		K.Part(m, { Name = "Rail", Size = size, CFrame = mid * CFrame.new(0, railY - 0.5, 0), Color = FP.RailColor })
		local n = math.max(1, math.floor(len / 6))
		for i = 0, n do
			K.Part(
				m,
				{
					Name = "Post",
					Size = Vector3.new(1, railY - 1, 1),
					CFrame = a * CFrame.new(along * (len * i / n)) * CFrame.new(0, (railY - 1) / 2, 0),
					Color = FP.RailColor,
				}
			)
		end
	end
	local half = spec.Width / 2 - 0.5
	local back = path:CF(spec.R, spec.Y, spec.D0 + 0.5)
	local front = path:CF(spec.R, spec.Y, spec.D1 - 0.5)
	rail(back * CFrame.new(-half, 0, 0), Vector3.new(1, 0, 0), half * 2)
	rail(front * CFrame.new(-half, 0, 0), Vector3.new(1, 0, 0), half * 2)
	rail(back * CFrame.new(-half, 0, 0), Vector3.new(0, 0, -1), length - 1)
	rail(back * CFrame.new(half, 0, 0), Vector3.new(0, 0, -1), length - 1)

	-- the invisible wall right behind the deck: closes the cave so nobody walks back up the course (never seen, never in a ray)
	local wallFrame = path:CF(spec.R, fin.Y - 10 + FP.WallHeight / 2, spec.D0 - 0.6)
	local wall = K.Part(
		m,
		{
			Name = "NoReturnWall",
			Size = Vector3.new(FP.WallWidth, FP.WallHeight + 20, 1),
			CFrame = wallFrame,
			Color = WHITE,
			Transparency = 1,
			CastShadow = false,
		}
	)
	wall.CanQuery = false
	wall.CanTouch = false

	-- the two platforms (the client writes this clear's real Wins on them)
	local wins = course.Wins or F.Rewards.FinishWins
	local triple = math.floor(wins * (Config.Products.WinsTriple.Times or 3))
	platform(
		m,
		"FreePad",
		path:CF(spec.Free.R, spec.Y, spec.Free.D),
		spec.Free.Size,
		spec.Free.Height,
		FP.Free,
		"+" .. tostring(wins) .. " Wins"
	)
	platform(
		m,
		"TriplePad",
		path:CF(spec.Triple.R, spec.Y, spec.Triple.D),
		spec.Triple.Size,
		spec.Triple.Height,
		FP.Triple,
		"+" .. tostring(triple) .. " Wins"
	)

	-- just a wall after the trophy pads (no pillar): a plain solid Lego wall across the end of the level, taller than the cave opening
	local endWall = path:CF(spec.R, spec.Y + FP.EndWall.Height / 2 - 8, spec.D1 + 1)
	K.Part(
		m,
		{
			Name = "EndWall",
			Size = Vector3.new(FP.EndWall.Width, FP.EndWall.Height, 2),
			CFrame = endWall,
			Color = FP.EndWall.Color,
		}
	)

	m.Parent = level
	local parts = 0
	for _, model in ipairs({ m, line }) do
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
	end
	return parts
end

function FinishPlatforms.Build(): number
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		warn("[FinishPlatforms] Workspace.FlightCourses not found")
		return 0
	end
	local built, parts = 0, 0
	for courseId, course in pairs(F.Courses) do
		local level = root:FindFirstChild(courseId)
		if level and course.World then
			local n = buildLevel(level, courseId, course)
			if n > 0 then
				built += 1
				parts += n
			end
		end
	end
	print(`[FinishPlatforms] {built} levels got a finish portal + landing deck ({parts} parts)`)
	return built
end

return FinishPlatforms
