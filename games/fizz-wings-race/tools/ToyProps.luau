--!strict
-- WORLD 3 PROP LIBRARY: the kid's room (desk top, under the bed, the giant toy room). Same signature / rules as GardenProps; requiring it adds the
-- props to the GardenProps table. s = 1 is roughly a 12-stud toy block.
local GP = require(script.Parent.GardenProps)
local part, model, frame = GP.part, GP.model, GP.frame
local M = Enum.Material

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local WHITE, INK = rgb(250, 248, 240), rgb(36, 32, 40)
GP.Colors.Toy = {
	rgb(238, 70, 70),
	rgb(255, 196, 40),
	rgb(60, 150, 235),
	rgb(70, 190, 100),
	rgb(255, 130, 50),
	rgb(170, 100, 230),
	rgb(255, 120, 180),
}
local TOY = GP.Colors.Toy

local function letterOn(p, face, text, col)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = col or WHITE
	l.Parent = g
	local pad = Instance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight =
		UDim.new(0.1, 0), UDim.new(0.1, 0), UDim.new(0.1, 0), UDim.new(0.1, 0)
	pad.Parent = l
end
GP.letterOn = letterOn

function GP.alphaBlock(par, cf, s, idx)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "AlphaBlock")
	idx = idx or 1
	local col = TOY[(idx - 1) % #TOY + 1]
	local b = part(m, "Block", V(12, 12, 12), at(0, 6, 0), col, M.SmoothPlastic)
	local letters = { "A", "B", "C", "D", "E", "F", "G", "H", "1", "2", "3", "4" }
	for k, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Right }) do
		letterOn(b, face, letters[(idx * 3 + k) % #letters + 1], WHITE)
	end
	for sx = -1, 1, 2 do
		part(m, "Rail", V(1, 12.4, 1), at(sx * 6, 6, -6), col:Lerp(INK, 0.12))
		part(m, "Rail", V(1, 12.4, 1), at(sx * 6, 6, 6), col:Lerp(INK, 0.12))
	end
	return m
end

function GP.blockStack(par, cf, s)
	local m = model(par, "BlockStack")
	local at = frame(cf, s)
	GP.alphaBlock(m, at(-6.5, 0, 0) * CFrame.Angles(0, math.rad(8), 0), s, 1)
	GP.alphaBlock(m, at(6.5, 0, 1) * CFrame.Angles(0, math.rad(-12), 0), s, 2)
	GP.alphaBlock(m, at(0, 12, 0.5) * CFrame.Angles(0, math.rad(24), 0), s, 3)
	return m
end

function GP.crayon(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Crayon")
	col = col or TOY[1]
	cy(m, "Body", 4, 20, at(0, 10, 0), col)
	cy(m, "Wrap", 4.2, 12, at(0, 10, 0), col:Lerp(WHITE, 0.25))
	cy(m, "Band", 4.3, 1.2, at(0, 4.4, 0), col:Lerp(INK, 0.3))
	cy(m, "Band", 4.3, 1.2, at(0, 15.6, 0), col:Lerp(INK, 0.3))
	cy(m, "Cone1", 3.8, 2, at(0, 21, 0), col)
	cy(m, "Cone2", 3, 2, at(0, 22.8, 0), col)
	cy(m, "Cone3", 2, 1.8, at(0, 24.5, 0), col)
	ba(m, "Tip", 1.4, at(0, 25.5, 0), col)
	return m
end

function GP.pencil(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Pencil")
	cy(m, "Body", 3.4, 24, at(0, 14, 0), rgb(255, 205, 40))
	for k = 0, 2 do
		part(m, "Facet", V(0.5, 24, 1.1), at(math.cos(k * 2.1) * 1.7, 14, math.sin(k * 2.1) * 1.7), rgb(235, 176, 20))
	end
	cy(m, "Metal", 3.6, 3, at(0, 27, 0), rgb(180, 184, 194), M.Metal)
	cy(m, "Eraser", 3.2, 3, at(0, 29.5, 0), rgb(255, 130, 160))
	cy(m, "Wood", 3, 2.4, at(0, 1.2, 0), rgb(236, 200, 150))
	cy(m, "Lead", 1.4, 1.8, at(0, 0.5, 0), rgb(60, 60, 70))
	return m
end

function GP.teddy(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Teddy")
	col = col or rgb(190, 130, 80)
	local light = col:Lerp(WHITE, 0.45)
	ba(m, "Belly", V(11, 12, 9), at(0, 6.4, 0), col, M.Fabric)
	ba(m, "BellyPatch", V(7, 8, 3), at(0, 6, -3.6), light, M.Fabric)
	ba(m, "Head", 9.4, at(0, 15.6, 0), col, M.Fabric)
	ba(m, "Snout", V(4.6, 3.6, 3.4), at(0, 14.4, -4.2), light, M.Fabric)
	ba(m, "Nose", V(1.8, 1.2, 1.2), at(0, 15.2, -5.8), INK)
	for sx = -1, 1, 2 do
		ba(m, "Ear", 3.6, at(sx * 4.2, 19.6, 0.4), col, M.Fabric)
		ba(m, "EarIn", 2.2, at(sx * 4.2, 19.6, -0.9), light, M.Fabric)
		ba(m, "Eye", 1.3, at(sx * 2.2, 16.8, -4.1), INK)
		ba(m, "Arm", V(3.6, 7, 3.6), at(sx * 6.4, 8.4, -1) * CFrame.Angles(0, 0, math.rad(sx * 20)), col, M.Fabric)
		ba(m, "Leg", V(4.4, 4, 6), at(sx * 3.6, 2, -3.4), col, M.Fabric)
		ba(m, "Foot", V(3.2, 2.6, 3), at(sx * 3.6, 2, -6.2), light, M.Fabric)
	end
	for sx = -1, 1, 2 do
		part(
			m,
			"Bow",
			V(3.2, 2.4, 1.2),
			at(sx * 2, 11.2, -3.8) * CFrame.Angles(0, 0, math.rad(sx * 22)),
			rgb(230, 50, 60),
			M.Fabric
		)
	end
	ba(m, "Knot", 1.4, at(0, 11.2, -3.9), rgb(200, 30, 40), M.Fabric)
	return m
end

function GP.toyCar(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "ToyCar")
	col = col or TOY[1]
	part(m, "Body", V(9, 4, 18), at(0, 3.6, 0), col)
	ba(m, "Hood", V(8.6, 3.4, 7), at(0, 5, -5.5), col)
	part(m, "Cabin", V(8, 3.8, 8), at(0, 7.4, 2), col:Lerp(WHITE, 0.2))
	part(m, "Window", V(8.2, 2.6, 6.4), at(0, 7.5, 2), rgb(150, 220, 255), M.Glass)
	for sx = -1, 1, 2 do
		for _, z in ipairs({ -5.4, 5.6 }) do
			cy(m, "Tire", 5.2, 2.2, at(sx * 4.8, 2.6, z) * CFrame.Angles(0, 0, math.rad(90)), INK, M.Rubber)
			cy(
				m,
				"Hub",
				2.6,
				2.4,
				at(sx * 4.9, 2.6, z) * CFrame.Angles(0, 0, math.rad(90)),
				rgb(240, 240, 240),
				M.Metal
			)
		end
		ba(m, "Light", 1.5, at(sx * 2.8, 4.2, -9.2), rgb(255, 244, 150), nil, true)
	end
	part(m, "Stripe", V(1.4, 0.4, 18.2), at(0, 5.7, 0), WHITE)
	return m
end

function GP.duck(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Duck")
	local y = rgb(255, 214, 40)
	ba(m, "Body", V(10, 8, 12), at(0, 4.4, 0), y)
	ba(m, "Tail", V(3.4, 3.4, 4), at(0, 7.2, 6), y)
	ba(m, "Head", 6.4, at(0, 10.6, -3.4), y)
	part(m, "Beak", V(3.4, 1.2, 3), at(0, 10.2, -7), rgb(255, 130, 40))
	for sx = -1, 1, 2 do
		ba(m, "Eye", 1, at(sx * 2.4, 11.6, -5.8), INK)
		ba(m, "Wing", V(2, 4.6, 6.4), at(sx * 5, 5.2, 0.6) * CFrame.Angles(0, 0, math.rad(sx * 12)), rgb(250, 196, 30))
	end
	return m
end

function GP.dice(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Dice")
	part(m, "Cube", V(10, 10, 10), at(0, 5, 0), WHITE, M.SmoothPlastic)
	local RX = CFrame.Angles(math.rad(90), 0, 0)
	for _, p in ipairs({ { 0, 0 }, { -1, 1 }, { 1, -1 } }) do
		cy(m, "Pip", 1.8, 0.3, at(p[1] * 2.6, 5 + p[2] * 2.6, -5.05) * RX, INK)
	end
	for _, p in ipairs({ { 0, 0 }, { -1, -1 }, { 1, 1 }, { -1, 1 }, { 1, -1 } }) do
		cy(m, "Pip", 1.8, 0.3, at(p[1] * 2.6, 10.05, p[2] * 2.6), INK)
	end
	return m
end

function GP.bookStack(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "BookStack")
	local y = 0
	for i = 1, 4 do
		local h, w, l = 2.4 + (i % 2) * 0.8, 15 - i, 21 - i * 1.4
		local c = TOY[(i * 2) % #TOY + 1]
		local cfi = at(0, y + h / 2, 0) * CFrame.Angles(0, math.rad(i * 17 - 30), 0)
		part(m, "Cover", V(w, h, l), cfi, c)
		part(m, "Pages", V(w - 1.4, h - 0.7, l - 0.5), cfi * CFrame.new(0.6 * s, 0, 0.5 * s), rgb(250, 240, 214))
		part(m, "Spine", V(0.6, h, l), cfi * CFrame.new(-w / 2 * s, 0, 0), c:Lerp(INK, 0.25))
		y += h
	end
	return m
end

function GP.balloon(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Balloon")
	col = col or TOY[1]
	ba(m, "Balloon", V(11, 13, 11), at(0, 20, 0), col)
	ba(m, "Shine", V(2.4, 4, 1.4), at(-2.6, 23, -4), col:Lerp(WHITE, 0.7), nil, true).Transparency = 0.35
	ba(m, "Knot", V(2.2, 1.6, 2.2), at(0, 13, 0), col:Lerp(INK, 0.2))
	be(m, "String", pt(0, 12.4, 0), pt(1.2, -4, 0), 0.25, rgb(240, 240, 240))
	return m
end

function GP.pinwheel(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Pinwheel")
	cy(m, "Stick", 0.9, 24, at(0, 12, 0), rgb(220, 180, 120), M.Wood)
	local head = at(0, 25, -1)
	for k = 0, 3 do
		part(
			m,
			"Blade",
			V(5.4, 5.4, 0.4),
			head
				* CFrame.Angles(0, 0, math.rad(k * 90))
				* CFrame.new(2.7 * s, 2.7 * s, 0)
				* CFrame.Angles(0, 0, math.rad(45)),
			TOY[k % #TOY + 1]
		)
	end
	ba(m, "Pin", 1.6, head * CFrame.new(0, 0, -0.5 * s), rgb(255, 214, 60))
	return m
end

function GP.ballCluster(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Balls")
	local rng = Random.new(5)
	for i = 1, 9 do
		ba(
			m,
			"Ball",
			5,
			at(rng:NextNumber(-7, 7), 2.5 + (i > 6 and 4.2 or 0), rng:NextNumber(-7, 7)),
			TOY[rng:NextInteger(1, #TOY)]
		)
	end
	return m
end

function GP.brick(par, cf, s, col, nx, nz)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Brick")
	col = col or TOY[1]
	nx, nz = nx or 4, nz or 2
	part(m, "Body", V(nx * 4, 4.8, nz * 4), at(0, 2.4, 0), col)
	for i = 1, nx do
		for j = 1, nz do
			cy(m, "Stud", 2.5, 1.2, at((i - (nx + 1) / 2) * 4, 5.4, (j - (nz + 1) / 2) * 4), col)
		end
	end
	return m
end

function GP.sock(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Sock")
	col = col or rgb(240, 90, 120)
	cy(m, "Leg", 5.4, 11, at(0, 5.5, 0), WHITE, M.Fabric)
	for k = 0, 2 do
		cy(m, "Stripe", 5.6, 1.4, at(0, 2.5 + k * 3, 0), col, M.Fabric)
	end
	cy(m, "Cuff", 6, 1.8, at(0, 11, 0), col, M.Fabric)
	ba(m, "Heel", V(6.4, 5, 6.4), at(0, 1.6, 1.6), col, M.Fabric)
	ba(m, "Toe", V(5.4, 4.2, 8), at(0, 1.8, -4.2), col, M.Fabric)
	return m
end

function GP.slipper(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Slipper")
	ba(m, "Sole", V(8, 2, 17), at(0, 1.2, 0), rgb(120, 80, 60), M.Fabric)
	ba(m, "Fluff", V(9, 6, 12), at(0, 4, -2), rgb(240, 150, 200), M.Fabric)
	ba(m, "Cuff", V(7.4, 4, 5), at(0, 4.6, 4.6), rgb(250, 190, 220), M.Fabric)
	for k = 0, 5 do
		ba(m, "Tuft", 2.6, at(-2.4 + (k % 3) * 2.4, 6.6, -5 + math.floor(k / 3) * 3), WHITE, M.Fabric)
	end
	return m
end

function GP.dustBunny(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "DustBunny")
	local rng = Random.new(3)
	for i = 1, 9 do
		ba(
			m,
			"Fluff",
			rng:NextNumber(3, 5.6),
			at(rng:NextNumber(-3, 3), 2.6 + rng:NextNumber(0, 2.8), rng:NextNumber(-3, 3)),
			rgb(150 + rng:NextInteger(0, 30), 146 + rng:NextInteger(0, 30), 150 + rng:NextInteger(0, 30)),
			M.Fabric
		)
	end
	return m
end

function GP.monsterEyes(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "MonsterEyes")
	col = col or rgb(255, 230, 60)
	for sx = -1, 1, 2 do
		ba(m, "Eye", V(5, 7, 1.4), at(sx * 4.4, 0, 0) * CFrame.Angles(0, 0, math.rad(sx * -14)), col, nil, true)
		ba(m, "Pupil", V(1.4, 5, 1.2), at(sx * 4.4, 0, -0.6), INK)
	end
	GP.light(m.Eye, col, 0.8, 22)
	return m
end

function GP.flashlight(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Flashlight")
	local RX = CFrame.Angles(math.rad(90), 0, 0)
	cy(m, "Handle", 4.4, 16, at(0, 3, 4) * RX, rgb(255, 196, 40))
	cy(m, "Grip", 4.7, 1.2, at(0, 3, 6) * RX, INK)
	cy(m, "Head", 7, 5, at(0, 3, -6) * RX, rgb(60, 60, 70), M.Metal)
	cy(m, "Lens", 6.2, 0.6, at(0, 3, -8.6) * RX, rgb(255, 250, 200), nil, true)
	return m
end

function GP.toyBunny(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "ToyBunny")
	local col = rgb(250, 230, 240)
	ba(m, "Body", V(9, 10, 8), at(0, 5, 0), col, M.Fabric)
	ba(m, "Head", 7.6, at(0, 12.6, -0.4), col, M.Fabric)
	for sx = -1, 1, 2 do
		ba(m, "Ear", V(2.6, 9, 1.8), at(sx * 2.2, 20, 0) * CFrame.Angles(0, 0, math.rad(sx * -8)), col, M.Fabric)
		ba(
			m,
			"EarIn",
			V(1.4, 7, 1),
			at(sx * 2.2, 20, -0.8) * CFrame.Angles(0, 0, math.rad(sx * -8)),
			rgb(255, 170, 190),
			M.Fabric
		)
		ba(m, "Eye", 1, at(sx * 2, 13.6, -3.6), INK)
		ba(m, "Foot", V(3.4, 2, 6), at(sx * 2.6, 1, -3), col, M.Fabric)
	end
	ba(m, "Nose", 1.1, at(0, 12.6, -4), rgb(255, 130, 160))
	ba(m, "Tail", 3.6, at(0, 3.6, 4.2), WHITE, M.Fabric)
	return m
end

function GP.toyTrain(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "ToyTrain")
	local RX, RZ = CFrame.Angles(math.rad(90), 0, 0), CFrame.Angles(0, 0, math.rad(90))
	part(m, "Chassis", V(8, 2, 22), at(0, 3.4, 0), INK)
	cy(m, "Boiler", 7, 12, at(0, 7.6, -4) * RX, rgb(70, 140, 230))
	part(m, "Cab", V(8, 9, 7), at(0, 8.4, 6), TOY[1])
	part(m, "CabRoof", V(9, 1, 8), at(0, 13.4, 6), INK)
	cy(m, "Stack", 2.6, 5, at(0, 14, -8), rgb(255, 214, 60))
	ba(m, "Puff", 4, at(0, 19, -8), WHITE).Transparency = 0.2
	for sx = -1, 1, 2 do
		for _, z in ipairs({ -7, 0, 7 }) do
			cy(m, "Wheel", 5.6, 1.4, at(sx * 4.4, 2.8, z) * RZ, TOY[1])
		end
	end
	return m
end

return GP
