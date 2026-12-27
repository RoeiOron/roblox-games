--!strict
-- Holds the character still for a flight and gives it back afterwards.

local Workspace = game:GetService("Workspace")

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)

local CharacterControl = {}

-- Character setup
function CharacterControl.freezeCharacter(on: boolean, velocity: Vector3?)
	local c, h, root = FlightHelpers.character()
	if not c or not h or not root then
		return
	end
	if on then
		h.PlatformStand = true
		table.clear(FlightState.savedCollide)
		for _, d in ipairs(c:GetDescendants()) do
			if d:IsA("BasePart") then
				FlightState.savedCollide[d] = d.CanCollide
				d.CanCollide = false
			end
		end
	else
		for part, value in pairs(FlightState.savedCollide) do
			if part.Parent then
				part.CanCollide = value
			end
		end
		table.clear(FlightState.savedCollide)
		h.PlatformStand = false
		h.CameraOffset = Vector3.zero
		root.AssemblyLinearVelocity = velocity or Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

function CharacterControl.stopSounds()
	if FlightState.windSound then
		FlightState.windSound:Destroy()
		FlightState.windSound = nil
	end
	if FlightState.boostSound then
		FlightState.boostSound:Destroy()
		FlightState.boostSound = nil
	end
end

function CharacterControl.restoreCamera()
	local camera = Workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = FlightState.savedFov
	local _, h = FlightHelpers.character()
	if h then
		camera.CameraSubject = h
	end
end

return CharacterControl
