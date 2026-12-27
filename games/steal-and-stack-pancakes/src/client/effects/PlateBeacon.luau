--!strict
-- A tall beam and a label over your own plate, so you can always find the way home.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)

local Client = script.Parent.Parent
local PlateFinder = require(Client.world.PlateFinder)

local PlateBeacon = {}

-- In workspace and not under the camera: labels on parts under the camera don't show.
local function buildFolder(): Folder
	local folder = Instance.new("Folder")
	folder.Name = "PlateBeacon"
	folder.Parent = workspace
	return folder
end

local function buildBeam(folder: Folder): Part
	local beam = Instance.new("Part")
	beam.Name = "Beam"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(90, 1.2, 1.2)
	beam.Color = Color3.fromRGB(255, 205, 70)
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.45
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Parent = folder
	return beam
end

local function buildLabel(beam: Part): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(150, 36)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 30, 0)
	bb.MaxDistance = 700
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = "⬇ YOUR PLATE"
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 215, 80)
	l.TextStrokeColor3 = Color3.fromRGB(60, 30, 10)
	l.TextStrokeTransparency = 0.4
	l.Parent = bb
	bb.Parent = beam
	return bb
end

function PlateBeacon.init()
	local beam = buildBeam(buildFolder())
	local bb = buildLabel(beam)
	local startedAt = os.clock()
	RunService.Heartbeat:Connect(function()
		local plate = PlateFinder.mine()
		bb.Enabled = plate ~= nil
		if not plate then
			beam.Transparency = 1
			return
		end
		beam.Transparency = 0.4 + 0.15 * math.sin((os.clock() - startedAt) * 2)
		beam.CFrame = CFrame.new(plate.Position + Vector3.new(0, 46, 0)) * CFrame.Angles(0, 0, math.rad(90))
	end)
end

return PlateBeacon
