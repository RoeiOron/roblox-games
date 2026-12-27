--!strict
-- GARDEN PROP LIBRARY. Every prop is built from plain parts (no assets), anchored, non colliding, no
-- queries. Signature: GardenProps.<name>(parent, cf, s...) -> Model, cf = base (the prop stands on
-- cf's local Y = 0 plane, facing local -Z), s = scale (1 = a 17-stud gnome). Used by GardenBuilder
-- (levels), GardenLobby (hub) and the gate.
local M = Enum.Material
local GP = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local WHITE, INK = rgb(250, 248, 240), rgb(36, 32, 40)
GP.Colors = {
	Petals = {
		rgb(255, 255, 255),
		rgb(255, 214, 60),
		rgb(255, 120, 170),
		rgb(170, 120, 255),
		rgb(255, 150, 70),
		rgb(120, 190, 255),
		rgb(255, 90, 90),
	},
	Terracotta = rgb(206, 110, 70),
	Wood = rgb(176, 124, 78),
	WoodDark = rgb(122, 84, 52),
	Stone = rgb(166, 164, 158),
	Leaf = rgb(76, 164, 56),
	Grass = rgb(98, 176, 66),
}

local function part(par, name, size, cf, col, mat, shape, glow)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = col
	p.Material = if glow then M.Neon else (mat or M.SmoothPlastic)
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = not glow and size.Magnitude > 20
	p.Parent = par
	return p
end
GP.part = part

local Y90 = CFrame.Angles(0, 0, math.pi / 2)
local function cyl(par, name, d, h, cf, col, mat, glow) -- upright cylinder (height along local Y)
	return part(par, name, Vector3.new(h, d, d), cf * Y90, col, mat, Enum.PartType.Cylinder, glow)
end
local function ball(par, name, size, cf, col, mat, glow)
	return part(
		par,
		name,
		if typeof(size) == "number" then Vector3.new(size, size, size) else size,
		cf,
		col,
		mat,
		Enum.PartType.Ball,
		glow
	)
end
local function beam(par, name, a, b, th, col, mat, glow) -- a cylinder from point a to point b
	local len = (b - a).Magnitude
	return part(
		par,
		name,
		Vector3.new(len + th * 0.4, th, th),
		CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0),
		col,
		mat,
		Enum.PartType.Cylinder,
		glow
	)
end
GP.cyl, GP.ball, GP.beam = cyl, ball, beam

local function model(par, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = par
	return m
end
GP.model = model

-- the local frame of a prop: at(x, y, z) -> CFrame, V(x, y, z) -> scaled size, pt(x, y, z) -> world point
local function frame(cf, s)
	local function at(x, y, z)
		return cf * CFrame.new(x * s, y * s, z * s)
	end
	local function V(x, y, z)
		return Vector3.new(x * s, y * s, z * s)
	end
	local function pt(x, y, z)
		return cf * Vector3.new(x * s, y * s, z * s)
	end
	local function cy(par, name, d, h, c, col, mat, glow)
		return cyl(par, name, d * s, h * s, c, col, mat, glow)
	end
	local function ba(par, name, size, c, col, mat, glow)
		return ball(par, name, if typeof(size) == "number" then size * s else size, c, col, mat, glow)
	end
	local function be(par, name, a, b, th, col, mat, glow)
		return beam(par, name, a, b, th * s, col, mat, glow)
	end
	return at, V, pt, cy, ba, be
end
GP.frame = frame

function GP.light(p, col, brightness, range)
	local l = Instance.new("PointLight")
	l.Color = col
	l.Brightness = brightness or 2
	l.Range = range or 40
	l.Shadows = false
	l.Parent = p
end

function GP.sign(par, cf, size, text, bg, fg)
	local p = part(par, "SignBoard", size, cf, bg or GP.Colors.WoodDark, M.WoodPlanks)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 14
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = fg or rgb(255, 238, 190)
		l.Parent = g
		local st = Instance.new("UIStroke")
		st.Thickness = 2.5
		st.Color = rgb(60, 36, 20)
		st.Parent = l
		local pad = Instance.new("UIPadding")
		pad.PaddingTop, pad.PaddingBottom = UDim.new(0.12, 0), UDim.new(0.12, 0)
		pad.PaddingLeft, pad.PaddingRight = UDim.new(0.05, 0), UDim.new(0.05, 0)
		pad.Parent = l
	end
	return p
end

-- a small flower: stem, centre, petals (used in pots, barrows, borders)
function GP.flower(par, cf, s, col, h)
	local at, V, pt, cy, ba, be = frame(cf, s)
	h = h or 6
	local m = model(par, "Bloom")
	cy(m, "Stem", 0.6, h, at(0, h / 2, 0), rgb(70, 150, 50), M.Grass)
	ba(m, "Centre", V(1.6, 1.2, 1.6), at(0, h + 0.2, 0), rgb(255, 200, 40))
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		ba(m, "Petal", V(1.7, 0.7, 1.1), at(math.cos(a) * 1.7, h, math.sin(a) * 1.7) * CFrame.Angles(0, -a, 0), col)
	end
	return m
end

function GP.sunflower(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Sunflower")
	cy(m, "Stem", 1.6, 26, at(0, 13, 0), rgb(70, 140, 48), M.Grass)
	for sx = -1, 1, 2 do
		ba(
			m,
			"Leaf",
			V(5, 0.8, 2.6),
			at(sx * 3, 9 + sx * 2, 0) * CFrame.Angles(0, 0, math.rad(sx * 18)),
			rgb(80, 170, 56),
			M.Grass
		)
	end
	local head = cf * CFrame.new(0, 27 * s, -1.2 * s) * CFrame.Angles(math.rad(-80), 0, 0) -- the face looks forward / up
	part(m, "Face", V(1.8, 8, 8), head * Y90, rgb(92, 56, 30), M.SmoothPlastic, Enum.PartType.Cylinder)
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		part(
			m,
			"Petal",
			V(1, 3.4, 1.8),
			head * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -5.4 * s) * CFrame.Angles(math.rad(90), 0, 0),
			if i % 2 == 0 then rgb(255, 205, 40) else rgb(255, 178, 30)
		)
	end
	return m
end

function GP.gnome(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Gnome")
	local blue, skin = rgb(46, 98, 210), rgb(255, 205, 175)
	for sx = -1, 1, 2 do
		part(m, "Boot", V(3, 2.2, 4.8), at(sx * 1.8, 1.1, -0.5), rgb(78, 48, 30))
		part(m, "Leg", V(2.6, 2.4, 2.6), at(sx * 1.8, 3.4, 0), rgb(60, 60, 70))
	end
	cy(m, "Coat", 6.6, 6, at(0, 6.4, 0), blue)
	cy(m, "Belt", 6.8, 0.9, at(0, 5.2, 0), INK)
	part(m, "Buckle", V(1.4, 1.1, 0.4), at(0, 5.2, -3.4), rgb(255, 205, 60), nil, nil, true)
	for sx = -1, 1, 2 do
		be(m, "Arm", at(sx * 3.2, 8.6, 0).Position, at(sx * 4.4, 5, -1.8).Position, 1.9, blue)
		ba(m, "Hand", 2.1, at(sx * 4.4, 4.8, -2), skin)
	end
	ba(m, "Head", 4.6, at(0, 10.6, 0), skin)
	ba(m, "Nose", 1.5, at(0, 10.2, -2.4), rgb(255, 150, 150))
	for sx = -1, 1, 2 do
		ba(m, "Eye", 0.7, at(sx * 1.1, 11.1, -2.1), INK)
		ba(m, "Cheek", 1, at(sx * 2, 10, -1.8), rgb(255, 150, 150))
	end
	ba(m, "Beard", V(5.8, 6, 3.6), at(0, 8.3, -1.6), WHITE)
	cy(m, "HatBrim", 6.2, 0.9, at(0, 12.2, 0), rgb(220, 50, 50))
	cy(m, "Hat1", 5, 2.2, at(0, 13.4, 0), rgb(220, 50, 50))
	cy(m, "Hat2", 3.8, 2.2, at(0, 15.5, 0), rgb(220, 50, 50))
	cy(m, "Hat3", 2.5, 2.2, at(0, 17.5, 0), rgb(220, 50, 50))
	ba(m, "HatTip", 1.5, at(0, 18.9, 0), rgb(220, 50, 50))
	return m
end

function GP.wateringCan(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "WateringCan")
	local body = rgb(70, 160, 220)
	cy(m, "Body", 11, 11, at(0, 5.5, 0), body, M.Metal)
	cy(m, "RimBottom", 11.4, 0.9, at(0, 0.5, 0), rgb(40, 110, 170), M.Metal)
	cy(m, "RimMid", 11.3, 0.8, at(0, 5.5, 0), rgb(40, 110, 170), M.Metal)
	cy(m, "RimTop", 11.4, 0.9, at(0, 10.8, 0), rgb(40, 110, 170), M.Metal)
	cy(m, "Water", 9.6, 0.4, at(0, 10.7, 0), rgb(90, 200, 255), M.Glass)
	be(m, "Spout", pt(4, 2.5, 0), pt(14, 13, 0), 2.6, body, M.Metal)
	cy(m, "RoseStem", 3.4, 0.9, at(14, 13, 0) * CFrame.Angles(0, 0, math.rad(-45)), rgb(40, 110, 170), M.Metal)
	local rose = cy(m, "Rose", 5.6, 1.2, at(14.6, 13.7, 0) * CFrame.Angles(0, 0, math.rad(-45)), body, M.Metal)
	for k = 1, 7 do
		local a = k / 7 * math.pi * 2
		ba(m, "Hole", 0.5, at(15.5 + math.cos(a) * 1.4 * 0.7, 14.6 + math.cos(a) * 1.4 * 0.7, math.sin(a) * 1.8), INK)
	end
	local pts = {
		Vector3.new(-5, 10.4, 0),
		Vector3.new(-9, 9, 0),
		Vector3.new(-10, 5.5, 0),
		Vector3.new(-8.6, 2, 0),
		Vector3.new(-5, 1, 0),
	}
	for i = 1, #pts - 1 do
		be(
			m,
			"Handle",
			pt(pts[i].X, pts[i].Y, pts[i].Z),
			pt(pts[i + 1].X, pts[i + 1].Y, pts[i + 1].Z),
			1.7,
			body,
			M.Metal
		)
	end
	return m
end

function GP.flowerPot(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "FlowerPot")
	cy(m, "Pot", 6, 5, at(0, 2.5, 0), GP.Colors.Terracotta, M.Concrete)
	cy(m, "Rim", 7.6, 1.5, at(0, 5.6, 0), rgb(224, 128, 84), M.Concrete)
	cy(m, "Soil", 6.8, 0.4, at(0, 6.2, 0), rgb(96, 64, 40), M.Ground)
	for i = 1, 3 do
		local a = i / 3 * math.pi * 2
		GP.flower(
			m,
			at(math.cos(a) * 1.6, 6, math.sin(a) * 1.6),
			s,
			col or GP.Colors.Petals[(i * 2) % 7 + 1],
			6 + i * 2
		)
	end
	return m
end

function GP.birdBath(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "BirdBath")
	local stone = GP.Colors.Stone
	cy(m, "Base", 8, 2, at(0, 1, 0), stone, M.Slate)
	cy(m, "Column", 3, 8, at(0, 6, 0), rgb(182, 180, 174), M.Slate)
	cy(m, "Ring", 5, 1.2, at(0, 8, 0), stone, M.Slate)
	cy(m, "Bowl", 14, 2, at(0, 10.2, 0), stone, M.Slate)
	cy(m, "Lip", 15, 0.9, at(0, 11.2, 0), rgb(190, 188, 182), M.Slate)
	cy(m, "Water", 12.4, 0.5, at(0, 11.1, 0), rgb(110, 200, 255), M.Glass)
	ba(m, "Bird", V(3.4, 3.4, 4.6), at(4.5, 13.4, 0), rgb(80, 150, 230))
	ba(m, "BirdHead", 2.2, at(4.5, 15.4, -1.8), rgb(80, 150, 230))
	part(m, "Beak", V(0.6, 0.6, 1.4), at(4.5, 15.3, -3.2), rgb(255, 170, 40))
	part(m, "Tail", V(1.4, 0.6, 3), at(4.5, 13.6, 3.2) * CFrame.Angles(math.rad(-20), 0, 0), rgb(50, 100, 190))
	ba(m, "Eye", 0.5, at(5.3, 15.7, -2.4), INK)
	return m
end

function GP.beeHive(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "BeeHive")
	local d = { 16, 17, 15, 13, 10.5, 7.5, 4 }
	local y = 0
	for i, dia in ipairs(d) do
		local h = if i == #d then 2 else 3
		cy(
			m,
			"Ring",
			dia,
			h,
			at(0, y + h / 2, 0),
			if i % 2 == 0 then rgb(255, 205, 70) else rgb(240, 170, 40),
			M.Fabric
		)
		y += h - 0.3
	end
	part(m, "Door", V(4.6, 4, 1), at(0, 2.2, -7.9), rgb(80, 48, 28), M.Wood)
	ba(m, "Bump", 2, at(0, 22, 0), rgb(255, 205, 70))
	return m
end

function GP.bee(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Bee")
	ba(m, "Body", V(2.4, 2, 3.4), at(0, 0, 0), rgb(255, 214, 40))
	for i = -1, 1 do
		part(m, "Stripe", V(2.5, 2.1, 0.5), at(0, 0, i * 1.0), INK, nil, Enum.PartType.Ball)
	end
	ba(m, "Head", 1.5, at(0, 0.1, -2), INK)
	for sx = -1, 1, 2 do
		ba(
			m,
			"Wing",
			V(2.8, 0.3, 1.6),
			at(sx * 1.8, 1.4, 0.2) * CFrame.Angles(0, 0, math.rad(sx * 18)),
			rgb(230, 245, 255),
			M.Glass
		)
	end
	return m
end

function GP.ladybug(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Ladybug")
	part(m, "Shell", V(11, 7, 13), at(0, 3, 0), rgb(226, 40, 40), M.SmoothPlastic, Enum.PartType.Ball)
	part(m, "Seam", V(0.5, 7.2, 13.1), at(0, 3, 0), INK, nil, Enum.PartType.Ball)
	ba(m, "Head", V(6, 4.4, 4), at(0, 2.2, -6.8), INK)
	for _, p in ipairs({ { -3, 5.8, -2 }, { 3, 5.8, -2 }, { -3.6, 5, 2.6 }, { 3.6, 5, 2.6 }, { 0, 6.6, 5 } }) do
		ba(m, "Spot", 1.9, at(p[1], p[2], p[3]), INK)
	end
	for sx = -1, 1, 2 do
		ba(m, "Eye", 1.1, at(sx * 1.5, 3, -8.4), WHITE)
		be(m, "Antenna", at(sx * 1, 4, -8).Position, at(sx * 2.4, 7, -10.4).Position, 0.4, INK)
	end
	return m
end

function GP.snail(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Snail")
	ba(m, "Body", V(5, 3.4, 15), at(0, 1.7, 1), rgb(228, 200, 150))
	ba(m, "Head", V(4.4, 4.6, 4.4), at(0, 3.4, -6.2), rgb(228, 200, 150))
	for sx = -1, 1, 2 do
		be(m, "Stalk", at(sx * 1, 4.6, -6.6).Position, at(sx * 1.6, 8.4, -7.4).Position, 0.7, rgb(214, 184, 134))
		ba(m, "Eye", 1.3, at(sx * 1.6, 8.8, -7.5), INK)
	end
	ba(m, "Shell", V(4.4, 11, 11), at(0, 7, 2.6), rgb(190, 120, 60))
	ba(m, "ShellRing", V(4.7, 7.4, 7.4), at(0, 7, 2.6), rgb(230, 170, 90))
	ba(m, "ShellCore", V(4.9, 3.6, 3.6), at(0, 7, 2.6), rgb(190, 120, 60))
	return m
end

function GP.wheelbarrow(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Wheelbarrow")
	local red = rgb(210, 56, 50)
	part(m, "Tray", V(9, 3.4, 10), at(0, 5.6, 0.6) * CFrame.Angles(math.rad(8), 0, 0), red, M.Metal)
	part(m, "TrayFront", V(9.4, 3.8, 0.8), at(0, 6, -4.8) * CFrame.Angles(math.rad(8), 0, 0), rgb(176, 40, 36), M.Metal)
	part(m, "Soil", V(8, 0.6, 9), at(0, 7.4, 0.6) * CFrame.Angles(math.rad(8), 0, 0), rgb(96, 64, 40), M.Ground)
	cy(m, "Wheel", 6, 1.6, at(0, 3, -6.2) * CFrame.Angles(0, 0, math.pi / 2), INK, M.Rubber)
	cy(m, "Hub", 2.2, 1.9, at(0, 3, -6.2) * CFrame.Angles(0, 0, math.pi / 2), rgb(200, 200, 205), M.Metal)
	for sx = -1, 1, 2 do
		be(m, "Handle", pt(sx * 3.6, 4.6, 4), pt(sx * 3.9, 6.4, 12), 1.1, GP.Colors.Wood, M.Wood)
		be(m, "Leg", pt(sx * 3.6, 4.4, 3.8), pt(sx * 3.9, 0.4, 5.4), 0.9, INK, M.Metal)
		be(m, "Fork", pt(sx * 1.6, 3.2, -6), pt(sx * 3.4, 5, -2), 0.8, INK, M.Metal)
	end
	for i, p in ipairs({ { -2.2, 0 }, { 1, -1.4 }, { 2.6, 2.2 } }) do
		GP.flower(m, at(p[1], 7.5, p[2]), s, GP.Colors.Petals[(i * 3) % 7 + 1], 5 + i)
	end
	return m
end

function GP.butterfly(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Butterfly")
	col = col or GP.Colors.Petals[2 + (math.floor(cf.X) % 5)]
	cy(m, "Body", 0.7, 5, at(0, 0, 0) * CFrame.Angles(math.pi / 2, 0, 0), INK)
	for sx = -1, 1, 2 do
		part(
			m,
			"WingTop",
			V(4.6, 0.25, 4.2),
			at(sx * 2.9, 0.5, -0.8) * CFrame.Angles(0, math.rad(sx * 14), math.rad(sx * 22)),
			col,
			M.SmoothPlastic,
			Enum.PartType.Ball
		)
		part(
			m,
			"WingLow",
			V(3.2, 0.25, 3),
			at(sx * 2.4, 0.2, 1.4) * CFrame.Angles(0, math.rad(sx * -10), math.rad(sx * 16)),
			col:Lerp(WHITE, 0.4),
			M.SmoothPlastic,
			Enum.PartType.Ball
		)
		ba(m, "Dot", V(1.1, 0.4, 1.1), at(sx * 3.1, 0.7, -0.8), WHITE)
	end
	return m
end

function GP.mushroomCluster(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Mushrooms")
	for i, spec in ipairs({
		{ 0, 0, 12, rgb(220, 50, 50) },
		{ 8, 3, 8, rgb(255, 150, 60) },
		{ -7, 4, 6, rgb(220, 50, 50) },
	}) do
		local h = spec[3]
		cy(m, "Stalk", h * 0.3, h, at(spec[1], h / 2, spec[2]), rgb(246, 238, 218))
		part(m, "Cap", V(h * 0.95, h * 0.5, h * 0.95), at(spec[1], h, spec[2]), spec[4], nil, Enum.PartType.Ball)
		for k = 1, 5 do
			local a = k * 1.26 + i
			ba(
				m,
				"Spot",
				h * 0.13,
				at(spec[1] + math.cos(a) * h * 0.3, h + h * 0.18, spec[2] + math.sin(a) * h * 0.3),
				WHITE
			)
		end
	end
	return m
end

-- a picket fence run along local X (length studs): rails + pointed pickets
function GP.fence(par, cf, s, length, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "PicketFence")
	col = col or rgb(250, 244, 232)
	part(m, "Rail", V(length, 1.4, 1), at(length / 2, 3, 0.8), col, M.Wood)
	part(m, "Rail", V(length, 1.4, 1), at(length / 2, 8, 0.8), col, M.Wood)
	local x = 1.5
	while x < length do
		part(m, "Picket", V(2.6, 12, 0.9), at(x, 6, 0), col, M.Wood)
		part(m, "Tip", V(1.84, 1.84, 0.9), at(x, 12.2, 0) * CFrame.Angles(0, 0, math.rad(45)), col, M.Wood)
		x += 3.4
	end
	return m
end

function GP.sprinkler(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Sprinkler")
	cy(m, "Base", 6, 2, at(0, 1, 0), rgb(60, 66, 80), M.Metal)
	cy(m, "Stem", 2.2, 7, at(0, 5, 0), rgb(255, 205, 60), M.Metal)
	cy(m, "Head", 4, 2, at(0, 9, 0), rgb(255, 205, 60), M.Metal)
	for dir = 0, 2 do
		local a = dir * math.pi * 2 / 3
		local prev = pt(0, 10, 0)
		for k = 1, 16 do
			local t = k / 16
			local r, y = t * 36, 10 + 26 * t - 28 * t * t
			local p = pt(math.cos(a) * r, y, math.sin(a) * r)
			ba(m, "Drop", 1.7 * (1 - t * 0.4), CFrame.new(p), rgb(120, 210, 255), M.Glass)
			prev = p
		end
	end
	return m
end

function GP.lantern(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Lantern")
	cy(m, "Post", 1.2, 14, at(0, 7, 0), rgb(58, 50, 56), M.Metal)
	part(m, "Cage", V(3.8, 4.6, 3.8), at(0, 16, 0), rgb(255, 224, 140), nil, nil, true).Transparency = 0.1
	part(m, "Cap", V(5, 0.9, 5), at(0, 18.8, 0), rgb(58, 50, 56), M.Metal)
	part(m, "Foot", V(4, 1, 4), at(0, 0.5, 0), rgb(58, 50, 56), M.Metal)
	GP.light(m.Cage, col or rgb(255, 214, 130), 1.5, 45)
	return m
end

-- the garden gate: two stone posts with pots, an arch of wood + vines + flowers, a hanging sign. width = inner opening (studs, unscaled)
function GP.gate(par, cf, s, text, width)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "GardenGate")
	local half = (width or 40) / 2 + 3
	local stone, wood = rgb(170, 166, 158), GP.Colors.Wood
	for sx = -1, 1, 2 do
		part(m, "Post", V(6, 26, 6), at(sx * half, 13, 0), stone, M.Brick)
		part(m, "PostCap", V(8, 2, 8), at(sx * half, 27, 0), rgb(190, 186, 178), M.Slate)
		GP.flowerPot(m, at(sx * half, 28, 0), s * 0.9, GP.Colors.Petals[(sx + 4) % 7 + 1])
		for i = 0, 6 do
			part(m, "Brick", V(6.3, 0.5, 6.3), at(sx * half, 3 + i * 3.6, 0), rgb(150, 146, 138), M.Brick)
		end
	end
	-- the arch: a half circle of beams
	local n, R, top = 14, half, 26
	local prev
	for i = 0, n do
		local t = math.pi - i / n * math.pi
		local p = pt(math.cos(t) * R, top + math.sin(t) * 13, 0)
		if prev then
			be(m, "Arch", prev, p, 2.6, wood, M.Wood)
		end
		prev = p
	end
	-- vines + flowers on the arch
	local rng = Random.new(math.floor(cf.X) + 5)
	for i = 0, n * 2 do
		local t = math.pi - i / (n * 2) * math.pi
		local p = pt(math.cos(t) * R, top + math.sin(t) * 13, 0)
		ba(
			m,
			"Leaf",
			V(3.2, 2, 3.2),
			CFrame.new(p),
			rgb(70 + rng:NextInteger(0, 40), 150 + rng:NextInteger(0, 30), 56),
			M.Grass
		)
		if rng:NextNumber() < 0.45 then
			ba(
				m,
				"Blossom",
				2.4,
				CFrame.new(p + Vector3.new(0, 1.2 * s, -1.6 * s)),
				GP.Colors.Petals[rng:NextInteger(1, #GP.Colors.Petals)]
			)
		end
		if rng:NextNumber() < 0.3 then
			local len = rng:NextNumber(4, 11)
			part(m, "Vine", V(0.7, len, 0.7), CFrame.new(p - Vector3.new(0, len / 2 * s, 0)), rgb(70, 150, 52), M.Grass)
		end
	end
	for sx = -1, 1, 2 do -- posts get a vine each
		for k = 0, 5 do
			ba(m, "Leaf", V(3.2, 2.6, 3.2), at(sx * (half - 3.4), 4 + k * 4.2, -1 + (k % 2)), rgb(80, 170, 56), M.Grass)
		end
	end
	-- sign on two chains under the arch top
	local board = GP.sign(
		m,
		at(0, top + 8.5, -1.2),
		V(width and math.max(26, width * 0.7) or 28, 7, 1.4),
		text or "GARDEN",
		rgb(112, 76, 46)
	)
	local sw = width and math.max(26, width * 0.7) or 28
	for sx = -1, 1, 2 do
		local cx = sx * (sw / 2 - 2)
		local yArch = top + 13 * math.sqrt(math.max(0.05, 1 - (cx / R) ^ 2))
		local y0 = top + 12
		part(m, "Chain", V(0.5, yArch - y0, 0.5), at(cx, (yArch + y0) / 2, -1.2), INK, M.Metal)
	end
	return m
end

-- a clump of tall grass blades (decor, never collides)
function GP.tuft(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Tuft")
	local rng = Random.new(math.floor(cf.X * 7 + cf.Z))
	for i = 1, 7 do
		local h = rng:NextNumber(10, 22)
		part(
			m,
			"Blade",
			V(1.6, h, 0.5),
			at(rng:NextNumber(-3, 3), h / 2, rng:NextNumber(-2, 2))
				* CFrame.Angles(
					math.rad(rng:NextNumber(-12, 12)),
					rng:NextNumber(0, 3),
					math.rad(rng:NextNumber(-14, 14))
				),
			col or rgb(80 + rng:NextInteger(0, 30), 168 + rng:NextInteger(0, 24), 60),
			M.Grass
		)
	end
	return m
end

function GP.stones(par, cf, s, count, spread)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "SteppingStones")
	local rng = Random.new(math.floor(cf.X + cf.Z))
	for i = 1, count or 5 do
		local sz = rng:NextNumber(5, 8)
		cy(
			m,
			"Stone",
			sz,
			1.2,
			at((i - 1) * (spread or 9) - ((count or 5) - 1) * (spread or 9) / 2, 0.5, rng:NextNumber(-1.4, 1.4)),
			rgb(170 + rng:NextInteger(-12, 12), 168 + rng:NextInteger(-12, 12), 160),
			M.Slate
		)
	end
	return m
end

return GP
