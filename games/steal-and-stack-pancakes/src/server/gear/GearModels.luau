--!strict
-- Builds what a player holds. Pans share one mesh; everything else is made of simple parts.
-- A tool points along the handle's +Y, away from the hand, so long things are built along Y.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local InterfaceSettings = require(Shared.settings.Interface)

local GearModels = {}

local rgb = Color3.fromRGB
local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- cylinders lie along X
local BALL, BLOCK, CYL = Enum.PartType.Ball, Enum.PartType.Block, Enum.PartType.Cylinder
local PLASTIC, NEON, GLASS, WOOD =
	Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Wood

type GearDef = GearSettings.GearDef

-- Welds a decoration onto the handle.
local function piece(
	body: BasePart,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	c0: CFrame
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	local w = Instance.new("Weld")
	w.Part0 = body
	w.Part1 = p
	w.C0 = c0
	w.Parent = p
	p.Parent = body
	return p
end

local function sparkle(parent: Instance, color: Color3, rate: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.25, 0.5)
	e.Rate = rate
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = parent
end

local function glow(parent: Instance, color: Color3, range: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = 1.5
	l.Parent = parent
end

local function newBody(shape: Enum.PartType, size: Vector3, color: Color3, material: Enum.Material): Part
	local body = Instance.new("Part")
	body.Shape = shape
	body.Size = size
	body.Color = color
	body.Material = material
	return body
end

local function frostMist(body: BasePart)
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(rgb(215, 240, 255))
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.1) })
	mist.Lifetime = NumberRange.new(0.5, 0.9)
	mist.Rate = 10
	mist.Speed = NumberRange.new(0.3, 0.8)
	mist.Acceleration = Vector3.new(0, -2, 0)
	mist.Parent = body
end

-- Every kind that is swung: the pan ladder, the Tazer Pan and the Freeze Pan.
local function buildPan(gear: GearDef): BasePart
	local template = ReplicatedStorage:FindFirstChild("PanMesh") :: MeshPart?
	if not template then
		return newBody(CYL, Vector3.new(0.4, 2.4, 2.4), gear.color, gear.material) -- the mesh is missing: a plain disc
	end
	local body = template:Clone()
	body.Size = template.Size * GearSettings.PAN_SCALE
	if gear.key ~= "Starter" then
		body.TextureID = ""
		body.Color = gear.color
		body.Material = gear.material
	end
	if gear.kind == "tazer" then
		sparkle(body, rgb(150, 220, 255), 34, 0.5)
		sparkle(body, rgb(255, 255, 255), 14, 0.35)
		glow(body, rgb(170, 220, 255), 10)
	elseif gear.kind == "freeze" then
		frostMist(body)
		sparkle(body, rgb(235, 250, 255), 14, 0.3)
		glow(body, rgb(170, 225, 255), 8)
	end
	return body
end

local function buildSyrupPot(gear: GearDef): BasePart
	local body = newBody(BALL, Vector3.new(1.7, 1.7, 1.7), rgb(235, 150, 30), GLASS)
	body.Transparency = 0.15
	piece(body, "Rim", CYL, Vector3.new(0.3, 1.2, 1.2), rgb(150, 95, 45), WOOD, CFrame.new(0, 0.8, 0) * UPRIGHT)
	piece(body, "Lid", CYL, Vector3.new(0.18, 1.35, 1.35), rgb(170, 110, 55), WOOD, CFrame.new(0, 1.0, 0) * UPRIGHT)
	piece(
		body,
		"Dipper",
		CYL,
		Vector3.new(1.4, 0.16, 0.16),
		rgb(150, 95, 45),
		WOOD,
		CFrame.new(0.3, 1.5, 0) * CFrame.Angles(0, 0, math.rad(60))
	)
	piece(body, "Drip", BALL, Vector3.new(0.35, 0.6, 0.35), gear.color, GLASS, CFrame.new(0.55, 0.45, 0.35))
	piece(body, "Label", CYL, Vector3.new(0.5, 1.75, 1.75), rgb(255, 240, 200), PLASTIC, UPRIGHT).Transparency = 0.2
	return body
end

local function buildVortex(gear: GearDef): BasePart
	local body = newBody(BALL, Vector3.new(1, 1, 1), rgb(255, 190, 80), NEON)
	local shell = piece(body, "Shell", BALL, Vector3.new(1.7, 1.7, 1.7), gear.color, GLASS, CFrame.new())
	shell.Transparency = 0.45
	for k, ang in ipairs({ 35, -35, 90 }) do
		local ring = piece(
			body,
			"Ring" .. k,
			CYL,
			Vector3.new(0.12, 2.6, 2.6),
			if k == 3 then rgb(255, 220, 120) else rgb(200, 100, 40),
			NEON,
			CFrame.Angles(math.rad(ang), math.rad(k * 40), 0) * UPRIGHT
		)
		ring.Transparency = 0.25
	end
	sparkle(body, rgb(255, 170, 60), 16, 0.35)
	glow(body, rgb(255, 160, 60), 8)
	return body
end

local function buildFlyingPancake(gear: GearDef): BasePart
	local body = newBody(CYL, Vector3.new(0.4, 2.4, 2.4), gear.color, PLASTIC)
	body.CFrame = UPRIGHT
	local up = UPRIGHT:Inverse()
	piece(
		body,
		"Pancake2",
		CYL,
		Vector3.new(0.4, 2.3, 2.3),
		rgb(245, 190, 100),
		PLASTIC,
		up * CFrame.new(0.05, 0.42, 0) * UPRIGHT
	)
	piece(
		body,
		"Pancake3",
		CYL,
		Vector3.new(0.4, 2.2, 2.2),
		gear.color,
		PLASTIC,
		up * CFrame.new(-0.05, 0.84, 0) * UPRIGHT
	)
	piece(
		body,
		"Syrup",
		CYL,
		Vector3.new(0.08, 1.7, 1.7),
		rgb(150, 70, 20),
		GLASS,
		up * CFrame.new(0, 1.07, 0) * UPRIGHT
	)
	piece(
		body,
		"Butter",
		BLOCK,
		Vector3.new(0.6, 0.35, 0.6),
		rgb(255, 230, 120),
		PLASTIC,
		up * CFrame.new(0, 1.28, 0) * CFrame.Angles(0, math.rad(30), 0)
	)
	for sx = -1, 1, 2 do
		local wing = piece(
			body,
			"Wing",
			BLOCK,
			Vector3.new(1.4, 0.12, 0.7),
			rgb(255, 255, 255),
			PLASTIC,
			up * CFrame.new(sx * 1.6, 0.5, 0) * CFrame.Angles(0, 0, math.rad(sx * 20))
		)
		wing.Transparency = 0.1
	end
	sparkle(body, rgb(255, 230, 150), 8, 0.3)
	return body
end

local function stamp(roller: BasePart, face: Enum.NormalId)
	local sg = Instance.new("SurfaceGui")
	sg.Face = face
	sg.LightInfluence = 0
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 60
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "BAN"
	t.TextScaled = true
	t.Font = InterfaceSettings.FONT_WORLD
	t.TextColor3 = rgb(255, 70, 60)
	t.TextStrokeTransparency = 0
	t.Parent = sg
	sg.Parent = roller
end

local function buildRollingPin(gear: GearDef): BasePart
	local body = newBody(CYL, Vector3.new(1.1, 0.75, 0.75), rgb(110, 70, 40), WOOD)
	body.CFrame = UPRIGHT
	local up = UPRIGHT:Inverse()
	piece(body, "Knob", BALL, Vector3.new(0.85, 0.85, 0.85), rgb(90, 55, 30), WOOD, up * CFrame.new(0, -0.65, 0))
	local roller =
		piece(body, "Roller", CYL, Vector3.new(3.4, 1.7, 1.7), gear.color, WOOD, up * CFrame.new(0, 2.3, 0) * UPRIGHT)
	for k = -1, 1, 2 do
		piece(
			body,
			"Band",
			CYL,
			Vector3.new(0.18, 1.78, 1.78),
			rgb(70, 140, 255),
			NEON,
			up * CFrame.new(0, 2.3 + k * 1.3, 0) * UPRIGHT
		)
	end
	piece(
		body,
		"Handle2",
		CYL,
		Vector3.new(1.0, 0.75, 0.75),
		rgb(110, 70, 40),
		WOOD,
		up * CFrame.new(0, 4.5, 0) * UPRIGHT
	)
	piece(body, "Knob2", BALL, Vector3.new(0.85, 0.85, 0.85), rgb(90, 55, 30), WOOD, up * CFrame.new(0, 5.05, 0))
	stamp(roller, Enum.NormalId.Front)
	stamp(roller, Enum.NormalId.Back)
	glow(roller, rgb(120, 180, 255), 7)
	return body
end

local BUILDERS: { [string]: (GearDef) -> BasePart } = {
	pan = buildPan,
	tazer = buildPan,
	freeze = buildPan,
	trap = buildSyrupPot,
	vortex = buildVortex,
	fly = buildFlyingPancake,
	slam = buildRollingPin,
}

function GearModels.buildTool(gear: GearDef): Tool
	local build = BUILDERS[gear.kind]
	local handle = build(gear)
	handle.Name = "Handle"
	handle.CanCollide = false
	handle.CanQuery = false
	handle.CanTouch = false
	handle.Massless = true

	local tool = Instance.new("Tool")
	tool.Name = gear.icon .. " " .. gear.name
	tool.ToolTip = gear.desc
	tool.RequiresHandle = true
	tool.CanBeDropped = false
	tool.Grip = if build == buildPan then GearSettings.PAN_GRIP else CFrame.new(0, -0.4, 0)
	tool:SetAttribute("GearKey", gear.key)
	handle.Parent = tool
	return tool
end

return GearModels
