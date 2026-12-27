--!strict
-- Grabbing, holding and throwing.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims
local player = Players.LocalPlayer
local mouse = player:GetMouse()
local camera = workspace.CurrentCamera
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)
local Animations = require(script.Parent.Animations)
local MyBody = require(script.Parent.MyBody)

local Hand: any = {}

-- ✋ the Hand
function Hand.touchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

Hand.pointerTouch = nil :: InputObject? -- (punch test) the finger holding a dummy: aim follows it
local function aimRay(): Ray
	local last = UserInputService:GetLastInputType()
	if Hand.pointerTouch then
		return camera:ScreenPointToRay(Hand.pointerTouch.Position.X, Hand.pointerTouch.Position.Y)
	end
	if Hand.touchOnly() or last == Enum.UserInputType.Gamepad1 then
		local vs = camera.ViewportSize
		return camera:ViewportPointToRay(vs.X / 2, vs.Y * 0.45)
	end
	return mouse.UnitRay
end

local function aimDir(): Vector3
	local r = aimRay()
	return r.Direction.Unit
end

function Hand.dropIt(throw: boolean)
	if not RagdollState.holding then
		return
	end
	local dummy = RagdollState.holding.dummy
	if throw and dummy and dummy.Parent then
		local dir = aimDir()
		local v = dir * RC.Hand.Throw + Vector3.new(0, RC.Hand.ThrowUp, 0)
		local hist = RagdollState.holding.hist
		if RC.Lite and hist and #hist >= 2 then
			-- it flies the way and as fast as you swung it
			local a, b = hist[1], hist[#hist]
			local swing = (b[2] - a[2]) / math.max(b[1] - a[1], 1 / 60)
			local S = RC.SwingThrow
			swing *= S.Mult
			if swing.Magnitude > S.Max then
				swing = swing.Unit * S.Max
			end
			v = swing + dir * S.Forward + Vector3.new(0, S.Up, 0)
		end
		for _, p in RagdollState.bodyParts(dummy) do
			p.AssemblyLinearVelocity = v * (0.85 + math.random() * 0.3)
		end
		local t = RagdollState.torsoOf(dummy)
		if t then
			t.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
		end
		Animations.playSlice("Punch", A.Punch.Right[1], A.Punch.Right[2], A.Punch.Speed, 0.15)
	end
	MyBody.clearHold()
	remote:FireServer("Drop", throw)
end

function Hand.tryGrab()
	if RagdollState.holding then
		Hand.dropIt(false)
		return
	end
	local char, hum, root = RagdollState.charParts()
	if not (char and hum and root) or hum.Health <= 0 or RagdollState.ragdolled or RagdollState.gettingUp then
		return
	end
	if os.clock() - RagdollState.grabPending < 0.3 then
		return
	end
	local folder = workspace:FindFirstChild("RagdollDummies")
	if not folder then
		return
	end
	local ray = aimRay()
	RagdollState.rayParams.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(ray.Origin, ray.Direction.Unit * (RC.Hand.Range + 40), RagdollState.rayParams)
	local part = hit and hit.Instance
	local model = part and part:FindFirstAncestorOfClass("Model")
	while model and model.Parent and model.Parent ~= folder and model.Parent:IsA("Model") do
		model = model.Parent :: Model
	end
	if not (hit and part and model and model.Parent == folder) then
		return
	end
	if (hit.Position - root.Position).Magnitude > RC.Hand.Range then
		return
	end
	if part.Parent ~= model or part.Name == "HumanoidRootPart" then
		part = RagdollState.torsoOf(model)
	end
	if not part then
		return
	end
	RagdollState.grabPending = os.clock()
	RagdollState.holdDist = math.clamp((hit.Position - root.Position).Magnitude, RC.Hand.Distance, RC.Hand.MaxDistance)
	remote:FireServer("Grab", model, part.Name, (part :: BasePart).CFrame:PointToObjectSpace(hit.Position))
end

-- keep what I hold floating in front of me
RunService.RenderStepped:Connect(function()
	if not RagdollState.holding then
		return
	end
	local char, hum, root = RagdollState.charParts()
	if not (char and hum and root) or not RagdollState.holding.align.Parent then
		MyBody.clearHold()
		return
	end
	local head = char:FindFirstChild("Head") :: BasePart?
	-- a bit right of and above your head, so your own body doesn't hide what you hold
	local from = (head and head.Position or root.Position) + camera.CFrame.RightVector * 1.6 + Vector3.new(0, 1, 0)
	RagdollState.holding.align.Position = from + aimDir() * RagdollState.holdDist
	-- the last ~0.12 s of where I held it (for the swing throw)
	local hist = RagdollState.holding.hist or {}
	RagdollState.holding.hist = hist
	local t = os.clock()
	table.insert(hist, { t, RagdollState.holding.align.Position })
	while #hist > 2 and t - hist[1][1] > 0.12 do
		table.remove(hist, 1)
	end
end)

return Hand
