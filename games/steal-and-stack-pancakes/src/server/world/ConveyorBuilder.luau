--!strict
-- Builds the conveyor belt and the oven that pancakes come out of.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)

local Server = script.Parent.Parent
local OvenTimer = require(Server.world.OvenTimer)
local Parts = require(Server.world.Parts)

local ConveyorBuilder = {}
local rgb = Color3.fromRGB
local part, sign = Parts.part, Parts.sign

local R = ConveyorSettings.RADIUS
local W = ConveyorSettings.WIDTH
local T = ConveyorSettings.OVEN_HALF_LENGTH
local OVEN_ANGLE = ConveyorSettings.OVEN_ANGLE
local TOP = ConveyorSettings.TOP
local OVEN_HEIGHT = 9

local function angleBetween(a: number, b: number): number
	return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
end

-- The belt parts are anchored and never move: their velocity is what carries players along.
local function buildBelt(model: Model)
	local n = ConveyorSettings.SEGMENTS
	local len = 2 * math.pi * R / n + 0.6 -- pieces overlap a little, so there are no gaps
	local ovenHalfArc = (T + 1) / R
	for i = 1, n do
		local a = (i - 0.5) / n * math.pi * 2
		local center = Vector3.new(math.cos(a) * R, TOP - 0.5, math.sin(a) * R)
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local seg = part({
			Name = "Belt",
			Size = Vector3.new(len, 1, W),
			CFrame = CFrame.lookAt(center, center + tangent) * CFrame.Angles(0, math.rad(90), 0),
			Color = if i % 2 == 0 then rgb(200, 30, 30) else rgb(220, 40, 40),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		seg.AssemblyLinearVelocity = tangent * ConveyorSettings.SPEED
		for s = -1, 1 do
			for t = -1, 1 do
				local sp = center
					+ tangent * (t * len / 3)
					+ Vector3.new(math.cos(a), 0, math.sin(a)) * (s * 2.2)
					+ Vector3.new(0, 0.6, 0)
				local stud = part({
					Name = "Stud",
					Shape = Enum.PartType.Cylinder,
					Size = Vector3.new(0.25, 1.1, 1.1),
					CFrame = CFrame.new(sp) * CFrame.Angles(0, 0, math.rad(90)),
					Color = seg.Color,
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
					CastShadow = false,
					Parent = model,
				})
				stud.AssemblyLinearVelocity = tangent * ConveyorSettings.SPEED
			end
		end
		-- No rails inside the oven.
		if angleBetween(a, OVEN_ANGLE) > ovenHalfArc then
			for side = -1, 1, 2 do
				local rc = center
					+ Vector3.new(math.cos(a), 0, math.sin(a)) * (side * (W / 2 + 0.3))
					+ Vector3.new(0, 0.9, 0)
				part({
					Name = "Rail",
					Size = Vector3.new(len, 0.8, 0.5),
					CFrame = CFrame.lookAt(rc, rc + tangent) * CFrame.Angles(0, math.rad(90), 0),
					Color = rgb(200, 205, 215),
					Material = Enum.Material.Metal,
					CanCollide = false,
					Parent = model,
				})
			end
		end
	end
end

-- Local directions of `at`: X along the belt (the mouth is at +T), Y up, Z outward.
local function ovenFrame(): (number, number, number) -> CFrame
	local a = OVEN_ANGLE
	local center = Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
	local base = CFrame.fromMatrix(
		center,
		Vector3.new(-math.sin(a), 0, math.cos(a)),
		Vector3.yAxis,
		Vector3.new(math.cos(a), 0, math.sin(a))
	)
	return function(x, y, z)
		return base * CFrame.new(x, y, z)
	end
end

local function buildChimney(oven: Model, at: (number, number, number) -> CFrame, color: Color3)
	local H = OVEN_HEIGHT
	local chimney = part({
		Name = "Chimney",
		Size = Vector3.new(2.2, 3, 2.2),
		CFrame = at(-T + 3, H + 1.5, W / 2 - 1),
		Color = color,
		Material = Enum.Material.Metal,
		Parent = oven,
	})
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(rgb(230, 230, 235))
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 3.5) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(2, 3)
	smoke.Rate = 4
	smoke.Speed = NumberRange.new(2, 3)
	smoke.SpreadAngle = Vector2.new(10, 10)
	smoke.Parent = chimney
end

local function buildOven(model: Model)
	local at = ovenFrame()
	local H = OVEN_HEIGHT
	local body = rgb(72, 74, 82)
	local trim = rgb(40, 40, 46)
	local oven = Instance.new("Model")
	oven.Name = "Oven"
	local mouthTop = TOP + 4
	for side = -1, 1, 2 do
		part({
			Name = "Wall",
			Size = Vector3.new(2 * T, H, 1.5),
			CFrame = at(0, H / 2, side * (W / 2 + 1.25)),
			Color = body,
			Material = Enum.Material.Metal,
			Parent = oven,
		})
	end
	local roof = part({
		Name = "Top",
		Size = Vector3.new(2 * T, H - mouthTop, W + 4),
		CFrame = at(0, mouthTop + (H - mouthTop) / 2, 0),
		Color = body,
		Material = Enum.Material.Metal,
		Parent = oven,
	})
	part({
		Name = "Base",
		Size = Vector3.new(2 * T, TOP - 0.5, W + 4),
		CFrame = at(0, (TOP - 0.5) / 2, 0),
		Color = trim,
		Material = Enum.Material.Metal,
		Parent = oven,
	})
	-- A dark curtain hides where pancakes appear and disappear.
	part({
		Name = "Dark",
		Size = Vector3.new(0.4, mouthTop - TOP + 0.2, W),
		CFrame = at(-0.8, (mouthTop + TOP) / 2, 0),
		Color = rgb(12, 10, 10),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = oven,
	})
	local glow = part({
		Name = "Glow",
		Size = Vector3.new(T - 2, 0.2, W - 1),
		CFrame = at(T / 2, mouthTop - 0.15, 0),
		Color = rgb(255, 120, 30),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = oven,
	})
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 140, 40)
	light.Brightness = 2
	light.Range = 14
	light.Parent = glow
	part({
		Name = "DarkIn",
		Size = Vector3.new(0.4, mouthTop - TOP + 0.2, W),
		CFrame = at(-T + 1.5, (mouthTop + TOP) / 2, 0),
		Color = rgb(12, 10, 10),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Transparency = 0.35,
		Parent = oven,
	})
	part({
		Name = "Stripe",
		Size = Vector3.new(0.3, 1, W + 4),
		CFrame = at(-T - 0.2, H - 0.5, 0),
		Color = rgb(255, 200, 40),
		Material = Enum.Material.SmoothPlastic,
		CanCollide = false,
		Parent = oven,
	})
	local fx = T + 0.3
	part({
		Name = "Door",
		Size = Vector3.new(0.6, H - mouthTop - 1.6, W + 1),
		CFrame = at(fx, mouthTop + (H - mouthTop) / 2, 0),
		Color = trim,
		Material = Enum.Material.Metal,
		Parent = oven,
	})
	part({
		Name = "Window",
		Size = Vector3.new(0.3, H - mouthTop - 3, W - 2),
		CFrame = at(fx + 0.3, mouthTop + (H - mouthTop) / 2 - 0.2, 0),
		Color = rgb(20, 15, 15),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		CanCollide = false,
		Parent = oven,
	})
	part({
		Name = "Fire",
		Size = Vector3.new(0.2, 1.2, W - 3),
		CFrame = at(fx + 0.1, mouthTop + 1.2, 0),
		Color = rgb(255, 150, 40),
		Material = Enum.Material.Neon,
		CanCollide = false,
		Parent = oven,
	})
	part({
		Name = "Handle",
		Size = Vector3.new(0.5, 0.5, W - 1),
		CFrame = at(fx + 0.6, H - 1.2, 0),
		Color = rgb(220, 220, 225),
		Material = Enum.Material.Metal,
		CanCollide = false,
		Parent = oven,
	})
	for k = -1, 1 do
		part({
			Name = "Knob",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.5, 1, 1),
			CFrame = at(fx + 0.5, H - 0.4, k * 2.5),
			Color = rgb(230, 60, 60),
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = oven,
		})
	end
	buildChimney(oven, at, trim)
	local tangent = Vector3.new(-math.sin(OVEN_ANGLE), 0, math.cos(OVEN_ANGLE))
	sign(roof, "🥞 FRESH PANCAKES", 4, Vector2.new(260, 52), 140)
	sign(roof, "⚠ MISSED = GONE", 2.5, Vector2.new(200, 40), 80, tangent * -(T - 2))
	for _, z in ipairs({ -W / 2, W / 2 }) do
		part({
			Name = "BoardLeg",
			Size = Vector3.new(0.5, 0.6, 0.5),
			CFrame = at(0, H + 0.1, z),
			Color = trim,
			Material = Enum.Material.Metal,
			Parent = oven,
		})
	end
	oven.Parent = model
	OvenTimer.build(oven, at(0, H + 2.7, 0))
end

function ConveyorBuilder.build(root: Folder)
	local model = Instance.new("Model")
	model.Name = "Conveyor"
	buildBelt(model)
	buildOven(model)
	model.Parent = root
end

return ConveyorBuilder
