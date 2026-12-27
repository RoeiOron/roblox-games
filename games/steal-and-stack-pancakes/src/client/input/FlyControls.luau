--!strict
-- Steering the Flying Pancake: move to fly where the camera looks, jump to rise.
-- The server decides how long it lasts, through the FlyUntil attribute.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local Characters = require(Shared.logic.Characters)

local Client = script.Parent.Parent
local PlayerStats = require(Client.ui.PlayerStats)

local FlyControls = {}

local player = Players.LocalPlayer

local attachment: Attachment? = nil
local velocity: LinearVelocity? = nil
local jumpedAt = 0 -- the jump button on phones and controllers only reports presses

local function stop(humanoid: Humanoid?)
	if velocity then
		velocity:Destroy()
		velocity = nil
	end
	if attachment then
		attachment:Destroy()
		attachment = nil
	end
	if humanoid then
		humanoid.PlatformStand = false
	end
end

local function start(root: BasePart, humanoid: Humanoid): LinearVelocity
	stop(nil)
	local a = Instance.new("Attachment")
	a.Name = "FlyAttach"
	a.Parent = root
	local v = Instance.new("LinearVelocity")
	v.Name = "FlyVelocity"
	v.Attachment0 = a
	v.RelativeTo = Enum.ActuatorRelativeTo.World
	v.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	v.MaxForce = 1e7
	v.Parent = root
	attachment, velocity = a, v
	humanoid.PlatformStand = true
	return v
end

local function isRising(humanoid: Humanoid): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.Space) or humanoid.Jump or os.clock() - jumpedAt < 0.2
end

local function steer(root: BasePart, humanoid: Humanoid)
	local v = velocity
	if not v or v.Parent ~= root then
		v = start(root, humanoid)
	end
	local move = humanoid.MoveDirection
	local wanted = Vector3.zero
	if move.Magnitude > 0.05 then
		local climb = workspace.CurrentCamera.CFrame.LookVector.Y * GearSettings.FLY_SPEED
		wanted = move.Unit * GearSettings.FLY_SPEED + Vector3.new(0, climb, 0)
		root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(move.X, 0, move.Z))
	end
	if isRising(humanoid) then
		wanted += Vector3.new(0, GearSettings.FLY_SPEED * 0.6, 0)
	end
	(v :: LinearVelocity).VectorVelocity = wanted
end

function FlyControls.init()
	UserInputService.JumpRequest:Connect(function()
		jumpedAt = os.clock()
	end)
	RunService.RenderStepped:Connect(function()
		local character = player.Character
		local root = Characters.root(player)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local isFlying = PlayerStats.number("FlyUntil") > workspace:GetServerTimeNow()
			and PlayerStats.number("StunnedUntil") <= os.time()
		if isFlying and root and humanoid then
			steer(root, humanoid)
		elseif velocity then
			stop(humanoid)
		end
	end)
end

return FlyControls
