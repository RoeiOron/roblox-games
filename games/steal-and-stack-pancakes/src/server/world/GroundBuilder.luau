--!strict
-- The ground: one enormous pancake on a plate, with fruit made of toy bricks.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)
local PancakeSettings = require(Shared.settings.Pancakes)
local WorldSettings = require(Shared.settings.World)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local GroundBuilder = {}
local rgb = Color3.fromRGB
local part, disk = Parts.part, Parts.disk

local function buildPancake(root: Folder)
	local R = WorldSettings.GROUND_RADIUS
	local ground = disk("Pancake", R, 6, Vector3.new(0, -3, 0), rgb(184, 116, 48), Enum.Material.SmoothPlastic, root)
	local studs = Instance.new("Texture")
	studs.Name = "Studs"
	studs.Texture = "rbxassetid://" .. WorldSettings.STUD_TEXTURE
	studs.Face = Enum.NormalId.Right
	studs.StudsPerTileU = WorldSettings.STUD_TILE
	studs.StudsPerTileV = WorldSettings.STUD_TILE
	studs.Parent = ground
	disk("PancakeEdge", R + 1.5, 4, Vector3.new(0, -4, 0), rgb(150, 95, 40), Enum.Material.SmoothPlastic, root)
	disk("Plate", R + 22, 3, Vector3.new(0, -8, 0), rgb(245, 245, 248), Enum.Material.SmoothPlastic, root)
	disk("PlateRim", R + 24, 2.2, Vector3.new(0, -7, 0), rgb(90, 160, 220), Enum.Material.SmoothPlastic, root)
	disk("PlateBottom", R - 30, 6, Vector3.new(0, -12, 0), rgb(225, 225, 230), Enum.Material.SmoothPlastic, root)
	part({
		Name = "ButterPat",
		Size = Vector3.new(10, 3, 10),
		CFrame = CFrame.new(28, 1.5, 6) * CFrame.Angles(0, math.rad(20), 0),
		Color = rgb(252, 218, 100),
		Material = Enum.Material.SmoothPlastic,
		Parent = root,
	})
	disk("SyrupPool", 9, 0.3, Vector3.new(-30, 0.15, 8), rgb(120, 60, 20), Enum.Material.Glass, root)
end

-- A random spot that is not on a griddle, the belt or a player's plate.
local function spot(rng: Random, minD: number, maxD: number): (number, number)
	maxD = math.min(maxD, WorldSettings.PLATE_RING_RADIUS - 28)
	for _ = 1, 20 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(minD, maxD)
		local x, z = math.cos(a) * d, math.sin(a) * d
		local clear = true
		for i, c in ipairs(WorldSettings.GRIDDLE_CENTERS) do
			if (Vector3.new(x, 0, z) - Vector3.new(c.X, 0, c.Z)).Magnitude < PancakeSettings.Tiers[i].radius + 8 then
				clear = false
			end
		end
		if math.abs(d - ConveyorSettings.RADIUS) < ConveyorSettings.WIDTH / 2 + 4 then
			clear = false
		end
		if clear then
			return x, z
		end
	end
	return WorldSettings.GROUND_RADIUS - 20, 0
end

-- A brick with studs on top.
local function brick(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): BasePart
	local b = part({
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = parent,
	})
	local nx, nz = math.max(1, math.floor(size.X / 1.2)), math.max(1, math.floor(size.Z / 1.2))
	for ix = 1, nx do
		for iz = 1, nz do
			local ox = (ix - (nx + 1) / 2) * (size.X / nx)
			local oz = (iz - (nz + 1) / 2) * (size.Z / nz)
			part({
				Name = "Stud",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.3, 0.7, 0.7),
				CFrame = cf * CFrame.new(ox, size.Y / 2 + 0.15, oz) * CFrame.Angles(0, 0, math.rad(90)),
				Color = color,
				Material = Enum.Material.SmoothPlastic,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Parent = parent,
			})
		end
	end
	return b
end

local function scatterFruit(root: Folder)
	local R = WorldSettings.GROUND_RADIUS
	local rng = Random.new(7) -- fixed seed: every server gets the same map
	for _ = 1, 30 do -- blueberries: 2x2 bricks
		local x, z = spot(rng, 40, R - 15)
		local s = rng:NextNumber(1.8, 2.6)
		brick(
			"Blueberry",
			Vector3.new(s, s * 0.8, s),
			CFrame.new(x, s * 0.4, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
			rgb(70, 80, 160),
			root
		)
	end
	for _ = 1, 10 do -- strawberries: a wide red brick, a narrower one on top, a green leaf plate
		local x, z = spot(rng, 45, R - 20)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		brick("Strawberry", Vector3.new(3.6, 1.6, 3.6), cf * CFrame.new(0, 0.8, 0), rgb(225, 50, 60), root)
		brick("Strawberry", Vector3.new(2.4, 1.6, 2.4), cf * CFrame.new(0, 2.4, 0), rgb(235, 60, 70), root)
		brick("Leaf", Vector3.new(3.2, 0.5, 1.2), cf * CFrame.new(0, 3.45, 0), rgb(90, 170, 80), root)
		brick("Leaf", Vector3.new(1.2, 0.5, 3.2), cf * CFrame.new(0, 3.45, 0), rgb(90, 170, 80), root)
	end
	for _ = 1, 10 do -- raspberries: a 2x2 cluster of little pink bricks, two layers
		local x, z = spot(rng, 45, R - 20)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		for ix = -1, 1, 2 do
			for iz = -1, 1, 2 do
				brick(
					"Raspberry",
					Vector3.new(1.2, 1, 1.2),
					cf * CFrame.new(ix * 0.65, 0.5, iz * 0.65),
					rgb(215, 50, 110),
					root
				)
			end
		end
		brick("Raspberry", Vector3.new(1.3, 1, 1.3), cf * CFrame.new(0, 1.5, 0), rgb(230, 70, 130), root)
	end
	for _ = 1, 10 do -- cherries: two red bricks joined by a brown stem brick, one leaf
		local x, z = spot(rng, 45, R - 20)
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, rng:NextNumber(0, 3), 0)
		brick("Cherry", Vector3.new(2.2, 2, 2.2), cf * CFrame.new(-1.6, 1, 0), rgb(200, 20, 40), root)
		brick("Cherry", Vector3.new(2.2, 2, 2.2), cf * CFrame.new(1.6, 1, 0.4), rgb(210, 30, 50), root)
		part({
			Name = "Stem",
			Size = Vector3.new(0.5, 3.4, 0.5),
			CFrame = cf * CFrame.new(-1.2, 3.4, 0) * CFrame.Angles(0, 0, math.rad(-25)),
			Color = rgb(110, 70, 30),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = root,
		})
		part({
			Name = "Stem",
			Size = Vector3.new(0.5, 3.4, 0.5),
			CFrame = cf * CFrame.new(1.2, 3.4, 0.2) * CFrame.Angles(0, 0, math.rad(25)),
			Color = rgb(110, 70, 30),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = root,
		})
		brick("Leaf", Vector3.new(2.4, 0.5, 1.2), cf * CFrame.new(0.3, 5.1, 0.1), rgb(90, 170, 80), root)
	end
	for _ = 1, 8 do
		local x, z = spot(rng, 50, R - 30)
		disk(
			"SyrupPool",
			rng:NextNumber(5, 12),
			0.25,
			Vector3.new(x, 0.12, z),
			rgb(120, 60, 20),
			Enum.Material.Glass,
			root
		)
	end
end

local function buildCutlery(root: Folder)
	local fork = part({
		Name = "Fork",
		Size = Vector3.new(3, 1.2, 46),
		CFrame = CFrame.new(-40, -5.9, 120) * CFrame.Angles(0, math.rad(15), 0),
		Color = rgb(210, 215, 225),
		Material = Enum.Material.Metal,
		Parent = root,
	})
	for i = -1, 1 do
		part({
			Name = "ForkTine",
			Size = Vector3.new(0.7, 1.2, 14),
			CFrame = fork.CFrame * CFrame.new(i * 1.1, 0, -29),
			Color = rgb(210, 215, 225),
			Material = Enum.Material.Metal,
			Parent = root,
		})
	end
	part({
		Name = "Knife",
		Size = Vector3.new(4, 1, 48),
		CFrame = CFrame.new(48, -5.9, 118) * CFrame.Angles(0, math.rad(-12), 0),
		Color = rgb(210, 215, 225),
		Material = Enum.Material.Metal,
		Parent = root,
	})
end

function GroundBuilder.build(root: Folder)
	buildPancake(root)
	scatterFruit(root)
	buildCutlery(root)
end

return GroundBuilder
