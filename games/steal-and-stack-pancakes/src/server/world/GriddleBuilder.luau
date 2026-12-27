--!strict
-- Builds the seven griddles, each on its own platform.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PancakeSettings = require(Shared.settings.Pancakes)
local WorldSettings = require(Shared.settings.World)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local GriddleBuilder = {}
local rgb = Color3.fromRGB
local part, disk, sign = Parts.part, Parts.disk, Parts.sign
local sparkles = Parts.sparkles

local function heatHaze(parent: BasePart, radius: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(255, 200, 140), rgb(255, 255, 255))
	e.LightEmission = 0.3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(2, 3.5)
	e.Rate = radius * 0.6
	e.Speed = NumberRange.new(1.5, 3)
	e.Acceleration = Vector3.new(0, 1, 0)
	e.Parent = parent
end

-- What each platform is made of. The first griddle stands on the ground and has none.
local PLATFORMS: { [string]: (Model, Vector3, number, number) -> () } = {}

function PLATFORMS.Butter(zone, center, top, r)
	part({
		Name = "Platform",
		Size = Vector3.new(r * 2 + 8, 7, r * 2 + 8),
		Position = Vector3.new(center.X, top - 3.5, center.Z),
		Color = rgb(252, 218, 100),
		Material = Enum.Material.SmoothPlastic,
		Parent = zone,
	})
end

function PLATFORMS.Syrup(zone, center, top, r)
	disk(
		"Platform",
		r + 4,
		2.5,
		Vector3.new(center.X, top - 1.25, center.Z),
		rgb(110, 55, 20),
		Enum.Material.SmoothPlastic,
		zone
	)
	for k = 1, 10 do
		local a = k / 10 * math.pi * 2
		local len = 4 + (k % 3) * 3
		part({
			Name = "Drip",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(len, 1.2, 1.2),
			CFrame = CFrame.new(
				center.X + math.cos(a) * (r + 3.5),
				top - 2 - len / 2,
				center.Z + math.sin(a) * (r + 3.5)
			) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(120, 60, 22),
			Material = Enum.Material.Glass,
			CanCollide = false,
			Parent = zone,
		})
	end
end

function PLATFORMS.Honey(zone, center, top, r)
	local plat = disk(
		"Platform",
		r + 4,
		2.5,
		Vector3.new(center.X, top - 1.25, center.Z),
		rgb(255, 184, 48),
		Enum.Material.Metal,
		zone
	)
	sparkles(plat, rgb(255, 230, 150), 6)
end

function PLATFORMS.Cloud(zone, center, top, r)
	disk(
		"Platform",
		r + 4,
		1.5,
		Vector3.new(center.X, top - 0.75, center.Z),
		rgb(245, 247, 255),
		Enum.Material.SmoothPlastic,
		zone
	)
	for k = 1, 7 do
		local a = k / 7 * math.pi * 2
		local s = 9 + (k % 2) * 4
		part({
			Name = "Puff",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(s, s, s),
			Position = Vector3.new(center.X + math.cos(a) * (r - 1), top - 4, center.Z + math.sin(a) * (r - 1)),
			Color = rgb(250, 252, 255),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = zone,
		})
	end
end

function PLATFORMS.Choco(zone, center, top, r)
	local plat = disk(
		"Platform",
		r + 4,
		3,
		Vector3.new(center.X, top - 1.5, center.Z),
		rgb(62, 34, 20),
		Enum.Material.SmoothPlastic,
		zone
	)
	for k = 1, 12 do
		local a = k / 12 * math.pi * 2
		local len = 5 + (k % 4) * 3
		part({
			Name = "Drip",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(len, 1.4, 1.4),
			CFrame = CFrame.new(
				center.X + math.cos(a) * (r + 3.5),
				top - 2.5 - len / 2,
				center.Z + math.sin(a) * (r + 3.5)
			) * CFrame.Angles(0, 0, math.rad(90)),
			Color = rgb(80, 45, 25),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = zone,
		})
	end
	sparkles(plat, rgb(180, 120, 80), 3)
end

function PLATFORMS.Galaxy(zone, center, top, r)
	local plat = disk(
		"Platform",
		r + 4,
		2,
		Vector3.new(center.X, top - 1, center.Z),
		rgb(40, 20, 70),
		Enum.Material.SmoothPlastic,
		zone
	)
	disk(
		"GalaxyRing",
		r + 5.5,
		0.4,
		Vector3.new(center.X, top - 1.2, center.Z),
		rgb(160, 90, 255),
		Enum.Material.Neon,
		zone
	)
	sparkles(plat, rgb(200, 160, 255), 14)
	local light = Instance.new("PointLight")
	light.Color = rgb(160, 90, 255)
	light.Range = 30
	light.Brightness = 2
	light.Parent = plat
end

-- A pillar of giant pancakes with syrup running down it.
local function buildPillar(zone: Model, center: Vector3, height: number, r: number)
	local pillarRadius = math.min(6, r * 0.45)
	local y, k = 0, 0
	while y < height - 4 do
		local thickness = 2.2
		local color = if k % 2 == 0 then rgb(214, 160, 84) else rgb(236, 190, 110)
		disk(
			"Support",
			pillarRadius + (k % 3) * 0.3,
			thickness,
			Vector3.new(center.X, y + thickness / 2, center.Z),
			color,
			Enum.Material.SmoothPlastic,
			zone
		)
		y += thickness
		k += 1
	end
	part({
		Name = "Drizzle",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(y, 1, 1),
		CFrame = CFrame.new(center.X + pillarRadius - 0.3, y / 2, center.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = rgb(120, 60, 22),
		Material = Enum.Material.Glass,
		CanCollide = false,
		Parent = zone,
	})
end

local function signText(tier: any): string
	local title = ("%s  x%d\n"):format(tier.name:upper(), tier.value)
	if tier.needRebirth > 0 then
		return title .. ("rebirth %d  +  stack %d"):format(tier.needRebirth, tier.needStack)
	elseif tier.needStack > 0 then
		return title .. ("stack %d+ to jump up"):format(tier.needStack)
	end
	return title .. "walk over to grab"
end

local function buildGriddle(i: number, tier: any, zonesFolder: Folder)
	local center = WorldSettings.GRIDDLE_CENTERS[i]
	local top, r = tier.height, tier.radius
	local zone = Instance.new("Model")
	zone.Name = "Zone" .. i
	local buildPlatform = PLATFORMS[tier.name]
	if buildPlatform then
		buildPlatform(zone, center, top, r)
		buildPillar(zone, center, top, r)
	end
	local griddle =
		disk("Griddle", r, 0.5, Vector3.new(center.X, top + 0.25, center.Z), rgb(48, 46, 50), Enum.Material.Metal, zone)
	disk(
		"HotRing",
		r + 0.6,
		0.3,
		Vector3.new(center.X, top + 0.08, center.Z),
		rgb(255, 120, 30),
		Enum.Material.Neon,
		zone
	)
	heatHaze(griddle, r)
	sign(griddle, signText(tier), 8, Vector2.new(240, 64), 160)
	-- Other systems find a griddle through these.
	zone:SetAttribute("Radius", r)
	zone:SetAttribute("SpawnY", top + 0.5)
	zone:SetAttribute("CenterX", center.X)
	zone:SetAttribute("CenterZ", center.Z)
	zone.PrimaryPart = griddle
	zone.Parent = zonesFolder
end

function GriddleBuilder.build(zonesFolder: Folder)
	for i, tier in ipairs(PancakeSettings.Tiers) do
		buildGriddle(i, tier, zonesFolder)
	end
end

return GriddleBuilder
