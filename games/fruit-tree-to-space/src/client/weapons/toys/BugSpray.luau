--!strict
-- The spray: a mist that reaches bugs in front of you.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = SkyTree:WaitForChild("Remotes")
local bugsRemote = remotes:WaitForChild("Bugs", 30) :: RemoteEvent?
local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local ToyParts = require(script.Parent.ToyParts)
local ToySlots = require(script.Parent.ToySlots)
local BatSwing = require(script.Parent.BatSwing)
local FruitThrow = require(script.Parent.FruitThrow)

local BugSpray = {}

-- the spray: hold = a mist in front of you; each puff that reaches one of my bugs shrinks it
BugSpray.S = Config.Bugs.Spray
local spraying: Tool? = nil
local mistPart = Instance.new("Part")
mistPart.Name = "SprayMist"
mistPart.Anchored = true
mistPart.CanCollide = false
mistPart.CanQuery = false
mistPart.CanTouch = false
mistPart.Transparency = 1
mistPart.Size = Vector3.new(0.2, 0.2, 0.2)
local mist = Instance.new("ParticleEmitter")
mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
mist.EmissionDirection = Enum.NormalId.Front
mist.Rate = 70
mist.Lifetime = NumberRange.new(0.35, 0.55)
mist.Speed = NumberRange.new(16, 24)
mist.SpreadAngle = Vector2.new(14, 14)
mist.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.6) })
mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
mist.Color = ColorSequence.new(rgb(225, 255, 235), rgb(170, 240, 200))
mist.LightEmission = 0.3
mist.Drag = 3
mist.Enabled = false
mist.Parent = mistPart
mistPart.Parent = workspace -- (local only: every client makes its own)

local hiss: Sound? = nil
local ik: IKControl? = nil
local ikTarget: Attachment? = nil
local function sprayLook(root: BasePart): Vector3
	local look = root.CFrame.LookVector
	return Vector3.new(look.X, 0, look.Z).Unit
end

local lastPuff = 0
RunService.Heartbeat:Connect(function()
	local tool = spraying
	local char, hum, root = ToyParts.charParts()
	if not (tool and tool.Parent == char and char and hum and root and hum.Health > 0) then
		if mist.Enabled then
			mist.Enabled = false
		end
		if hiss then
			hiss:Stop()
		end
		if ik then
			ik.Weight = 0
		end
		spraying = nil
		return
	end
	-- face the nearest of my bugs in range (not while climbing: you face the trunk)
	local best, bestD = nil, BugSpray.S.Range + 2
	for _, b in BatSwing.myBugs() do
		local p = b:GetPivot().Position
		local d = (p - root.Position).Magnitude
		if d < bestD then
			best, bestD = p, d
		end
	end
	if best and player:GetAttribute("ClimbingNow") ~= true and hum.MoveDirection.Magnitude < 0.1 then
		local flat = Vector3.new(best.X, root.Position.Y, best.Z)
		if (flat - root.Position).Magnitude > 0.5 then
			root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, flat), 0.35)
		end
	end
	local look = sprayLook(root)
	local tip = tool:FindFirstChild("Tip", true) :: Attachment?
	local from = tip and tip.WorldPosition or (root.Position + Vector3.new(0, 1, 0) + look)
	-- aim a bit toward the bug's height (bugs crawl up the trunk)
	local aimDir = look
	if best then
		local to = best - from
		if to.Magnitude > 0.5 then
			local flat = Vector3.new(to.X, 0, to.Z)
			if flat.Magnitude < 0.1 or flat.Unit:Dot(look) > 0.5 then
				aimDir = to.Unit
			end
		end
	end
	mistPart.CFrame = CFrame.lookAt(from, from + aimDir)
	mist.Enabled = true
	if not hiss then
		hiss = Instance.new("Sound")
		hiss.SoundId = BugSpray.S.Sfx[1]
		hiss.Looped = true
		hiss.Volume = 0.35
		hiss.Parent = mistPart
	end
	if not (hiss :: Sound).IsPlaying then
		(hiss :: Sound):Play()
	end
	-- the arm points the can where you spray
	local upper = char:FindFirstChild("RightUpperArm")
	local hand = char:FindFirstChild("RightHand")
	if upper and hand then
		if not (ik and ik.Parent == hum) then
			ikTarget = Instance.new("Attachment");
			(ikTarget :: Attachment).Name = "SprayAim"
			(ikTarget :: Attachment).Parent = workspace.Terrain
			ik = Instance.new("IKControl")
			local k = ik :: IKControl
			k.Type = Enum.IKControlType.Position
			k.ChainRoot = upper
			k.EndEffector = hand
			k.Target = ikTarget
			k.SmoothTime = 0.05
			k.Parent = hum
		end
		(ikTarget :: Attachment).WorldPosition = root.Position + Vector3.new(0, 1.2, 0) + aimDir * 3.5
		(ik :: IKControl).Weight = 0.9
	end
	-- the puffs
	if os.clock() - lastPuff < BugSpray.S.Interval then
		return
	end
	lastPuff = os.clock()
	local cosCone = math.cos(math.rad(BugSpray.S.Cone))
	for _, b in BatSwing.myBugs() do
		local p = b:GetPivot().Position
		local to = p - from
		local d = to.Magnitude
		if d <= BugSpray.S.Range and (d < 1.5 or to.Unit:Dot(aimDir) >= cosCone) then
			if bugsRemote then
				bugsRemote:FireServer("Spray", b)
			end
		end
	end
end)

local hooked = setmetatable({}, { __mode = "k" })
local function watchTool(tool: Instance)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	local kind = tool:GetAttribute("Toy")
	if kind ~= "Bat" and kind ~= "Fruit" and kind ~= "Spray" then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(function()
		if kind == "Bat" then
			BatSwing.swingBat(tool :: Tool)
		elseif kind == "Spray" then
			spraying = tool :: Tool
		else
			FruitThrow.throwFruit(tool :: Tool)
		end
	end)
	tool.Deactivated:Connect(function()
		if kind == "Spray" and spraying == tool then
			spraying = nil
		end
	end)
	tool.Unequipped:Connect(function()
		if spraying == tool then
			spraying = nil
		end
	end)
	tool.Equipped:Connect(ToySlots.refreshHeld)
	tool.Unequipped:Connect(ToySlots.refreshHeld)
end
local function watchContainer(c: Instance)
	for _, t in c:GetChildren() do
		watchTool(t)
	end
	c.ChildAdded:Connect(watchTool)
end
player.CharacterAdded:Connect(function(char)
	watchContainer(char)
	task.defer(function()
		local bp = player:FindFirstChildOfClass("Backpack")
		if bp then
			watchContainer(bp)
		end
	end)
end)
if player.Character then
	watchContainer(player.Character)
end
do
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		watchContainer(bp)
	end
end

return BugSpray
