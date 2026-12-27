--!strict
-- PumpkinPatch: a Halloween pumpkin field behind the store (past the delivery road): rows of pumpkins of every size and
-- colour, glowing jack-o'-lanterns, vines, hay bales, corn, a fence, a scarecrow and a sign. Decoration only (no collision).
-- Lives in Workspace.Station.PumpkinPatch; deleted with the Halloween folders after the event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local C = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any
if not C.on() then
	return nil
end

local station = workspace:WaitForChild("Station", 30)
if not station then
	return nil
end
if station:FindFirstChild("PumpkinPatch") then
	return nil
end

local rng = Random.new(1031)
local model = Instance.new("Model")
model.Name = "PumpkinPatch"

local X0, X1, Z0, Z1 = -22, 62, -150, -114 -- the field (behind the delivery road, between the trees)

local rayP = RaycastParams.new()
rayP.FilterType = Enum.RaycastFilterType.Include
rayP.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x: number, z: number): number
	local h = workspace:Raycast(Vector3.new(x, 60, z), Vector3.new(0, -120, 0), rayP)
	return if h then h.Position.Y else 0
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local FLAT = CFrame.Angles(0, 0, math.rad(90))
local ORANGES = { rgb(240, 120, 20), rgb(230, 100, 15), rgb(250, 140, 30), rgb(215, 90, 15) }
local OTHERS = { rgb(235, 232, 215), rgb(120, 150, 70), rgb(200, 160, 60) } -- white, green, yellow-gourd

local function pumpkin(at: Vector3, s: number, lit: boolean)
	local m = Instance.new("Model")
	m.Name = if lit then "JackOLantern" else "Pumpkin"
	local color = if lit
		then ORANGES[1]
		elseif rng:NextNumber() < 0.22 then OTHERS[rng:NextInteger(1, #OTHERS)]
		else ORANGES[rng:NextInteger(1, #ORANGES)]
	local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local base = CFrame.new(at + Vector3.new(0, s * 0.45, 0)) * yaw
	local body = part(m, "Body", Vector3.new(s * 1.2, s * 0.9, s * 1.2), base, color, Enum.Material.SmoothPlastic, BALL)
	-- ribs
	for _, a in { 0, 60, 120 } do
		part(
			m,
			"Rib",
			Vector3.new(s * 0.18, s * 0.92, s * 1.22),
			base * CFrame.Angles(0, math.rad(a), 0),
			color:Lerp(Color3.new(0, 0, 0), 0.12),
			Enum.Material.SmoothPlastic,
			BALL
		)
	end
	part(
		m,
		"Stem",
		Vector3.new(s * 0.18, s * 0.3, s * 0.18),
		base
			* CFrame.new(0, s * 0.5, 0)
			* CFrame.Angles(math.rad(rng:NextNumber(-10, 10)), 0, math.rad(rng:NextNumber(-12, 12))),
		rgb(70, 110, 40),
		Enum.Material.Wood
	)
	if lit then
		local glow = rgb(255, 215, 80)
		for _, sx in { -0.28, 0.28 } do
			part(
				m,
				"Eye",
				Vector3.new(s * 0.2, s * 0.22, s * 0.08),
				base * CFrame.new(sx * s, s * 0.1, -s * 0.56),
				glow,
				Enum.Material.Neon
			)
		end
		part(
			m,
			"Nose",
			Vector3.new(s * 0.1, s * 0.12, s * 0.08),
			base * CFrame.new(0, -s * 0.02, -s * 0.6),
			glow,
			Enum.Material.Neon
		)
		part(
			m,
			"Grin",
			Vector3.new(s * 0.7, s * 0.14, s * 0.08),
			base * CFrame.new(0, -s * 0.22, -s * 0.55),
			glow,
			Enum.Material.Neon
		)
		for _, sx in { -0.22, 0.22 } do
			part(
				m,
				"Tooth",
				Vector3.new(s * 0.1, s * 0.12, s * 0.09),
				base * CFrame.new(sx * s, -s * 0.15, -s * 0.55),
				color,
				Enum.Material.SmoothPlastic
			)
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = rgb(255, 150, 40), 9 + s, 1.6
		l.Parent = body
	end
	m.Parent = model
end

-- vines between the pumpkins: thin green wiggles on the ground
local function vine(from: Vector3, len: number, yaw: number)
	local cur = from
	local dir = yaw
	for _ = 1, math.floor(len / 1.6) do
		dir += rng:NextNumber(-0.5, 0.5)
		local nxt = cur + Vector3.new(math.cos(dir), 0, math.sin(dir)) * 1.6
		local mid = (cur + nxt) / 2 + Vector3.new(0, 0.12, 0)
		part(
			model,
			"Vine",
			Vector3.new(0.12, 0.12, 1.7),
			CFrame.lookAt(mid, nxt + Vector3.new(0, 0.12, 0)),
			rgb(60, 105, 40),
			Enum.Material.Grass
		)
		if rng:NextNumber() < 0.3 then
			part(
				model,
				"Leaf",
				Vector3.new(0.9, 0.06, 0.7),
				CFrame.new(mid + Vector3.new(0, 0.1, 0))
					* CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(rng:NextNumber(-12, 12))),
				rgb(70, 125, 45),
				Enum.Material.Grass,
				BALL
			)
		end
		cur = nxt
	end
end

-- 1. the field: rows with a walking lane down the middle
local midX = (X0 + X1) / 2
for x = X0 + 3, X1 - 3, 5.5 do
	if math.abs(x - midX) > 4 then
		for z = Z0 + 4, Z1 - 3, 4.5 do
			local px = x + rng:NextNumber(-1.2, 1.2)
			local pz = z + rng:NextNumber(-1.2, 1.2)
			local pos = Vector3.new(px, ground(px, pz), pz)
			local r = rng:NextNumber()
			local s = if r < 0.15
				then rng:NextNumber(3.4, 4.6)
				elseif r < 0.55 then rng:NextNumber(2.0, 3.0)
				else rng:NextNumber(1.1, 1.9)
			pumpkin(pos, s, rng:NextNumber() < 0.16)
			if rng:NextNumber() < 0.5 then
				vine(pos, rng:NextNumber(3, 7), rng:NextNumber(0, 6.28))
			end
		end
	end
end

-- 2. the walking lane: a dirt path with small lanterns
for z = Z1 - 1, Z0 + 2, -3.2 do
	local pos = Vector3.new(midX, ground(midX, z), z)
	part(
		model,
		"Path",
		Vector3.new(6.5, 0.12, 3.4),
		CFrame.new(pos + Vector3.new(0, 0.06, 0)),
		rgb(120, 90, 60),
		Enum.Material.Ground
	)
end
for _, side in { -1, 1 } do
	for z = Z1 - 5, Z0 + 5, -14 do
		local x = midX + side * 4.4
		local gy = ground(x, z)
		part(
			model,
			"LanternPost",
			Vector3.new(0.3, 4.2, 0.3),
			CFrame.new(x, gy + 2.1, z),
			rgb(70, 50, 35),
			Enum.Material.Wood
		)
		local lamp = part(
			model,
			"Lantern",
			Vector3.new(1.0, 1.2, 1.0),
			CFrame.new(x, gy + 4.6, z),
			rgb(255, 170, 60),
			Enum.Material.Neon,
			BALL
		)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = rgb(255, 150, 50), 16, 1.4
		l.Parent = lamp
	end
end

-- 3. fence around the field (open on the road side by the lane)
local function fenceLine(a: Vector3, b: Vector3)
	local d = (b - a).Magnitude
	local n = math.max(1, math.floor(d / 4))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		local gy = ground(p.X, p.Z)
		part(
			model,
			"Post",
			Vector3.new(0.4, 3.2, 0.4),
			CFrame.new(p.X, gy + 1.6, p.Z),
			rgb(95, 70, 45),
			Enum.Material.Wood
		)
	end
	local mid = (a + b) / 2
	for _, h in { 1.0, 2.2 } do
		part(
			model,
			"Rail",
			Vector3.new(0.2, 0.25, d),
			CFrame.lookAt(
				Vector3.new(mid.X, ground(mid.X, mid.Z) + h, mid.Z),
				Vector3.new(b.X, ground(mid.X, mid.Z) + h, b.Z)
			),
			rgb(110, 82, 52),
			Enum.Material.Wood
		)
	end
end
fenceLine(Vector3.new(X0, 0, Z0), Vector3.new(X1, 0, Z0)) -- back
fenceLine(Vector3.new(X0, 0, Z0), Vector3.new(X0, 0, Z1)) -- left
fenceLine(Vector3.new(X1, 0, Z0), Vector3.new(X1, 0, Z1)) -- right
fenceLine(Vector3.new(X0, 0, Z1), Vector3.new(midX - 5, 0, Z1)) -- front, left of the gate
fenceLine(Vector3.new(midX + 5, 0, Z1), Vector3.new(X1, 0, Z1)) -- front, right of the gate

-- 4. gate sign
do
	local gy = ground(midX, Z1)
	for _, sx in { -5, 5 } do
		part(
			model,
			"GatePost",
			Vector3.new(0.7, 6.5, 0.7),
			CFrame.new(midX + sx, gy + 3.25, Z1),
			rgb(80, 58, 38),
			Enum.Material.Wood
		)
	end
	local board = part(
		model,
		"SignBoard",
		Vector3.new(10, 2.2, 0.35),
		CFrame.new(midX, gy + 6.2, Z1),
		rgb(70, 48, 30),
		Enum.Material.Wood
	)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local sg = Instance.new("SurfaceGui")
		sg.Face = face
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 60
		sg.Parent = board
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = "PUMPKIN PATCH"
		t.TextColor3 = rgb(255, 170, 50)
		t.Font = Enum.Font.GothamBlack
		t.TextScaled = true
		t.Parent = sg
	end
end

-- 5. hay bales along the back, corn stalks behind the fence
for x = X0 + 6, X1 - 6, 11 do
	local gy = ground(x, Z0 + 2)
	local b = part(
		model,
		"HayBale",
		Vector3.new(4, 2.2, 2.6),
		CFrame.new(x, gy + 1.1, Z0 + 2) * CFrame.Angles(0, rng:NextNumber(-0.2, 0.2), 0),
		rgb(215, 180, 80),
		Enum.Material.Fabric
	)
	part(model, "HayBand", Vector3.new(0.3, 2.3, 2.7), b.CFrame, rgb(120, 85, 40), Enum.Material.Fabric)
end
for x = X0 - 2, X1 + 2, 2.2 do
	for row = 0, 1 do
		local px, pz = x + rng:NextNumber(-0.5, 0.5), Z0 - 4 - row * 2.4 + rng:NextNumber(-0.4, 0.4)
		local gy = ground(px, pz)
		local h = rng:NextNumber(7, 9.5)
		part(
			model,
			"CornStalk",
			Vector3.new(0.3, h, 0.3),
			CFrame.new(px, gy + h / 2, pz),
			rgb(150, 150, 70),
			Enum.Material.Grass
		)
		for _, sx in { -1, 1 } do
			part(
				model,
				"CornLeaf",
				Vector3.new(0.12, 0.2, 2.6),
				CFrame.new(px + sx * 0.6, gy + h * 0.6, pz) * CFrame.Angles(0, math.rad(90), math.rad(sx * 35)),
				rgb(130, 150, 60),
				Enum.Material.Grass
			)
		end
		part(
			model,
			"Cob",
			Vector3.new(0.35, 1.3, 0.35),
			CFrame.new(px + 0.25, gy + h * 0.65, pz),
			rgb(235, 200, 70),
			Enum.Material.SmoothPlastic
		)
	end
end

-- 6. the scarecrow in the middle-back of the field
do
	local sx, sz = X0 + 12, Z0 + 14
	local gy = ground(sx, sz)
	local wood = rgb(100, 72, 45)
	part(model, "ScarePole", Vector3.new(0.5, 8.2, 0.5), CFrame.new(sx, gy + 4.1, sz), wood, Enum.Material.Wood)
	part(model, "ScareArms", Vector3.new(7.5, 0.45, 0.45), CFrame.new(sx, gy + 6.0, sz), wood, Enum.Material.Wood)
	part(
		model,
		"ScareShirt",
		Vector3.new(2.6, 3.0, 1.4),
		CFrame.new(sx, gy + 5.0, sz),
		rgb(150, 55, 50),
		Enum.Material.Fabric
	)
	part(
		model,
		"ScarePatch",
		Vector3.new(0.9, 0.9, 0.1),
		CFrame.new(sx + 0.5, gy + 5.1, sz - 0.76),
		rgb(60, 110, 160),
		Enum.Material.Fabric
	)
	for _, side in { -1, 1 } do
		part(
			model,
			"Straw",
			Vector3.new(0.5, 0.9, 0.5),
			CFrame.new(sx + side * 3.9, gy + 5.7, sz),
			rgb(225, 195, 90),
			Enum.Material.Fabric
		)
		part(
			model,
			"Straw",
			Vector3.new(0.5, 0.9, 0.5),
			CFrame.new(sx + side * 1.0, gy + 3.2, sz),
			rgb(225, 195, 90),
			Enum.Material.Fabric
		)
	end
	local head = part(
		model,
		"ScareHead",
		Vector3.new(2.5, 2.2, 2.5),
		CFrame.new(sx, gy + 7.6, sz),
		ORANGES[1],
		Enum.Material.SmoothPlastic,
		BALL
	)
	for _, ex in { -0.55, 0.55 } do
		part(
			model,
			"ScareEye",
			Vector3.new(0.5, 0.55, 0.2),
			CFrame.new(sx + ex, gy + 7.8, sz - 1.2),
			rgb(255, 215, 80),
			Enum.Material.Neon
		)
	end
	part(
		model,
		"ScareGrin",
		Vector3.new(1.4, 0.3, 0.2),
		CFrame.new(sx, gy + 7.1, sz - 1.2),
		rgb(255, 215, 80),
		Enum.Material.Neon
	)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = rgb(255, 150, 40), 14, 1.5
	l.Parent = head
	part(
		model,
		"ScareHatBrim",
		Vector3.new(0.12, 4.2, 4.2),
		CFrame.new(sx, gy + 8.7, sz) * FLAT,
		rgb(190, 150, 70),
		Enum.Material.Fabric,
		CYL
	)
	part(
		model,
		"ScareHatTop",
		Vector3.new(1.1, 2.4, 2.4),
		CFrame.new(sx, gy + 9.3, sz) * FLAT,
		rgb(190, 150, 70),
		Enum.Material.Fabric,
		CYL
	)
end

-- 7. a few spooky ground-mist glow puddles
for _ = 1, 5 do
	local px, pz = rng:NextNumber(X0 + 6, X1 - 6), rng:NextNumber(Z0 + 6, Z1 - 6)
	local e = part(
		model,
		"MistSpot",
		Vector3.new(1, 1, 1),
		CFrame.new(px, ground(px, pz) + 0.6, pz),
		rgb(150, 90, 200),
		Enum.Material.Neon
	)
	e.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(rgb(170, 130, 220))
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.8),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Size = NumberSequence.new(5, 9)
	pe.Lifetime = NumberRange.new(4, 6)
	pe.Rate = 2
	pe.Speed = NumberRange.new(0.3, 0.8)
	pe.Parent = e
end

model.Parent = station

return nil
