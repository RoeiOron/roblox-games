--!strict
-- Reports real falls, not small jumps.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)
local HitEffects = require(script.Parent.HitEffects)

local Landings = {}

-- watching my own landings: only REAL falls count
local air, peak, minVy, airStart, limpAir = false, 0, 0, 0, false
RunService.Heartbeat:Connect(function()
	local char, hum, root = RagdollState.charParts()
	if not (char and hum and root) or hum.Health <= 0 then
		air = false
		return
	end
	local body = (RagdollState.ragdolled and RagdollState.torsoOf(char)) or root
	local y = body.Position.Y
	if RagdollState.gettingUp or player:GetAttribute("ClimbingNow") == true or root.CollisionGroup == "Diver" then
		air, peak, minVy = false, y, 0
		return
	end
	local grounded
	if RagdollState.ragdolled then
		RagdollState.rayParams.FilterDescendantsInstances = RagdollState.ignore()
		grounded = workspace:Raycast(body.Position, Vector3.new(0, -3.4, 0), RagdollState.rayParams) ~= nil
	else
		grounded = hum.FloorMaterial ~= Enum.Material.Air
	end
	local vy = body.AssemblyLinearVelocity.Y
	local now = os.clock()
	if not grounded then
		if not air then
			air, peak, minVy, airStart, limpAir = true, y, 0, now, RagdollState.ragdolled
		end
		peak = math.max(peak, y)
		minVy = math.min(minVy, vy)
		limpAir = limpAir or RagdollState.ragdolled
	else
		if air then
			air = false
			local drop = peak - y
			-- only a LIMP body cracks the ground
			if
				(RagdollState.ragdolled or limpAir)
				and drop >= RC.MinDrop
				and -minVy >= RC.MinImpactSpeed
				and now - airStart >= (RC.MinAirTime or 0.5)
			then
				remote:FireServer("Landed", drop, body.Position)
				HitEffects.shake(math.clamp(drop / 250, 0.25, 1.4), 0.45)
			end
		end
		peak, minVy = y, 0
	end
end)

return Landings
