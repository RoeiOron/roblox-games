--!strict
--[[
	BuildWorldTree (EDIT-TIME TOOL, not used by the running game)
	Builds the giant LEGO-style WORLD TREE in the middle of the market:
	  • twisted plank trunk with a flared base, 8 big roots (gap at +Z for the seed altar)
	  • 6 limbs + a tiered blocky canopy with glowing golden fruit and fireflies
	  • CROWN TIP: a smaller tier between the last tier and the very top piece. Build.AddCrownTip adds
	  it to the tree in the place.
	  • No seed altar any more. SEED_ALTAR below builds it again; the old one is in
	  ServerStorage.DevStash.RemovedSeedAltar.
	  • LEADERBOARD board on the trunk (-Z side): "Tallest Trees" (WorldTreeService fills it)
	Height = Config.WorldTree.Height (players get a banner when their tree grows past it).

	Run from the command bar, then save:
		require(script.Parent.BuildWorldTree).Run()
	Re-running replaces Workspace.World.WorldTree.

	Performance: ~350 parts, all anchored; leaves/fruit have CanCollide/CanQuery/CanTouch
	off so physics and raycasts skip them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local Build = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local BARK = { rgb(98, 62, 38), rgb(112, 72, 44), rgb(86, 54, 34) }
local MOSS = rgb(88, 150, 64)
local LEAVES = { rgb(62, 168, 72), rgb(86, 190, 82), rgb(48, 142, 66), rgb(110, 205, 90) }
local GOLD = rgb(255, 205, 60)

local rng: Random

local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	solid: boolean?,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = solid == true
	p.CanQuery = solid == true
	p.CanTouch = false
	p.Parent = parent
	return p
end

local function pick(list)
	return list[rng:NextInteger(1, #list)]
end

local SEED_ALTAR = false -- the old free-seed altar (+Z); players start with their seed planted now

-- CROWN TIP: the last tier ends ~18 studs under the very top piece. A smaller tier in between closes
-- the gap. It has its own random seed, so the rest of the tree comes out exactly the same as before.
local function crownTip(canopy: Instance, lastTop: number, capBottom: number)
	local tipRng = Random.new(20261004)
	local w, h = 40, capBottom - lastTop + 4 -- 2 studs into the tier under it and into the top piece
	local cy = lastTop - 2 + h / 2
	local function tag(p: Part)
		p:SetAttribute("CrownTip", true)
	end
	tag(
		block(
			canopy,
			"Leaves",
			Vector3.new(w, h, w),
			CFrame.new(0, cy, 0) * CFrame.Angles(0, math.rad(25), 0),
			LEAVES[2],
			false
		)
	)
	for b = 1, 6 do -- bumps around the edge, like the other tiers
		local a = (b / 6) * math.pi * 2 + tipRng:NextNumber(-0.3, 0.3)
		local size = tipRng:NextNumber(0.26, 0.36) * w
		local pos = Vector3.new(math.cos(a) * w * 0.47, cy + tipRng:NextNumber(-3, 3), math.sin(a) * w * 0.47)
		tag(
			block(
				canopy,
				"Leaves",
				Vector3.new(size, h * tipRng:NextNumber(0.7, 0.95), size),
				CFrame.new(pos) * CFrame.Angles(0, tipRng:NextNumber(0, math.pi), 0),
				LEAVES[tipRng:NextInteger(1, #LEAVES)],
				false,
				Enum.Material.Grass
			)
		)
	end
end

-- one ring of vertical planks (the LEGO trunk look). `twist` turns the whole ring.
local function plankRing(parent: Instance, y0: number, h: number, radius: number, count: number, twist: number)
	local width = 2 * math.pi * radius / count * 1.18
	for k = 0, count - 1 do
		local a = k / count * math.pi * 2 + twist
		local pos = Vector3.new(math.cos(a) * radius, y0 + h / 2, math.sin(a) * radius)
		local cf = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))
		block(parent, "Bark", Vector3.new(width, h, 4.5), cf, BARK[k % #BARK + 1], true)
	end
	-- solid core so you never see through the gaps
	block(
		parent,
		"Core",
		Vector3.new(h, radius * 2 - 3, radius * 2 - 3),
		CFrame.new(0, y0 + h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		BARK[3],
		true
	).Shape =
		Enum.PartType.Cylinder
end

function Build.Run()
	rng = Random.new(20261001)
	local old = workspace.World:FindFirstChild("WorldTree")
	if old then
		old:Destroy()
	end
	local model = Instance.new("Model")
	model.Name = "WorldTree"
	local trunk = Instance.new("Folder")
	trunk.Name = "Trunk"
	trunk.Parent = model
	local roots = Instance.new("Folder")
	roots.Name = "Roots"
	roots.Parent = model
	local canopy = Instance.new("Folder")
	canopy.Name = "Canopy"
	canopy.Parent = model

	local H = Config.WorldTree.Height -- top of the canopy (studs)
	local ground = 0.4 -- top of the plaza tiles

	-- Trunk: flared base rings, then twisted, tapering segments up to the canopy
	-- an old, THICK tree: short wide trunk, huge spreading crown (wider than tall)
	plankRing(trunk, ground, 6, 24, 22, 0)
	plankRing(trunk, ground + 6, 8, 21, 20, 0.1)
	local y = ground + 14
	local trunkTop = H * 0.45
	local function trunkRadius(atY: number): number
		return 18 - math.clamp((atY - ground) / trunkTop, 0, 1) * 5 -- 18 -> 13
	end
	local twist = 0.2
	while y < trunkTop do
		local h = math.min(28, trunkTop - y + 2)
		plankRing(trunk, y, h, trunkRadius(y + h / 2), 18, twist)
		y += h
		twist += math.rad(7)
	end

	-- Roots: 8 around the base, leaving a gap at +Z (90°) for the seed altar
	for k = 0, 7 do
		local a = math.rad(22.5 + k * 45)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local pieces = {
			{ from = 18, to = 27, y0 = 13, y1 = 6, w = 9, h = 9 },
			{ from = 26, to = 32, y0 = 6.5, y1 = 2.6, w = 7, h = 5.5 },
			{ from = 31, to = 35, y0 = 2.8, y1 = 0.8, w = 5, h = 3 },
		}
		for i, p in pieces do
			local A = dir * p.from + Vector3.new(0, ground + p.y0, 0)
			local B = dir * p.to + Vector3.new(0, ground + p.y1, 0)
			local len = (B - A).Magnitude
			local cf = CFrame.lookAt((A + B) / 2, B)
			block(roots, "Root", Vector3.new(p.w, p.h, len + 1.5), cf, BARK[(k + i) % #BARK + 1], true)
			if i == 1 then -- moss on the big part
				block(
					roots,
					"Moss",
					Vector3.new(p.w - 1, 0.6, len - 1),
					cf * CFrame.new(0, p.h / 2 + 0.3, 0),
					MOSS,
					false,
					Enum.Material.Grass
				)
			end
		end
	end

	-- Limbs: 6 big branches reaching out under the canopy
	local limbEnds = {}
	for k = 0, 7 do
		local a = math.rad(k * 45) + rng:NextNumber(-0.2, 0.2)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local y0 = trunkTop - 50 + (k % 3) * 14
		local A = dir * 10 + Vector3.new(0, y0, 0)
		local M = dir * 42 + Vector3.new(0, y0 + 26, 0)
		local B = dir * 74 + Vector3.new(0, y0 + 44, 0)
		for i, seg2 in { { A, M, 11 }, { M, B, 7 } } do
			local p0, p1, w = seg2[1], seg2[2], seg2[3]
			block(
				trunk,
				"Limb",
				Vector3.new(w, w, (p1 - p0).Magnitude + w * 0.6),
				CFrame.lookAt((p0 + p1) / 2, p1),
				BARK[(k + i) % #BARK + 1],
				true
			)
		end
		table.insert(limbEnds, B)
	end

	-- Canopy: tiered blocky layers + leaf clumps on every limb end
	local leafBottom = trunkTop - 6
	local layers = {
		{ y = 0.00, w = 150, h = 30, rot = 0 },
		{ y = 0.15, w = 190, h = 32, rot = 30, d = 140 },
		{ y = 0.32, w = 170, h = 32, rot = 70, d = 150 },
		{ y = 0.50, w = 130, h = 30, rot = 15 },
		{ y = 0.67, w = 96, h = 28, rot = 40 },
		{ y = 0.83, w = 58, h = 24, rot = 5 },
	}
	local span = H - leafBottom - 24
	for i, L in layers do
		local cy = leafBottom + L.y * span + L.h / 2
		local cf = CFrame.new(0, cy, 0) * CFrame.Angles(0, math.rad(L.rot), 0)
		block(canopy, "Leaves", Vector3.new(L.w, L.h, L.d or L.w), cf, LEAVES[i % #LEAVES + 1], false)
		-- bumps around the edge so the silhouette isn't a perfect box
		local bumps = 8
		for b = 1, bumps do
			local a = (b / bumps) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			local rr = L.w * 0.47
			local s = rng:NextNumber(0.22, 0.34) * L.w
			local pos = Vector3.new(math.cos(a) * rr, cy + rng:NextNumber(-4, 6), math.sin(a) * rr)
			block(
				canopy,
				"Leaves",
				Vector3.new(s, L.h * rng:NextNumber(0.7, 1.1), s),
				CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				pick(LEAVES),
				false,
				Enum.Material.Grass
			)
		end
	end
	for _, e in limbEnds do
		for c = 1, 3 do
			local s = rng:NextNumber(30, 44)
			local off = Vector3.new(rng:NextNumber(-12, 12), rng:NextNumber(-6, 10), rng:NextNumber(-12, 12))
			block(
				canopy,
				"Leaves",
				Vector3.new(s, s * 0.6, s),
				CFrame.new(e + off) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				pick(LEAVES),
				false,
				Enum.Material.Grass
			)
		end
	end
	-- the crown tip (closes the gap under the very top piece), then the very top
	local last = layers[#layers]
	crownTip(canopy, leafBottom + last.y * span + last.h, H - 16)
	block(
		canopy,
		"Leaves",
		Vector3.new(28, 16, 28),
		CFrame.new(0, H - 8, 0) * CFrame.Angles(0, math.rad(45), 0),
		LEAVES[4],
		false
	)

	-- hanging vines
	for v = 1, 16 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(30, 85)
		local len = rng:NextNumber(20, 50)
		block(
			canopy,
			"Vine",
			Vector3.new(0.8, len, 0.8),
			CFrame.new(math.cos(a) * r, leafBottom - len / 2 + 2, math.sin(a) * r),
			LEAVES[3],
			false
		)
	end

	-- golden fruit under the leaves (the World Tree's "seeds")
	for g = 1, 34 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(24, 80)
		local fy = leafBottom - rng:NextNumber(1, 4)
		local fruit = block(
			canopy,
			"GoldenFruit",
			Vector3.one * rng:NextNumber(3.5, 5.5),
			CFrame.new(math.cos(a) * r, fy, math.sin(a) * r),
			GOLD,
			false,
			Enum.Material.Neon
		)
		fruit.Shape = Enum.PartType.Ball
		fruit.CastShadow = false
		if g % 4 == 0 then
			local l = Instance.new("PointLight")
			l.Color = GOLD
			l.Range = 18
			l.Brightness = 1.5
			l.Parent = fruit
		end
	end

	-- fireflies drifting around under the canopy
	local ff = block(model, "Fireflies", Vector3.new(160, 60, 160), CFrame.new(0, leafBottom - 50, 0), GOLD, false)
	ff.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(255, 240, 150), rgb(180, 255, 140))
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.9),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = 24
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.RotSpeed = NumberRange.new(-30, 30)
	e.Parent = ff

	-- SEED ALTAR (+Z, in the gap between the roots): OFF (SEED_ALTAR = false)
	if SEED_ALTAR then
		local altar = Instance.new("Model")
		altar.Name = "SeedAltar"
		local ax = Vector3.new(0, ground, 38) -- just outside the roots, between two stalls
		local STONE, STONE2 = rgb(150, 150, 160), rgb(120, 120, 132)
		block(altar, "Step", Vector3.new(12, 1, 12), CFrame.new(ax + Vector3.new(0, 0.5, 0)), STONE2, true)
		local base = block(altar, "Base", Vector3.new(8, 1.2, 8), CFrame.new(ax + Vector3.new(0, 1.6, 0)), STONE, true)
		block(altar, "Pillar", Vector3.new(4, 3, 4), CFrame.new(ax + Vector3.new(0, 3.7, 0)), STONE2, true)
		block(altar, "Bowl", Vector3.new(6.5, 1, 6.5), CFrame.new(ax + Vector3.new(0, 5.7, 0)), STONE, true)
		block(
			altar,
			"Moss",
			Vector3.new(6, 0.3, 6),
			CFrame.new(ax + Vector3.new(0, 6.35, 0)),
			MOSS,
			false,
			Enum.Material.Grass
		)
		local seed = block(
			altar,
			"Seed",
			Vector3.new(2.6, 3.2, 2.6),
			CFrame.new(ax + Vector3.new(0, 9, 0)),
			rgb(150, 95, 50),
			false
		)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = seed
		local sprout = block(
			altar,
			"Sprout",
			Vector3.new(2.2, 0.3, 1.2),
			CFrame.new(ax + Vector3.new(0.6, 11, 0)) * CFrame.Angles(0, 0, math.rad(25)),
			rgb(110, 210, 80),
			false,
			Enum.Material.Neon
		)
		sprout.CastShadow = false
		local glow = Instance.new("PointLight")
		glow.Color = rgb(190, 255, 140)
		glow.Range = 16
		glow.Brightness = 2
		glow.Parent = seed
		local sp = Instance.new("ParticleEmitter")
		sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sp.Color = ColorSequence.new(rgb(220, 255, 160))
		sp.LightEmission = 1
		sp.Size = NumberSequence.new(0.5, 0)
		sp.Rate = 10
		sp.Lifetime = NumberRange.new(0.8, 1.4)
		sp.Speed = NumberRange.new(1, 3)
		sp.SpreadAngle = Vector2.new(180, 180)
		sp.Parent = seed
		seed:SetAttribute("Bob", true) -- the client makes it float + spin
		sprout:SetAttribute("Bob", true)

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SeedPrompt"
		prompt.ActionText = "Get your seed"
		prompt.ObjectText = "🌳 World Tree"
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 12
		prompt.RequiresLineOfSight = false
		prompt.Parent = base

		local signGui = Instance.new("BillboardGui")
		signGui.Name = "Label"
		signGui.Size = UDim2.fromOffset(240, 56)
		signGui.StudsOffsetWorldSpace = Vector3.new(0, 10, 0)
		signGui.MaxDistance = 160
		signGui.LightInfluence = 0
		local st = Instance.new("TextLabel")
		st.Size = UDim2.fromScale(1, 1)
		st.BackgroundTransparency = 1
		st.FontFace = Config.FONT
		st.TextScaled = true
		st.TextColor3 = Color3.new(1, 1, 1)
		st.Text = "Free Seed"
		st.Parent = signGui
		local sg = Instance.new("UIGradient")
		sg.Rotation = 90
		sg.Color = ColorSequence.new(rgb(210, 255, 170), rgb(70, 200, 80))
		sg.Parent = st
		local ss = Instance.new("UIStroke")
		ss.Thickness = 4
		ss.Color = rgb(20, 30, 20)
		ss.Parent = st
		signGui.Parent = seed
		altar.Parent = model
	end

	-- LEADERBOARD board on the trunk (-Z side)
	local boardModel = Instance.new("Model")
	boardModel.Name = "Leaderboard"
	-- hung on the trunk, above the flared base
	local by = ground + 26
	local bpos = Vector3.new(0, by, -(trunkRadius(by) + 3))
	local bcf = CFrame.lookAt(bpos, bpos + Vector3.new(0, 0, -1)) -- front faces -Z (outward)
	local board =
		block(boardModel, "Board", Vector3.new(24, 16, 1), bcf, rgb(70, 45, 28), true, Enum.Material.WoodPlanks)
	block(boardModel, "Frame", Vector3.new(26, 1.2, 1.6), bcf * CFrame.new(0, 8.6, 0), rgb(255, 200, 60), true)
	block(boardModel, "Frame", Vector3.new(26, 1.2, 1.6), bcf * CFrame.new(0, -8.6, 0), rgb(255, 200, 60), true)
	for _, side in { -1, 1 } do
		block(
			boardModel,
			"Frame",
			Vector3.new(1.2, 18.4, 1.6),
			bcf * CFrame.new(side * 12.6, 0, 0),
			rgb(255, 200, 60),
			true
		)
	end
	local sgui = Instance.new("SurfaceGui")
	sgui.Name = "BoardGui"
	sgui.Face = Enum.NormalId.Front
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sgui.PixelsPerStud = 30
	sgui.LightInfluence = 0
	sgui.Parent = board
	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0.17, 0)
	title.BackgroundTransparency = 1
	title.FontFace = Config.FONT
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = "🏆 Tallest Trees"
	title.Parent = sgui
	local tg = Instance.new("UIGradient")
	tg.Rotation = 90
	tg.Color = ColorSequence.new(rgb(255, 245, 150), rgb(255, 170, 30))
	tg.Parent = title
	local ts = Instance.new("UIStroke")
	ts.Thickness = 5
	ts.Color = rgb(30, 20, 10)
	ts.Parent = title
	local list = Instance.new("Frame")
	list.Name = "List"
	list.BackgroundTransparency = 1
	list.Position = UDim2.fromScale(0.04, 0.2)
	list.Size = UDim2.fromScale(0.92, 0.78)
	list.Parent = sgui
	local ll = Instance.new("UIListLayout")
	ll.SortOrder = Enum.SortOrder.LayoutOrder
	ll.Padding = UDim.new(0.012, 0)
	ll.Parent = list
	boardModel.Parent = model

	model:SetAttribute("Height", H)
	model.Parent = workspace.World
	local n = 0
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	return n
end

-- Adds the crown tip to the World Tree that's already in the place (no rebuild, nothing else
-- changes). Same numbers as Run(): leafBottom, span and the last tier (y 0.83, h 24).
function Build.AddCrownTip(): string
	local model = workspace.World:FindFirstChild("WorldTree")
	assert(model, "Workspace.World.WorldTree not found")
	for _, p in model.Canopy:GetChildren() do
		if p:GetAttribute("CrownTip") then
			return "already there"
		end
	end
	local H = Config.WorldTree.Height
	local leafBottom = H * 0.45 - 6
	local span = H - leafBottom - 24
	crownTip(model.Canopy, leafBottom + 0.83 * span + 24, H - 16)
	return "added"
end

return Build
