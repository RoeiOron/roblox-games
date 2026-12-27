--!strict
-- Swinging the bat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = SkyTree:WaitForChild("Remotes")
local bugsRemote = remotes:WaitForChild("Bugs", 30) :: RemoteEvent?
local ragdollRemote = remotes:WaitForChild("Ragdoll") :: RemoteEvent
local player = Players.LocalPlayer
local T = Config.Toys
local RC = Config.Ragdoll

local ToyParts = require(script.Parent.ToyParts)

local BatSwing: any = {}

-- the swing
BatSwing.bugsFolder = nil :: Instance?
task.spawn(function()
	BatSwing.bugsFolder = workspace:WaitForChild("SkyTreeBugs", 60)
end)

function BatSwing.myBugs(): { Instance }
	local list = {}
	if BatSwing.bugsFolder then
		for _, b in BatSwing.bugsFolder:GetChildren() do
			if b:GetAttribute("Owner") == player.UserId and b:IsA("Model") then
				table.insert(list, b)
			end
		end
	end
	return list
end

function BatSwing.dummyTorsos(): { BasePart }
	local list = {}
	local f = workspace:FindFirstChild("RagdollDummies")
	for _, d in f and f:GetChildren() or {} do
		local t = d:FindFirstChild("UpperTorso") or d:FindFirstChild("HumanoidRootPart")
		if t then
			table.insert(list, t)
		end
	end
	return list
end

local swingTrack: AnimationTrack? = nil
function BatSwing.playSwing()
	local _, hum = ToyParts.charParts()
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local P = RC.Anims and RC.Anims.Punch
	if not (animator and P) then
		return
	end
	if not swingTrack or swingTrack.Parent == nil then
		local a = Instance.new("Animation")
		a.AnimationId = P.Id
		local ok, tr = pcall(animator.LoadAnimation, animator, a)
		if not ok then
			return
		end
		swingTrack = tr
		tr.Priority = Enum.AnimationPriority.Action2
	end
	local tr = swingTrack :: AnimationTrack
	local seg = P.Right
	tr:Play(0.05, 1, P.Speed)
	tr.TimePosition = seg[1]
	local id = os.clock()
	tr:SetAttribute("Stamp", id)
	task.delay((seg[2] - seg[1]) / P.Speed, function()
		if tr:GetAttribute("Stamp") == id then
			tr:Stop(0.12)
		end
	end)
end
player.CharacterAdded:Connect(function()
	swingTrack = nil
end)

-- the bat itself sweeps from raised-back to forward (its Grip), then settles
local function sweepBat(tool: Tool)
	local base = tool:GetAttribute("BaseGrip")
	if typeof(base) ~= "CFrame" then
		base = tool.Grip
		tool:SetAttribute("BaseGrip", base)
	end
	local back = base * CFrame.Angles(math.rad(-70), 0, 0)
	local front = base * CFrame.Angles(math.rad(80), 0, 0)
	tool.Grip = back
	local v = Instance.new("CFrameValue")
	v.Value = back
	v.Changed:Connect(function(cf)
		if tool.Parent then
			tool.Grip = cf
		end
	end)
	local t1 =
		TweenService:Create(v, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Value = front })
	t1:Play()
	t1.Completed:Once(function()
		local t2 = TweenService:Create(v, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Value = base })
		t2:Play()
		t2.Completed:Once(function()
			v:Destroy()
		end)
	end)
end

local lastSwing = 0
function BatSwing.swingBat(tool: Tool)
	local char, hum, root = ToyParts.charParts()
	if not (char and hum and root) or hum.Health <= 0 then
		return
	end
	if os.clock() - lastSwing < T.Bat.Cooldown then
		return
	end
	lastSwing = os.clock()
	-- turn toward the nearest bug / dummy close by (not while climbing: you face the trunk)
	local best, bestD = nil, 11
	for _, b in BatSwing.myBugs() do
		local p = b:GetPivot().Position
		local d = (p - root.Position).Magnitude
		if d < bestD then
			best, bestD = p, d
		end
	end
	for _, t in BatSwing.dummyTorsos() do
		local d = (t.Position - root.Position).Magnitude
		if d < bestD then
			best, bestD = t.Position, d
		end
	end
	if RC.BatPvP and RC.BatPvP.On then -- other players too
		for _, other in Players:GetPlayers() do
			local r = other ~= player
				and other.Character
				and other.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if r then
				local d = (r.Position - root.Position).Magnitude
				if d < bestD then
					best, bestD = r.Position, d
				end
			end
		end
	end
	if best and player:GetAttribute("ClimbingNow") ~= true then
		local flat = Vector3.new(best.X, root.Position.Y, best.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end
	BatSwing.playSwing()
	sweepBat(tool)
	ToyParts.sound(RC.Sfx.Swing, root, 0.5, 0.9)
	task.delay(0.11, function()
		if not root.Parent then
			return
		end
		local look = root.CFrame.LookVector
		local a = root.Position + look * 0.5
		local b = root.Position + look * (T.Bat.Reach + 1.5)
		-- my bugs near the swing (a capsule in front of me, a bit taller than me)
		local swatted = false
		for _, bug in BatSwing.myBugs() do
			local p = bug:GetPivot().Position
			local ab = b - a
			local k = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			local closest = a + ab * k
			local off = p - closest
			if Vector3.new(off.X, 0, off.Z).Magnitude <= T.Bat.Radius and math.abs(off.Y) <= T.Bat.Radius + 2 then
				if bugsRemote then
					bugsRemote:FireServer("Swat", bug)
				end
				swatted = true
			end
		end
		-- a dummy (or another player) in front of me
		local f = workspace:FindFirstChild("RagdollDummies")
		local include: { Instance } = {}
		if f then
			table.insert(include, f)
		end
		local chars = {}
		if RC.BatPvP and RC.BatPvP.On then
			for _, other in Players:GetPlayers() do
				if other ~= player and other.Character then
					table.insert(include, other.Character)
					chars[other.Character] = true
				end
			end
		end
		if #include > 0 then
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = include
			local center = root.Position + look * T.Bat.Reach + Vector3.new(0, 0.5, 0)
			for _, p in workspace:GetPartBoundsInRadius(center, T.Bat.Radius, params) do
				local m = p:FindFirstAncestorOfClass("Model")
				while m and m.Parent and m.Parent ~= f and m.Parent:IsA("Model") and not chars[m] do
					m = m.Parent :: Model
				end
				if m and (m.Parent == f or chars[m]) then
					local partName = (p.Parent == m and p.Name ~= "HumanoidRootPart") and p.Name or "UpperTorso"
					ragdollRemote:FireServer("Bat", m, partName)
					swatted = true
					break
				end
			end
		end
		local _ = swatted
	end)
end

return BatSwing
