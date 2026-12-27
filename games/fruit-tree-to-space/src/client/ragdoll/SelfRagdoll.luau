--!strict
-- Going limp on purpose, only on a tree.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)

local SelfRagdoll = {}

-- self-ragdoll: only on a tree (climbing / standing on it / just jumped off it)
local lastTreeContact = 0
local function treeUnder(char: Model, root: BasePart): boolean
	RagdollState.rayParams.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -7, 0), RagdollState.rayParams)
	if not hit then
		return false
	end
	local plots = workspace:FindFirstChild("SkyTreePlots")
	local tree = hit.Instance:FindFirstAncestor("Tree")
	if tree and plots and tree:IsDescendantOf(plots) then
		return true
	end
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	return wt ~= nil and hit.Instance:IsDescendantOf(wt)
end

function SelfRagdoll.canSelf(): boolean
	if RC.Lite and not RC.LiteSelf then
		return false -- punch test without self-ragdoll
	end
	local char, hum, root = RagdollState.charParts()
	if
		not (char and hum and root)
		or hum.Health <= 0
		or RagdollState.ragdolled
		or RagdollState.gettingUp
		or char:GetAttribute("Ragdolled")
	then
		return false
	end
	if os.clock() - RagdollState.lastSelf < RC.SelfCooldown then
		return false
	end
	if not RC.SelfOnlyOnTrees then
		return true
	end
	if player:GetAttribute("ClimbingNow") == true then
		lastTreeContact = os.clock()
		return true
	end
	if treeUnder(char, root) then
		lastTreeContact = os.clock()
		return true
	end
	return os.clock() - lastTreeContact < 1
end

local function pushDir(root: BasePart): Vector3
	local best, bestD = nil, math.huge
	local function consider(c: any)
		if typeof(c) == "Vector3" then
			local d = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude
			if d < bestD then
				best, bestD = c, d
			end
		end
	end
	local plots = workspace:FindFirstChild("SkyTreePlots")
	if plots then
		for _, p in plots:GetChildren() do
			consider(p:GetAttribute("Center"))
		end
	end
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	if wt then
		consider(wt:GetAttribute("Center"))
	end
	if best and bestD < 60 and bestD > 0.5 then
		return Vector3.new(root.Position.X - best.X, 0, root.Position.Z - best.Z).Unit
	end
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return flat.Magnitude > 0.05 and flat.Unit or Vector3.new(0, 0, -1)
end

function SelfRagdoll.doSelf()
	if not SelfRagdoll.canSelf() then
		return
	end
	local _, _, root = RagdollState.charParts()
	if not root then
		return
	end
	RagdollState.lastSelf = os.clock()
	local stop = ClientEvents.find("StopClimbing")
	if stop and stop:IsA("BindableEvent") then
		stop:Fire()
	end
	local P = RC.SelfPush
	remote:FireServer("Self", pushDir(root) * P.Out + Vector3.new(0, P.Up, 0))
end

return SelfRagdoll
