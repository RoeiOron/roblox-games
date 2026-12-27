--!strict
-- Small buildings you can crash through. Only on this client.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local F = Config.Flight

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local WindEffects = require(script.Parent.WindEffects)

local Breakables = {}

-- Breakable lego buildings (client only)
function Breakables.restoreBroken(all: boolean)
	local now = os.clock()
	for brick, at in pairs(FlightState.broken) do
		if all or now - at >= F.BreakRestoreSeconds then
			if brick.Parent then
				brick.LocalTransparencyModifier = 0
				brick.CanCollide = true
				brick.CanQuery = true
			end
			FlightState.broken[brick] = nil
		end
	end
end

function Breakables.smash(model: Instance, point: Vector3, velocity: Vector3)
	if not FlightState.debrisFolder then
		local d = Instance.new("Folder")
		d.Name = "FlightDebris"
		d.Parent = Workspace
		FlightState.debrisFolder = d
	end
	local count = 0
	local maxDebris = if FlightHelpers.lowFx()
		then math.floor(F.MaxDebris * Config.LaunchFx.LowFxFactor)
		else F.MaxDebris
	local now = os.clock()
	for _, brick in ipairs(model:GetChildren()) do
		if
			brick:IsA("BasePart")
			and not FlightState.broken[brick]
			and (brick.Position - point).Magnitude <= F.BreakRadius
		then
			FlightState.broken[brick] = now
			brick.LocalTransparencyModifier = 1
			brick.CanCollide = false
			brick.CanQuery = false
			if count < maxDebris then
				count += 1
				local piece = brick:Clone()
				piece.Anchored = false
				piece.CanCollide = true
				piece.CanQuery = false
				piece.CanTouch = false
				piece.LocalTransparencyModifier = 0
				for _, child in ipairs(piece:GetChildren()) do
					child:Destroy()
				end
				local out = (brick.Position - point)
				out = if out.Magnitude > 1e-3 then out.Unit else Vector3.yAxis
				local push = F.DebrisSpeed.Min + math.random() * (F.DebrisSpeed.Max - F.DebrisSpeed.Min)
				piece.Parent = FlightState.debrisFolder
				piece.AssemblyLinearVelocity = velocity * 0.45 + out * push + Vector3.new(0, push * 0.4, 0)
				piece.AssemblyAngularVelocity = Vector3.new(
					math.random() - 0.5,
					math.random() - 0.5,
					math.random() - 0.5
				) * 12
				Debris:AddItem(piece, F.DebrisSeconds)
			end
		end
	end
	WindEffects.cameraBump(0.6)
	SoundController.Play(F.Sounds.Smash)
end

function Breakables.breakableOf(part: Instance): Instance?
	local m = part.Parent
	if m and m:GetAttribute("FlightBreakable") then
		return m
	end
	return nil
end

return Breakables
