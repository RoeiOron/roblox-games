--!strict
-- POLISH PASS v3. require(SetPieces)(GardenBuilder) after ThemeBuilder
--   * GardenBuilder.Extra(ctx, rock, lawn, deco, d0, d1) runs after every decorate: fly-through SET PIECES per level (PLAN below), a far floor
--     so the lower walls show no void, and every rough material (Sand / Sandstone / Grass / Fabric / Ground ...) turned SmoothPlastic
--   * Dunes: rolling ellipsoid dunes in 3 layers instead of picket boxes; Castle: low curtain walls + round turrets with red cones;
--     Desk: lower, slightly toppled cube columns; a wider sea with foam crests
-- Set pieces (decoration only, never collide): flowerHoop, sprinkler, wave (tunnel inside a curling wave), buoy, bunting, arch, rainbow, hula, slinky.
return function(GB)
	local I = GB._
	local GP, lane, P, seeded = I.GP, I.lane, I.P, I.seeded
	local M = Enum.Material
	local up = Vector3.yAxis
	local function rgb(r, g, b)
		return Color3.fromRGB(r, g, b)
	end
	local WHITE, GREEN = rgb(250, 248, 240), rgb(84, 168, 62)
	local PET, BEACH, TOY = GP.Colors.Petals, GP.Colors.Beach, GP.Colors.Toy
	local STONE = { rgb(226, 200, 150), rgb(214, 186, 132), rgb(236, 212, 164), rgb(206, 178, 126) }
	local RAINBOW = {
		rgb(232, 60, 60),
		rgb(250, 140, 50),
		rgb(250, 210, 50),
		rgb(90, 190, 90),
		rgb(60, 150, 235),
		rgb(110, 90, 210),
		rgb(190, 100, 200),
	}
	local LETTERS =
		{ "A", "B", "C", "D", "E", "F", "G", "H", "J", "K", "L", "M", "N", "O", "P", "R", "S", "T", "W", "1", "2", "3" }

	local function frameAt(ctx, d)
		local c, flat, right, W, H, floorY = lane(ctx, d)
		return c, flat, right, W, H, floorY, c.Y + H
	end
	local function facing(pos, flat)
		return CFrame.lookAt(pos, pos + flat)
	end
	-- a thin slab from p0 to p1 lying across the lane (len along the lane)
	local function strip(parent, p0, p1, flat, len, thick, col, mat, tr)
		local dir = p1 - p0
		local seg = dir.Magnitude
		if seg < 0.01 then
			return nil
		end
		local n = flat:Cross(dir.Unit)
		local p = GP.part(
			parent,
			"Strip",
			Vector3.new(len, thick, seg + 0.3),
			CFrame.fromMatrix((p0 + p1) / 2, flat, n),
			col,
			mat or M.SmoothPlastic
		)
		if tr then
			p.Transparency = tr
		end
		return p
	end
	local function onEllipse(c, right, cy, rx, ry, a)
		return Vector3.new(c.X, cy, c.Z) + right * (rx * math.cos(a)) + up * (ry * math.sin(a))
	end
	local function skip(ctx, d0, d1)
		local g = ctx.garden
		local pc = g.Piece or g.Mower
		if pc and d1 >= pc.From - 70 and d0 <= pc.To + 70 then
			return true
		end
		local fin = ctx.course.Finish.D
		return d0 < 70 or d1 > fin - 90
	end

	local function addSphere(p)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = p
		return p
	end
	-- Ball parts render as a sphere of their SMALLEST side, so ellipsoids are blocks with a sphere SpecialMesh
	local function ell(parent, name, size, cf, col, mat)
		return addSphere(GP.part(parent, name, size, cf, col, mat or M.SmoothPlastic))
	end

	local SP = {}

	-- a giant flower you fly through: a ring of petals on a bent stem
	function SP.flowerHoop(ctx, deco, d, i)
		local c, flat, right, W, H, floorY = frameAt(ctx, d)
		local R = math.clamp(math.min(W - 6, c.Y - floorY + 4), 14, 28)
		local center = Vector3.new(c.X, c.Y, c.Z)
		local m = GP.model(deco, "FlowerHoop")
		local col, col2 = PET[i % #PET + 1], PET[(i + 3) % #PET + 1]
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			local radial = right * math.cos(a) + up * math.sin(a)
			ell(
				m,
				"Petal",
				Vector3.new(2.4, 13, 9),
				CFrame.fromMatrix(center + radial * R, flat, radial),
				if k % 2 == 0 then col else col2
			)
			GP.ball(m, "Pollen", 2.6, CFrame.new(center + radial * (R - 9.5)), rgb(255, 205, 50))
		end
		local g = Vector3.new(c.X, floorY, c.Z) + right * (R + 24)
		local p1 = g + up * (c.Y - floorY) * 0.95
		local p2 = center + right * (R + 6)
		local prev = g
		for j = 1, 8 do
			local t = j / 8
			local p = g:Lerp(p1, t):Lerp(p1:Lerp(p2, t), t)
			GP.beam(m, "Stem", prev, p, 3.8, GREEN, M.SmoothPlastic)
			if j == 3 or j == 5 then
				ell(
					m,
					"Leaf",
					Vector3.new(14, 1.4, 6),
					CFrame.new(p) * CFrame.Angles(0, j * 0.7, math.rad(j == 3 and 20 or -20)),
					rgb(96, 188, 70)
				)
			end
			prev = p
		end
		GP.bee(m, CFrame.new(center + up * (R + 9) + right * 3), 2.6)
	end

	-- sprinkler jets arcing over the lane
	function SP.sprinkler(ctx, deco, d, i)
		local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
		local m = GP.model(deco, "Sprinkler")
		local base = Vector3.new(c.X, floorY, c.Z) + right * (W + 12)
		GP.cyl(m, "Post", 5, 7, CFrame.new(base + up * 3.5), rgb(60, 70, 84), M.Metal)
		GP.ball(m, "Head", 8, CFrame.new(base + up * 8), rgb(255, 205, 50), M.SmoothPlastic)
		local span, peak = 2 * W + 24, (top - floorY) * 0.95
		for k = -2, 2 do
			local prev
			for j = 0, 14 do
				local t = j / 14
				local p = base
					+ right * (-span * t)
					+ up * (8 + peak * 4 * t * (1 - t))
					+ flat * (k * 7 * math.sin(t * math.pi))
				if prev then
					GP.beam(m, "Jet", prev, p, 2.4 - math.abs(k) * 0.3, rgb(160, 222, 255), M.SmoothPlastic).Transparency =
						0.35
				end
				prev = p
			end
			GP.ball(m, "Splash", 5, CFrame.new(prev), WHITE).Transparency = 0.25
		end
	end

	-- the tunnel INSIDE a curling wave: the lip rises from the floor, curls over the lane and drops on the far side
	function SP.wave(ctx, deco, d0, len)
		local m = GP.model(deco, "WaveTunnel")
		local N = 11
		local a0, a1 = math.rad(-8), math.rad(205)
		for d = d0, d0 + len, 10 do
			local t = (d - d0) / len
			local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
			local k = math.clamp(math.sin(math.pi * t) * 2.4, 0.3, 1)
			local ry = (top - floorY) / 2 * 1.1 * k
			local cy = floorY + ry
			local prev
			for i = 0, N do
				local a = a0 + (a1 - a0) * i / N
				local f = if a > math.rad(150) then 1 - (a - math.rad(150)) / math.rad(55) * 0.3 else 1
				local p = onEllipse(c, right, cy, (W + 6) * f, ry, a)
				if prev then
					local lip = i >= N - 1
					strip(
						m,
						prev,
						p,
						flat,
						10.6,
						if lip then 2.6 else 1.6,
						if lip then WHITE else rgb(24, 118, 214):Lerp(rgb(80, 224, 232), i / N),
						M.SmoothPlastic,
						if lip then 0.05 else 0.28
					)
					if lip and (d - d0) % 30 == 0 then
						GP.ball(m, "Foam", 6, CFrame.new(p), WHITE)
					end
				end
				prev = p
			end
			GP.part(
				m,
				"Water",
				Vector3.new(2 * (W + 4), 0.5, 10.6),
				facing(Vector3.new(c.X, floorY + 0.35, c.Z), flat),
				rgb(70, 200, 232),
				M.SmoothPlastic
			).Transparency =
				0.3
		end
	end

	-- a floating life ring to fly through
	function SP.buoy(ctx, deco, d, i)
		local c, flat, right, W, H, floorY = frameAt(ctx, d)
		local R = math.clamp(math.min(W - 6, c.Y - floorY + 4), 14, 28)
		local center = Vector3.new(c.X, c.Y, c.Z)
		local m = GP.model(deco, "Buoy")
		for k = 0, 19 do
			local a = k / 20 * math.pi * 2
			local radial = right * math.cos(a) + up * math.sin(a)
			GP.ball(
				m,
				"Ring",
				Vector3.new(7.6, 8.4, 8.6),
				CFrame.fromMatrix(center + radial * R, flat, radial),
				if k % 2 == 0 then rgb(232, 60, 60) else WHITE
			)
		end
		GP.flagPole(m, CFrame.new(center + up * (R + 5)), 1.2, BEACH[i % #BEACH + 1])
	end

	-- bunting across the lane (above the flight area)
	function SP.bunting(ctx, deco, d, i, cols)
		local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
		local m = GP.model(deco, "Bunting")
		local h = top + 14 - floorY
		local a = Vector3.new(c.X, floorY, c.Z) - right * (W + 14)
		local b = Vector3.new(c.X, floorY, c.Z) + right * (W + 14)
		for _, e in ipairs({ a, b }) do
			GP.cyl(m, "Pole", 2.6, h, CFrame.new(e + up * (h / 2)), WHITE, M.SmoothPlastic)
			GP.ball(m, "Knob", 4.4, CFrame.new(e + up * h), rgb(255, 205, 50))
		end
		local prev
		for j = 0, 16 do
			local t = j / 16
			local p = (a + up * h):Lerp(b + up * h, t) - up * (11 * math.sin(math.pi * t))
			if prev then
				GP.beam(m, "String", prev, p, 0.7, WHITE, M.SmoothPlastic)
			end
			if j > 0 and j < 16 then
				GP.part(
					m,
					"Pennant",
					Vector3.new(4.6, 4.6, 0.5),
					facing(p - up * 3, flat) * CFrame.Angles(0, 0, math.rad(45)),
					cols[(j + i) % #cols + 1],
					M.SmoothPlastic
				)
			end
			prev = p
		end
	end

	-- a stone arch gate (castle)
	function SP.arch(ctx, deco, d, i)
		local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
		local m = GP.model(deco, "StoneArch")
		local rx, ry = W + 8, (top - floorY) + 10
		local prev
		for j = 0, 18 do
			local p = onEllipse(c, right, floorY, rx, ry, j / 18 * math.pi)
			if prev then
				strip(m, prev, p, flat, 12, 8, STONE[(j + i) % #STONE + 1], M.SmoothPlastic)
			end
			prev = p
		end
		GP.flagPole(
			m,
			CFrame.new(onEllipse(c, right, floorY, rx, ry, math.pi / 2) + up * 2),
			1.5,
			BEACH[i % #BEACH + 1]
		)
	end

	-- a rainbow arch with clouds at its feet (toy world)
	function SP.rainbow(ctx, deco, d, i)
		local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
		local m = GP.model(deco, "Rainbow")
		for j = 0, 6 do
			local rx, ry = W + 10 - j * 3.6, (top - floorY) + 12 - j * 3.6
			local prev
			for k = 0, 14 do
				local p = onEllipse(c, right, floorY, rx, ry, k / 14 * math.pi)
				if prev then
					strip(m, prev, p, flat, 7, 3.9, RAINBOW[j + 1], M.SmoothPlastic)
				end
				prev = p
			end
		end
		for s = -1, 1, 2 do
			local foot = Vector3.new(c.X, floorY, c.Z) + right * (s * (W + 3))
			ell(m, "Cloud", Vector3.new(20, 13, 16), CFrame.new(foot + up * 5), WHITE)
			ell(m, "Cloud", Vector3.new(15, 11, 13), CFrame.new(foot + right * (s * -9) + flat * 6 + up * 3), WHITE)
			ell(m, "Cloud", Vector3.new(14, 10, 12), CFrame.new(foot + right * (s * 8) - flat * 6 + up * 3), WHITE)
		end
	end

	-- an upright hula hoop
	function SP.hula(ctx, deco, d, i)
		local c, flat, right, W, H, floorY, top = frameAt(ctx, d)
		local R = math.clamp((top - floorY) * 0.4, 14, 34)
		local center = Vector3.new(c.X, floorY + R + 3, c.Z)
		local m = GP.model(deco, "HulaHoop")
		local prev
		for k = 0, 24 do
			local p = center + right * (R * math.cos(k / 24 * math.pi * 2)) + up * (R * math.sin(k / 24 * math.pi * 2))
			if prev then
				GP.beam(m, "Hoop", prev, p, 3, if k % 4 < 2 then TOY[i % #TOY + 1] else WHITE, M.SmoothPlastic)
			end
			prev = p
		end
	end

	-- a giant slinky lying along the lane
	function SP.slinky(ctx, deco, d, i)
		local m = GP.model(deco, "Slinky")
		for j = 0, 9 do
			local c, flat, right, W, H, floorY, top = frameAt(ctx, d + j * 3.4)
			local R = (top - floorY) * 0.36
			local center = Vector3.new(c.X, (floorY + top) / 2, c.Z)
			local prev
			for k = 0, 14 do
				local a = j * 0.45 + k / 14 * math.pi * 2
				local p = center + right * (R * math.cos(a)) + up * (R * math.sin(a))
				if prev then
					GP.beam(m, "Coil", prev, p, 1.5, rgb(196, 202, 214), M.Metal)
				end
				prev = p
			end
		end
	end

	-- nature decoration
	local function leaf(m, pos, yaw, s, roll)
		return ell(
			m,
			"Leaf",
			Vector3.new(5.2 * s, 0.6 * s, 2.2 * s),
			CFrame.new(pos) * CFrame.Angles(0, yaw, roll),
			rgb(86, 176, 62)
		)
	end
	-- a daisy / tulip standing on the floor
	local function standBloom(m, base, h, s, col, yaw, tulip)
		local top = base + up * h
		GP.beam(m, "Stem", base, top, 0.8 * s, rgb(70, 150, 50), M.SmoothPlastic)
		leaf(m, base + up * (h * 0.3), yaw, s, math.rad(-24))
		leaf(m, base + up * (h * 0.5), yaw + math.pi, s, math.rad(-24))
		local head = CFrame.new(top) * CFrame.Angles(0, yaw, 0)
		if tulip then
			for i = 0, 3 do
				local a = i / 4 * math.pi * 2
				ell(
					m,
					"Petal",
					Vector3.new(2.6 * s, 5 * s, 2 * s),
					head
						* CFrame.new(math.cos(a) * 1.1 * s, 1.8 * s, math.sin(a) * 1.1 * s)
						* CFrame.Angles(math.sin(a) * 0.3, 0, -math.cos(a) * 0.3),
					col
				)
			end
		else
			ell(m, "Core", Vector3.new(2.2 * s, 1.6 * s, 2.2 * s), head * CFrame.new(0, 0.3 * s, 0), rgb(255, 205, 50))
			for i = 0, 7 do
				local a = i / 8 * math.pi * 2
				ell(
					m,
					"Petal",
					Vector3.new(3.6 * s, 0.9 * s, 1.7 * s),
					head * CFrame.new(math.cos(a) * 2.9 * s, 0.1 * s, math.sin(a) * 2.9 * s) * CFrame.Angles(0, -a, 0),
					col
				)
			end
		end
	end
	-- a flower head on a wall, looking into the lane
	local function wallBloom(m, pos, normal, s, col)
		local head = CFrame.lookAt(pos, pos + normal)
		ell(m, "Core", Vector3.new(2.4 * s, 2.4 * s, 1.6 * s), head, rgb(255, 205, 50))
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			ell(
				m,
				"Petal",
				Vector3.new(3.8 * s, 1.7 * s, 0.9 * s),
				head * CFrame.new(math.cos(a) * 3 * s, math.sin(a) * 3 * s, 0) * CFrame.Angles(0, 0, a),
				col
			)
		end
	end
	local function mushroom(m, base, h, s, yaw)
		GP.cyl(m, "Stalk", 2.2 * s, h * s, CFrame.new(base + up * (h * s / 2)), rgb(246, 238, 218), M.SmoothPlastic)
		local cap = ell(
			m,
			"Cap",
			Vector3.new(h * 0.95 * s, h * 0.55 * s, h * 0.95 * s),
			CFrame.new(base + up * (h * s)),
			rgb(224, 56, 56)
		)
		for i = 0, 3 do
			local a = yaw + i * 1.7
			ell(
				m,
				"Dot",
				Vector3.new(1.3 * s, 0.5 * s, 1.3 * s),
				CFrame.new(base + up * (h * s + h * 0.26 * s) + Vector3.new(math.cos(a), 0, math.sin(a)) * h * 0.3 * s),
				WHITE
			)
		end
		return cap
	end
	local function dandelion(m, base, h, s)
		GP.beam(m, "Stem", base, base + up * h, 0.6 * s, rgb(84, 160, 60), M.SmoothPlastic)
		ell(m, "Puff", Vector3.new(4.2 * s, 4.2 * s, 4.2 * s), CFrame.new(base + up * (h + 1.6 * s)), WHITE).Transparency =
			0.1
	end
	local function butterflyAt(m, pos, yaw, s, col)
		local cf = CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
		GP.cyl(m, "Body", 0.6 * s, 4 * s, cf * CFrame.Angles(math.pi / 2, 0, 0), rgb(40, 34, 50))
		for sx = -1, 1, 2 do
			ell(
				m,
				"Wing",
				Vector3.new(4 * s, 0.3 * s, 3.6 * s),
				cf * CFrame.new(sx * 2.5 * s, 0.5 * s, -0.7 * s) * CFrame.Angles(0, 0, sx * math.rad(24)),
				col
			)
			ell(
				m,
				"Wing",
				Vector3.new(2.8 * s, 0.3 * s, 2.6 * s),
				cf * CFrame.new(sx * 2.1 * s, 0.2 * s, 1.5 * s) * CFrame.Angles(0, 0, sx * math.rad(16)),
				col:Lerp(WHITE, 0.4)
			)
		end
	end
	SP.nature = function(ctx, parent, d0, d1)
		local m = GP.model(parent, "Nature")
		local d = d0 + 40
		local k = 0
		while d <= d1 do
			k += 1
			if not skip(ctx, d, d + 8) then
				local c, flat, right, W, H, floorY = lane(ctx, d)
				local rng = seeded(ctx, d, 9)
				local base0 = Vector3.new(c.X, floorY, c.Z)
				-- floor: a little patch beside one wall
				local side = if k % 2 == 0 then 1 else -1
				local edge = base0 + right * (side * (W - rng:NextNumber(5, 15))) + flat * rng:NextNumber(-8, 8)
				local roll = rng:NextNumber()
				if roll < 0.45 then
					for i = 1, 3 do
						standBloom(
							m,
							edge + right * rng:NextNumber(-5, 5) + flat * rng:NextNumber(-6, 6),
							rng:NextNumber(9, 17),
							rng:NextNumber(1.3, 2),
							PET[rng:NextInteger(1, #PET)],
							rng:NextNumber(0, 6.28),
							rng:NextNumber() < 0.4
						)
					end
				elseif roll < 0.7 then
					mushroom(m, edge, rng:NextNumber(6, 10), rng:NextNumber(1.2, 1.7), rng:NextNumber(0, 6.28))
					mushroom(
						m,
						edge + right * rng:NextNumber(-5, 5) + flat * 4,
						rng:NextNumber(4, 6),
						1.1,
						rng:NextNumber(0, 6.28)
					)
				elseif roll < 0.88 then
					for i = 1, 3 do
						dandelion(
							m,
							edge + right * rng:NextNumber(-5, 5) + flat * rng:NextNumber(-6, 6),
							rng:NextNumber(8, 14),
							rng:NextNumber(1.2, 1.7)
						)
					end
				else
					GP.tuft(m, CFrame.new(edge), 1.2)
				end
				-- walls: a flowering vine climbing the opposite wall, 3 blooms looking into the lane
				local ws = -side
				local wallBase = base0 + right * (ws * (W - 1.5))
				local topH = math.clamp(math.min(H, 60) * 0.75, 14, 36)
				local inward = -right * ws
				GP.beam(
					m,
					"Vine",
					wallBase,
					wallBase + up * topH + inward * 0.5,
					0.9,
					rgb(66, 140, 48),
					M.SmoothPlastic
				)
				for j = 1, 3 do
					local hy = topH * (0.3 + 0.3 * j)
					local pos = wallBase + up * hy + inward * 1.2
					leaf(m, pos + flat * 2.4, math.atan2(flat.X, flat.Z), 1, math.rad(rng:NextNumber(-30, 30)))
					wallBloom(
						m,
						pos + inward * 0.8 + flat * rng:NextNumber(-1.5, 1.5),
						inward,
						rng:NextNumber(1.1, 1.6),
						PET[rng:NextInteger(1, #PET)]
					)
				end
				-- an occasional butterfly, away from the ring lane
				if k % 3 == 0 then
					butterflyAt(
						m,
						base0 + right * (side * (W - 18)) + up * rng:NextNumber(14, 30) + flat * rng:NextNumber(-10, 10),
						rng:NextNumber(0, 6.28),
						1.8,
						PET[rng:NextInteger(2, #PET)]
					)
				end
			end
			d += 60
		end
	end

	-- { kind, first d, step }
	local PLAN = {
		L1 = {},
		L2 = { { "sprinkler", 120, 230 } },
		L3 = {},
		L4 = { { "wave", 170, 600 }, { "buoy", 320, 300 }, { "bunting", 100, 180 } },
		L5 = { { "arch", 150, 190 }, { "bunting", 245, 190 } },
		L6 = { { "arch", 150, 210 }, { "bunting", 255, 210 }, { "wave", 1100, 99999 } },
		L7 = { { "rainbow", 170, 300 }, { "hula", 320, 300 } },
		L8 = { { "hula", 150, 240 }, { "slinky", 270, 480 } },
	}
	local WAVE_LEN = 140

	local KEEP = { -- everything else gets SmoothPlastic
		[M.SmoothPlastic] = true,
		[M.Plastic] = true,
		[M.Neon] = true,
		[M.Glass] = true,
		[M.ForceField] = true,
		[M.Metal] = true,
		[M.DiamondPlate] = true,
		[M.Wood] = true,
		[M.WoodPlanks] = true,
		[M.Rubber] = true,
		[M.Foil] = true,
	}
	local FAR = {
		Grass = rgb(98, 172, 64),
		Hedge = rgb(98, 172, 64),
		Flowers = rgb(98, 172, 64),
		Desk = rgb(214, 176, 122),
	}

	GB.Extra = function(ctx, rock, lawn, deco, d0, d1)
		local far = FAR[ctx.style]
		if far then -- the lower walls show the horizon: a uniform far floor (same colour = no z-fight on bends)
			local m = GP.model(lawn, "FarFloor")
			local d = d0
			while d <= d1 do
				local c, flat, right, W, H, floorY = lane(ctx, d)
				GP.part(
					m,
					"Far",
					Vector3.new(2 * W + 1100, 2, 26),
					facing(Vector3.new(c.X, floorY - 1.7, c.Z), flat),
					far,
					M.SmoothPlastic
				)
				d += 24
			end
		end
		if ctx.style == "Grass" or ctx.style == "Hedge" or ctx.style == "Flowers" then
			SP.nature(ctx, deco, d0, d1)
		end
		local plan = PLAN[ctx.id]
		if plan then
			local pm = GP.model(deco, "SetPieces")
			local cols = if ctx.style == "Dunes" or ctx.style == "Castle" then BEACH else TOY
			for pi, e in ipairs(plan) do
				local kind, d, step, n = e[1], e[2], e[3], 0
				while d <= d1 do
					n += 1
					local len = if kind == "wave" then WAVE_LEN else 6
					if not skip(ctx, d, d + len) then
						SP[kind](
							ctx,
							pm,
							d,
							if kind == "wave" then WAVE_LEN else n + pi,
							if kind == "bunting" then cols else nil
						)
					end
					d += step
				end
			end
		end
		for _, root in ipairs({ rock, lawn, deco }) do
			for _, x in ipairs(root:GetDescendants()) do
				if x:IsA("BasePart") and not KEEP[x.Material] then
					x.Material = M.SmoothPlastic
				end
			end
		end
	end

	local Themes = GB.Themes
	local function sea(ctx, deco, d0, d1)
		local d = d0
		while d <= d1 do
			local c, flat, right, W, H, floorY = lane(ctx, d)
			local rng = seeded(ctx, d, 3)
			for s = -1, 1, 2 do
				local pos = Vector3.new(c.X, floorY - 4, c.Z) + right * (s * (W + 530))
				P(
					ctx,
					deco,
					"Sea",
					Vector3.new(700, 2, 130),
					facing(pos, flat),
					rgb(60, 190, 215),
					false,
					M.SmoothPlastic
				).Transparency =
					0.12
				P(
					ctx,
					deco,
					"Foam",
					Vector3.new(14, 2.4, 130),
					facing(Vector3.new(c.X, floorY - 3.4, c.Z) + right * (s * (W + 183)), flat),
					WHITE,
					false,
					M.SmoothPlastic
				)
				for k = 1, 3 do
					local cp = Vector3.new(c.X, floorY - 2.8, c.Z)
						+ right * (s * (W + rng:NextNumber(230, 700)))
						+ flat * rng:NextNumber(-55, 55)
					P(
						ctx,
						deco,
						"Crest",
						Vector3.new(rng:NextNumber(30, 80), 0.5, 4),
						facing(cp, flat) * CFrame.Angles(0, math.rad(90), 0),
						WHITE,
						false,
						M.SmoothPlastic
					).Transparency =
						0.2
				end
			end
			d += 120
		end
	end

	-- rolling dunes in three layers
	local function duneH(d, s)
		return math.clamp(18 + 13 * math.sin(d / 57 + s * 1.7) + 7 * math.sin(d / 23 + s * 0.6), 8, 40)
	end
	local D = Themes.Dunes
	D.floorMat = M.SmoothPlastic
	D.backdrop = sea
	D.rMin, D.rMax, D.gapMin, D.gapMax = 45, 140, 40, 65
	D.wall = function(ctx, rock, deco, q)
		local s = q.s
		if q.i % 3 == 0 then -- near dunes (collidable like cave walls)
			local h = duneH(q.d, s)
			local w = 46 + q.rng:NextNumber(0, 10)
			local pos = Vector3.new(q.c.X, q.floorY, q.c.Z) + q.right * (s * (q.W + 2 + w * 0.32))
			local col = rgb(238, 214, 160):Lerp(rgb(222, 186, 128), q.rng:NextNumber(0, 1))
			addSphere(P(ctx, rock, "Dune", Vector3.new(w, h * 2, 30), facing(pos, q.flat), col, true, M.SmoothPlastic)).CastShadow =
				false
			if q.rng:NextNumber() < 0.3 then
				GP.tuft(deco, CFrame.new(pos + up * (h * 0.92)) * CFrame.Angles(0, q.rng:NextNumber() * 6, 0), 0.9)
			end
			if q.rng:NextNumber() < 0.05 then
				GP.beachBall(deco, CFrame.new(pos + q.right * (s * -w * 0.2) + up * (h * 0.55)), 1.4)
			end
		end
		if q.i % 6 == 0 then -- far dunes
			local h = duneH(q.d + 90, s) * 1.6 + 10
			local pos = Vector3.new(q.c.X, q.floorY, q.c.Z) + q.right * (s * (q.W + 78))
			addSphere(
				P(
					ctx,
					deco,
					"FarDune",
					Vector3.new(90, h * 2, 70),
					facing(pos, q.flat),
					rgb(240, 220, 172),
					false,
					M.SmoothPlastic
				)
			).CastShadow =
				false
		end
		if q.i % 12 == 0 then -- the horizon
			local h = duneH(q.d + 200, s) * 2.4 + 20
			local pos = Vector3.new(q.c.X, q.floorY, q.c.Z) + q.right * (s * (q.W + 150))
			addSphere(
				P(
					ctx,
					deco,
					"HorizonDune",
					Vector3.new(140, h * 2, 120),
					facing(pos, q.flat),
					rgb(246, 228, 186),
					false,
					M.SmoothPlastic
				)
			).CastShadow =
				false
		end
	end

	-- the sandcastle canyon: low curtain walls, round turrets with red cone roofs
	local C = Themes.Castle
	C.floorMat = M.SmoothPlastic
	C.backdrop = sea
	C.wall = function(ctx, rock, deco, q)
		local s = q.s
		local hw = 30 + 8 * math.sin(q.d / 70 + s)
		local col = STONE[(q.i // 4) % #STONE + 1]
		local base = Vector3.new(q.c.X, q.floorY, q.c.Z) + q.right * (s * (q.W + 6))
		P(
			ctx,
			rock,
			"CastleWall",
			Vector3.new(10, hw, 6.6),
			facing(base + up * (hw / 2 - 1), q.flat),
			col,
			true,
			M.SmoothPlastic
		).CastShadow =
			false
		if q.i % 2 == 0 then
			P(
				ctx,
				deco,
				"Merlon",
				Vector3.new(10.2, 5, 3.6),
				facing(base + up * (hw + 1.5), q.flat),
				col:Lerp(WHITE, 0.12),
				false,
				M.SmoothPlastic
			)
		end
		if q.i % 6 == 0 then
			local tp = base + q.right * (s * 8)
			local th = hw + 24
			GP.cyl(deco, "Tower", 24, th, CFrame.new(tp + up * (th / 2 - 1)), col:Lerp(WHITE, 0.06), M.SmoothPlastic)
			GP.cyl(deco, "Cap", 28, 4, CFrame.new(tp + up * (th + 1)), col:Lerp(WHITE, 0.2), M.SmoothPlastic)
			if q.i % 12 == 0 then
				for k, dia in ipairs({ 24, 16, 8 }) do
					GP.cyl(
						deco,
						"Roof",
						dia,
						6,
						CFrame.new(tp + up * (th + 5 + (k - 1) * 6)),
						rgb(214, 70, 70),
						M.SmoothPlastic
					)
				end
				GP.flagPole(deco, CFrame.new(tp + up * (th + 22)), 1.3, BEACH[(q.i // 12 + s + 1) % #BEACH + 1])
			end
		end
		if q.i % 15 == 0 then -- tall towers behind
			local bp = Vector3.new(q.c.X, q.floorY, q.c.Z) + q.right * (s * (q.W + 70))
			local th = 80 + 30 * math.sin(q.d / 40)
			GP.cyl(deco, "FarTower", 34, th, CFrame.new(bp + up * (th / 2 - 1)), rgb(234, 214, 168), M.SmoothPlastic)
			for k, dia in ipairs({ 36, 24, 12 }) do
				GP.cyl(
					deco,
					"FarRoof",
					dia,
					8,
					CFrame.new(bp + up * (th + 4 + (k - 1) * 8)),
					rgb(220, 80, 80),
					M.SmoothPlastic
				)
			end
		end
	end

	-- the desk: lower cube columns, a little toppled
	local K = Themes.Desk
	K.wall = function(ctx, rock, deco, q)
		local top = q.H * (1 + ctx.floorShare) * 0.5 + q.rng:NextNumber(0, 60)
		local n = math.ceil(top / 24)
		local r = q.W + 1 + q.rng:NextNumber() * 1.2
		local side = if q.s > 0 then Enum.NormalId.Left else Enum.NormalId.Right
		local yaw = math.rad(q.rng:NextNumber(-7, 7))
		for k = 1, n do
			local pos = Vector3.new(q.c.X, q.floorY + (k - 0.5) * 24 - 1, q.c.Z) + q.right * (q.s * (r + 12))
			local b = P(
				ctx,
				rock,
				"Block",
				Vector3.new(24, 24, 24),
				facing(pos, q.flat) * CFrame.Angles(0, yaw * (if k % 2 == 0 then -1 else 1), 0),
				TOY[(q.i * 3 + k + (if q.s > 0 then 2 else 0)) % #TOY + 1],
				true,
				M.SmoothPlastic
			)
			b.CastShadow = false
			if q.rng:NextNumber() < 0.14 then
				GP.letterOn(b, side, LETTERS[q.rng:NextInteger(1, #LETTERS)], WHITE)
			end
		end
	end
end
