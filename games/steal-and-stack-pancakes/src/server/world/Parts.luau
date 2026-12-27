--!strict
-- Small helpers every map builder uses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local WorldSigns = require(Shared.logic.WorldSigns)

local Parts = {}

local rgb = Color3.fromRGB

function Parts.part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.CastShadow = true
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

-- A flat round part: radius, thickness and the position of its centre.
function Parts.disk(
	name: string,
	radius: number,
	thickness: number,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?,
	parent: Instance?
): Part
	return Parts.part({
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, radius * 2, radius * 2),
		CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
		Parent = parent,
	})
end

-- A floating label.
function Parts.sign(
	parent: BasePart,
	text: string,
	offsetY: number,
	size: Vector2?,
	maxDist: number?,
	offsetXZ: Vector3?
): TextLabel
	local bb = Instance.new("BillboardGui")
	bb.Name = "Sign"
	local s = size or Vector2.new(220, 56)
	bb.Size = WorldSigns.size(s.X, s.Y)
	bb.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0) + (offsetXZ or Vector3.zero)
	bb.MaxDistance = math.min(maxDist or 90, InterfaceSettings.SIGN_MAX_DISTANCE)
	bb.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeColor3 = rgb(40, 25, 15)
	label.TextStrokeTransparency = 0.5
	label.TextScaled = true
	label.Font = InterfaceSettings.FONT_WORLD
	label.Parent = bb
	bb.Parent = parent
	return label
end

function Parts.sparkles(parent: BasePart, color: Color3, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.2)
	e.Lifetime = NumberRange.new(1, 2)
	e.Rate = rate
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(60, 60)
	e.Rotation = NumberRange.new(0, 360)
	e.Parent = parent
end

return Parts
