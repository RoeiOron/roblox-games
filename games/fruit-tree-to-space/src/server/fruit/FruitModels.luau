--!strict
--[[
	FruitModels — builds a real-looking fruit out of a few parts.

	Returns ONE Part (the "body"): the rest (stem, leaf, ridges...) are its children,
	welded to it. So all the fruit code (pickup prompt, attributes, falling) keeps
	treating a fruit as a single Part.

	IMPORTANT: welds only work once the fruit is inside Workspace. So:
	  • to place a NEW fruit use FruitModels.MoveTo(fruit, cframe) (moves every piece),
	  • a fruit already in Workspace moves as one piece with fruit.CFrame = ...
	  • never use fruit.Position: it moves only the body and leaves the stem behind.

	Shapes use a SpecialMesh "Sphere" on a Block part, which stretches the sphere to
	the part's size -> ellipsoids (an apple is a bit flat, a mango is long).
]]

local FruitModels = {}

-- Move a fruit and all its pieces (works before AND after it is parented to Workspace)
function FruitModels.MoveTo(body: BasePart, cf: CFrame)
	if body:IsDescendantOf(workspace) then
		body.CFrame = cf -- the welds carry the rest
		return
	end
	local old = body.CFrame
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = cf * old:ToObjectSpace(d.CFrame)
		end
	end
	body.CFrame = cf
end

local STEM = Color3.fromRGB(95, 60, 35)
local LEAF = Color3.fromRGB(80, 170, 60)

local function part(name: string, size: Vector3, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

local function ellipsoid(p: Part): Part
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

-- Attach a decoration to the body at a local offset (keeps it light: no collisions)
local function attach(body: Part, p: Part, localCF: CFrame, isFruitColored: boolean?)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = body.CFrame * localCF
	if isFruitColored then
		p:SetAttribute("FruitColored", true) -- recolored by mutations
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = body
	w.Part1 = p
	w.Parent = p
	p.Parent = body
	return p
end

local function stemAndLeaf(body: Part, s: number, topY: number)
	local stem = part("Stem", Vector3.new(0.09 * s, 0.38 * s, 0.09 * s), STEM)
	attach(body, stem, CFrame.new(0, topY + 0.14 * s, 0) * CFrame.Angles(0, 0, math.rad(-12)))
	local leaf = ellipsoid(part("Leaf", Vector3.new(0.46 * s, 0.07 * s, 0.24 * s), LEAF))
	attach(body, leaf, CFrame.new(0.2 * s, topY + 0.2 * s, 0) * CFrame.Angles(0, math.rad(20), math.rad(25)))
end

-- One builder per fruit (index = tree tier). s = overall size in studs.
local BUILDERS = {}

-- 1 Apple: a little flat, dimple on top, stem + leaf
BUILDERS[1] = function(s, color)
	local body = ellipsoid(part("Body", Vector3.new(s, s * 0.9, s), color))
	local dimple =
		ellipsoid(part("Dimple", Vector3.new(0.34 * s, 0.1 * s, 0.34 * s), color:Lerp(Color3.new(0, 0, 0), 0.35)))
	attach(body, dimple, CFrame.new(0, 0.42 * s, 0), true)
	local shine = ellipsoid(part("Shine", Vector3.new(0.18 * s, 0.26 * s, 0.1 * s), Color3.new(1, 1, 1)))
	shine.Transparency = 0.45
	attach(body, shine, CFrame.new(-0.22 * s, 0.12 * s, -0.42 * s))
	stemAndLeaf(body, s, 0.45 * s)
	return body
end

-- 2 Orange: round, small green star + leaf on top
BUILDERS[2] = function(s, color)
	local body = part("Body", Vector3.new(s, s, s), color)
	body.Shape = Enum.PartType.Ball
	local calyx = part("Calyx", Vector3.new(0.08 * s, 0.26 * s, 0.26 * s), LEAF)
	calyx.Shape = Enum.PartType.Cylinder
	attach(body, calyx, CFrame.new(0, 0.49 * s, 0) * CFrame.Angles(0, 0, math.pi / 2))
	local leaf = ellipsoid(part("Leaf", Vector3.new(0.5 * s, 0.07 * s, 0.25 * s), LEAF))
	attach(body, leaf, CFrame.new(0.22 * s, 0.52 * s, 0) * CFrame.Angles(0, math.rad(30), math.rad(20)))
	return body
end

-- 3 Mango: long, yellow with a red-orange blush and a green end
BUILDERS[3] = function(s, color)
	local body = ellipsoid(part("Body", Vector3.new(1.3 * s, 0.95 * s, 0.85 * s), color))
	local blush = ellipsoid(part("Blush", Vector3.new(0.95 * s, 0.75 * s, 0.7 * s), Color3.fromRGB(240, 105, 55)))
	attach(body, blush, CFrame.new(0.2 * s, 0.1 * s, 0.1 * s), true)
	local tipGreen = ellipsoid(part("Green", Vector3.new(0.7 * s, 0.6 * s, 0.55 * s), Color3.fromRGB(150, 190, 60)))
	attach(body, tipGreen, CFrame.new(-0.36 * s, 0.1 * s, -0.04 * s))
	local stem = part("Stem", Vector3.new(0.08 * s, 0.3 * s, 0.08 * s), STEM)
	attach(body, stem, CFrame.new(-0.55 * s, 0.48 * s, 0) * CFrame.Angles(0, 0, math.rad(25)))
	return body
end

-- 4 Cherry: two cherries hanging from a V of stems + a leaf
BUILDERS[4] = function(s, color)
	local r = 0.6 * s
	local body = part("Body", Vector3.new(r, r, r), color)
	body.Shape = Enum.PartType.Ball
	local twin = part("Twin", Vector3.new(r, r, r), color)
	twin.Shape = Enum.PartType.Ball
	attach(body, twin, CFrame.new(0.62 * s, -0.08 * s, 0.1 * s), true)
	local joint = Vector3.new(0.34 * s, 0.95 * s, 0.05 * s)
	for _, base in { Vector3.new(0, r / 2, 0), Vector3.new(0.62 * s, -0.08 * s + r / 2, 0.1 * s) } do
		local mid = (base + joint) / 2
		local len = (joint - base).Magnitude
		local stem = part("Stem", Vector3.new(0.06 * s, len, 0.06 * s), Color3.fromRGB(90, 130, 50))
		attach(body, stem, CFrame.lookAt(mid, joint) * CFrame.Angles(math.pi / 2, 0, 0))
	end
	local leaf = ellipsoid(part("Leaf", Vector3.new(0.5 * s, 0.06 * s, 0.24 * s), LEAF))
	attach(body, leaf, CFrame.new(0.58 * s, 0.98 * s, 0) * CFrame.Angles(0, 0, math.rad(-20)))
	return body
end

-- 5 Raindrop Berry: a glassy water drop
BUILDERS[5] = function(s, color)
	local body = part("Body", Vector3.new(0.9 * s, 0.9 * s, 0.9 * s), color, Enum.Material.Glass)
	body.Shape = Enum.PartType.Ball
	body.Transparency = 0.15
	local mid = part("Mid", Vector3.new(0.6 * s, 0.6 * s, 0.6 * s), color, Enum.Material.Glass)
	mid.Shape = Enum.PartType.Ball
	mid.Transparency = 0.15
	attach(body, mid, CFrame.new(0, 0.36 * s, 0), true)
	local tip = part("Tip", Vector3.new(0.32 * s, 0.32 * s, 0.32 * s), color, Enum.Material.Glass)
	tip.Shape = Enum.PartType.Ball
	tip.Transparency = 0.15
	attach(body, tip, CFrame.new(0, 0.66 * s, 0), true)
	local core =
		part("Core", Vector3.new(0.35 * s, 0.35 * s, 0.35 * s), Color3.fromRGB(230, 250, 255), Enum.Material.Neon)
	core.Shape = Enum.PartType.Ball
	attach(body, core, CFrame.new(0, 0.05 * s, 0))
	return body
end

-- 6 Candy Puff: a fluffy cotton-candy cloud on a little stick
BUILDERS[6] = function(s, color)
	local body = part("Body", Vector3.new(0.75 * s, 0.75 * s, 0.75 * s), color)
	body.Shape = Enum.PartType.Ball
	local puffs = {
		{ Vector3.new(0.35, 0.1, 0), 0.55 },
		{ Vector3.new(-0.33, 0.08, 0.1), 0.55 },
		{ Vector3.new(0, 0.3, -0.2), 0.5 },
		{ Vector3.new(0.05, 0.05, 0.35), 0.5 },
	}
	for i, pf in puffs do
		local c = i % 2 == 0 and Color3.fromRGB(255, 250, 255) or color
		local puff = part("Puff", Vector3.new(pf[2] * s, pf[2] * s, pf[2] * s), c)
		puff.Shape = Enum.PartType.Ball
		attach(body, puff, CFrame.new(pf[1] * s), i % 2 ~= 0)
	end
	local stick = part("Stick", Vector3.new(0.08 * s, 0.6 * s, 0.08 * s), Color3.fromRGB(245, 240, 230))
	attach(body, stick, CFrame.new(0, -0.55 * s, 0))
	return body
end

-- 7 Gem: a faceted crystal (rotated cubes) with a glowing core
BUILDERS[7] = function(s, color)
	local body = part("Body", Vector3.new(0.7 * s, 0.7 * s, 0.7 * s), color, Enum.Material.Glass)
	body.Transparency = 0.1
	local facet = part("Facet", Vector3.new(0.62 * s, 0.62 * s, 0.62 * s), color, Enum.Material.Glass)
	facet.Transparency = 0.1
	attach(body, facet, CFrame.Angles(math.rad(45), math.rad(35), 0), true)
	local tip = part("Tip", Vector3.new(0.4 * s, 0.4 * s, 0.4 * s), color, Enum.Material.Glass)
	attach(body, tip, CFrame.new(0, 0.42 * s, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), true)
	local core = part("Core", Vector3.new(0.3 * s, 0.3 * s, 0.3 * s), Color3.new(1, 1, 1), Enum.Material.Neon)
	attach(body, core, CFrame.new())
	FruitModels.MoveTo(body, CFrame.Angles(0, 0, math.rad(45))) -- stands on a corner
	return body
end

-- 8 Moon Rock: a lumpy grey rock with craters
BUILDERS[8] = function(s, color)
	local body = part("Body", Vector3.new(0.8 * s, 0.8 * s, 0.8 * s), color, Enum.Material.Slate)
	body.Shape = Enum.PartType.Ball
	for _, lump in
		{
			{ Vector3.new(0.3, 0.12, 0.05), 0.55 },
			{ Vector3.new(-0.2, -0.1, 0.25), 0.5 },
			{ Vector3.new(0.05, 0.25, -0.2), 0.45 },
		}
	do
		local p = part("Lump", Vector3.new(lump[2] * s, lump[2] * s, lump[2] * s), color, Enum.Material.Slate)
		p.Shape = Enum.PartType.Ball
		attach(body, p, CFrame.new(lump[1] * s), true)
	end
	for _, c in { Vector3.new(0, 0.38, 0.1), Vector3.new(0.3, 0.1, -0.28), Vector3.new(-0.36, 0.05, -0.05) } do
		local crater = part("Crater", Vector3.new(0.06 * s, 0.2 * s, 0.2 * s), color:Lerp(Color3.new(0, 0, 0), 0.4))
		crater.Shape = Enum.PartType.Cylinder
		local n = c.Unit
		attach(body, crater, CFrame.lookAt(c * s, c * s + n) * CFrame.Angles(0, math.pi / 2, 0))
	end
	return body
end

-- 9 Star Fruit: 5 ridges around a core -> a star when seen from the end
BUILDERS[9] = function(s, color)
	local body = part("Body", Vector3.new(1.1 * s, 0.34 * s, 0.34 * s), color)
	body.Shape = Enum.PartType.Cylinder -- long axis = X
	for k = 0, 4 do
		local a = k / 5 * math.pi * 2
		local ridge = ellipsoid(part("Ridge", Vector3.new(1.15 * s, 0.5 * s, 0.14 * s), color))
		attach(body, ridge, CFrame.Angles(a, 0, 0) * CFrame.new(0, 0.2 * s, 0), true)
	end
	local stem = part("Stem", Vector3.new(0.2 * s, 0.07 * s, 0.07 * s), STEM)
	attach(body, stem, CFrame.new(-0.62 * s, 0, 0))
	FruitModels.MoveTo(body, CFrame.Angles(0, 0, math.rad(20)))
	return body
end

-- 10 Mini Planet: a planet with a glowing ring and a tiny moon
BUILDERS[10] = function(s, color)
	local body = part("Body", Vector3.new(0.85 * s, 0.85 * s, 0.85 * s), color)
	body.Shape = Enum.PartType.Ball
	local band =
		ellipsoid(part("Band", Vector3.new(0.87 * s, 0.2 * s, 0.87 * s), color:Lerp(Color3.new(1, 1, 1), 0.35)))
	attach(body, band, CFrame.new(0, 0.12 * s, 0), true)
	local ring =
		part("Ring", Vector3.new(0.05 * s, 1.5 * s, 1.5 * s), Color3.fromRGB(200, 170, 255), Enum.Material.Neon)
	ring.Shape = Enum.PartType.Cylinder
	ring.Transparency = 0.3
	attach(body, ring, CFrame.Angles(0, 0, math.rad(90 - 20)))
	local moon = part("Moon", Vector3.new(0.22 * s, 0.22 * s, 0.22 * s), Color3.fromRGB(230, 230, 240))
	moon.Shape = Enum.PartType.Ball
	attach(body, moon, CFrame.new(0.75 * s, 0.35 * s, 0))
	return body
end

--[[
	Make a fruit (positioned at the origin; place it with FruitModels.MoveTo).
	  tier     : which tree (1..10) -> shape
	  def      : Config.Trees[tier]   (Fruit name, FruitColor)
	  mutation : nil or a Config.Mutations entry (Golden / Rainbow)
	  size     : studs
]]
function FruitModels.Make(tier: number, def, mutation, size: number): Part
	local color = mutation and mutation.Color or def.FruitColor
	local builder = BUILDERS[tier] or BUILDERS[1]
	local body = builder(size, color)
	body.Name = (mutation and (mutation.Name .. " ") or "") .. def.Fruit
	if mutation then
		-- glowing mutation: body + fruit-colored parts turn neon in the mutation color
		body.Material = Enum.Material.Neon
		body.Color = mutation.Color
		for _, d in body:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("FruitColored") then
				d.Material = Enum.Material.Neon
				d.Color = mutation.Color
			end
		end
		local light = Instance.new("PointLight")
		light.Color = mutation.Color
		light.Range = 10
		light.Parent = body
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = mutation.Color
		sparkles.Parent = body
	end
	return body
end

return FruitModels
