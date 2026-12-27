--!strict
-- GARDEN LEVELS v2. A garden level keeps its course data exactly (path, rings, boost / refuel rings,
-- finish, medals): Config.Flight.Gardens[id] moves the whole course to open sky (Path.Origin offset)
-- and this builder swaps the cave for a backyard where you are tiny. Per garden entry: Offset, Name,
-- Style ("Grass" | "Hedge" | "Flowers"), Gate (the entrance text), HoseArches = { d... }, Mower = {
-- From, To }, Props (scatter list override).
--   * walls (named "Rock": the flight scrapes along them like a cave wall, never a crash): grass blades / hedge blocks / flower stems at the
--     cave's half width W (CaveShape.Size gives half sizes); open sky above; floor = lawn slabs at the cave floor height
--   * pillars -> garden stakes / flower stems (same collision)
--   * decoration outside the walls (no collision, no queries): GardenProps (gnomes, pots, watering cans, hives...), flowers, a far picket fence
--   * set pieces: hose arches, the MOWER (a tunnel through a giant red mower with a spinning blade bar and a grass-bag exit), the entrance gate
--   * Preview(id, len): the first `len` studs again at the HUB mouth (decoration only, no collision) so the launch pad looks into the garden
-- Run (Edit, fresh Config via Tools.Sandbox): GardenBuilder.Build("L1"), GardenBuilder.Preview("L1", 300), then FinishPlatforms.Build().

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local GP = require(script.Parent.GardenProps)

local F = Config.Flight
local M = Enum.Material
local GardenBuilder = {}
GardenBuilder.Themes = {} -- style -> { decorate, pillars } added by tools/ThemeBuilder (Dunes / Castle / Desk / UnderBed / Toy)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local GRASS = { rgb(86, 170, 60), rgb(104, 190, 70), rgb(72, 150, 52), rgb(120, 200, 80), rgb(96, 180, 64) }
local HEDGE = { rgb(52, 130, 56), rgb(64, 148, 62), rgb(44, 116, 52), rgb(78, 160, 70) }
local LAWN = {
	L1 = { rgb(98, 176, 66) },
	L2 = { rgb(104, 186, 72), rgb(88, 164, 60) },
	L3 = { rgb(96, 172, 66), rgb(110, 184, 74) },
}
local SOIL = rgb(122, 86, 56)
local PETALS = GP.Colors.Petals
local RED, RED2, STEEL = rgb(222, 52, 46), rgb(170, 34, 32), rgb(150, 154, 166)

-- the scatter lists: { prop, weight, scaleMin, scaleMax }
local SCATTER = {
	Grass = {
		{ "gnome", 2, 3.5, 5 },
		{ "sunflower", 3, 4, 6.5 },
		{ "mushroomCluster", 3, 3, 5 },
		{ "beeHive", 1, 3, 4.5 },
		{ "birdBath", 1, 3, 4.5 },
		{ "wheelbarrow", 1, 3, 4.5 },
		{ "ladybug", 2, 2.5, 3.5 },
		{ "snail", 2, 2.5, 3.5 },
		{ "flowerPot", 3, 3, 5 },
		{ "wateringCan", 1, 3, 4 },
		{ "tuft", 3, 3, 5 },
	},
	Hedge = {
		{ "gnome", 2, 3.5, 5 },
		{ "lantern", 3, 3, 4.5 },
		{ "wheelbarrow", 2, 3, 4.5 },
		{ "birdBath", 2, 3, 4.5 },
		{ "flowerPot", 3, 3, 5 },
		{ "sprinkler", 2, 2.4, 3.2 },
		{ "wateringCan", 1, 3, 4 },
		{ "ladybug", 2, 2.5, 3.5 },
		{ "sunflower", 2, 4, 6 },
		{ "tuft", 3, 3, 5 },
	},
	Flowers = {
		{ "flowerPot", 4, 3.5, 6 },
		{ "beeHive", 2, 3, 4.5 },
		{ "ladybug", 2, 2.5, 3.5 },
		{ "snail", 2, 2.5, 3.5 },
		{ "sprinkler", 3, 2.4, 3.2 },
		{ "sunflower", 3, 4, 6.5 },
		{ "wateringCan", 2, 3, 4.5 },
		{ "gnome", 1, 3.5, 5 },
		{ "mushroomCluster", 2, 3, 5 },
	},
}

local function seeded(ctx, d, salt)
	return Random.new(ctx.seed * 100003 + math.floor(d * 4) * 31 + (salt or 0))
end

local function P(ctx, parent, name, size, cf, col, collide, mat, shape)
	local p = GP.part(parent, name, size, cf, col, mat, shape)
	if collide and ctx.collide then
		p.CanCollide = true
		p.CanQuery = true
	end
	return p
end

-- the lane at distance d: centre (with the shift), flat forward, right, half width, half height, floor height
local function lane(ctx, d)
	local W, H = CaveShape.Size(ctx.course.Cave, math.max(0, d))
	local f = ctx.path:frameAt(d)
	local look = f.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	local c = f.Position + ctx.shift
	return c, flat, flat:Cross(Vector3.yAxis), W, H, c.Y - ctx.floorShare * H
end

-- a big flower seen from afar (stem + head)
local function bigFlower(ctx, parent, base, height, col, tulip)
	local m = GP.model(parent, if tulip then "Tulip" else "Daisy")
	local stemD = math.clamp(height / 22, 3, 7)
	GP.part(
		m,
		"Stem",
		Vector3.new(height, stemD, stemD),
		CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(70, 150, 50),
		M.Grass,
		Enum.PartType.Cylinder
	)
	for s = -1, 1, 2 do
		GP.part(
			m,
			"Leaf",
			Vector3.new(stemD * 0.6, height * 0.2, height * 0.09),
			CFrame.new(base + Vector3.new(s * height * 0.06, height * 0.3, 0)) * CFrame.Angles(0, 0, s * math.rad(-40)),
			rgb(80, 170, 56),
			M.Grass
		)
	end
	local top = base + Vector3.new(0, height, 0)
	if tulip then
		local r = height * 0.13
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			GP.part(
				m,
				"Petal",
				Vector3.new(r * 0.9, r * 1.6, r * 0.45),
				CFrame.new(top + Vector3.new(math.cos(a) * r * 0.55, r * 0.6, math.sin(a) * r * 0.55))
					* CFrame.Angles(0, -a, math.rad(-12)),
				col
			)
		end
	else
		local r = height * 0.16
		GP.part(
			m,
			"Centre",
			Vector3.new(r * 0.35, r * 0.9, r * 0.9),
			CFrame.new(top) * CFrame.Angles(0, 0, math.pi / 2),
			rgb(255, 200, 40),
			M.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		for i = 0, 9 do
			local a = i / 10 * math.pi * 2
			GP.part(
				m,
				"Petal",
				Vector3.new(r * 1.1, r * 0.12, r * 0.38),
				CFrame.new(top + Vector3.new(math.cos(a) * r * 0.85, -0.2, math.sin(a) * r * 0.85))
					* CFrame.Angles(0, -a, 0),
				col
			)
		end
	end
	return m
end

-- a bloom stuck on the inner face of a wall: petals in the plane facing the lane
local function wallBloom(parent, pos, inward, size, col)
	local up = Vector3.yAxis
	local u = inward:Cross(up).Unit
	GP.ball(
		parent,
		"Heart",
		Vector3.new(size * 0.3, size * 0.3, size * 0.22),
		CFrame.lookAt(pos + inward * size * 0.14, pos + inward * 2),
		rgb(255, 200, 40)
	)
	local n = 9
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local radial = (u * math.cos(a) + up * math.sin(a)).Unit
		local tang = inward:Cross(radial).Unit
		GP.ball(
			parent,
			"Petal",
			Vector3.new(size * 0.62, size * 0.4, size * 0.14),
			CFrame.fromMatrix(pos + radial * size * 0.36, radial, tang),
			col
		)
	end
end

local function hoseArch(ctx, parent, d)
	local c, flat, right, W, H, floorY = lane(ctx, d)
	local cf = CFrame.lookAt(Vector3.new(c.X, floorY, c.Z), Vector3.new(c.X, floorY, c.Z) + flat)
	local m = GP.model(parent, "HoseArch")
	local halfW, rise = W + 10, H * (1 + ctx.floorShare) + 18
	local prev
	for i = 0, 18 do
		local t = i / 18 * math.pi
		local p = (cf * CFrame.new(math.cos(t) * halfW, math.sin(t) * rise, 0)).Position
		if prev then
			GP.beam(m, "Hose", prev, p, 5.5, rgb(40, 160, 70), M.SmoothPlastic)
			if i % 3 == 0 then
				GP.beam(m, "Band", prev:Lerp(p, 0.4), prev:Lerp(p, 0.6), 6.8, rgb(255, 205, 50))
			end
		end
		prev = p
	end
	GP.part(m, "Nozzle", Vector3.new(7, 9, 7), cf * CFrame.new(halfW, 4, 0), rgb(255, 200, 40), M.Metal)
	GP.part(m, "Tap", Vector3.new(10, 6, 10), cf * CFrame.new(-halfW, 3, 0), rgb(200, 60, 50), M.Metal)
end

-- the floor: lawn slabs every 12 studs (stripes on L2), soil under them
local function floor(ctx, parent, d0, d1)
	local cols = LAWN[ctx.id] or LAWN.L1
	local d = d0
	while d <= d1 do
		local c, flat, right, W, H, floorY = lane(ctx, d)
		local slab = CFrame.lookAt(Vector3.new(c.X, floorY - 3, c.Z), Vector3.new(c.X, floorY - 3, c.Z) + flat)
		local col = cols[(math.floor((d - d0) / 12) // 3) % #cols + 1]
		P(ctx, parent, "Lawn", Vector3.new(W * 2 + 230, 6, 13), slab, col, true, M.Grass)
		P(ctx, parent, "Soil", Vector3.new(W * 2 + 230, 14, 13), slab * CFrame.new(0, -10, 0), SOIL, false, M.Ground)
		d += 12
	end
end

-- the walls
local function walls(ctx, rock, deco, d0, d1)
	local style = ctx.style
	local step = if style == "Grass" then 3 elseif style == "Hedge" then 8 else 13
	local d = d0
	while d <= d1 do
		local c, flat, right, W, H, floorY = lane(ctx, d)
		local rng = seeded(ctx, d, 1)
		local mw = ctx.garden.Mower
		for s = -1, 1, 2 do
			if mw and d >= mw.From - 4 and d <= mw.To + 4 then
				break -- the mower's own walls stand here
			end
			local r = W + 1 + rng:NextNumber() * 2.5
			local base = c + right * (s * r)
			local top = H * (1 + ctx.floorShare) * 0.55 + rng:NextNumber(12, 46)
			if style == "Grass" then
				local tilt = CFrame.Angles(
					math.rad(rng:NextNumber(-6, 6)),
					rng:NextNumber() * math.pi,
					math.rad(s * rng:NextNumber(0, 10))
				)
				local blade = P(
					ctx,
					rock,
					"Blade",
					Vector3.new(1.4, top, rng:NextNumber(4, 7)),
					CFrame.new(Vector3.new(base.X, floorY + top / 2 - 1, base.Z)) * tilt,
					GRASS[rng:NextInteger(1, #GRASS)],
					true,
					M.Grass,
					Enum.PartType.Wedge
				)
				blade.CastShadow = false
				if rng:NextNumber() < 0.6 then
					local back = c + right * (s * (r + rng:NextNumber(3, 10)))
					local h2 = top * rng:NextNumber(0.6, 1.25)
					P(
						ctx,
						deco,
						"Blade",
						Vector3.new(1.4, h2, 5),
						CFrame.new(Vector3.new(back.X, floorY + h2 / 2 - 1, back.Z)) * tilt,
						GRASS[rng:NextInteger(1, #GRASS)],
						false,
						M.Grass,
						Enum.PartType.Wedge
					).CastShadow =
						false
				end
			elseif style == "Hedge" then
				local pos = Vector3.new(base.X, floorY + top / 2 - 1, base.Z) + right * (s * 4)
				local blk = P(
					ctx,
					rock,
					"Hedge",
					Vector3.new(9.2, top, 11),
					CFrame.lookAt(pos, pos + flat),
					HEDGE[rng:NextInteger(1, #HEDGE)],
					true,
					M.Grass
				)
				blk.CastShadow = false
				local topY = floorY + top - 1
				local ball = P(
					ctx,
					deco,
					"HedgeTop",
					Vector3.new(15, 11, 15),
					CFrame.new(base.X, topY + 2, base.Z) + right * (s * 4),
					HEDGE[rng:NextInteger(1, #HEDGE)],
					false,
					M.Grass,
					Enum.PartType.Ball
				)
				ball.CastShadow = false
				if rng:NextNumber() < 0.22 then -- red berries / small blooms on the face
					local y = floorY + rng:NextNumber(8, top - 8)
					GP.ball(
						deco,
						"Berry",
						2.6,
						CFrame.new(c.X, y, c.Z) + right * (s * (W - 0.2)) + flat * rng:NextNumber(-3, 3),
						if rng:NextNumber() < 0.5 then rgb(220, 50, 60) else PETALS[rng:NextInteger(2, #PETALS)]
					)
				end
			else -- Flowers: collidable stems, blooms on the inner face and heads above
				local stemH = top + rng:NextNumber(0, 40)
				local stem = P(
					ctx,
					rock,
					"Stem",
					Vector3.new(stemH, rng:NextNumber(8, 11), 9),
					CFrame.new(Vector3.new(base.X, floorY + stemH / 2 - 1, base.Z))
						* CFrame.Angles(0, rng:NextNumber() * math.pi, math.pi / 2),
					rgb(70 + rng:NextInteger(0, 20), 150 + rng:NextInteger(0, 20), 50),
					true,
					M.Grass,
					Enum.PartType.Cylinder
				)
				stem.CastShadow = false
				if rng:NextNumber() < 0.5 then
					local y = floorY + rng:NextNumber(6, top - 6)
					wallBloom(
						deco,
						Vector3.new(c.X, y, c.Z) + right * (s * (W - 0.4)),
						-right * s,
						rng:NextNumber(10, 18),
						PETALS[rng:NextInteger(1, #PETALS)]
					)
				end
				if rng:NextNumber() < 0.2 then
					GP.flower(
						deco,
						CFrame.new(Vector3.new(base.X, floorY + stemH, base.Z)),
						rng:NextNumber(3, 5),
						PETALS[rng:NextInteger(1, #PETALS)],
						2
					)
				end
			end
		end
		d += step
	end
end

-- the pillars (floor to ceiling in the cave) become stakes / stems
local function pillars(ctx, level, deco)
	local T = GardenBuilder.Themes[ctx.style]
	if T then
		return T.pillars(ctx, level, deco)
	end
	local obstacles = level and level:FindFirstChild("Obstacles")
	if not obstacles then
		return
	end
	for _, p in ipairs(obstacles:GetDescendants()) do
		if p:IsA("BasePart") then
			-- the cave's drip blocks float in open sky: round them into puffs (hedge clumps / dandelion seeds / flower buds)
			p.Shape = Enum.PartType.Ball
			if ctx.style == "Hedge" then
				p.Color, p.Material =
					rgb(54 + (math.floor(p.Position.Y) % 3) * 8, 120 + (math.floor(p.Position.X) % 4) * 6, 52), M.Grass
			elseif ctx.style == "Flowers" then
				p.Color, p.Material = PETALS[(math.floor(p.Position.Y / 6) % #PETALS) + 1], M.SmoothPlastic
			else
				p.Color, p.Material = rgb(214, 232, 150), M.Grass
			end
		end
	end
	for _, spec in ipairs(ctx.course.Cave.Pillars or {}) do
		local pd, pr = spec[1], spec[2]
		local W, H = CaveShape.Size(ctx.course.Cave, pd)
		local top = ctx.path:CF(pr, H, pd).Position + ctx.shift
		if ctx.style == "Hedge" then
			GP.flowerPot(deco, CFrame.new(top - Vector3.new(0, 1, 0)), 1.6, PETALS[(math.floor(pd) % 7) + 1])
		else
			bigFlower(
				ctx,
				deco,
				top - Vector3.new(0, 2, 0),
				18,
				PETALS[(math.floor(pd) % 7) + 1],
				math.floor(pd) % 3 == 0
			)
		end
	end
end

-- scattered props outside the walls
local function scatter(ctx, deco, d0, d1)
	local list = SCATTER[ctx.style]
	local total = 0
	for _, e in ipairs(list) do
		total += e[2]
	end
	local d = d0
	while d <= d1 do
		local rng = seeded(ctx, d, 7)
		local c, flat, right, W, H, floorY = lane(ctx, d)
		local mw = ctx.garden.Mower
		local nearMower = mw and d >= mw.From - 50 and d <= mw.To + 50
		for s = -1, 1, 2 do
			if nearMower then
				break
			end
			local roll, pick = rng:NextNumber() * total, list[1]
			for _, e in ipairs(list) do
				roll -= e[2]
				if roll <= 0 then
					pick = e
					break
				end
			end
			local scale = rng:NextNumber(pick[3], pick[4])
			local r = W + rng:NextNumber(26, 90)
			local pos = Vector3.new(c.X, floorY, c.Z) + right * (s * r)
			local cf = CFrame.lookAt(pos, pos - right * s + flat * rng:NextNumber(-0.5, 0.5))
			GP[pick[1]](deco, cf, scale)
			if rng:NextNumber() < 0.5 then -- a big daisy / tulip behind
				bigFlower(
					ctx,
					deco,
					pos + right * (s * rng:NextNumber(30, 60)) + flat * rng:NextNumber(-20, 20),
					rng:NextNumber(70, 150),
					PETALS[rng:NextInteger(1, #PETALS)],
					rng:NextNumber() < 0.35
				)
			end
		end
		if rng:NextNumber() < 0.5 then -- butterflies / bees in the air above the lane
			local a = c
				+ right * rng:NextNumber(-W, W)
				+ Vector3.new(0, rng:NextNumber(H * 0.4, H * 1.8), 0)
				+ flat * rng:NextNumber(-30, 30)
			if rng:NextNumber() < 0.6 then
				GP.butterfly(
					deco,
					CFrame.new(a) * CFrame.Angles(0, rng:NextNumber() * 6, math.rad(rng:NextNumber(-15, 15))),
					rng:NextNumber(2.4, 3.6),
					PETALS[rng:NextInteger(2, #PETALS)]
				)
			else
				GP.bee(deco, CFrame.new(a) * CFrame.Angles(0, rng:NextNumber() * 6, 0), rng:NextNumber(2.4, 3.4))
			end
		end
		d += rng:NextNumber(55, 85)
	end
	-- the far picket fence on both sides (a backyard)
	local fd = d0
	while fd <= d1 do
		local c, flat, right, W, H, floorY = lane(ctx, fd)
		for s = -1, 1, 2 do
			local pos = Vector3.new(c.X, floorY - 2, c.Z) + right * (s * (W + 135))
			local cf = CFrame.fromMatrix(pos - flat * 120, flat, Vector3.yAxis)
			GP.fence(deco, cf, 12, 240 / 12, rgb(250, 246, 236))
		end
		fd += 240
	end
end

-- the mower: a tunnel through a giant red lawn mower (walls = Rock so the flight scrapes along them)
local function mower(ctx, rock, deco, from, to)
	local m = GP.model(deco, "Mower")
	local blades
	local d = from
	while d <= to do
		local c, flat, right, W, H, floorY = lane(ctx, d)
		local ceilY = c.Y + H
		local h = ceilY - floorY + 12
		local inBag = d > to - 70
		local col = if inBag then rgb(44, 44, 54) else RED
		local mat = if inBag then M.Fabric else M.Metal
		for s = -1, 1, 2 do
			local pos = Vector3.new(c.X, floorY + h / 2 - 6, c.Z) + right * (s * (W + 3.8))
			P(ctx, rock, "MowerWall", Vector3.new(7.6, h, 6.4), CFrame.lookAt(pos, pos + flat), col, true, mat)
		end
		local roofPos = Vector3.new(c.X, ceilY + 4, c.Z)
		P(
			ctx,
			rock,
			"MowerRoof",
			Vector3.new(2 * W + 15, 8, 6.4),
			CFrame.lookAt(roofPos, roofPos + flat),
			col,
			true,
			mat
		)
		-- the deck floor inside (dark steel with hazard edges)
		P(
			ctx,
			deco,
			"MowerDeck",
			Vector3.new(2 * W, 1, 6.4),
			CFrame.lookAt(Vector3.new(c.X, floorY + 0.6, c.Z), Vector3.new(c.X, floorY + 0.6, c.Z) + flat),
			rgb(58, 62, 74),
			false,
			M.DiamondPlate
		)
		if math.floor((d - from) / 6) % 4 == 0 then -- ribs
			for s = -1, 1, 2 do
				local pos = Vector3.new(c.X, floorY + h / 2 - 6, c.Z) + right * (s * (W + 4))
				P(
					ctx,
					deco,
					"Rib",
					Vector3.new(9.4, h + 2, 4),
					CFrame.lookAt(pos, pos + flat),
					if inBag then rgb(28, 28, 34) else RED2,
					false,
					mat
				)
			end
			P(
				ctx,
				deco,
				"RoofRib",
				Vector3.new(2 * W + 18, 10, 4),
				CFrame.lookAt(roofPos, roofPos + flat),
				if inBag then rgb(28, 28, 34) else RED2,
				false,
				mat
			)
		end
		if not inBag and math.floor((d - from) / 6) % 8 < 4 then -- hazard stripe along the base of the walls
			for s = -1, 1, 2 do
				local pos = Vector3.new(c.X, floorY + 4, c.Z) + right * (s * (W - 0.3))
				P(
					ctx,
					deco,
					"Hazard",
					Vector3.new(0.6, 6, 6.2),
					CFrame.lookAt(pos, pos + flat),
					rgb(255, 205, 40),
					false,
					M.SmoothPlastic
				)
			end
		end
		d += 6
	end
	-- the front flap: black rubber strips hanging from the roof
	local c, flat, right, W, H, floorY = lane(ctx, from)
	local hh = (c.Y + H) - floorY
	local x = -W + 3
	local i = 0
	while x <= W - 3 do
		i += 1
		local len = hh * (0.55 + 0.12 * ((i * 7) % 4) / 3)
		local pos = Vector3.new(c.X, c.Y + H - len / 2, c.Z) + right * x + flat * 4
		P(
			ctx,
			deco,
			"Flap",
			Vector3.new(6.4, len, 1.2),
			CFrame.lookAt(pos, pos + flat),
			rgb(30, 30, 36),
			false,
			M.Rubber
		)
		x += 7.2
	end
	-- front plate: brand + headlights + bumper
	for s = -1, 1, 2 do
		local hp = Vector3.new(c.X, floorY + hh * 0.72, c.Z) + right * (s * (W + 3.8)) - flat * 5
		local hl = GP.beam(m, "Headlight", hp, hp + flat * -4, 11, rgb(255, 244, 190), M.Neon, true)
		GP.beam(m, "HeadRim", hp + flat * 1, hp + flat * -1, 14.5, STEEL, M.Metal)
		GP.light(hl, rgb(255, 244, 190), 2, 60)
	end
	local bp = Vector3.new(c.X, floorY + 7, c.Z) - flat * 7
	GP.part(m, "Bumper", Vector3.new(2 * W + 30, 9, 8), CFrame.lookAt(bp, bp + flat), rgb(40, 40, 48), M.Rubber)
	local mid = (from + to) / 2
	for s = -1, 1, 2 do -- brand plates on the outer sides
		local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, mid - 20)
		local pos = Vector3.new(c2.X, floorY2 + (c2.Y + H2 - floorY2) * 0.6, c2.Z) + right2 * (s * (W2 + 8.6))
		GP.sign(
			m,
			CFrame.lookAt(pos, pos + right2 * s),
			Vector3.new(86, 20, 1.6),
			"MOW-O-MATIC 3000",
			rgb(24, 24, 30),
			rgb(255, 214, 60)
		)
	end
	-- wheels (outside the walls)
	local R = 50
	for _, wd in ipairs({ from + 40, to - 50 }) do
		local c2, flat2, right2, W2, H2, floorY2 = lane(ctx, wd)
		for s = -1, 1, 2 do
			local pos = Vector3.new(c2.X, floorY2 + R - 4, c2.Z) + right2 * (s * (W2 + 18))
			local cf = CFrame.fromMatrix(pos, right2, Vector3.yAxis)
			GP.part(m, "Tire", Vector3.new(20, R * 2, R * 2), cf, rgb(28, 28, 32), M.Rubber, Enum.PartType.Cylinder)
			GP.part(
				m,
				"Rim",
				Vector3.new(21.5, R * 1.25, R * 1.25),
				cf,
				rgb(176, 180, 190),
				M.Metal,
				Enum.PartType.Cylinder
			)
			GP.part(
				m,
				"Cap",
				Vector3.new(23, R * 0.42, R * 0.42),
				cf,
				rgb(255, 205, 50),
				M.SmoothPlastic,
				Enum.PartType.Cylinder
			)
			for k = 0, 7 do
				local a = k / 8 * math.pi * 2
				GP.part(
					m,
					"Tread",
					Vector3.new(20.6, 7, 9),
					cf * CFrame.new(0, math.cos(a) * R * 0.97, math.sin(a) * R * 0.97) * CFrame.Angles(a, 0, 0),
					rgb(46, 46, 52),
					M.Rubber
				)
			end
		end
	end
	-- the blade bar: two crossed bars under the roof in the middle of the chamber, spinning (a Script below)
	local bc, bflat, bright, bW, bH, bFloor = lane(ctx, mid - 30)
	local pivot = Vector3.new(bc.X, bc.Y + bH - 9, bc.Z)
	blades = GP.model(deco, "Blades")
	GP.part(
		blades,
		"Hub",
		Vector3.new(6, 14, 14),
		CFrame.new(pivot) * CFrame.Angles(0, 0, math.pi / 2),
		rgb(60, 62, 70),
		M.Metal,
		Enum.PartType.Cylinder
	)
	for k = 0, 1 do
		local cf = CFrame.new(pivot) * CFrame.Angles(0, k * math.pi / 2, 0)
		GP.part(blades, "Bar", Vector3.new(2 * bW - 8, 1.6, 9), cf, rgb(196, 200, 210), M.Metal)
		for sx = -1, 1, 2 do
			GP.part(
				blades,
				"Edge",
				Vector3.new(12, 1.8, 3),
				cf * CFrame.new(sx * (bW - 10), 0, -4.5 * sx),
				rgb(255, 214, 60),
				M.Neon
			)
		end
	end
	blades.WorldPivot = CFrame.new(pivot)
	local sc = Instance.new("Script")
	sc.Name = "Spin"
	sc.Source = [[
local RunService = game:GetService("RunService")
local m = script.Parent
local pivot = m:GetPivot()
local a = 0
RunService.Heartbeat:Connect(function(dt)
	a += dt * 7
	m:PivotTo(pivot * CFrame.Angles(0, a, 0))
end)
]]
	sc.Parent = blades
	-- inner gears on the walls
	for s = -1, 1, 2 do
		local gc, gflat, gright, gW, gH, gFloor = lane(ctx, mid + 40)
		local pos = Vector3.new(gc.X, gc.Y - gH * 0.1, gc.Z) + gright * (s * (gW - 1.4))
		local cf = CFrame.fromMatrix(pos, gright, Vector3.yAxis)
		GP.part(m, "Gear", Vector3.new(3, 36, 36), cf, rgb(130, 134, 146), M.Metal, Enum.PartType.Cylinder)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			GP.part(
				m,
				"Tooth",
				Vector3.new(3, 8, 6),
				cf * CFrame.new(0, math.cos(a) * 19, math.sin(a) * 19) * CFrame.Angles(a, 0, 0),
				rgb(130, 134, 146),
				M.Metal
			)
		end
		GP.part(m, "GearHub", Vector3.new(4, 12, 12), cf, rgb(255, 205, 50), M.Metal, Enum.PartType.Cylinder)
	end
	-- the handle bars arching up and back behind the bag, a cross grip, a pull cord
	local ec, eflat, eright, eW, eH, eFloor = lane(ctx, to)
	local roofY = ec.Y + eH + 8
	local grips = {}
	for s = -1, 1, 2 do
		local p0 = Vector3.new(ec.X, roofY, ec.Z) + eright * (s * (eW + 3.8))
		local p1 = p0 + eflat * 80 + Vector3.new(0, 40, 0)
		local p2 = p0 + eflat * 170 + Vector3.new(0, 150, 0) + eright * (s * -10)
		local prev = p0
		for k = 1, 10 do
			local t = k / 10
			local p = p0:Lerp(p1, t):Lerp(p1:Lerp(p2, t), t)
			GP.beam(m, "Handle", prev, p, 6.5, STEEL, M.Metal)
			prev = p
		end
		grips[s] = p2
	end
	GP.beam(m, "Grip", grips[-1], grips[1], 10, rgb(30, 30, 36), M.Rubber)
	GP.beam(m, "GripTape", grips[-1]:Lerp(grips[1], 0.2), grips[-1]:Lerp(grips[1], 0.8), 10.6, RED, M.SmoothPlastic)
	local lever = (grips[-1] + grips[1]) / 2
	GP.beam(
		m,
		"Lever",
		lever + Vector3.new(0, -6, 0),
		lever + eflat * -40 + Vector3.new(0, -34, 0),
		4,
		rgb(255, 205, 50),
		M.Metal
	)
	-- engine cover on the roof + the pull-start
	local ic, iflat, iright, iW, iH, iFloor = lane(ctx, from + 120)
	local cover = Vector3.new(ic.X, ic.Y + iH + 8 + 12, ic.Z)
	GP.part(m, "Engine", Vector3.new(iW * 1.3, 24, 40), CFrame.lookAt(cover, cover + iflat), rgb(40, 40, 48), M.Metal)
	GP.part(
		m,
		"EngineCap",
		Vector3.new(iW * 1.3, 8, 36),
		CFrame.lookAt(cover + Vector3.new(0, 14, 0), cover + Vector3.new(0, 14, 0) + iflat),
		RED2,
		M.Metal
	)
	GP.part(
		m,
		"Tank",
		Vector3.new(18, 16, 22),
		CFrame.lookAt(cover + iright * (iW * 0.35) + Vector3.new(0, 18, 0), cover + iflat),
		rgb(255, 205, 50),
		M.Metal
	)
	return m
end

local function gate(ctx, parent, d, text)
	local c, flat, right, W, H, floorY = lane(ctx, d)
	local s = 1.6
	local width = (W * 2) / s
	local cf = CFrame.lookAt(Vector3.new(c.X, floorY, c.Z), Vector3.new(c.X, floorY, c.Z) - flat) -- the front (-Z) faces the rider, back towards the start
	GP.gate(parent, cf, s, text, width)
	GP.stones(
		parent,
		CFrame.lookAt(Vector3.new(c.X, floorY, c.Z) + flat * 22, Vector3.new(c.X, floorY, c.Z) + flat * 23)
			* CFrame.Angles(0, math.pi / 2, 0),
		1.8,
		6,
		9
	)
end

local function newCtx(courseId, garden, collide, shift, parentLevel)
	local course = F.Courses[courseId]
	assert(course and course.Path and course.Cave, `{courseId}: not a cave level`)
	return {
		id = courseId,
		course = course,
		garden = garden,
		path = FlightPath.For(course),
		shift = shift,
		collide = collide,
		style = garden.Style or "Grass",
		floorShare = course.Cave.Floor or 0.72,
		seed = tonumber((courseId:gsub("%D", ""))) or 1,
	}
end

local function decorateBase(ctx, rock, lawn, deco, d0, d1, level)
	local T = GardenBuilder.Themes[ctx.style]
	if T then
		return T.decorate(ctx, rock, lawn, deco, d0, d1, level)
	end
	floor(ctx, lawn, d0, d1)
	walls(ctx, rock, deco, d0, d1)
	scatter(ctx, deco, math.max(30, d0), d1)
	for _, at in ipairs(ctx.garden.HoseArches or {}) do
		if at >= d0 and at <= d1 then
			hoseArch(ctx, deco, at)
		end
	end
	local mw = ctx.garden.Mower
	if mw and mw.From < d1 then
		mower(ctx, rock, deco, mw.From, mw.To)
	end
	if ctx.garden.Gate then
		gate(ctx, deco, -10, ctx.garden.Gate)
	end
end

local function decorate(ctx, rock, lawn, deco, d0, d1, level)
	decorateBase(ctx, rock, lawn, deco, d0, d1, level)
	local ex = GardenBuilder.Extra
	if ex then
		ex(ctx, rock, lawn, deco, d0, d1)
	end
end

function GardenBuilder.Build(courseId: string): Model
	local garden = F.Gardens and F.Gardens[courseId]
	assert(garden, `{courseId}: no Config.Flight.Gardens entry`)
	local root = Workspace:FindFirstChild("FlightCourses")
	local level = root:FindFirstChild(courseId)
	assert(level, `no Workspace.FlightCourses.{courseId}`)
	local backups = ServerStorage:FindFirstChild("Backups")
	-- 1) move the built level by the garden offset (once), the cave look to Backups
	if not level:GetAttribute("Garden") then
		local offset: Vector3 = garden.Offset
		for _, d in ipairs(level:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CFrame += offset
			end
		end
		local cave = Instance.new("Folder")
		cave.Name = courseId .. "_Cave"
		for _, name in ipairs({ "Rock", "Deco", "WallProps", "Landmark", "LineLights", "FinishPlatform", "FinishLine" }) do
			local c = level:FindFirstChild(name)
			if c then
				c.Parent = cave
			end
		end
		cave.Parent = backups
		level:SetAttribute("Garden", true)
	end
	for _, name in ipairs({ "Rock", "Lawn", "GardenDeco" }) do
		local old = level:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local ctx = newCtx(courseId, garden, true, Vector3.zero, level)
	local rock = GP.model(level, "Rock") -- the walls (named Rock: the flight scrapes along them like cave walls)
	local lawn = GP.model(level, "Lawn")
	local deco = GP.model(level, "GardenDeco")
	local d0, d1 = -40, ctx.course.Finish.D + 60
	decorate(ctx, rock, lawn, deco, d0, d1, level)
	pillars(ctx, level, deco)
	local n = 0
	for _, x in ipairs(level:GetDescendants()) do
		if x:IsA("BasePart") then
			n += 1
		end
	end
	print(`[GardenBuilder] {courseId} ({ctx.style}): {n} parts`)
	return level
end

-- the same garden at the hub mouth (no collision): the first `len` studs
function GardenBuilder.Preview(courseId: string, len: number): Model
	local garden = F.Gardens and F.Gardens[courseId]
	assert(garden, `{courseId}: no Config.Flight.Gardens entry`)
	local hub = Workspace.FlightCourses:FindFirstChild(F.Courses[courseId].World)
	local old = hub:FindFirstChild("Preview_" .. courseId)
	if old then
		old:Destroy()
	end
	local ctx = newCtx(courseId, garden, false, -garden.Offset)
	local pv = GP.model(hub, "Preview_" .. courseId)
	local rock, lawn, deco = GP.model(pv, "Walls"), GP.model(pv, "Lawn"), GP.model(pv, "Deco")
	decorate(ctx, rock, lawn, deco, 0, len, nil)
	local n = 0
	for _, x in ipairs(pv:GetDescendants()) do
		if x:IsA("BasePart") then
			n += 1
		end
	end
	print(`[GardenBuilder] Preview {courseId}: {n} parts`)
	return pv
end

-- the pieces ThemeBuilder shares
GardenBuilder._ = { GP = GP, lane = lane, P = P, seeded = seeded, newCtx = newCtx, CaveShape = CaveShape }
local tb = script.Parent:FindFirstChild("ThemeBuilder")
if tb then
	local ok, err = pcall(function()
		require(tb)(GardenBuilder)
	end)
	if not ok then
		warn("[GardenBuilder] ThemeBuilder failed: " .. tostring(err))
	end
end

local sp = script.Parent:FindFirstChild("SetPieces")
if sp then
	local ok, err = pcall(function()
		require(sp)(GardenBuilder)
	end)
	if not ok then
		warn("[GardenBuilder] SetPieces failed: " .. tostring(err))
	end
end

return GardenBuilder
