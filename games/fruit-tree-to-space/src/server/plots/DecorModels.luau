--!strict
--[[
	DecorModels — builds the LEGO-style decoration props out of plain Parts (server only).

	Every model is built around its own origin: Y = 0 is the floor, the FRONT faces -Z
	(DecorService turns it to face your tree). The pivot is the origin, so PivotTo(spot) works.

	Want a nicer hand-built model? Put a Model named like the key (e.g. "Gnome") in
	ReplicatedStorage.SkyTree.DecorModels — pivot at the bottom-centre, front = -Z — and
	it's used instead of the code-built one.

	Moving bits are animated by the CLIENT (no network cost): models tagged "DecorSpin"
	(rotate around their own Z) and "DecorBob" (float up and down) — see DecorShop.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DecorModels = {}

local SCALE = 1.6 -- code-built props only (custom models are used at their own size)

local V = Vector3.new
local CF = CFrame.new
local rgb = Color3.fromRGB
local MAT = Enum.Material

local function part(
	model: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or MAT.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide == true -- most bits are walk-through so props never trap a player
	p.CanQuery = true
	p.Parent = model
	return p
end

-- vertical cylinder (Roblox cylinders lie along X, so tip it up)
local function cyl(
	model,
	h: number,
	d: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	collide: boolean?
): Part
	local p = part(model, V(h, d, d), CF(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material, collide)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(model, d: number, pos: Vector3, color: Color3, material: Enum.Material?): Part
	local p = part(model, V(d, d, d), CF(pos), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- squashed sphere (a Sphere mesh fills the part's box)
local function blob(model, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material?): Part
	local p = part(model, size, CF(pos), color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- thin stick from a to b (strings, spars)
local function stick(model, a: Vector3, b: Vector3, thick: number, color: Color3): Part
	local len = (b - a).Magnitude
	return part(model, V(thick, thick, len), CFrame.lookAt((a + b) / 2, b), color)
end

local WOOD = rgb(165, 112, 62)
local IRON = rgb(55, 58, 68)
local WHITE = rgb(250, 248, 240)
local GOLD = rgb(255, 200, 40)

local builders = {}

function builders.Bench(m)
	part(m, V(6, 0.5, 2), CF(0, 1.6, 0), WOOD, MAT.WoodPlanks, true)
	part(m, V(6, 1.8, 0.4), CF(0, 2.85, 0.9) * CFrame.Angles(math.rad(-10), 0, 0), WOOD, MAT.WoodPlanks)
	for _, x in { -2.5, 2.5 } do
		for _, z in { -0.7, 0.7 } do
			part(m, V(0.4, 1.35, 0.4), CF(x, 0.675, z), IRON, MAT.Metal)
		end
		part(m, V(0.4, 0.35, 2), CF(x * 1.16, 2.2, 0), IRON, MAT.Metal)
	end
end

function builders.FlowerPot(m)
	cyl(m, 2.4, 3, V(0, 1.2, 0), rgb(205, 110, 70), MAT.Plastic, true)
	cyl(m, 0.5, 3.4, V(0, 2.45, 0), rgb(180, 92, 58))
	cyl(m, 0.2, 2.8, V(0, 2.6, 0), rgb(90, 60, 40))
	for i, c in { rgb(240, 60, 70), rgb(255, 215, 60), rgb(255, 120, 200) } do
		local a = i * math.pi * 2 / 3
		local off = V(math.cos(a) * 0.7, 0, math.sin(a) * 0.7)
		part(m, V(0.3, 2.2, 0.3), CF(V(0, 3.7, 0) + off), rgb(70, 160, 60))
		ball(m, 1.3, V(0, 5, 0) + off, c)
		ball(m, 0.5, V(0, 5.1, 0) + off * 1.35, rgb(255, 240, 120))
	end
end

function builders.Lamp(m)
	cyl(m, 0.6, 1.8, V(0, 0.3, 0), IRON, MAT.Metal, true)
	part(m, V(0.5, 7, 0.5), CF(0, 3.9, 0), IRON, MAT.Metal, true)
	local head = part(m, V(1.6, 1.8, 1.6), CF(0, 8.3, 0), rgb(255, 225, 140), MAT.Neon)
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 220, 150)
	light.Brightness = 1.5
	light.Range = 16
	light.Parent = head
	part(m, V(2.2, 0.4, 2.2), CF(0, 9.4, 0), IRON, MAT.Metal)
	ball(m, 0.6, V(0, 9.8, 0), IRON, MAT.Metal)
end

function builders.Mushroom(m)
	cyl(m, 4.2, 1.8, V(0, 2.1, 0), rgb(245, 235, 215), MAT.Plastic, true)
	blob(m, V(7, 3.2, 7), V(0, 4.8, 0), rgb(225, 40, 40))
	for i = 1, 6 do
		local a = i * math.pi / 3
		ball(m, 0.9, V(math.cos(a) * 2.4, 5.9, math.sin(a) * 2.4), WHITE)
	end
	ball(m, 1, V(0, 6.3, 0), WHITE)
end

function builders.Gnome(m)
	local s = 1.4
	for _, x in { -0.45, 0.45 } do
		part(m, V(0.8, 0.5, 1.2) * s, CF(x * s, 0.25 * s, -0.1 * s), rgb(110, 70, 40))
	end
	cyl(m, 2.2 * s, 2 * s, V(0, 1.6 * s, 0), rgb(60, 110, 220), MAT.Plastic, true)
	cyl(m, 0.3 * s, 2.05 * s, V(0, 1.3 * s, 0), rgb(40, 35, 35))
	ball(m, 1.6 * s, V(0, 3.3 * s, 0), rgb(255, 205, 170))
	ball(m, 0.55 * s, V(0, 3.2 * s, -0.8 * s), rgb(255, 150, 140))
	blob(m, V(1.5, 1.6, 0.8) * s, V(0, 2.75 * s, -0.6 * s), WHITE)
	for i, d in { 1.9, 1.4, 0.9 } do
		cyl(m, 0.6 * s, d * s, V(0, (3.4 + 0.55 * i) * s, 0), rgb(220, 40, 45))
	end
	ball(m, 0.6 * s, V(0, 5.5 * s, 0), rgb(220, 40, 45))
end

function builders.Balloons(m)
	part(m, V(1, 0.8, 1), CF(0, 0.4, 0), rgb(120, 120, 130), MAT.Plastic, true)
	local floaty = Instance.new("Model")
	floaty.Name = "Floaty"
	floaty.Parent = m
	local colors = { rgb(255, 70, 90), rgb(255, 200, 50), rgb(80, 170, 255), rgb(120, 220, 100), rgb(200, 110, 255) }
	local offsets = { V(0, 10.5, 0), V(-1.7, 9.6, 0.4), V(1.7, 9.7, -0.3), V(-0.7, 8.6, -1.3), V(0.9, 8.8, 1.2) }
	for i, off in offsets do
		local b = blob(floaty, V(2.2, 2.7, 2.2), off, colors[i], MAT.SmoothPlastic)
		b.Reflectance = 0.1
		stick(floaty, V(0, 0.8, 0), off - V(0, 1.35, 0), 0.08, WHITE)
	end
	-- a PrimaryPart keeps the pivot glued to the balloons when the whole prop is moved
	local anchor = part(floaty, V(0.2, 0.2, 0.2), CF(0, 0.8, 0), WHITE)
	anchor.Transparency = 1
	floaty.PrimaryPart = anchor
	CollectionService:AddTag(floaty, "DecorBob")
end

function builders.Fountain(m)
	local stone = rgb(185, 185, 195)
	local water = rgb(90, 170, 255)
	cyl(m, 1.4, 8, V(0, 0.7, 0), stone, MAT.Cobblestone, true)
	local pool = cyl(m, 0.2, 7.2, V(0, 1.45, 0), water, MAT.Glass)
	pool.Transparency = 0.2
	cyl(m, 3, 1.2, V(0, 2.5, 0), stone, MAT.Cobblestone, true)
	cyl(m, 0.6, 3.2, V(0, 4.2, 0), stone, MAT.Cobblestone)
	local top = cyl(m, 0.15, 2.7, V(0, 4.55, 0), water, MAT.Glass)
	top.Transparency = 0.2
	local spout = ball(m, 0.8, V(0, 4.9, 0), stone, MAT.Cobblestone)
	local spray = Instance.new("ParticleEmitter")
	spray.Color = ColorSequence.new(rgb(170, 220, 255))
	spray.Size = NumberSequence.new(0.35, 0.15)
	spray.Speed = NumberRange.new(6, 9)
	spray.SpreadAngle = Vector2.new(18, 18)
	spray.Acceleration = V(0, -30, 0)
	spray.Lifetime = NumberRange.new(0.6, 0.9)
	spray.Rate = 40
	spray.LightEmission = 0.4
	spray.Transparency = NumberSequence.new(0.2, 0.8)
	spray.EmissionDirection = Enum.NormalId.Top
	spray.Parent = spout
end

function builders.Windmill(m)
	part(m, V(3.2, 8, 3.2), CF(0, 4, 0), rgb(240, 235, 225), MAT.Plastic, true)
	part(m, V(1.2, 2, 0.2), CF(0, 1, -1.65), WOOD)
	part(m, V(1, 1, 0.2), CF(0, 5.2, -1.65), rgb(120, 190, 255), MAT.Glass)
	for i, d in { 3.9, 2.9, 1.8 } do
		cyl(m, 0.8, d, V(0, 7.6 + 0.8 * i, 0), rgb(200, 60, 50))
	end
	-- the rotor spins around its own Z axis (client side, tag DecorSpin)
	local rotor = Instance.new("Model")
	rotor.Name = "Rotor"
	rotor.Parent = m
	local hubPos = V(0, 7, -2.1)
	local axle = part(rotor, V(0.5, 0.5, 0.5), CF(hubPos), IRON)
	axle.Name = "Axle"
	axle.Transparency = 1
	rotor.PrimaryPart = axle
	local hub = part(rotor, V(0.8, 1.1, 1.1), CF(hubPos) * CFrame.Angles(0, math.pi / 2, 0), IRON, MAT.Metal)
	hub.Shape = Enum.PartType.Cylinder
	for k = 0, 3 do
		local arm = CF(hubPos) * CFrame.Angles(0, 0, k * math.pi / 2)
		part(rotor, V(0.3, 5.4, 0.25), arm * CF(0, 2.9, -0.1), WOOD, MAT.Wood)
		part(rotor, V(1.2, 4, 0.12), arm * CF(0.75, 3.2, -0.15), WHITE)
	end
	rotor:SetAttribute("Speed", 1.2) -- radians per second
	CollectionService:AddTag(rotor, "DecorSpin")
end

function builders.RainbowArch(m)
	local colors = {
		rgb(255, 70, 70),
		rgb(255, 150, 50),
		rgb(255, 230, 60),
		rgb(90, 210, 90),
		rgb(70, 150, 255),
		rgb(170, 90, 240),
	}
	local N = 16
	for b, c in colors do
		local r = 4.6 - (b - 1) * 0.55 -- kept narrow so it fits between two spots
		for k = 0, N - 1 do
			local a = (k + 0.5) / N * math.pi
			local pos = V(math.cos(a) * r, math.sin(a) * r + 0.4, 0)
			part(
				m,
				V(math.pi * r / N + 0.15, 0.55, 0.9),
				CF(pos) * CFrame.Angles(0, 0, a + math.pi / 2),
				c,
				MAT.SmoothPlastic
			)
		end
	end
	for _, side in { -1, 1 } do
		ball(m, 2.2, V(side * 3.8, 0.8, 0), WHITE)
		ball(m, 1.6, V(side * 4.7, 0.9, 0.6), WHITE)
		ball(m, 1.6, V(side * 3, 0.8, -0.6), WHITE)
	end
end

function builders.GoldenStatue(m)
	part(m, V(4.5, 1.6, 4.5), CF(0, 0.8, 0), WHITE, MAT.Marble, true)
	part(m, V(5, 0.3, 5), CF(0, 1.75, 0), GOLD, MAT.Metal)
	local function gold(p: Part)
		p.Material = MAT.Metal
		p.Reflectance = 0.25
		return p
	end
	gold(cyl(m, 4.4, 1.2, V(0, 4.1, 0), GOLD, MAT.Metal, true))
	local crown = gold(ball(m, 3.4, V(0, 7.4, 0), GOLD))
	gold(ball(m, 2.6, V(-1.6, 6.6, 0.3), GOLD))
	gold(ball(m, 2.6, V(1.6, 6.7, -0.2), GOLD))
	gold(ball(m, 2.2, V(0.2, 6.5, 1.4), GOLD))
	gold(ball(m, 2.2, V(-0.2, 6.6, -1.4), GOLD))
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = GOLD
	sparkles.Parent = crown
end

-- A fresh model for `key` (custom one from ReplicatedStorage.SkyTree.DecorModels if present)
function DecorModels.Build(key: string): Model?
	local custom = ReplicatedStorage.SkyTree:FindFirstChild("DecorModels")
	custom = custom and custom:FindFirstChild(key)
	if custom and custom:IsA("Model") then
		return custom:Clone()
	end
	local build = builders[key]
	if not build then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = key
	build(m)
	m.WorldPivot = CF(0, 0, 0)
	-- built at character scale; a bit bigger reads better on the big plots (status!)
	m:ScaleTo(SCALE)
	return m
end

return DecorModels
