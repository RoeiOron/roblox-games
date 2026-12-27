--!strict
-- Builds the part for one pancake lying in the world.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local PancakeSettings = require(Shared.settings.Pancakes)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local WorldSigns = require(Shared.logic.WorldSigns)
local PancakeLook = require(Shared.visuals.PancakeLook)

local PancakeModel = {}
local rng = Random.new()

local function nameTag(part: BasePart, kind: string)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Name"
	bb.Size = WorldSigns.size(240, 54)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 90
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = "👑 " .. PancakeKinds.name(kind)
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.TextColor3 = part.Color
	l.TextStrokeColor3 = Color3.fromRGB(40, 20, 10)
	l.TextStrokeTransparency = 0
	l.Parent = bb
	bb.Parent = part
end

local function sparks(part: BasePart, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(part.Color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Rate = rate
	e.Speed = NumberRange.new(1, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = part
end

function PancakeModel.build(kind: string, position: Vector3): BasePart
	local color, material, scale = PancakeKinds.style(kind)
	local diameter = PancakeSettings.RADIUS * 2 * scale
	local part = Instance.new("Part")
	part.Name = "Pancake"
	part.Shape = Enum.PartType.Cylinder
	part.Color = color
	part.Material = material
	part.Size = Vector3.new(PancakeSettings.THICKNESS * scale, diameter, diameter)
	part.CFrame = CFrame.new(position) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(90))
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CastShadow = false
	part:SetAttribute("Kind", kind)
	part:SetAttribute("Taken", false)
	PancakeLook.addPicture(part, kind)
	PancakeLook.addSparkles(part, kind)

	local _, code = PancakeKinds.parse(kind)
	if code then
		local legendary = PancakeKinds.isLegendary(kind)
		local light = Instance.new("PointLight")
		light.Range = if legendary then 18 else 7
		light.Brightness = if legendary then 3 else 1.2
		light.Color = part.Color
		light.Parent = part
		if legendary then
			nameTag(part, kind)
		end
		if code == "R" or code == "G" or legendary then
			sparks(part, if legendary then 30 else 6)
		end
	end
	return part
end

return PancakeModel
