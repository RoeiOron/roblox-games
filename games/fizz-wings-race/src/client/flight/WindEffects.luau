--!strict
-- Wind, speed lines and camera shake.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local CustomSpeed = require(script.Parent.CustomSpeed)

local WindEffects = {}

-- Effects
-- Wall normal for scrapes: natural-cave rock (<course model>.Rock) is stepped voxels, so use the cave's smooth shape there
function WindEffects.surfaceNormal(f: any, hit: RaycastResult): Vector3
	local cave = f.course.Cave
	local part = hit.Instance
	if cave and part.Parent and part.Parent.Name == "Rock" then
		local l = FlightHelpers.local3(f, hit.Position)
		if l.Z >= 0 and l.Z <= (cave.CaveTo or math.huge) then
			local n = CaveShape.Normal(cave, l)
			return FlightHelpers.courseCF(f, 0, 0, l.Z):VectorToWorldSpace(n)
		end
	end
	return hit.Normal
end

function WindEffects.cameraBump(magnitude: number)
	local _, h = FlightHelpers.character()
	if h then
		h.CameraOffset = Vector3.new((math.random() * 2 - 1) * magnitude, (math.random() * 2 - 1) * magnitude, 0)
	end
end

-- WIND FX: 3D wind streaks rushing past the camera (replaces the 2D screen lines)
local windPart: Part? = nil
local windStreaks: ParticleEmitter? = nil
local windMotes: ParticleEmitter? = nil

local function windFx(): (Part, ParticleEmitter, ParticleEmitter)
	local camera = Workspace.CurrentCamera
	if windPart and windPart.Parent == camera and windStreaks and windMotes then
		return windPart, windStreaks, windMotes
	end
	local WF = F.WindFx
	local p = Instance.new("Part")
	p.Name = "FlightWind"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(WF.Area.X, WF.Area.Y, 1)
	local function emitter(
		name: string,
		texture: string,
		color: Color3,
		size: number,
		squash: number,
		transparency: number
	): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = texture
		e.Color = ColorSequence.new(color)
		e.Shape = Enum.ParticleEmitterShape.Box
		e.EmissionDirection = Enum.NormalId.Back -- toward the camera
		e.SpreadAngle = Vector2.new(1, 1)
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(squash)
		e.Size = NumberSequence.new(size)
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, transparency),
			NumberSequenceKeypoint.new(0.8, transparency),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.LightEmission = 0.6
		e.Rate = 0
		e.Parent = p
		return e
	end
	local streaks = emitter(
		"Streaks",
		"rbxasset://textures/particles/sparkles_main.dds",
		WF.StreakColor,
		WF.StreakSize,
		WF.StreakSquash,
		WF.StreakTransparency
	)
	local motes = emitter("Motes", "rbxasset://textures/particles/smoke_main.dds", WF.MoteColor, WF.MoteSize, 0, 0.7)
	p.Parent = camera
	windPart, windStreaks, windMotes = p, streaks, motes
	return p, streaks, motes
end

function WindEffects.stopWind()
	if windStreaks then
		windStreaks.Rate = 0
	end
	if windMotes then
		windMotes.Rate = 0
	end
end

local function updateWind(f: Flight)
	local WF = F.WindFx
	if not (WF and WF.Enabled) then
		return
	end
	local k = math.clamp((f.speed / CustomSpeed.flightMax(f.wings) - WF.StartFraction) / (1 - WF.StartFraction), 0, 1)
	if f.boosting then
		k = math.max(k, WF.BoostK)
	end
	local part, streaks, motes = windFx()
	local camera = Workspace.CurrentCamera
	part.CFrame = camera.CFrame * CFrame.new(0, 0, -WF.Ahead) -- facing the way the camera looks; Back face toward the camera
	local speed = f.speed * WF.SpeedFactor + 40
	local life = (WF.Ahead + 10) / speed
	local fx = if FlightHelpers.lowFx() then 0.5 else 1
	streaks.Speed = NumberRange.new(speed * 0.9, speed * 1.1)
	streaks.Lifetime = NumberRange.new(life * 0.9, life)
	streaks.Rate = WF.StreakRate * k * fx
	motes.Speed = NumberRange.new(speed * 0.7, speed * 0.9)
	motes.Lifetime = NumberRange.new(life, life * 1.2)
	motes.Rate = WF.MoteRate * k * fx
end

function WindEffects.updateSpeedLines(f: Flight, dt: number)
	updateWind(f)
	if F.SpeedLines.Enabled == false then
		if FlightState.linesLayer.Visible then
			FlightState.linesLayer.Visible = false
		end
		return
	end
	local k = math.clamp(
		(f.speed / CustomSpeed.flightMax(f.wings) - F.SpeedLines.StartFraction) / (1 - F.SpeedLines.StartFraction),
		0,
		1
	)
	if f.boosting then
		k = math.max(k, 0.5)
	end
	local view = FlightState.gui.AbsoluteSize / FlightState.factor.Scale
	local halfDiag = math.sqrt(view.X * view.X + view.Y * view.Y) / 2
	local visible = k > 0.01
	for _, line in ipairs(FlightState.lines) do
		local frame = line.frame
		if not visible then
			frame.BackgroundTransparency = 1
			continue
		end
		line.r += dt * (0.9 + 2.2 * k)
		if line.r > 1 then
			line.r = 0.25 + math.random() * 0.2
			line.angle = math.random() * math.pi * 2
		end
		local len = (0.04 + 0.14 * k) * view.Y
		local x = view.X / 2 + math.cos(line.angle) * line.r * halfDiag
		local y = view.Y / 2 + math.sin(line.angle) * line.r * halfDiag
		frame.Position = UDim2.fromOffset(x, y)
		frame.Size = UDim2.fromOffset(len, F.SpeedLines.Thickness)
		frame.Rotation = math.deg(line.angle)
		frame.BackgroundTransparency = 1 - k * F.SpeedLines.MaxTransparencyDrop * math.clamp(line.r * 1.6, 0, 1)
	end
end

return WindEffects
