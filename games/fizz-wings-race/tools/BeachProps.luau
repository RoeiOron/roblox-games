--!strict
-- WORLD 2 PROP LIBRARY: the beach / sandbox. Same signature and rules as GardenProps; requiring this module adds the props to the GardenProps table.
local GP = require(script.Parent.GardenProps)
local part, model, frame = GP.part, GP.model, GP.frame
local M = Enum.Material

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local WHITE, INK = rgb(250, 248, 240), rgb(36, 32, 40)
local SAND, SAND2, SANDWET = rgb(236, 212, 150), rgb(222, 194, 132), rgb(196, 168, 112)
GP.Colors.Sand = { rgb(238, 214, 152), rgb(228, 202, 140), rgb(244, 224, 168), rgb(220, 192, 130) }
GP.Colors.Beach =
	{ rgb(255, 90, 90), rgb(255, 200, 50), rgb(70, 190, 230), rgb(255, 130, 60), rgb(255, 120, 180), rgb(90, 210, 150) }

function GP.palm(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Palm")
	local prev = pt(0, 0, 0)
	for i = 1, 7 do
		local t = i / 7
		local p = pt(math.sin(t * 1.2) * 5, t * 36, 0)
		be(m, "Trunk", prev, p, 3.4 - t * 1.4, if i % 2 == 0 then rgb(150, 108, 68) else rgb(132, 92, 58), M.Wood)
		prev = p
	end
	local top = prev
	for k = 0, 8 do
		local a = k / 9 * math.pi * 2
		local dir = cf:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)))
		local mid = top + dir * 9 * s + Vector3.new(0, 6 * s, 0)
		local tip = mid + dir * 8 * s + Vector3.new(0, -8 * s, 0)
		local col = if k % 2 == 0 then rgb(60, 160, 70) else rgb(84, 184, 84)
		local widths = { 3, 6, 7.5, 7, 5, 2.4 }
		for j = 0, 5 do
			local t0, t1 = j / 6, (j + 1) / 6
			local function bz(t)
				return top:Lerp(mid, t):Lerp(mid:Lerp(tip, t), t)
			end
			local p0, p1 = bz(t0), bz(t1)
			local mid2 = (p0 + p1) / 2
			part(
				m,
				"Leaf",
				Vector3.new(widths[j + 1] * s, 0.4 * s, ((p1 - p0).Magnitude + 0.4)),
				CFrame.lookAt(mid2, p1) * CFrame.Angles(0, 0, math.rad(if k % 2 == 0 then 8 else -8)),
				col,
				M.Grass
			)
		end
	end
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		ba(
			m,
			"Coconut",
			3.2,
			CFrame.new(top + cf:VectorToWorldSpace(Vector3.new(math.cos(a) * 2 * s, -2.2 * s, math.sin(a) * 2 * s))),
			rgb(110, 76, 46)
		)
	end
	return m
end

function GP.umbrella(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Umbrella")
	col = col or rgb(255, 90, 90)
	cy(m, "Pole", 1.2, 26, at(0, 13, 0) * CFrame.Angles(0, 0, math.rad(6)), rgb(240, 240, 240), M.Metal)
	local top = at(1.4, 26, 0)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		part(
			m,
			"Slice",
			V(10, 0.7, 5.6),
			top * CFrame.Angles(0, a, 0) * CFrame.new(-5.2 * s, -1.4 * s, 0) * CFrame.Angles(0, 0, math.rad(16)),
			if k % 2 == 0 then col else WHITE,
			M.Fabric
		)
	end
	ba(m, "Cap", 2.2, top * CFrame.new(0, 1.2 * s, 0), rgb(255, 214, 60))
	part(m, "Towel", V(11, 0.5, 20), at(9, 0.3, -2) * CFrame.Angles(0, math.rad(-12), 0), WHITE, M.Fabric)
	for i = 0, 3 do
		part(
			m,
			"Stripe",
			V(11.2, 0.6, 2),
			at(9, 0.35, -9 + i * 5.2) * CFrame.Angles(0, math.rad(-12), 0),
			col,
			M.Fabric
		)
	end
	return m
end

function GP.beachBall(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "BeachBall")
	ba(m, "Ball", 10, at(0, 5, 0), WHITE)
	local cols = { rgb(255, 80, 80), rgb(255, 214, 60), rgb(70, 160, 240) }
	for i = 0, 2 do
		local a = i / 3 * math.pi
		cy(m, "Panel", 10.5, 1.6, at(0, 5, 0) * CFrame.Angles(0, a, math.rad(90)), cols[i + 1])
	end
	return m
end

function GP.bucket(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Bucket")
	col = col or rgb(255, 90, 90)
	cy(m, "Body", 8, 8.4, at(0, 4.2, 0), col)
	cy(m, "Rim", 8.8, 0.9, at(0, 8.4, 0), rgb(255, 214, 60))
	cy(m, "Base", 8.6, 0.8, at(0, 0.4, 0), rgb(255, 214, 60))
	local prev = pt(-4.2, 8, 0)
	for i = 1, 8 do
		local a = math.pi - i / 8 * math.pi
		local p = pt(math.cos(a) * 4.2, 8 + math.sin(a) * 4, 0)
		be(m, "Handle", prev, p, 0.7, rgb(240, 240, 240))
		prev = p
	end
	cy(m, "Sand", 7.2, 0.5, at(0, 8.3, 0), SAND2, M.Sand)
	be(m, "SpadeShaft", pt(6, 0.4, 3), pt(7.2, 12, 3), 0.9, rgb(70, 160, 230))
	part(m, "SpadeBlade", V(3.6, 4, 0.7), at(6, 1.8, 3) * CFrame.Angles(math.rad(-10), 0, 0), rgb(70, 160, 230))
	return m
end

function GP.starfish(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Starfish")
	col = col or rgb(255, 140, 70)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		be(m, "Arm", pt(0, 0.9, 0), pt(math.cos(a) * 5.5, 0.9, math.sin(a) * 5.5), 2.0, col)
		ba(m, "Tip", 1.7, at(math.cos(a) * 5.7, 0.9, math.sin(a) * 5.7), col)
	end
	ba(m, "Centre", V(3.4, 2, 3.4), at(0, 1, 0), col)
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2 + 0.3
		ba(m, "Dot", 0.7, at(math.cos(a) * 1.4, 2, math.sin(a) * 1.4), rgb(255, 230, 150))
	end
	return m
end

function GP.shell(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Shell")
	ba(m, "Body", V(9, 5.5, 7), at(0, 2.8, 0), rgb(255, 196, 190))
	for k = -3, 3 do
		part(
			m,
			"Ridge",
			V(0.7, 5.2, 7.2),
			at(k * 1.15, 2.8, 0) * CFrame.Angles(0, 0, math.rad(k * 7)),
			rgb(255, 232, 226),
			M.SmoothPlastic,
			Enum.PartType.Ball
		)
	end
	ba(m, "Hinge", V(4, 2.4, 3), at(0, 1.1, 2.6), rgb(240, 160, 150))
	ba(m, "Pearl", 1.8, at(0, 3.2, -1.2), WHITE, M.Glass)
	return m
end

function GP.crab(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Crab")
	local red = rgb(235, 70, 55)
	ba(m, "Body", V(10, 5, 7), at(0, 4, 0), red)
	for sx = -1, 1, 2 do
		for j = 0, 2 do
			be(m, "Leg", pt(sx * 4, 3.4, -2 + j * 2.4), pt(sx * 8.4, 0.4, -3 + j * 3.2), 0.9, rgb(210, 55, 45))
		end
		be(m, "Arm", pt(sx * 4.4, 4.6, -3), pt(sx * 7, 7, -6.5), 1.3, red)
		ba(m, "Claw", V(4, 3.4, 4), at(sx * 7.4, 7.6, -7.4), red)
		part(m, "Pincer", V(1, 1.2, 3), at(sx * 7.4, 8.3, -9.4), rgb(170, 36, 30))
		be(m, "Stalk", pt(sx * 1.6, 6, -3), pt(sx * 1.8, 8.6, -3.2), 0.6, red)
		ba(m, "Eye", 1.9, at(sx * 1.8, 9.2, -3.4), WHITE)
		ba(m, "Pupil", 0.9, at(sx * 1.8, 9.2, -4.3), INK)
	end
	return m
end

function GP.surfboard(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Surfboard")
	col = col or rgb(70, 190, 230)
	local tilt = at(0, 0, 0) * CFrame.Angles(math.rad(-8), 0, 0) * CFrame.new(0, 12 * s, 0)
	part(m, "Board", V(6.4, 24, 1.1), tilt, col, M.SmoothPlastic)
	ba(m, "Nose", V(6.4, 6.4, 1.1), tilt * CFrame.new(0, 12 * s, 0), col)
	part(m, "Stripe", V(1.1, 26, 1.3), tilt, WHITE)
	part(m, "Stripe2", V(5.2, 1.4, 1.3), tilt * CFrame.new(0, 3 * s, 0), rgb(255, 214, 60))
	part(m, "Fin", V(0.6, 4, 3), tilt * CFrame.new(0, -10 * s, 1.6 * s), rgb(40, 40, 50))
	return m
end

function GP.flagPole(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Flag")
	col = col or rgb(255, 90, 90)
	cy(m, "Pole", 0.9, 22, at(0, 11, 0), rgb(240, 240, 240))
	ba(m, "Top", 1.6, at(0, 22.4, 0), rgb(255, 214, 60))
	for i = 0, 3 do
		part(m, "Flag", V(8 - i * 1.6, 1.3, 0.4), at(4.4 - i * 0.8, 20.6 - i * 1.2, 0), col, M.Fabric)
	end
	return m
end

function GP.sandcastle(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Sandcastle")
	local function tower(x, z, d, h, flag)
		cy(m, "Tower", d, h, at(x, h / 2, z), SAND2, M.Sand)
		cy(m, "TowerTop", d + 1.4, 1.4, at(x, h + 0.5, z), SAND, M.Sand)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			part(
				m,
				"Merlon",
				V(1.6, 1.8, 1.6),
				at(x + math.cos(a) * (d / 2 + 0.2), h + 2, z + math.sin(a) * (d / 2 + 0.2)) * CFrame.Angles(0, -a, 0),
				SAND,
				M.Sand
			)
		end
		if flag then
			cy(m, "Pole", 0.4, 7, at(x, h + 4.4, z), rgb(240, 240, 240))
			part(m, "Pennant", V(3.2, 1.8, 0.2), at(x + 1.7, h + 6.8, z), rgb(255, 80, 80), M.Fabric)
		end
	end
	part(m, "Keep", V(14, 14, 11), at(0, 7, 0), SAND2, M.Sand)
	for k = -3, 3, 1 do
		part(m, "Merlon", V(1.6, 1.8, 1.6), at(k * 2, 14.9, -5.2), SAND, M.Sand)
	end
	part(m, "Gate", V(4.2, 6.4, 1), at(0, 3.2, -5.6), rgb(120, 86, 56), M.Wood)
	ba(m, "GateArch", V(4.2, 4.2, 1), at(0, 6.4, -5.6), rgb(120, 86, 56), M.Wood)
	for sx = -1, 1, 2 do
		tower(sx * 11, -2, 6, 17, true)
	end
	tower(0, 8, 7, 22, true)
	for k = 0, 5 do
		ba(m, "Shell", 1.6, at(-6 + k * 2.4, 0.9, -8.4), if k % 2 == 0 then WHITE else rgb(255, 196, 190))
	end
	return m
end

function GP.iceCream(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "IceCream")
	for i = 0, 5 do
		local d = 8 - i * 1.1
		cy(m, "Cone", d, 3.2, at(0, 3 + (5 - i) * 2.6, 0), if i % 2 == 0 then rgb(222, 170, 90) else rgb(200, 144, 70))
	end
	ba(m, "ScoopA", 10, at(0, 21, 0), rgb(255, 150, 190))
	ba(m, "ScoopB", 9, at(0, 28, 0), rgb(255, 236, 170))
	ba(m, "Cherry", 3, at(0, 33.4, 0), rgb(220, 30, 50))
	for k = 0, 8 do
		local a = k / 9 * math.pi * 2
		ba(m, "Drip", V(2.4, 3.2, 2.4), at(math.cos(a) * 4.6, 18.4, math.sin(a) * 4.6), rgb(255, 150, 190))
	end
	return m
end

function GP.lifeRing(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "LifeRing")
	local R = 7
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		ba(
			m,
			"Seg",
			3.6,
			at(math.cos(a) * R, R + 1 + math.sin(a) * R, 0),
			if k % 4 < 2 then rgb(240, 60, 60) else WHITE
		)
	end
	cy(m, "Post", 1.2, R + 1, at(0, (R + 1) / 2, 2.4), rgb(120, 90, 60), M.Wood)
	return m
end

function GP.lifeguard(par, cf, s)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "LifeguardTower")
	local white, red = WHITE, rgb(240, 70, 70)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			be(m, "Leg", pt(sx * 5, 0, sz * 4), pt(sx * 3.4, 15, sz * 3), 1.4, rgb(140, 100, 64), M.Wood)
		end
	end
	part(m, "Floor", V(9.4, 1, 8.4), at(0, 15.2, 0), rgb(200, 150, 100), M.WoodPlanks)
	part(m, "Back", V(9.4, 6, 0.8), at(0, 18.6, 3.8), white, M.WoodPlanks)
	for sx = -1, 1, 2 do
		part(m, "Side", V(0.8, 6, 8), at(sx * 4.6, 18.6, 0), white, M.WoodPlanks)
	end
	for k = 0, 4 do
		part(m, "Stripe", V(9.5, 1, 0.9), at(0, 16.8 + k * 1.2, 3.85), if k % 2 == 0 then red else white)
	end
	part(m, "Roof", V(13, 0.9, 12), at(0, 22.2, 0) * CFrame.Angles(math.rad(8), 0, 0), red, M.WoodPlanks)
	for k = 1, 6 do
		be(m, "Rung", pt(-2.2, 2.3 * k, -6 + k * 0.3), pt(2.2, 2.3 * k, -6 + k * 0.3), 0.7, rgb(140, 100, 64), M.Wood)
	end
	be(m, "LadderL", pt(-2.2, 0, -6), pt(-2.2, 15, -3.5), 0.9, rgb(140, 100, 64), M.Wood)
	be(m, "LadderR", pt(2.2, 0, -6), pt(2.2, 15, -3.5), 0.9, rgb(140, 100, 64), M.Wood)
	cy(m, "Pole", 0.7, 9, at(5.2, 25, 3), rgb(240, 240, 240))
	part(m, "Flag", V(5, 3, 0.3), at(7.6, 28.2, 3), rgb(255, 214, 60), M.Fabric)
	return m
end

function GP.cabana(par, cf, s, col)
	local at, V, pt, cy, ba, be = frame(cf, s)
	local m = model(par, "Cabana")
	col = col or rgb(70, 190, 230)
	for i = 0, 5 do
		part(m, "Wall", V(2.6, 13, 14), at(-8 + i * 3.2, 6.5, 0), if i % 2 == 0 then col else WHITE, M.WoodPlanks)
	end
	part(m, "Door", V(5, 9, 0.6), at(0, 4.5, -7.3), rgb(120, 86, 56), M.Wood)
	for k = 0, 3 do
		part(
			m,
			"RoofSlat",
			V(20, 1.2, 4.4),
			at(0, 13.8 + (1 - math.abs(k - 1.5) / 1.5) * 2, -7 + k * 4.5)
				* CFrame.Angles(math.rad((k - 1.5) * 12), 0, 0),
			if k % 2 == 0 then col else WHITE,
			M.WoodPlanks
		)
	end
	ba(m, "Window", V(4, 4, 0.6), at(-5.6, 8, -7.3), rgb(150, 220, 255), M.Glass)
	return m
end

return GP
