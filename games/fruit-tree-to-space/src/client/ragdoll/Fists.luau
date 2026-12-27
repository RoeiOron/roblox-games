--!strict
-- Punching: who is in reach and when the hit lands.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)
local Animations = require(script.Parent.Animations)

local Fists: any = {}

-- the Fists
local function targetModels(): { Model }
	local list = {}
	local folder = workspace:FindFirstChild("RagdollDummies")
	if folder then
		for _, d in folder:GetChildren() do
			if d:IsA("Model") then
				table.insert(list, d)
			end
		end
	end
	if player:GetAttribute("PvP") == true then
		for _, p in Players:GetPlayers() do
			if p ~= player and p:GetAttribute("PvP") == true and p.Character then
				table.insert(list, p.Character)
			end
		end
	end
	return list
end

-- which way to punch: the camera's way, turned onto a target that's close and roughly ahead
local function punchDir(root: BasePart): Vector3
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.05 and flat.Unit
		or Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	local best, bestScore = nil, math.huge
	for _, m in targetModels() do
		local t = RagdollState.torsoOf(m)
		if t then
			local to = Vector3.new(t.Position.X - root.Position.X, 0, t.Position.Z - root.Position.Z)
			local d = to.Magnitude
			if d > 0.5 and d < 9 and to.Unit:Dot(flat) > math.cos(math.rad(75)) and d < bestScore then
				best, bestScore = to.Unit, d
			end
		end
	end
	return best or flat
end

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
local function findHit(root: BasePart, dir: Vector3): (Model?, BasePart?)
	overlap.FilterDescendantsInstances = targetModels()
	local point = root.Position + dir * RC.Fist.Reach + Vector3.new(0, 0.6, 0)
	local best, bestPart, bestD = nil, nil, math.huge
	for _, p in workspace:GetPartBoundsInRadius(point, RC.Fist.Range * 0.62, overlap) do
		if p.Name ~= "HumanoidRootPart" then
			local m = p:FindFirstAncestorOfClass("Model")
			while m and m.Parent and m.Parent:IsA("Model") do
				m = m.Parent :: Model -- (an accessory inside a model)
			end
			if m and m ~= player.Character then
				local d = (p.Position - point).Magnitude
				if d < bestD then
					best, bestPart, bestD = m, p, d
				end
			end
		end
	end
	if best and bestPart and bestPart.Parent ~= best then
		bestPart = RagdollState.torsoOf(best) -- an accessory handle: count it as a hit on the body
	end
	return best, bestPart
end

local HIT_AT = { Right = 0.62, Left = 0.5 } -- how far into the slice the fist is out
function Fists.doPunch(target: Model?, aim: string?)
	local char, hum, root = RagdollState.charParts()
	if
		not (char and hum and root)
		or hum.Health <= 0
		or RagdollState.ragdolled
		or RagdollState.gettingUp
		or RagdollState.holding
	then
		return
	end
	if os.clock() - RagdollState.lastPunch < RC.Fist.Cooldown then
		return
	end
	RagdollState.lastPunch = os.clock()
	local dir = punchDir(root)
	local tt = target and RagdollState.torsoOf(target)
	if tt then -- (punch test) the dummy you tapped
		local f = Vector3.new(tt.Position.X - root.Position.X, 0, tt.Position.Z - root.Position.Z)
		if f.Magnitude > 0.3 then
			dir = f.Unit
		end
	end
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	local P = A.Punch
	local side = RagdollState.nextSide
	RagdollState.nextSide = side == "Right" and "Left" or "Right"
	local seg = P[side]
	Animations.playSlice("Punch", seg[1], seg[2], P.Speed, 0.12)
	RagdollState.sound(RC.Sfx.Swing, root, 0.4, 1.15 + math.random() * 0.2)
	task.delay((seg[2] - seg[1]) * HIT_AT[side] / P.Speed, function()
		if RagdollState.ragdolled or not root.Parent then
			return
		end
		local hitModel, part = findHit(root, dir)
		-- (punch test) you clicked its face / leg / arm: that's where the punch lands
		local aimed = aim and target and hitModel == target and target:FindFirstChild(aim)
		if aimed and aimed:IsA("BasePart") then
			part = aimed
		end
		if hitModel and part then
			remote:FireServer("Punch", hitModel, part.Name)
			RagdollState.punchedOnce = true
		end
	end)
end

-- fists up while you stand still with the Fists out ("Put your fists down!")
Fists.guardTrack = nil :: AnimationTrack?
local function fistsOut(): boolean
	local char = player.Character
	local t = char and char:FindFirstChildOfClass("Tool")
	return t ~= nil and t:GetAttribute("Hotbar") == "Fist"
end
RunService.Heartbeat:Connect(function()
	local char, hum = RagdollState.charParts()
	local want = false
	if
		char
		and hum
		and fistsOut()
		and not RagdollState.ragdolled
		and not RagdollState.gettingUp
		and hum.MoveDirection.Magnitude < 0.1
		and hum.FloorMaterial ~= Enum.Material.Air
		and os.clock() - RagdollState.lastPunch > 0.45
	then
		want = true
	end
	if want then
		if not Fists.guardTrack then
			Fists.guardTrack = Animations.myTrack("Punch", "Guard")
			if Fists.guardTrack then
				Fists.guardTrack.Priority = Enum.AnimationPriority.Action
			end
		end
		if Fists.guardTrack and not Fists.guardTrack.IsPlaying then
			Fists.guardTrack:Play(0.2, 1, 0)
			Fists.guardTrack.TimePosition = A.Punch.Guard
			Fists.guardTrack:AdjustSpeed(0)
		end
	elseif Fists.guardTrack and Fists.guardTrack.IsPlaying then
		Fists.guardTrack:Stop(0.15)
	end
end)

return Fists
