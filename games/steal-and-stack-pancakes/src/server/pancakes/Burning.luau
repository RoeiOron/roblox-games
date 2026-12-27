--!strict
-- A pancake left on a griddle too long darkens, smokes, shrinks and disappears.
-- It keeps the griddles moving: fresh pancakes always have room to appear.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GriddleSettings = require(Shared.settings.Griddles)

local Burning = {}

local BURNT = Color3.fromRGB(45, 28, 18)

local function smoke(part: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(60, 50, 45), Color3.fromRGB(120, 110, 100))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(1, 1.8)
	e.Rate = 14
	e.Speed = NumberRange.new(2, 4)
	e.Acceleration = Vector3.new(0, 2, 0)
	e.Parent = part
end

local function embers(part: BasePart): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 120, 30))
	e.LightEmission = 1
	e.Size = NumberSequence.new(0.25)
	e.Lifetime = NumberRange.new(0.4, 0.8)
	e.Rate = 0
	e.Speed = NumberRange.new(3, 6)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = part
	return e
end

local function isGone(part: BasePart): boolean
	return not part.Parent or part:GetAttribute("Taken") == true
end

local function burnAway(part: BasePart)
	smoke(part)
	local finalEmbers = embers(part)
	local startedAt = os.clock()
	local startColor, startSize = part.Color, part.Size
	while os.clock() - startedAt < GriddleSettings.BURN_ANIM and part.Parent do
		local k = (os.clock() - startedAt) / GriddleSettings.BURN_ANIM
		part.Color = startColor:Lerp(BURNT, math.min(1, k * 1.5))
		if k > 0.6 then
			local shrink = 1 - (k - 0.6) / 0.4
			part.Size = Vector3.new(startSize.X, startSize.Y * shrink, startSize.Z * shrink)
		end
		task.wait(0.1)
	end
	if isGone(part) then
		return
	end
	finalEmbers:Emit(18)
	part:SetAttribute("Taken", true)
	part.Transparency = 1
	task.delay(1, function()
		part:Destroy()
	end)
end

function Burning.schedule(part: BasePart)
	task.delay(GriddleSettings.BURN_AFTER, function()
		if not isGone(part) then
			burnAway(part)
		end
	end)
end

return Burning
