--!strict
-- What the ragdoll files share.

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")

local RagdollState: any = {}

RagdollState.fx = remotes:WaitForChild("RagdollFx") :: RemoteEvent

RagdollState.ragdolled = false
RagdollState.gettingUp = false
RagdollState.getUpId = 0
RagdollState.lastSelf = 0
RagdollState.lastPunch = 0
RagdollState.nextSide = "Right"
RagdollState.holding = nil -- { dummy, point, align }
RagdollState.holdDist = RC.Hand.Distance
RagdollState.grabPending = 0
RagdollState.punchedOnce = false -- punch test: the "Tap me!" bubble goes away after your first hit

function RagdollState.charParts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return char, hum, root
end

function RagdollState.bodyParts(model: Model): { BasePart }
	local list = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			table.insert(list, p)
		end
	end
	return list
end

function RagdollState.torsoOf(model: Model): BasePart?
	return (
		model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or model:FindFirstChild("HumanoidRootPart")
	) :: BasePart?
end

local function pick(list: { string }): string
	return list[math.random(1, #list)]
end

RagdollState.rayParams = RaycastParams.new()
RagdollState.rayParams.FilterType = Enum.RaycastFilterType.Exclude
RagdollState.rayParams.RespectCanCollide = true
function RagdollState.ignore(): { Instance }
	local list: { Instance } = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local d = workspace:FindFirstChild("RagdollDummies")
	if d then
		table.insert(list, d)
	end
	return list
end

-- a sound at a spot or on a part
function RagdollState.sound(list: { string }, at: any, volume: number, speed: number?)
	local holder: Instance
	if typeof(at) == "Vector3" then
		local a = Instance.new("Attachment")
		a.WorldPosition = at
		a.Parent = workspace.Terrain
		holder = a
	else
		holder = at
	end
	local s = Instance.new("Sound")
	s.SoundId = pick(list)
	s.Volume = volume
	s.PlaybackSpeed = speed or (0.92 + math.random() * 0.2)
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 120
	s.Parent = holder
	s:Play()
	Debris:AddItem(typeof(at) == "Vector3" and holder or s, 3)
end

return RagdollState
