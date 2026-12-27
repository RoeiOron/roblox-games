--!strict
-- Stepping on a pad and leaving it, and going back to normal after a launch.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local ShakeService = require(script.Parent.Parent.shaking.ShakeService)
local Ragdoll = require(script.Parent.Ragdoll)
local L = Config.Launch
local FX = Config.LaunchFx

local LaunchState = require(script.Parent.LaunchState)
type LaunchResult = LaunchState.LaunchResult

type Runtime = LaunchState.Runtime

local Pads = {}

local function standCFrameFor(pad: BasePart, humanoid: Humanoid, root: BasePart): CFrame
	local position =
		Vector3.new(pad.Position.X, LaunchState.topOf(pad) + LaunchState.rootOffset(humanoid, root), pad.Position.Z)
	local direction = LaunchState.LANE_DIRECTION
	if pad:GetAttribute("FlightCourse") then -- F1: flight pads face their course
		local look = pad.CFrame.LookVector
		local flat = Vector3.new(look.X, 0, look.Z)
		if flat.Magnitude > 1e-3 then
			direction = flat.Unit
		end
	end
	return CFrame.lookAt(position, position + direction)
end

function Pads.placeCharacter(rt: Runtime, cframe: CFrame)
	local root = rt.root
	local character = root and root.Parent
	if root and character and character:IsA("Model") then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		character:PivotTo(cframe)
	end
end

function Pads.removeTrail(rt: Runtime)
	for _, instance in ipairs(rt.trail) do
		instance:Destroy()
	end
	table.clear(rt.trail)
end

function Pads.addTrail(rt: Runtime, root: BasePart, secret: boolean)
	Pads.removeTrail(rt)
	local a0 = Instance.new("Attachment")
	a0.Name = "LaunchTrailA"
	a0.Position = Vector3.new(-FX.TrailHalfWidth, 0, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "LaunchTrailB"
	a1.Position = Vector3.new(FX.TrailHalfWidth, 0, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Name = "LaunchTrail"
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = FX.TrailLifetime
	trail.LightEmission = FX.TrailLightEmission
	trail.Color = if secret then FX.SecretTrailColor else FX.TrailColor
	trail.Transparency = NumberSequence.new(0, 1)
	trail.FaceCamera = true
	trail.Parent = root
	table.insert(rt.trail, a0)
	table.insert(rt.trail, a1)
	table.insert(rt.trail, trail)
end

function Pads.restoreWalkSpeed(rt: Runtime)
	local humanoid = rt.humanoid
	if humanoid and humanoid.Parent and rt.walkSpeed then
		humanoid.WalkSpeed = rt.walkSpeed
	end
	rt.walkSpeed = nil
end

function Pads.freePad(rt: Runtime, cooldown: boolean)
	local pad = rt.pad
	if not pad then
		return
	end
	if LaunchState.occupant[pad] then
		LaunchState.occupant[pad] = nil
	end
	if cooldown then
		LaunchState.cooldownUntil[pad] = os.clock() + L.PadCooldownSeconds
	end
	rt.lastPad = pad
	rt.pad = nil
end

function Pads.sendPending(player: Player, rt: Runtime)
	local result = rt.pending
	rt.pending = nil
	if result and player.Parent then
		RemoteService.Fire("LaunchResult", player, result)
	end
end

-- Back to "idle" from any state: the pad is free, the character is unanchored and can walk.
function Pads.reset(player: Player, rt: Runtime)
	if rt.state == "flight" and LaunchState.flightHandler then
		task.spawn(LaunchState.flightHandler.Abort, player) -- death / respawn / leave / Release during a course flight
	end
	rt.air = nil
	rt.token += 1
	rt.chargeId += 1
	if rt.flight then
		rt.flight:Disconnect()
		rt.flight = nil
	end
	local root = rt.root
	if root and root.Parent then
		root.Anchored = false
	end
	Pads.removeTrail(rt)
	local character = root and root.Parent
	if character and character:IsA("Model") then
		Ragdoll.Restore(character)
	end
	Pads.freePad(rt, false)
	Pads.restoreWalkSpeed(rt)
	Pads.sendPending(player, rt)
	rt.standCFrame = nil
	LaunchState.setState(player, rt, "idle")
end

function Pads.occupy(player: Player, rt: Runtime, pad: BasePart, humanoid: Humanoid, root: BasePart)
	LaunchState.occupant[pad] = player
	rt.pad = pad
	rt.lastPad = pad
	local worldId = pad:GetAttribute("WorldId")
	rt.worldId = if type(worldId) == "number" then worldId else 1
	rt.humanoid = humanoid
	rt.root = root
	if rt.walkSpeed == nil then
		rt.walkSpeed = humanoid.WalkSpeed
	end
	humanoid.WalkSpeed = 0
	rt.standCFrame = standCFrameFor(pad, humanoid, root)
	Pads.placeCharacter(rt, rt.standCFrame :: CFrame)
	rt.readyAt = 0
	LaunchState.setState(player, rt, "pad")
	local courseId = pad:GetAttribute("FlightCourse")
	if type(courseId) == "string" then
		TelemetryService.LevelPad(player, courseId) -- analytics: LevelRun 1 (a new attempt)
	end
end

function Pads.context(player: Player, profile: any, worldId: number): any
	local ctx = ShakeService.BuildContext(player, profile)
	ctx.worldId = worldId
	return ctx
end

return Pads
