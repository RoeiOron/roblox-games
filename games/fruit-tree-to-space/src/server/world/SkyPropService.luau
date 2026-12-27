--!strict
--[[
	SkyPropService — the "background stuff" around each tree (birds, planes, balloons,
	clouds, UFOs, rockets, planets, stars...).

	WHY PROCEDURAL?
	Before, every tree template had ~5 hand-placed props that were repeated with the trunk.
	Now we generate them by code:
	  * the number of props grows with the tree height (one "slot" every SPACING studs),
	  * the kind of prop depends on the altitude (birds low, UFOs mid, planets in space),
	  * each tree adds its own "flavor" props (petals for Cherry Blossom, crystals...),
	  * random size, color, distance from the trunk and a gentle animation.

	DETERMINISTIC RANDOMNESS (like a seeded PRNG in C: srand(seed))
	Slot i always uses Random.new(seed(tier, i)). So when the tree grows, slots 0..n
	produce EXACTLY the same props as before and only the new slots at the top are new.
	Together with animation driven by server time, a rebuild is invisible to players.

	ANIMATION (client-side, see client/effects/Sky)
	Every prop model (library: ServerStorage.SkyProps) has an invisible anchored "Root"
	part; all other parts are unanchored + welded to it. The client only moves Root
	(1 CFrame write per prop per frame) and the welds carry the rest. The server never
	moves props, so no network traffic is spent on animation.
	Root attributes: Anim ("Bob" | "Spin" | "Tumble" | "Orbit"), BaseCF, Center, Amp,
	Period, Phase, AngSpeed. Root is tagged "SkyProp" (CollectionService).
]]

local CollectionService = game:GetService("CollectionService")
local ServerStorage = game:GetService("ServerStorage")

local SkyPropService = {}

local library = ServerStorage:WaitForChild("SkyProps")

local SPACING = 17 -- one main prop every 17 studs of height
local START_Y = 26 -- first prop this high above the ground (above the stalls + elevator)
local MIN_FLAVOR_Y = 26 -- flavor props too: lower ones floated into the stalls
local EXTRA_ABOVE = 60 -- props continue a bit above the tree top
local TAU = math.pi * 2
local GOLDEN_ANGLE = 2.39996 -- spreads props evenly around the tree (sunflower pattern)

-- Which props live at which altitude (studs above the ground). Numbers = weights.
local BANDS = {
	{ maxY = 500, kinds = { Bird = 4, Cloud = 3, HotAirBalloon = 3, LegoPlane = 2 } },
	{ maxY = 1000, kinds = { Bird = 1, Cloud = 4, HotAirBalloon = 3, LegoPlane = 3, UFO = 1 } },
	{ maxY = 1690, kinds = { Cloud = 3, HotAirBalloon = 1, LegoPlane = 2, UFO = 3, Star = 2, Rocket = 1 } },
	{
		maxY = math.huge,
		kinds = { Planet = 2, RingPlanet = 1, Rocket = 2, Astronaut = 2, UFO = 2, Star = 3, BigStar = 1, Alien = 1 },
	},
}

-- Extra props that belong to a specific tree (keyed by template name)
local FLAVOR = {
	CherryBlossomTree = { FloatingPetal = 3, Lantern = 1 },
	CottonCandyTree = { Cloud = 1 },
	CrystalTree = { FloatingCrystal = 1 },
	MoonTree = { Star = 1 },
	StarTree = { BigStar = 1, Star = 2 },
	GalaxyTree = { Star = 2, RingPlanet = 1 },
}
local FLAVOR_CHANCE = 0.6

-- Per-kind look & motion
local KINDS = {
	Bird = { scale = { 0.8, 1.5 }, anim = "Orbit", speed = { 9, 15 }, palette = "bright" },
	Cloud = { scale = { 1.0, 2.6 }, anim = "Bob", palette = "cloud", period = { 8, 14 } },
	HotAirBalloon = { scale = { 0.8, 1.8 }, anim = "Bob", palette = "bright" },
	LegoPlane = { scale = { 0.8, 1.4 }, anim = "Orbit", speed = { 15, 24 }, palette = "bright" },
	UFO = { scale = { 0.8, 1.5 }, anim = "Orbit", speed = { 6, 12 }, palette = "bright" },
	Planet = { scale = { 0.6, 1.8 }, anim = "Spin", palette = "planet" },
	RingPlanet = { scale = { 0.5, 1.1 }, anim = "Spin", palette = "planet" },
	Rocket = { scale = { 0.8, 1.5 }, anim = "Bob", palette = "bright" },
	Astronaut = { scale = { 0.7, 1.3 }, anim = "Tumble" },
	Star = { scale = { 1.6, 4.0 }, anim = "Spin", palette = "star" },
	BigStar = { scale = { 0.5, 1.1 }, anim = "Spin", palette = "star" },
	Alien = { scale = { 0.8, 1.3 }, anim = "Bob" },
	FloatingPetal = { scale = { 2.0, 4.0 }, anim = "Tumble", close = true },
	Lantern = { scale = { 0.9, 1.6 }, anim = "Bob", palette = "lantern", close = true },
	FloatingCrystal = { scale = { 0.8, 2.0 }, anim = "Spin", palette = "crystal", close = true },
}

local PALETTES = {
	bright = {
		Color3.fromRGB(220, 60, 60),
		Color3.fromRGB(60, 120, 220),
		Color3.fromRGB(250, 200, 50),
		Color3.fromRGB(80, 190, 90),
		Color3.fromRGB(245, 140, 40),
		Color3.fromRGB(160, 90, 210),
		Color3.fromRGB(240, 120, 180),
		Color3.fromRGB(40, 190, 190),
		Color3.fromRGB(245, 245, 245),
	},
	cloud = {
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 255, 255),
		Color3.fromRGB(255, 225, 240),
		Color3.fromRGB(220, 235, 255),
		Color3.fromRGB(255, 245, 220),
	},
	planet = {
		Color3.fromRGB(230, 110, 70),
		Color3.fromRGB(90, 140, 230),
		Color3.fromRGB(120, 200, 140),
		Color3.fromRGB(200, 150, 230),
		Color3.fromRGB(240, 200, 110),
		Color3.fromRGB(100, 210, 220),
	},
	star = {
		Color3.fromRGB(255, 230, 90),
		Color3.fromRGB(255, 255, 220),
		Color3.fromRGB(255, 160, 210),
		Color3.fromRGB(150, 230, 255),
		Color3.fromRGB(255, 190, 90),
	},
	lantern = { Color3.fromRGB(230, 60, 50), Color3.fromRGB(250, 150, 40), Color3.fromRGB(250, 210, 70) },
	crystal = {
		Color3.fromRGB(120, 220, 255),
		Color3.fromRGB(200, 140, 255),
		Color3.fromRGB(255, 150, 220),
		Color3.fromRGB(140, 255, 200),
	},
}

local function weightedPick(rng: Random, weights: { [string]: number }): string
	-- iterate in a fixed (sorted) order so the same seed always gives the same kind
	local names = {}
	local total = 0
	for name, w in weights do
		table.insert(names, name)
		total += w
	end
	table.sort(names)
	local r = rng:NextNumber() * total
	for _, name in names do
		r -= weights[name]
		if r <= 0 then
			return name
		end
	end
	return names[#names]
end

local function kindsAt(y: number)
	for _, band in BANDS do
		if y < band.maxY then
			return band.kinds
		end
	end
	return BANDS[#BANDS].kinds
end

-- Replace the model's main color (the color covering the most volume) with a new one
local function recolor(model: Model, color: Color3)
	local volumeByColor = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" then
			local key = p.Color:ToHex()
			volumeByColor[key] = (volumeByColor[key] or 0) + p.Size.X * p.Size.Y * p.Size.Z
		end
	end
	local mainKey, best = nil, -1
	for key, v in volumeByColor do
		if v > best then
			mainKey, best = key, v
		end
	end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Root" and p.Color:ToHex() == mainKey then
			p.Color = color
		end
	end
end

local function range(rng: Random, r: { number }?, default: { number }): number
	local t = r or default
	return rng:NextNumber(t[1], t[2])
end

-- Create one prop. center = trunk axis at ground level (world).
local function makeProp(parent: Instance, kind: string, rng: Random, center: Vector3, y: number, angle: number)
	local proto = library:FindFirstChild(kind)
	if not proto then
		return
	end
	local info = KINDS[kind]
	local model = proto:Clone()

	-- size: random, and a bit bigger higher up (far away things must stay visible)
	local scale = range(rng, info.scale, { 1, 1 }) * (1.15 + math.min(y / 1500, 0.9))
	model:ScaleTo(scale)

	if info.palette then
		local palette = PALETTES[info.palette]
		recolor(model, palette[rng:NextInteger(1, #palette)])
	end

	-- distance from the trunk: further out the higher we are
	local radius
	if info.close then
		radius = rng:NextNumber(24, 42)
	else
		radius = 40 + rng:NextNumber(0, 34) + math.min(y * 0.025, 45)
	end
	local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local pos = center + outward * radius + Vector3.new(0, y, 0)

	local baseCF
	local angSpeed = 0
	if info.anim == "Orbit" then
		-- fly around the tree: face along the direction of motion.
		-- Rotating about +Y by a positive angle moves a point along (Y x outward).
		local dir = Vector3.yAxis:Cross(outward)
		baseCF = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, math.pi / 2, 0) -- model's +X = forward
		angSpeed = range(rng, info.speed, { 10, 15 }) / radius -- linear speed -> rad/s
	else
		baseCF = CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, TAU), 0)
		if info.anim == "Spin" or info.anim == "Tumble" then
			angSpeed = rng:NextNumber(0.15, 0.5) * (rng:NextNumber() < 0.5 and -1 or 1)
		end
	end
	model:PivotTo(baseCF)

	local root = model.PrimaryPart
	root:SetAttribute("Anim", info.anim)
	root:SetAttribute("BaseCF", baseCF)
	root:SetAttribute("Center", center)
	root:SetAttribute("Amp", rng:NextNumber(0.8, 2.5))
	root:SetAttribute("Period", range(rng, info.period, { 3.5, 7 }))
	root:SetAttribute("Phase", rng:NextNumber(0, TAU))
	root:SetAttribute("AngSpeed", angSpeed)
	CollectionService:AddTag(root, "SkyProp")
	model.Parent = parent
end

--[[
	Generate the props for a tree.
	  parent   : where to put them (a Folder inside the tree model)
	  treeKey  : template name (for flavor props), tier: seed
	  height   : visible tree height (studs)
	  center   : world position of the trunk axis at ground level
]]
function SkyPropService.Generate(parent: Instance, treeKey: string, tier: number, height: number, center: Vector3)
	-- slot i -> height: every SPACING studs low down, sparser (x1.7) above 600 studs
	local function slotY(i: number): number
		local y = START_Y + i * SPACING
		return y <= 600 and y or 600 + (y - 600) * 1.7
	end
	local flavor = FLAVOR[treeKey]
	local i = 0
	while slotY(i) <= height + EXTRA_ABOVE do
		local rng = Random.new(tier * 100003 + i * 7919 + 17)
		local y = slotY(i) + rng:NextNumber(-3, 3)
		local angle = i * GOLDEN_ANGLE + rng:NextNumber(-0.4, 0.4)
		makeProp(parent, weightedPick(rng, kindsAt(y)), rng, center, y, angle)
		if flavor and rng:NextNumber() < FLAVOR_CHANCE and y < height + 10 then
			local fy = y + rng:NextNumber(-5, 5)
			makeProp(
				parent,
				weightedPick(rng, flavor),
				rng,
				center,
				math.max(fy, MIN_FLAVOR_Y),
				angle + math.pi + rng:NextNumber(-1, 1)
			)
		end
		i += 1
	end
end

return SkyPropService
