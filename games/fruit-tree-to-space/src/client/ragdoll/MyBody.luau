--!strict
-- Your own body going limp and getting back up.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims
local player = Players.LocalPlayer
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)
local Animations = require(script.Parent.Animations)

local MyBody: any = {}

-- ✋ holding (declared early: a ragdoll lets go)
function MyBody.clearHold()
	if RagdollState.holding then
		if RagdollState.holding.align then
			RagdollState.holding.align:Destroy()
		end
		RagdollState.holding = nil
	end
end

-- my body goes limp / gets back up (a real get-up animation)
local function shoveLocal(char: Model, J: Vector3, hitName: string?)
	local hitPart = hitName and char:FindFirstChild(hitName)
	local torso = RagdollState.torsoOf(char)
	for _, p in RagdollState.bodyParts(char) do
		local k = 0.45
		if p == hitPart then
			k = 1.25
		elseif p == torso or p.Name == "LowerTorso" then
			k = 0.85
		end
		p.AssemblyLinearVelocity = p.AssemblyLinearVelocity * 0.25 + J * k
	end
	if torso then
		local arm = ((hitPart and (hitPart :: BasePart).Position) or torso.Position) - torso.Position
		local spin = J.Magnitude > 1 and arm:Cross(J.Unit) * (J.Magnitude * 0.18) or Vector3.zero
		local s = RC.SelfPush.Spin
		torso.AssemblyAngularVelocity = spin
			+ Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * s * 2
	end
end

local function getUpPose(root: BasePart, hum: Humanoid, lower: BasePart, faceUp: boolean): CFrame
	local spine = lower.CFrame.UpVector
	local flat = Vector3.new(spine.X, 0, spine.Z)
	if flat.Magnitude < 0.2 then
		flat = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	end
	if flat.Magnitude < 0.05 then
		flat = Vector3.new(0, 0, -1)
	end
	flat = flat.Unit
	local a = faceUp and A.GetUpBack or A.GetUpFront
	local look = faceUp and -flat or flat
	local rot = CFrame.lookAt(Vector3.zero, look)
	RagdollState.rayParams.FilterDescendantsInstances = RagdollState.ignore()
	local hit = workspace:Raycast(lower.Position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), RagdollState.rayParams)
	local gy = hit and hit.Position.Y or (lower.Position.Y - 0.6)
	local rootY = gy + hum.HipHeight + root.Size.Y / 2
	local off = rot:VectorToWorldSpace(Vector3.new(a.Hips.X, 0, a.Hips.Z))
	local at = Vector3.new(lower.Position.X, rootY, lower.Position.Z) - off
	return CFrame.lookAt(at, at + look)
end

-- limp / getting up: no walking, no jumping, no trunk-grabbing (the HUD reads RagdollBusy)
MyBody.controls = nil
task.spawn(function()
	local pm = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 20)
	if pm then
		local ok, mod = pcall(require, pm)
		if ok and mod then
			MyBody.controls = mod:GetControls()
		end
	end
end)
local busy = false
function MyBody.setBusy(on: boolean)
	if on == busy then
		return
	end
	busy = on
	player:SetAttribute("RagdollBusy", on or nil)
	if MyBody.controls then
		pcall(function()
			if on then
				MyBody.controls:Disable()
			else
				MyBody.controls:Enable()
			end
		end)
	end
end

local function finishGetUp(root: BasePart?, hum: Humanoid?)
	RagdollState.gettingUp = false
	MyBody.setBusy(false)
	if root then
		root.Anchored = false
	end
	if hum then
		hum.AutoRotate = true
		hum:ChangeState(Enum.HumanoidStateType.Running)
	end
end

remote.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any)
	if kind == "Grabbed" then
		-- the server let me hold it: my computer pulls it to a point in front of me
		MyBody.clearHold()
		if typeof(a) == "Instance" and typeof(b) == "Instance" and b:IsA("Attachment") then
			local align = Instance.new("AlignPosition")
			align.Name = "HandHold"
			align.Mode = Enum.PositionAlignmentMode.OneAttachment
			align.Attachment0 = b
			align.MaxForce = RC.Hand.Force
			align.MaxVelocity = RC.Hand.MaxSpeed
			align.Responsiveness = RC.Hand.Responsiveness
			align.Position = b.WorldPosition
			align.Parent = b.Parent
			RagdollState.holding = { dummy = a, point = b, align = align }
		end
		return
	elseif kind == "Released" then
		MyBody.clearHold()
		return
	elseif kind == "Flinch" then
		if not RagdollState.ragdolled and not RagdollState.gettingUp then
			Animations.playSlice("Flinch", A.Flinch.From, A.Flinch.To, A.Flinch.Speed, 0.25)
		end
		return
	elseif kind ~= "State" then
		return
	end
	local on, impulse, hitName, faceUp = a, b, c, d
	local char, hum, root = RagdollState.charParts()
	if not (char and hum and root) then
		return
	end
	if on then
		if RagdollState.gettingUp then
			RagdollState.getUpId += 1
			root.Anchored = false
			RagdollState.gettingUp = false
		end
		RagdollState.ragdolled = true
		MyBody.setBusy(true)
		MyBody.clearHold()
		Animations.stopMyTracks()
		hum.AutoRotate = false
		hum:ChangeState(Enum.HumanoidStateType.Physics)
		for _, p in RagdollState.bodyParts(char) do
			p.CanCollide = true
		end
		root.CanCollide = false
		if typeof(impulse) == "Vector3" and impulse.Magnitude > 0.1 then
			shoveLocal(char, impulse, hitName)
		end
	else
		RagdollState.ragdolled = false
		local lower = (char:FindFirstChild("LowerTorso") or RagdollState.torsoOf(char)) :: BasePart?
		if not lower then
			finishGetUp(root, hum)
			return
		end
		local up = faceUp == true
		local ga = up and A.GetUpBack or A.GetUpFront
		local key = up and "GetUpBack" or "GetUpFront"
		RagdollState.gettingUp = true
		RagdollState.getUpId += 1
		local id = RagdollState.getUpId
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = true
		root.CFrame = getUpPose(root, hum, lower, up)
		local speed = ga.Speed * (RC.PlayerGetUpSpeed or 1.2) -- players get up quicker than dummies
		local tr = Animations.myTrack(key)
		if tr then
			tr:Play(0, 1, speed)
			tr.TimePosition = ga.From
		end
		task.delay((ga.To - ga.From) / speed, function()
			if id ~= RagdollState.getUpId or not root.Parent then
				return
			end
			root.CFrame = root.CFrame * CFrame.new(0, 0, ga.EndZ or 0)
			if tr then
				tr:Stop(0.05)
			end
			finishGetUp(root, hum)
		end)
	end
end)

-- a ragdoll falls no faster than MaxFallSpeed (from space it would clip into the ground)
RunService.Heartbeat:Connect(function()
	if not RagdollState.ragdolled then
		return
	end
	local char, hum = RagdollState.charParts()
	if not char or not hum or hum.Health <= 0 then
		RagdollState.ragdolled = false
		MyBody.setBusy(false)
		return
	end
	-- stay limp: nothing (climbing, a jump, another script) may switch the humanoid back on mid-fall
	if hum:GetState() ~= Enum.HumanoidStateType.Physics then
		hum:ChangeState(Enum.HumanoidStateType.Physics)
	end
	for _, p in RagdollState.bodyParts(char) do
		local v = p.AssemblyLinearVelocity
		if v.Y < -RC.MaxFallSpeed then
			p.AssemblyLinearVelocity = Vector3.new(v.X, -RC.MaxFallSpeed, v.Z)
		end
	end
end)

return MyBody
