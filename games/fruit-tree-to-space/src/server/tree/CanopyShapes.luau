--!strict
-- One tree top per fruit.

local CanopyParts = require(script.Parent.CanopyParts)
type Ctx = CanopyParts.Ctx

local CanopyShapes = {}

-- One builder per tree template
CanopyShapes.BUILDERS = {} :: { [string]: (Ctx) -> () }

local function leafyFruitTree(ctx: Ctx, fruitColors: { Color3 }, fruitName: string)
	local spots = CanopyParts.canopy(ctx, {
		rx = 25,
		ry = 14,
		cy = -6,
		up = 3,
		open = 12.5,
		n = 175,
		inner = 0.5,
		min = 7,
		max = 10,
		shape = CanopyParts.BLOCK,
		flat = 0.28,
		name = "Leaf",
		colors = CanopyParts.LEAF_GREENS,
		material = CanopyParts.M.Grass,
	})
	CanopyParts.fruitBalls(ctx, spots, 24, fruitColors, 4.4, 5.4, fruitName)
	CanopyParts.twinkles(ctx, 25, 14, -6, Color3.fromRGB(255, 245, 170))
end

CanopyShapes.BUILDERS.AppleTree = function(ctx)
	leafyFruitTree(ctx, CanopyParts.hex({ "e5392f", "e5392f", "e5392f", "d42f26", "9fcf3a" }), "Apple")
end

CanopyShapes.BUILDERS.OrangeTree = function(ctx)
	leafyFruitTree(ctx, CanopyParts.hex({ "ff8a1c", "ff8a1c", "ff9a2e", "f57c12" }), "Orange")
end

CanopyShapes.BUILDERS.MangoTree = function(ctx)
	local rng = ctx.rng
	local spots = CanopyParts.canopy(ctx, {
		rx = 24,
		ry = 13,
		cy = -6,
		up = 2.5,
		open = 12.5,
		n = 165,
		inner = 0.5,
		min = 7,
		max = 9.5,
		shape = CanopyParts.BLOCK,
		flat = 0.25,
		name = "Leaf",
		colors = CanopyParts.MANGO_LEAVES,
		material = CanopyParts.M.Grass,
	})
	-- long mango blades fanning out around the rim
	for i = 1, 26 do
		local a = i / 26 * CanopyParts.TAU + rng:NextNumber(-0.1, 0.1)
		local len = rng:NextNumber(12, 17)
		local droop = rng:NextNumber(0.2, 0.85)
		local base = CFrame.new(math.cos(a) * 18, ctx.T + rng:NextNumber(-1.5, 1.5), math.sin(a) * 18)
		local cf = base * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, -droop) * CFrame.new(len / 2, 0, 0)
		CanopyParts.newPart(
			ctx.canopyF,
			"Blade",
			CanopyParts.BLOCK,
			CanopyParts.V(len, 0.5, 2.6),
			cf,
			CanopyParts.pick(rng, CanopyParts.MANGO_LEAVES),
			CanopyParts.M.Grass
		)
	end
	-- mangoes (egg-shaped, hanging)
	local colors = CanopyParts.hex({ "ffc233", "ffb627", "ff9f1c", "ff7a2e" })
	CanopyParts.onSpots(ctx, spots, 20, 3, -1, function(cf)
		local p = CanopyParts.newPart(
			ctx.canopyF,
			"Mango",
			CanopyParts.BLOCK,
			CanopyParts.V(3.8, 5.2, 3.8),
			cf * CFrame.Angles(rng:NextNumber(-0.4, 0.4), 0, rng:NextNumber(-0.4, 0.4)),
			CanopyParts.pick(rng, colors)
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	end)
	CanopyParts.twinkles(ctx, 24, 13, -6, Color3.fromRGB(255, 235, 150))
end

CanopyShapes.BUILDERS.CherryBlossomTree = function(ctx)
	local spots = CanopyParts.canopy(ctx, {
		rx = 25,
		ry = 14,
		cy = -6,
		up = 3.5,
		open = 12.5,
		n = 135,
		inner = 0.45,
		min = 7,
		max = 10,
		shape = CanopyParts.BALL,
		name = "Blossom",
		colors = CanopyParts.BLOSSOM,
		material = CanopyParts.M.SmoothPlastic,
	})
	-- cherry pairs on little stems
	local red = Color3.fromHex("c3102a")
	CanopyParts.onSpots(ctx, spots, 16, 3.5, -1, function(cf, dir)
		local side = dir:Cross(CanopyParts.V(0, 1, 0))
		CanopyParts.newPart(
			ctx.canopyF,
			"Cherry",
			CanopyParts.BALL,
			CanopyParts.V(2.3, 2.3, 2.3),
			cf + side * 0.9 - CanopyParts.V(0, 1.4, 0),
			red
		)
		CanopyParts.newPart(
			ctx.canopyF,
			"Cherry",
			CanopyParts.BALL,
			CanopyParts.V(2.3, 2.3, 2.3),
			cf - side * 0.9 - CanopyParts.V(0, 1.1, 0),
			red
		)
		CanopyParts.newPart(
			ctx.canopyF,
			"Stem",
			CanopyParts.BLOCK,
			CanopyParts.V(0.3, 2.2, 0.3),
			cf,
			Color3.fromHex("4a3020"),
			CanopyParts.M.Wood
		)
	end)
	CanopyParts.twinkles(ctx, 25, 14, -6, Color3.fromRGB(255, 190, 225))
end

CanopyShapes.BUILDERS.CloudTree = function(ctx)
	local rng = ctx.rng
	CanopyParts.canopy(ctx, {
		rx = 26,
		ry = 12,
		cy = -4,
		up = 4,
		open = 12.5,
		n = 95,
		inner = 0.4,
		min = 9,
		max = 13,
		shape = CanopyParts.BALL,
		name = "CloudPuff",
		colors = CanopyParts.CLOUD,
		material = CanopyParts.M.SmoothPlastic,
	})
	-- raindrops hanging under the cloud
	for _ = 1, 14 do
		local a = rng:NextNumber(0, CanopyParts.TAU)
		local r = rng:NextNumber(10, 22)
		local y = -4 - 12 * 0.7 - rng:NextNumber(1, 5)
		CanopyParts.newPart(
			ctx.canopyF,
			"Raindrop",
			CanopyParts.BALL,
			CanopyParts.V(1.9, 1.9, 1.9),
			CFrame.new(math.cos(a) * r, ctx.T + y, math.sin(a) * r),
			Color3.fromHex("6ec6ff"),
			CanopyParts.M.Glass,
			0.15
		)
	end
	ctx.depth = math.max(ctx.depth, 4 + 12 * 0.7 + 6)
	-- a rainbow arching over the standing spot
	local bands, r0, step, segs = #CanopyParts.RAINBOW, 11, 1.25, 14
	local outer = r0 + (bands - 1) * step + step / 2
	if ctx.room >= outer + 0.5 then
		local yaw = CFrame.Angles(0, rng:NextNumber(0, math.pi), 0)
		for b = 1, bands do
			local r = r0 + (b - 1) * step
			local len = 2 * r * math.sin(math.pi / (2 * segs)) * 1.12
			for k = 0, segs - 1 do
				local mid = math.pi * (k + 0.5) / segs
				local radial = CanopyParts.V(math.cos(mid), math.sin(mid), 0)
				local tangent = CanopyParts.V(-math.sin(mid), math.cos(mid), 0)
				local cf = CFrame.new(0, ctx.T, 0) * yaw * CFrame.fromMatrix(radial * r, tangent, radial)
				CanopyParts.newPart(
					ctx.top,
					"Rainbow",
					CanopyParts.BLOCK,
					CanopyParts.V(len, step, 1.6),
					cf,
					CanopyParts.RAINBOW[b],
					CanopyParts.M.Neon,
					0.1
				)
			end
		end
		CanopyParts.grow(ctx, outer)
	end
	CanopyParts.twinkles(ctx, 26, 12, -4, Color3.fromRGB(255, 255, 255))
end

CanopyShapes.BUILDERS.CottonCandyTree = function(ctx)
	CanopyParts.canopy(ctx, {
		rx = 25,
		ry = 14,
		cy = -6,
		up = 3.5,
		open = 12.5,
		n = 135,
		inner = 0.45,
		min = 7,
		max = 10,
		shape = CanopyParts.BALL,
		name = "CottonCandy",
		colors = CanopyParts.CANDY,
		material = CanopyParts.M.SmoothPlastic,
	})
	-- lollipops sticking out of the candy floss
	local stickLen, headR = 10, 4.6
	local need = 0.5 + (stickLen + headR) * math.cos(math.rad(18)) + headR
	if ctx.room >= need then
		for i = 1, 6 do
			local a = i / 6 * CanopyParts.TAU + 0.3
			local out = CanopyParts.V(math.cos(a), 0, math.sin(a))
			local dir = (CanopyParts.V(0, 1, 0) * math.cos(math.rad(18)) + out * math.sin(math.rad(18))).Unit
			local base = CanopyParts.V(0, ctx.T + 0.5, 0) + out * 16.5
			local side = out:Cross(CanopyParts.V(0, 1, 0))
			CanopyParts.newPart(
				ctx.top,
				"LollipopStick",
				CanopyParts.CYL,
				CanopyParts.V(stickLen, 1, 1),
				CFrame.fromMatrix(base + dir * stickLen / 2, dir, side),
				Color3.fromHex("fff7f7")
			)
			local head = base + dir * (stickLen + headR)
			local colorA = Color3.fromHex(i % 2 == 0 and "ff5fa2" or "57d3ff")
			local face = CFrame.fromMatrix(head, out, CanopyParts.V(0, 1, 0))
			CanopyParts.newPart(
				ctx.top,
				"Lollipop",
				CanopyParts.CYL,
				CanopyParts.V(1.4, headR * 2, headR * 2),
				face,
				colorA
			)
			CanopyParts.newPart(
				ctx.top,
				"Lollipop",
				CanopyParts.CYL,
				CanopyParts.V(1.55, headR * 1.4, headR * 1.4),
				face,
				Color3.new(1, 1, 1)
			)
			CanopyParts.newPart(
				ctx.top,
				"Lollipop",
				CanopyParts.CYL,
				CanopyParts.V(1.7, headR * 0.75, headR * 0.75),
				face,
				colorA
			)
		end
		CanopyParts.grow(ctx, need)
	end
	CanopyParts.twinkles(ctx, 25, 14, -6, Color3.fromRGB(255, 200, 235))
end

CanopyShapes.BUILDERS.CrystalTree = function(ctx)
	local rng = ctx.rng
	local spots = CanopyParts.canopy(ctx, {
		rx = 21,
		ry = 10,
		cy = -3,
		up = 2,
		open = 12.5,
		n = 90,
		inner = 0.4,
		min = 4.5,
		max = 6.5,
		shape = CanopyParts.BLOCK,
		flat = 0.6,
		name = "Ice",
		colors = CanopyParts.ICE,
		material = CanopyParts.M.Glass,
		transparency = 0.1,
	})
	-- a crown of crystal spikes (Glass shell + glowing core + pointed tip)
	local maxTop = math.min(16, ctx.room - 1)
	for i = 1, 16 do
		local a = i / 16 * CanopyParts.TAU + rng:NextNumber(-0.12, 0.12)
		local out = CanopyParts.V(math.cos(a), 0, math.sin(a))
		local tilt = math.rad(rng:NextNumber(10, 34))
		local dir = (CanopyParts.V(0, 1, 0) * math.cos(tilt) + out * math.sin(tilt)).Unit
		local w = rng:NextNumber(2.8, 4.2)
		local baseY = rng:NextNumber(-1.5, 0.5)
		local len = math.min(rng:NextNumber(7, 14), (maxTop - baseY - w * 0.6) / math.cos(tilt))
		if len > 3 then
			local base = CanopyParts.V(0, ctx.T + baseY, 0) + out * rng:NextNumber(14, 20)
			local side = out:Cross(CanopyParts.V(0, 1, 0))
			local cf = CFrame.fromMatrix(base + dir * len / 2, side, dir) * CFrame.Angles(0, math.pi / 4, 0)
			CanopyParts.newPart(
				ctx.top,
				"Crystal",
				CanopyParts.BLOCK,
				CanopyParts.V(w, len, w),
				cf,
				CanopyParts.pick(rng, CanopyParts.ICE),
				CanopyParts.M.Glass,
				0.2
			)
			CanopyParts.newPart(
				ctx.top,
				"CrystalCore",
				CanopyParts.BLOCK,
				CanopyParts.V(w * 0.45, len * 0.85, w * 0.45),
				cf,
				Color3.fromHex("5fe8ff"),
				CanopyParts.M.Neon
			)
			local tip = CFrame.fromMatrix(base + dir * (len + w * 0.05), side, dir)
				* CFrame.Angles(-0.6155, 0, math.pi / 4)
			CanopyParts.newPart(
				ctx.top,
				"CrystalTip",
				CanopyParts.BLOCK,
				CanopyParts.V(w * 0.72, w * 0.72, w * 0.72),
				tip,
				Color3.fromHex("eafaff"),
				CanopyParts.M.Glass,
				0.15
			)
			CanopyParts.grow(ctx, baseY + (len + w * 0.6) * math.cos(tilt))
		end
	end
	-- gems
	local gems = CanopyParts.hex({ "ff7ad9", "b58cff", "7af0ff" })
	CanopyParts.onSpots(ctx, spots, 10, 2.5, nil, function(cf)
		CanopyParts.newPart(
			ctx.canopyF,
			"Gem",
			CanopyParts.BLOCK,
			CanopyParts.V(1.6, 1.6, 1.6),
			cf * CFrame.Angles(0.6, 0.6, 0),
			CanopyParts.pick(rng, gems),
			CanopyParts.M.Neon
		)
	end)
	local core = CanopyParts.newPart(
		ctx.top,
		"Glow",
		CanopyParts.BLOCK,
		CanopyParts.V(1, 1, 1),
		CFrame.new(0, ctx.T + 4, 0),
		Color3.new(1, 1, 1),
		nil,
		1
	)
	CanopyParts.light(core, Color3.fromHex("5fe8ff"), 32, 1.4)
	CanopyParts.twinkles(ctx, 21, 10, -3, Color3.fromRGB(190, 245, 255))
end

CanopyShapes.BUILDERS.MoonTree = function(ctx)
	local rng = ctx.rng
	local spots = CanopyParts.canopy(ctx, {
		rx = 22,
		ry = 11,
		cy = -3,
		up = 2.5,
		open = 12.5,
		n = 100,
		inner = 0.4,
		min = 5,
		max = 8,
		shape = CanopyParts.BALL,
		name = "MoonRock",
		colors = CanopyParts.MOON,
		material = CanopyParts.M.SmoothPlastic,
	})
	CanopyParts.onSpots(ctx, spots, 12, 2.2, nil, function(cf)
		local s = rng:NextNumber(2, 3.2)
		CanopyParts.newPart(
			ctx.canopyF,
			"Crater",
			CanopyParts.BALL,
			CanopyParts.V(s, s, s),
			cf,
			Color3.fromHex("8d939e")
		)
	end)
	-- a crescent moon floating above (turns slowly)
	local center, arcR = 18, 9
	if ctx.room >= center + arcR + 4.5 then
		local m, core = CanopyParts.spinner(ctx, "CrescentMoon", CFrame.new(0, ctx.T + center, 0), 0.35)
		local moonColor = Color3.fromHex("ffeeb0")
		local n = 17
		for k = 0, n - 1 do
			local t = k / (n - 1)
			local a = math.rad(55 + 250 * t)
			local s = 1.8 + 6.2 * math.sin(math.pi * t)
			CanopyParts.newPart(
				m,
				"Moon",
				CanopyParts.BALL,
				CanopyParts.V(s, s, s),
				CFrame.new(0, ctx.T + center, 0) + CanopyParts.V(math.cos(a) * arcR, math.sin(a) * arcR, 0),
				moonColor,
				CanopyParts.M.Neon
			)
		end
		CanopyParts.light(core, Color3.fromHex("ffe9b0"), 50, 1.6)
		CanopyParts.grow(ctx, center + arcR + 4)
	end
	CanopyParts.twinkles(ctx, 22, 11, -3, Color3.fromRGB(235, 240, 255))
end

CanopyShapes.BUILDERS.StarTree = function(ctx)
	CanopyParts.canopy(ctx, {
		rx = 22,
		ry = 11,
		cy = -3,
		up = 2.5,
		open = 12.5,
		n = 130,
		inner = 0.45,
		min = 4,
		max = 6,
		shape = CanopyParts.BLOCK,
		flat = 0.55,
		name = "StarFruit",
		colors = CanopyParts.GOLD,
		material = CanopyParts.M.SmoothPlastic,
	})
	-- the big star on top (turns slowly)
	local center, Ro = 18, 11.5
	if ctx.room >= center + Ro + 1 then
		local m, core = CanopyParts.spinner(ctx, "TopStar", CFrame.new(0, ctx.T + center, 0), 0.5)
		CanopyParts.star(
			m,
			CFrame.new(0, ctx.T + center, 0),
			Ro,
			Ro * 0.42,
			3.2,
			Color3.fromHex("ffd84a"),
			CanopyParts.M.Neon
		)
		CanopyParts.light(core, Color3.fromHex("ffe9a0"), 55, 2.2)
		CanopyParts.grow(ctx, center + Ro)
	end
	CanopyParts.twinkles(ctx, 22, 11, -3, Color3.fromRGB(255, 240, 160))
end

CanopyShapes.BUILDERS.GalaxyTree = function(ctx)
	local rng = ctx.rng
	local spots = CanopyParts.canopy(ctx, {
		rx = 23,
		ry = 12,
		cy = -4,
		up = 3,
		open = 12.5,
		n = 110,
		inner = 0.4,
		min = 5.5,
		max = 8.5,
		shape = CanopyParts.BALL,
		name = "Nebula",
		colors = CanopyParts.NEBULA,
		material = CanopyParts.M.SmoothPlastic,
	})
	local specks = CanopyParts.hex({ "ffffff", "ffffff", "ff4fd8", "7af0ff" })
	CanopyParts.onSpots(ctx, spots, 22, 2.8, nil, function(cf)
		local s = rng:NextNumber(1, 1.7)
		CanopyParts.newPart(
			ctx.canopyF,
			"Speck",
			CanopyParts.BALL,
			CanopyParts.V(s, s, s),
			cf,
			CanopyParts.pick(rng, specks),
			CanopyParts.M.Neon
		)
	end)
	-- a little spiral galaxy floating above (tilted, turns slowly)
	local center, radius, tiltDeg = 19, 17, 34
	if ctx.room >= center + 9 then
		local c = CFrame.new(0, ctx.T + center, 0)
		local m, core = CanopyParts.spinner(ctx, "Galaxy", c, 0.3)
		local tilted = c * CFrame.Angles(math.rad(tiltDeg), 0, 0)
		CanopyParts.newPart(
			m,
			"GalaxyCore",
			CanopyParts.BALL,
			CanopyParts.V(5.5, 5.5, 5.5),
			c,
			Color3.fromHex("ffe0fb"),
			CanopyParts.M.Neon
		)
		CanopyParts.newPart(
			m,
			"GalaxyHalo",
			CanopyParts.BALL,
			CanopyParts.V(10, 10, 10),
			c,
			Color3.fromHex("ff4fd8"),
			CanopyParts.M.Neon,
			0.55
		)
		CanopyParts.newPart(
			m,
			"GalaxyDisc",
			CanopyParts.CYL,
			CanopyParts.V(0.3, radius * 2, radius * 2),
			tilted * CFrame.Angles(0, 0, math.pi / 2),
			Color3.fromHex("6a3fd1"),
			CanopyParts.M.Neon,
			0.65
		)
		local armColors = CanopyParts.hex({ "ff4fd8", "d27bff", "b58cff", "8fb6ff", "7af0ff" })
		for arm = 0, 1 do
			for k = 0, 19 do
				local t = k / 19
				local th = t * 3 * math.pi
				local r = 3.6 * math.exp(0.14 * th)
				local a = th + arm * math.pi
				local s = 2.6 - 1.6 * t
				local color = armColors[math.clamp(math.floor(t * #armColors) + 1, 1, #armColors)]
				CanopyParts.newPart(
					m,
					"Star",
					CanopyParts.BALL,
					CanopyParts.V(s, s, s),
					tilted * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r),
					color,
					CanopyParts.M.Neon
				)
			end
		end
		CanopyParts.light(core, Color3.fromHex("d27bff"), 55, 2.2)
		CanopyParts.grow(ctx, center + math.sin(math.rad(tiltDeg)) * radius + 2)
	end
	CanopyParts.twinkles(ctx, 23, 12, -4, Color3.fromRGB(255, 190, 255))
end

return CanopyShapes
