--!strict
-- WORLD 2 + 3 THEMES for GardenBuilder. Called by GardenBuilder at load:
-- require(ThemeBuilder)(GardenBuilder) adds GardenBuilder.Themes[style] = { decorate, pillars }.
-- Styles (Config.Flight.Gardens[id].Style)
--   Dunes    W2 L4  sand dunes + palms, umbrellas, buckets, crabs, a far sea
--   Castle   W2 L5/L6  sandcastle canyon (merlon walls, towers with flags); Piece Kind "Keep" = a tunnel through a giant sand keep
--   Desk     W3 L7  the desk top: alphabet-block walls, wood floor, crayons, pencils, books, dice
--   UnderBed W3 L8  under the bed: bed-skirt walls, a mattress ceiling with slats and glow stars, socks / dust bunnies / glowing monster eyes
--   Toy      W3 L9  the toy room: brick walls with studs, play-mat floor, teddy / balloons; Piece Kind "Train" = a tunnel through a toy train
-- Same rules as the garden: walls are named Rock (the flight scrapes along them), everything else is decoration (no collide, no query).
return function(GB)
	local I = GB._
	local GP, lane, P, seeded = I.GP, I.lane, I.P, I.seeded
	require(script.Parent.BeachProps)
	require(script.Parent.ToyProps)
	local M = Enum.Material
	local function rgb(r, g, b)
		return Color3.fromRGB(r, g, b)
	end
	local INK, WHITE, STEEL = rgb(36, 32, 40), rgb(250, 248, 240), rgb(150, 154, 166)
	local SAND, BEACH, TOY = GP.Colors.Sand, GP.Colors.Beach, GP.Colors.Toy
	local CASTLE = { rgb(226, 200, 150), rgb(214, 186, 132), rgb(236, 212, 164), rgb(200, 172, 120) }
	local SKIRT = { rgb(46, 52, 100), rgb(62, 70, 124) }
	local LETTERS = {
		"A",
		"B",
		"C",
		"D",
		"E",
		"F",
		"G",
		"H",
		"J",
		"K",
		"L",
		"M",
		"N",
		"O",
		"P",
		"R",
		"S",
		"T",
		"W",
		"1",
		"2",
		"3",
		"4",
		"5",
	}

	local function pick(list, rng)
		return list[rng:NextInteger(1, #list)]
	end
	local function facing(pos, flat)
		return CFrame.lookAt(pos, pos + flat)
	end
	local function topOf(ctx, q, lo, hi)
		return q.H * (1 + ctx.floorShare) + q.rng:NextNumber(lo or 18, hi or 70)
	end

	local function floorT(ctx, parent, d0, d1, T)
		local d, i = d0, 0
		while d <= d1 do
			i += 1
			local c, flat, right, W, H, floorY = lane(ctx, d)
			local slab = facing(Vector3.new(c.X, floorY - 3, c.Z), flat)
			local fw = W * 2 + (T.floorExtra or 230)
			P(ctx, parent, "Lawn", Vector3.new(fw, 6, 13), slab, T.floorColor(i, d), true, T.floorMat)
			P(ctx, parent, "Soil", Vector3.new(fw, 14, 13), slab * CFrame.new(0, -10, 0), T.under, false, M.Ground)
			if T.floorTop then
				T.floorTop(ctx, parent, c, flat, W, floorY, i)
			end
			d += 12
		end
	end

	local function wallsT(ctx, rock, deco, d0, d1, T)
		local pc = ctx.garden.Piece or ctx.garden.Mower
		local d, i = d0, 0
		while d <= d1 do
			i += 1
			local c, flat, right, W, H, floorY = lane(ctx, d)
			local rng = seeded(ctx, d, 1)
			if not (pc and d >= pc.From - 4 and d <= pc.To + 4) then
				for s = -1, 1, 2 do
					T.wall(
						ctx,
						rock,
						deco,
						{
							c = c,
							flat = flat,
							right = right,
							W = W,
							H = H,
							floorY = floorY,
							rng = rng,
							s = s,
							d = d,
							i = i,
						}
					)
				end
			end
			d += T.step
		end
	end

	local function scatterT(ctx, deco, d0, d1, T)
		local list = T.scatter
		local total = 0
		for _, e in ipairs(list) do
			total += e[2]
		end
		local pc = ctx.garden.Piece or ctx.garden.Mower
		local d = d0
		while d <= d1 do
			local rng = seeded(ctx, d, 7)
			local c, flat, right, W, H, floorY = lane(ctx, d)
			local near = pc and d >= pc.From - 50 and d <= pc.To + 50
			for s = -1, 1, 2 do
				if near then
					break
				end
				local roll, e = rng:NextNumber() * total, list[1]
				for _, x in ipairs(list) do
					roll -= x[2]
					if roll <= 0 then
						e = x
						break
					end
				end
				local scale = rng:NextNumber(e[3], e[4])
				local r = W + rng:NextNumber(T.rMin or 26, T.rMax or 90)
				local pos = Vector3.new(c.X, floorY, c.Z) + right * (s * r)
				local cf = CFrame.lookAt(pos, pos - right * s + flat * rng:NextNumber(-0.5, 0.5))
				local col = if e[5] then pick(GP.Colors[e[5]], rng) else nil
				GP[e[1]](deco, cf, scale, col)
			end
			if T.air and rng:NextNumber() < (T.airChance or 0.35) then
				T.air(
					deco,
					c
						+ right * rng:NextNumber(-W, W)
						+ Vector3.new(0, rng:NextNumber(H * 0.5, H * 1.6), 0)
						+ flat * rng:NextNumber(-30, 30),
					rng
				)
			end
			d += rng:NextNumber(T.gapMin or 55, T.gapMax or 85)
		end
	end

	-- the entrance gate: two posts of stacked blocks, a beaded arch, a hanging sign
	local function gateT(ctx, parent, d, text, T)
		local c, flat, right, W, H, floorY = lane(ctx, d)
		local s = 1.6
		local cf = CFrame.lookAt(Vector3.new(c.X, floorY, c.Z), Vector3.new(c.X, floorY, c.Z) - flat)
		local at, V, pt, cy, ba, be = GP.frame(cf, s)
		local m = GP.model(parent, "ThemeGate")
		local pal = T.gatePal
		local width = (W * 2) / s
		local half = width / 2 + 3
		for sx = -1, 1, 2 do
			for k = 0, 5 do
				GP.part(
					m,
					"PostBlock",
					V(7.4, 5.2, 7.4),
					at(sx * half, 2.6 + k * 5.4, 0),
					pal[(k + (sx > 0 and 1 or 0)) % #pal + 1],
					M.SmoothPlastic
				)
			end
		end
		local n, R, top = 14, half, 32
		local prev
		for i = 0, n do
			local t = math.pi - i / n * math.pi
			local p = pt(math.cos(t) * R, top + math.sin(t) * 13, 0)
			if prev then
				be(m, "Arch", prev, p, 3, pal[i % #pal + 1], M.SmoothPlastic)
			end
			if i % 2 == 0 then
				ba(m, "Bead", 5.2, CFrame.new(p), pal[(i + 2) % #pal + 1])
			end
			prev = p
		end
		local sw = math.max(26, width * 0.7)
		GP.sign(m, at(0, top + 8.5, -1.2), V(sw, 7, 1.4), text, T.gateBg, T.gateFg)
		for sx = -1, 1, 2 do
			local cx = sx * (sw / 2 - 2)
			local yArch = top + 13 * math.sqrt(math.max(0.05, 1 - (cx / R) ^ 2))
			local y0 = top + 12
			GP.part(m, "Chain", V(0.5, yArch - y0, 0.5), at(cx, (yArch + y0) / 2, -1.2), INK, M.Metal)
		end
		return m
	end

	-- brick / block faces with a letter
	local function letter(p, side, rng)
		GP.letterOn(p, side, LETTERS[rng:NextInteger(1, #LETTERS)], WHITE)
	end

	local function shellT(ctx, rock, deco, from, to, kind)
		local keep = kind == "Keep"
		local m = GP.model(deco, if keep then "SandKeep" else "ToyTrain")
		local CARS = { rgb(230, 70, 66), rgb(250, 196, 48), rgb(70, 150, 235) }
		local d = from
		while d <= to do
			local c, flat, right, W, H, floorY = lane(ctx, d)
			local ceilY = c.Y + H
			local h = ceilY - floorY + 12
			local col = if keep
				then CASTLE[(math.floor((d - from) / 18) % #CASTLE) + 1]
				else CARS[math.floor((d - from) / 90) % 3 + 1]
			local rib = col:Lerp(INK, 0.28)
			local mat = if keep then M.Sandstone else M.SmoothPlastic
			for s = -1, 1, 2 do
				local pos = Vector3.new(c.X, floorY + h / 2 - 6, c.Z) + right * (s * (W + 3.8))
				P(ctx, rock, "ShellWall", Vector3.new(7.6, h, 6.4), facing(pos, flat), col, true, mat)
			end
			local roofPos = Vector3.new(c.X, ceilY + 4, c.Z)
			P(ctx, rock, "ShellRoof", Vector3.new(2 * W + 15, 8, 6.4), facing(roofPos, flat), col, true, mat)
			P(
				ctx,
				deco,
				"Deck",
				Vector3.new(2 * W, 1, 6.4),
				facing(Vector3.new(c.X, floorY + 0.6, c.Z), flat),
				if keep then rgb(150, 140, 120) else rgb(130, 92, 58),
				false,
				if keep then M.Slate else M.WoodPlanks
			)
			if math.floor((d - from) / 6) % 4 == 0 then
				for s = -1, 1, 2 do
					local pos = Vector3.new(c.X, floorY + h / 2 - 6, c.Z) + right * (s * (W + 4))
					P(ctx, deco, "Rib", Vector3.new(9.4, h + 2, 4), facing(pos, flat), rib, false, mat)
				end
				P(ctx, deco, "RoofRib", Vector3.new(2 * W + 18, 10, 4), facing(roofPos, flat), rib, false, mat)
			end
			if keep and math.floor((d - from) / 6) % 2 == 0 then -- merlons along the roof edges
				for s = -1, 1, 2 do
					P(
						ctx,
						deco,
						"Merlon",
						Vector3.new(7, 8, 4.4),
						facing(roofPos + right * (s * (W + 3.8)) + Vector3.new(0, 8, 0), flat),
						col:Lerp(WHITE, 0.12),
						false,
						mat
					)
				end
			end
			if not keep and math.floor((d - from) / 6) % 2 == 0 then -- rails on the deck
				for s = -1, 1, 2 do
					P(
						ctx,
						deco,
						"Rail",
						Vector3.new(1.2, 1.2, 6.4),
						facing(Vector3.new(c.X, floorY + 1.5, c.Z) + right * (s * W * 0.45), flat),
						STEEL,
						false,
						M.Metal
					)
				end
			end
			d += 6
		end
		-- the front
		local c, flat, right, W, H, floorY = lane(ctx, from)
		local hh = (c.Y + H) - floorY
		if keep then -- the portcullis: wooden bars hanging from the roof
			local x, i = -W + 3, 0
			while x <= W - 3 do
				i += 1
				local len = hh * (0.5 + 0.1 * ((i * 5) % 4) / 3)
				local pos = Vector3.new(c.X, c.Y + H - len / 2, c.Z) + right * x + flat * 4
				P(ctx, deco, "Bar", Vector3.new(3.4, len, 3.4), facing(pos, flat), rgb(96, 70, 48), false, M.Wood)
				GP.part(
					m,
					"Spike",
					Vector3.new(4.6, 5, 4.6),
					facing(pos - Vector3.new(0, len / 2 + 2, 0), flat),
					rgb(60, 56, 60),
					M.Metal
				)
				x += 8
			end
			local cross = Vector3.new(c.X, c.Y + H - hh * 0.28, c.Z) + flat * 4
			P(ctx, deco, "Crossbar", Vector3.new(2 * W, 3, 3), facing(cross, flat), rgb(96, 70, 48), false, M.Wood)
		else -- cow-catcher bumper + headlights
			for s = -1, 1, 2 do
				local hp = Vector3.new(c.X, floorY + hh * 0.72, c.Z) + right * (s * (W + 3.8)) - flat * 5
				local hl = GP.beam(m, "Headlight", hp, hp + flat * -4, 11, rgb(255, 244, 190), M.Neon, true)
				GP.beam(m, "HeadRim", hp + flat * 1, hp + flat * -1, 14.5, STEEL, M.Metal)
				GP.light(hl, rgb(255, 244, 190), 2, 60)
			end
			local bp = Vector3.new(c.X, floorY + 7, c.Z) - flat * 7
			GP.part(m, "Bumper", Vector3.new(2 * W + 30, 9, 8), facing(bp, flat), rgb(40, 40, 48), M.Rubber)
			for k = -4, 4 do
				GP.part(
					m,
					"Slat",
					Vector3.new(1.6, 9, 9),
					facing(bp - flat * 0.5 + right * (k * (W + 12) / 4.2), flat) * CFrame.Angles(0, 0, math.rad(20)),
					TOY[1],
					M.SmoothPlastic
				)
			end
		end
		local mid = (from + to) / 2
		for s = -1, 1, 2 do
			local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, mid - 20)
			local pos = Vector3.new(c2.X, floorY2 + (c2.Y + H2 - floorY2) * 0.6, c2.Z) + right2 * (s * (W2 + 8.6))
			GP.sign(
				m,
				facing(pos, right2 * s),
				Vector3.new(86, 20, 1.6),
				if keep then "SAND KEEP" else "TOOT-TOOT EXPRESS",
				if keep then rgb(112, 76, 46) else rgb(24, 24, 30),
				rgb(255, 214, 60)
			)
		end
		if keep then -- four corner turrets with cone roofs and flags
			for _, td in ipairs({ from + 12, to - 12 }) do
				local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, td)
				for s = -1, 1, 2 do
					local base = Vector3.new(c2.X, floorY2, c2.Z) + right2 * (s * (W2 + 22))
					local th = (c2.Y + H2 - floorY2) + 60
					local tc = CASTLE[(math.floor(td) % #CASTLE) + 1]
					GP.cyl(m, "Turret", 28, th, CFrame.new(base + Vector3.new(0, th / 2 - 4, 0)), tc, M.Sandstone)
					for k = 0, 9 do
						local a = k / 10 * math.pi * 2
						GP.part(
							m,
							"Crenel",
							Vector3.new(6, 7, 6),
							CFrame.new(base + Vector3.new(math.cos(a) * 13.5, th - 0.5, math.sin(a) * 13.5))
								* CFrame.Angles(0, -a, 0),
							tc,
							M.Sandstone
						)
					end
					for k, dia in ipairs({ 30, 22, 14, 6 }) do
						GP.cyl(
							m,
							"Roof",
							dia,
							6,
							CFrame.new(base + Vector3.new(0, th + 3 + (k - 1) * 6, 0)),
							rgb(214, 70, 70),
							M.SmoothPlastic
						)
					end
					GP.flagPole(
						m,
						CFrame.new(base + Vector3.new(0, th + 27, 0)),
						1.5,
						BEACH[(math.floor(td) + s) % #BEACH + 1]
					)
					GP.part(
						m,
						"Slit",
						Vector3.new(2.4, 12, 1),
						CFrame.lookAt(
							base + Vector3.new(0, th * 0.6, 0) - right2 * (s * 13.6),
							base - right2 * (s * 30) + Vector3.new(0, th * 0.6, 0)
						),
						INK,
						M.SmoothPlastic
					)
				end
			end
		else -- wheels, chimney + smoke, car windows
			local R = 24
			for k = 0, 2 do
				for _, off in ipairs({ 14, 76 }) do
					local wd = from + k * 90 + off
					if wd < to then
						local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, wd)
						for s = -1, 1, 2 do
							local pos = Vector3.new(c2.X, floorY2 + R - 4, c2.Z) + right2 * (s * (W2 + 17))
							local cf = CFrame.fromMatrix(pos, right2, Vector3.yAxis)
							GP.part(
								m,
								"Wheel",
								Vector3.new(14, R * 2, R * 2),
								cf,
								rgb(36, 36, 44),
								M.Metal,
								Enum.PartType.Cylinder
							)
							GP.part(
								m,
								"Rim",
								Vector3.new(15.4, R * 1.4, R * 1.4),
								cf,
								TOY[1],
								M.SmoothPlastic,
								Enum.PartType.Cylinder
							)
							GP.part(
								m,
								"Cap",
								Vector3.new(16.6, R * 0.5, R * 0.5),
								cf,
								rgb(255, 214, 60),
								M.SmoothPlastic,
								Enum.PartType.Cylinder
							)
						end
					end
				end
				local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, from + k * 90 + 45)
				for s = -1, 1, 2 do
					local pos = Vector3.new(c2.X, floorY2 + (c2.Y + H2 - floorY2) * 0.6, c2.Z)
						+ right2 * (s * (W2 + 7.9))
					GP.part(m, "Window", Vector3.new(0.6, 14, 26), facing(pos, right2 * s), rgb(160, 225, 255), M.Glass)
				end
			end
			local c3, flat3, right3, W3, H3 = lane(ctx, from + 50)
			local stack = Vector3.new(c3.X, c3.Y + H3 + 16, c3.Z)
			GP.cyl(m, "Chimney", 18, 34, CFrame.new(stack + Vector3.new(0, 17, 0)), INK, M.Metal)
			GP.cyl(m, "ChimneyBand", 19.5, 4, CFrame.new(stack + Vector3.new(0, 31, 0)), rgb(255, 214, 60), M.Metal)
			for k = 1, 4 do
				GP.ball(
					m,
					"Smoke",
					14 + k * 5,
					CFrame.new(stack + Vector3.new(k * 6, 44 + k * 18, 0)),
					WHITE:Lerp(rgb(190, 196, 210), k / 5),
					M.SmoothPlastic
				).Transparency = 0.12
					* k
			end
		end
		return m
	end

	local Themes = GB.Themes

	local function standard(T)
		T.decorate = function(ctx, rock, lawn, deco, d0, d1, level)
			floorT(ctx, lawn, d0, d1, T)
			wallsT(ctx, rock, deco, d0, d1, T)
			if T.ceiling then
				T.ceiling(ctx, rock, deco, d0, d1)
			end
			scatterT(ctx, deco, math.max(30, d0), d1, T)
			if T.backdrop then
				T.backdrop(ctx, deco, d0, d1)
			end
			local pc = ctx.garden.Piece
			if pc and pc.From < d1 then
				shellT(ctx, rock, deco, pc.From, pc.To, pc.Kind)
			end
			if ctx.garden.Gate then
				gateT(ctx, deco, -10, ctx.garden.Gate, T)
			end
		end
		T.pillars = function(ctx, level, deco)
			local obstacles = level and level:FindFirstChild("Obstacles")
			if obstacles then
				for _, p in ipairs(obstacles:GetDescendants()) do
					if p:IsA("BasePart") then
						if T.noBalls and (p.Name == "Drip" or p.Name == "Cactus") then
							-- the cave stalactites / cacti were balled into hanging bead chains: the beach themes drop them and
							-- keep the pillars as plain sandstone blocks
							p:Destroy()
						else
							if not T.noBalls then
								p.Shape = Enum.PartType.Ball
							end
							T.puff(p)
						end
					end
				end
			end
			if T.pillar then
				for _, spec in ipairs(ctx.course.Cave.Pillars or {}) do
					local CaveShape = I.CaveShape
					local W, H = CaveShape.Size(ctx.course.Cave, spec[1])
					T.pillar(deco, ctx.path:CF(spec[2], H, spec[1]).Position + ctx.shift, spec[1])
				end
			end
		end
		return T
	end

	local function sea(ctx, deco, d0, d1)
		local d = d0
		while d <= d1 do
			local c, flat, right, W, H, floorY = lane(ctx, d)
			for s = -1, 1, 2 do
				local pos = Vector3.new(c.X, floorY - 4, c.Z) + right * (s * (W + 310))
				local w =
					P(ctx, deco, "Sea", Vector3.new(260, 2, 130), facing(pos, flat), rgb(60, 190, 215), false, M.Glass)
				w.Transparency = 0.2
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
			end
			d += 120
		end
	end

	----- Dunes
	Themes.Dunes = standard({
		noBalls = true,
		step = 6,
		floorMat = M.Sand,
		floorExtra = 360,
		under = rgb(190, 160, 110),
		floorColor = function(i)
			return SAND[(i // 3) % 2 + 1]
		end,
		wall = function(ctx, rock, deco, q)
			local r = q.W + 1 + q.rng:NextNumber() * 2.5
			local base = q.c + q.right * (q.s * r)
			local top = topOf(ctx, q, 6, 26)
			local col = pick(SAND, q.rng)
			local pos = Vector3.new(base.X, q.floorY + top / 2 - 1, base.Z) + q.right * (q.s * 4)
			P(ctx, rock, "Dune", Vector3.new(9.2, top, 7.5), facing(pos, q.flat), col, true, M.Sand).CastShadow = false
			local mpos = Vector3.new(base.X, q.floorY + top * 0.4, base.Z) + q.right * (q.s * 7)
			local mound = GP.ball(
				deco,
				"Mound",
				Vector3.new(q.rng:NextNumber(24, 34), top * 0.95, 28),
				facing(mpos, q.flat),
				col:Lerp(WHITE, q.rng:NextNumber(0, 0.12)),
				M.Sand
			)
			mound.CastShadow = false
			if q.rng:NextNumber() < 0.06 then -- a stranded beach-ball half buried in the dune
				GP.beachBall(
					deco,
					CFrame.new(
						Vector3.new(base.X, q.floorY + top * q.rng:NextNumber(0.25, 0.6), base.Z) + q.right * (q.s * -1)
					),
					1.4
				)
			end
		end,
		scatter = {
			{ "palm", 3, 3.5, 5.5 },
			{ "umbrella", 3, 3, 4.5, "Beach" },
			{ "beachBall", 2, 3, 4.5 },
			{ "bucket", 2, 3, 4.5, "Beach" },
			{ "starfish", 2, 3, 4.5, "Beach" },
			{ "shell", 2, 3, 4.5 },
			{ "crab", 2, 3, 4.5 },
			{ "surfboard", 2, 3, 4.5, "Beach" },
			{ "flagPole", 1, 3, 4, "Beach" },
			{ "sandcastle", 2, 3, 4.5 },
			{ "iceCream", 1, 3, 4.5 },
			{ "lifeRing", 1, 3, 4 },
			{ "lifeguard", 1, 3, 4 },
			{ "cabana", 1, 3, 4, "Beach" },
		},
		backdrop = sea,
		puff = function(p)
			p.Color, p.Material =
				BEACH[(math.floor(p.Position.Y / 6) + math.floor(p.Position.X / 9)) % #BEACH + 1], M.SmoothPlastic
		end,
		pillar = function(deco, top, pd)
			GP.flagPole(deco, CFrame.new(top - Vector3.new(0, 2, 0)), 1.6, BEACH[math.floor(pd) % #BEACH + 1])
		end,
		gatePal = BEACH,
		gateBg = rgb(30, 120, 170),
		gateFg = WHITE,
	})

	----- Castle (L5 canyon, L6 with the keep tunnel)
	Themes.Castle = standard({
		noBalls = true,
		step = 6,
		floorMat = M.Sand,
		floorExtra = 360,
		under = rgb(176, 148, 104),
		floorColor = function(i)
			return if (i // 2) % 2 == 0 then rgb(214, 190, 138) else rgb(204, 178, 124)
		end,
		wall = function(ctx, rock, deco, q)
			local r = q.W + 1 + q.rng:NextNumber() * 2.5
			local base = q.c + q.right * (q.s * r)
			local top = topOf(ctx, q)
			local col = pick(CASTLE, q.rng)
			local pos = Vector3.new(base.X, q.floorY + top / 2 - 1, base.Z) + q.right * (q.s * 4)
			P(ctx, rock, "CastleWall", Vector3.new(9.2, top, 7.4), facing(pos, q.flat), col, true, M.Sandstone).CastShadow =
				false
			if q.i % 2 == 0 then -- merlons
				P(
					ctx,
					deco,
					"Merlon",
					Vector3.new(9.8, 6, 4.4),
					facing(Vector3.new(base.X, q.floorY + top + 2, base.Z) + q.right * (q.s * 4), q.flat),
					col:Lerp(WHITE, 0.1),
					false,
					M.Sandstone
				)
			end
			if q.rng:NextNumber() < 0.16 then -- arrow slits
				local y = q.floorY + q.rng:NextNumber(8, math.max(10, top - 8))
				P(
					ctx,
					deco,
					"Slit",
					Vector3.new(0.6, 8, 2.2),
					facing(Vector3.new(q.c.X, y, q.c.Z) + q.right * (q.s * (q.W - 0.2)), q.flat),
					INK,
					false,
					M.SmoothPlastic
				)
			end
			if q.i % 14 == 0 then -- a tower behind the wall
				local tp = Vector3.new(base.X, q.floorY, base.Z) + q.right * (q.s * 14)
				local th = top + 22
				GP.cyl(
					deco,
					"Tower",
					20,
					th,
					CFrame.new(tp + Vector3.new(0, th / 2 - 2, 0)),
					col:Lerp(WHITE, 0.08),
					M.Sandstone
				)
				for k = 0, 7 do
					local a = k / 8 * math.pi * 2
					GP.part(
						deco,
						"Crenel",
						Vector3.new(4.6, 5.4, 4.6),
						CFrame.new(tp + Vector3.new(math.cos(a) * 9.6, th + 0.6, math.sin(a) * 9.6)),
						col,
						M.Sandstone
					)
				end
				for k, dia in ipairs({ 22, 15, 8 }) do
					GP.cyl(
						deco,
						"Roof",
						dia,
						6,
						CFrame.new(tp + Vector3.new(0, th + 4 + (k - 1) * 6, 0)),
						rgb(214, 70, 70),
						M.SmoothPlastic
					)
				end
				GP.flagPole(
					deco,
					CFrame.new(tp + Vector3.new(0, th + 22, 0)),
					1.3,
					BEACH[(q.i // 14 + (q.s + 1)) % #BEACH + 1]
				)
			end
		end,
		scatter = {
			{ "sandcastle", 4, 3, 4.5 },
			{ "flagPole", 3, 3, 4, "Beach" },
			{ "bucket", 3, 3, 4.5, "Beach" },
			{ "shell", 2, 3, 4.5 },
			{ "starfish", 2, 3, 4.5, "Beach" },
			{ "crab", 2, 3, 4.5 },
			{ "palm", 2, 3.5, 5.5 },
			{ "beachBall", 1, 3, 4.5 },
		},
		backdrop = sea,
		puff = function(p)
			p.Color, p.Material =
				CASTLE[(math.floor(p.Position.Y / 5) + math.floor(p.Position.X / 7)) % #CASTLE + 1], M.Sandstone
		end,
		pillar = function(deco, top, pd)
			GP.flagPole(deco, CFrame.new(top - Vector3.new(0, 2, 0)), 1.6, BEACH[math.floor(pd) % #BEACH + 1])
		end,
		gatePal = { rgb(236, 212, 164), rgb(214, 70, 70), rgb(214, 186, 132), WHITE },
		gateBg = rgb(122, 84, 52),
		gateFg = rgb(255, 224, 140),
	})

	----- Desk (alphabet blocks)
	Themes.Desk = standard({
		step = 24,
		floorMat = M.WoodPlanks,
		under = rgb(130, 94, 60),
		floorColor = function(i)
			return if i % 2 == 0 then rgb(224, 186, 132) else rgb(212, 172, 118)
		end,
		wall = function(ctx, rock, deco, q)
			local top = topOf(ctx, q, 20, 80)
			local n = math.ceil(top / 24)
			local r = q.W + 1 + q.rng:NextNumber() * 1.2
			local side = if q.s > 0 then Enum.NormalId.Left else Enum.NormalId.Right
			for k = 1, n do
				local pos = Vector3.new(q.c.X, q.floorY + (k - 0.5) * 24 - 1, q.c.Z) + q.right * (q.s * (r + 12))
				local b = P(
					ctx,
					rock,
					"Block",
					Vector3.new(24, 24, 24),
					facing(pos, q.flat),
					TOY[(q.i * 3 + k + (if q.s > 0 then 2 else 0)) % #TOY + 1],
					true,
					M.SmoothPlastic
				)
				b.CastShadow = false
				if q.rng:NextNumber() < 0.14 then
					letter(b, side, q.rng)
				end
			end
		end,
		scatter = {
			{ "blockStack", 3, 3, 4.5 },
			{ "crayon", 4, 3.5, 5, "Toy" },
			{ "pencil", 3, 3, 4.5 },
			{ "bookStack", 2, 3, 4.5 },
			{ "dice", 2, 3, 4.5 },
			{ "toyCar", 2, 3, 4.5, "Toy" },
			{ "teddy", 1, 3, 4.5 },
			{ "duck", 1, 3, 4.5 },
			{ "balloon", 2, 3, 4.5, "Toy" },
			{ "pinwheel", 1, 3, 4.5 },
		},
		air = function(deco, pos, rng)
			GP.balloon(deco, CFrame.new(pos), rng:NextNumber(2.2, 3.2), pick(TOY, rng))
		end,
		puff = function(p)
			p.Color, p.Material =
				TOY[(math.floor(p.Position.Y / 6) + math.floor(p.Position.X / 9)) % #TOY + 1], M.SmoothPlastic
		end,
		pillar = function(deco, top, pd)
			GP.balloon(deco, CFrame.new(top), 1.6, TOY[math.floor(pd) % #TOY + 1])
		end,
		gatePal = TOY,
		gateBg = rgb(60, 150, 235),
		gateFg = WHITE,
	})

	----- Under the bed
	Themes.UnderBed = standard({
		step = 8,
		floorMat = M.WoodPlanks,
		floorExtra = 60,
		under = rgb(70, 48, 36),
		floorColor = function(i)
			return if i % 2 == 0 then rgb(110, 78, 56) else rgb(98, 68, 48)
		end,
		floorTop = function(ctx, parent, c, flat, W, floorY, i) -- a rug down the middle (every 4th slab so it reads as stripes)
			if i % 4 < 2 then
				P(
					ctx,
					parent,
					"Rug",
					Vector3.new(W * 1.1, 0.4, 13),
					facing(Vector3.new(c.X, floorY + 0.15, c.Z), flat),
					if i % 8 < 4 then rgb(150, 60, 80) else rgb(210, 150, 80),
					false,
					M.Fabric
				)
			end
		end,
		wall = function(ctx, rock, deco, q)
			local r = q.W + 1 + q.rng:NextNumber() * 1.5
			local top = (q.c.Y + q.H) - q.floorY + 8
			local pos = Vector3.new(q.c.X, q.floorY + top / 2 - 1, q.c.Z) + q.right * (q.s * (r + 4.6))
			P(ctx, rock, "Skirt", Vector3.new(9.2, top, 9), facing(pos, q.flat), SKIRT[q.i % 2 + 1], true, M.Fabric).CastShadow =
				false
			if q.i % 22 == 0 then -- a pair of glowing monster eyes watching from the skirt
				local ep = Vector3.new(q.c.X, q.floorY + (q.c.Y + q.H - q.floorY) * 0.42, q.c.Z)
					+ q.right * (q.s * (q.W - 0.4))
				GP.monsterEyes(
					deco,
					CFrame.lookAt(ep, ep - q.right * q.s),
					1.5,
					if q.i % 44 == 0 then rgb(120, 255, 120) else rgb(255, 230, 60)
				)
			end
		end,
		ceiling = function(ctx, rock, deco, d0, d1)
			local d, i = d0, 0
			while d <= d1 do
				i += 1
				local c, flat, right, W, H, floorY = lane(ctx, d)
				local under = c.Y + H
				P(
					ctx,
					rock,
					"Mattress",
					Vector3.new(2 * W + 24, 6, 13),
					facing(Vector3.new(c.X, under + 3, c.Z), flat),
					rgb(70, 76, 128),
					true,
					M.Fabric
				).CastShadow =
					false
				if i % 3 == 0 then
					P(
						ctx,
						deco,
						"Slat",
						Vector3.new(2 * W + 12, 3, 6),
						facing(Vector3.new(c.X, under - 1.5, c.Z), flat),
						rgb(150, 108, 70),
						false,
						M.WoodPlanks
					)
				end
				if i % 3 == 1 then -- tufted buttons across the mattress
					for x = -W + 14, W - 14, 30 do
						GP.ball(
							deco,
							"Button",
							Vector3.new(4.4, 2.4, 4.4),
							CFrame.new(c.X, under - 0.6, c.Z) + right * x,
							rgb(214, 206, 236),
							M.SmoothPlastic
						)
					end
				end
				if i % 2 == 0 then -- glow-in-the-dark stars
					local rng = seeded(ctx, d, 11)
					local sp = Vector3.new(c.X, under - 0.5, c.Z)
						+ right * rng:NextNumber(-W + 8, W - 8)
						+ flat * rng:NextNumber(-5, 5)
					local star = GP.ball(
						deco,
						"GlowStar",
						Vector3.new(3.6, 0.8, 3.6),
						CFrame.new(sp),
						rgb(190, 255, 170),
						M.Neon,
						true
					)
					if i % 12 == 0 then
						GP.light(star, rgb(200, 255, 190), 1.2, 70)
					end
				end
				d += 12
			end
		end,
		rMin = -24,
		rMax = -8,
		gapMin = 38,
		gapMax = 60,
		scatter = {
			{ "sock", 3, 0.9, 1.3, "Toy" },
			{ "slipper", 2, 0.9, 1.3 },
			{ "dustBunny", 4, 0.9, 1.4 },
			{ "flashlight", 1, 0.9, 1.2 },
			{ "toyBunny", 1, 0.9, 1.2 },
			{ "dice", 1, 0.8, 1.1 },
			{ "crayon", 1, 0.8, 1.1, "Toy" },
		},
		puff = function(p)
			local g = 150 + (math.floor(p.Position.X) % 5) * 8
			p.Color, p.Material = rgb(g, g - 4, g + 6), M.Fabric
		end,
		gatePal = { rgb(46, 52, 100), rgb(62, 70, 124), rgb(255, 214, 60) },
		gateBg = rgb(40, 44, 86),
		gateFg = rgb(255, 230, 100),
	})

	----- Toy room (bricks)
	Themes.Toy = standard({
		step = 8,
		floorMat = M.Fabric,
		under = rgb(60, 60, 80),
		floorColor = function(i)
			return if (i // 2) % 2 == 0 then rgb(250, 242, 220) else rgb(206, 232, 255)
		end,
		floorTop = function(ctx, parent, c, flat, W, floorY, i)
			P(
				ctx,
				parent,
				"Mat",
				Vector3.new(W * 2, 0.4, 13),
				facing(Vector3.new(c.X, floorY + 0.15, c.Z), flat),
				TOY[(i // 2) % #TOY + 1],
				false,
				M.Fabric
			)
		end,
		wall = function(ctx, rock, deco, q)
			local top = topOf(ctx, q, 16, 48)
			local r = q.W + 1
			local run = math.floor(q.d / 40)
			local col = TOY[(run + (if q.s > 0 then 3 else 0)) % #TOY + 1]
			local pos = Vector3.new(q.c.X, q.floorY + top / 2 - 1, q.c.Z) + q.right * (q.s * (r + 4.6))
			P(ctx, rock, "Brick", Vector3.new(9.2, top, 9), facing(pos, q.flat), col, true, M.SmoothPlastic).CastShadow =
				false
			if q.i % 2 == 0 then -- studs on top
				GP.cyl(
					deco,
					"Stud",
					3.6,
					1.6,
					CFrame.new(q.c.X, q.floorY + top - 0.2, q.c.Z) + q.right * (q.s * (r + 4.6)),
					col,
					M.SmoothPlastic
				)
			end
			if q.i % 5 == 0 then -- seams: a vertical line + horizontal courses over this 40-stud run
				local seam = col:Lerp(INK, 0.32)
				P(
					ctx,
					deco,
					"SeamV",
					Vector3.new(0.5, top, 0.6),
					facing(
						Vector3.new(q.c.X, q.floorY + top / 2 - 1, q.c.Z) + q.right * (q.s * (r - 0.2)) - q.flat * 4,
						q.flat
					),
					seam,
					false,
					M.SmoothPlastic
				)
				for h = 16, top - 4, 16 do
					P(
						ctx,
						deco,
						"SeamH",
						Vector3.new(0.5, 0.6, 40),
						facing(
							Vector3.new(q.c.X, q.floorY + h - 1, q.c.Z) + q.right * (q.s * (r - 0.2)) + q.flat * 16,
							q.flat
						),
						seam,
						false,
						M.SmoothPlastic
					)
				end
			end
		end,
		scatter = {
			{ "teddy", 2, 3, 4.5 },
			{ "toyTrain", 1, 3, 4 },
			{ "balloon", 3, 3, 4.5, "Toy" },
			{ "pinwheel", 2, 3, 4.5 },
			{ "ballCluster", 3, 3, 4.5 },
			{ "brick", 3, 3, 4.5, "Toy" },
			{ "duck", 2, 3, 4.5 },
			{ "toyBunny", 2, 3, 4.5 },
			{ "toyCar", 2, 3, 4.5, "Toy" },
			{ "dice", 1, 3, 4.5 },
			{ "blockStack", 2, 3, 4.5 },
		},
		air = function(deco, pos, rng)
			GP.balloon(deco, CFrame.new(pos), rng:NextNumber(2.2, 3.2), pick(TOY, rng))
		end,
		puff = function(p)
			p.Color, p.Material =
				TOY[(math.floor(p.Position.Y / 6) + math.floor(p.Position.X / 9)) % #TOY + 1], M.SmoothPlastic
		end,
		pillar = function(deco, top, pd)
			GP.balloon(deco, CFrame.new(top), 1.6, TOY[math.floor(pd) % #TOY + 1])
		end,
		gatePal = TOY,
		gateBg = rgb(238, 70, 70),
		gateFg = WHITE,
	})
end
