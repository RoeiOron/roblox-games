--!strict
-- Builds the empty plates around the map. The plates system gives them owners.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlateSettings = require(Shared.settings.Plates)
local WorldSettings = require(Shared.settings.World)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local PlateBuilder = {}
local rgb = Color3.fromRGB
local part, disk, sign = Parts.part, Parts.disk, Parts.sign

local function buildPlate(i: number, root: Folder, plates: Folder)
	local R = PlateSettings.RADIUS
	local angle = (i - 1) / WorldSettings.PLATE_COUNT * math.pi * 2 + math.pi / 8 -- the offset keeps plates from hiding behind griddles
	local pos = Vector3.new(
		math.cos(angle) * WorldSettings.PLATE_RING_RADIUS,
		0.5,
		math.sin(angle) * WorldSettings.PLATE_RING_RADIUS
	)
	local outward = Vector3.new(pos.X, 0, pos.Z).Unit
	disk("Mat" .. i, R + 7, 0.3, Vector3.new(pos.X, 0.15, pos.Z), rgb(255, 240, 215), Enum.Material.SmoothPlastic, root)

	local plate = disk("Plate" .. i, R, 1, pos, rgb(250, 250, 252), Enum.Material.SmoothPlastic, plates)
	plate:SetAttribute("Owner", 0)
	plate:SetAttribute("LockedUntil", 0)
	disk("Rim", R + 0.8, 0.6, pos - Vector3.new(0, 0.25, 0), rgb(200, 205, 215), Enum.Material.SmoothPlastic, plate)
	sign(plate, "FREE PLATE", 8, Vector2.new(240, 70), 60, outward * (R + 4))
	local slots = Instance.new("Folder")
	slots.Name = "Slots"
	slots.Parent = plate

	-- The lock pad faces the middle of the map.
	local pad = pos - outward * (R + 3.8)
	disk("LockRing", 2.9, 0.35, Vector3.new(pad.X, 0.45, pad.Z), rgb(60, 55, 60), Enum.Material.SmoothPlastic, plate)
	local button = disk(
		"LockButton",
		2.3,
		0.4,
		Vector3.new(pad.X, 0.65, pad.Z),
		rgb(230, 50, 50),
		Enum.Material.SmoothPlastic,
		plate
	)
	sign(button, "STEP TO LOCK", 3.2, Vector2.new(170, 40), 100)

	-- The dome only shows while the plate is locked.
	local size = R * 2 + 4
	part({
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		Position = Vector3.new(pos.X, 1, pos.Z),
		Color = rgb(120, 200, 255),
		Material = Enum.Material.ForceField,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Parent = plate,
	})
end

function PlateBuilder.build(root: Folder, plates: Folder)
	for i = 1, WorldSettings.PLATE_COUNT do
		buildPlate(i, root, plates)
	end
end

return PlateBuilder
