--!strict
-- Loosening and tightening a body, and pushing it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local A = RC.Anims

local RagdollState = require(script.Parent.RagdollState)

local BodyControl = {}

-- old Motor6D rigs: cone (Up) + twist limits per joint; attachments turned so the cone runs down the bone
local LIMITS = {
	Neck = { 35, 25 },
	Waist = { 25, 15 },
	LeftShoulder = { 110, 45 },
	RightShoulder = { 110, 45 },
	LeftElbow = { 110, 10 },
	RightElbow = { 110, 10 },
	LeftWrist = { 40, 15 },
	RightWrist = { 40, 15 },
	LeftHip = { 80, 30 },
	RightHip = { 80, 30 },
	LeftKnee = { 110, 10 },
	RightKnee = { 110, 10 },
	LeftAnkle = { 30, 10 },
	RightAnkle = { 30, 10 },
	["Left Shoulder"] = { 110, 45 },
	["Right Shoulder"] = { 110, 45 },
	["Left Hip"] = { 80, 30 },
	["Right Hip"] = { 80, 30 },
}
local DOWN_BONE = CFrame.Angles(0, 0, -math.pi / 2)

-- joint friction (torque) while limp: heavy limbs instead of floppy noodles (x RC.JointFriction)
-- (R15 limbs weigh ~0.2-2.2, so these stay a fraction of gravity: they slow the swing, never hold it)
local FRICTION = {
	Neck = 25,
	Waist = 60,
	LeftShoulder = 30,
	RightShoulder = 30,
	LeftElbow = 12,
	RightElbow = 12,
	LeftWrist = 3,
	RightWrist = 3,
	LeftHip = 45,
	RightHip = 45,
	LeftKnee = 18,
	RightKnee = 18,
	LeftAnkle = 4,
	RightAnkle = 4,
	["Left Shoulder"] = 30,
	["Right Shoulder"] = 30,
	["Left Hip"] = 45,
	["Right Hip"] = 45,
}
local LIMP = PhysicalProperties.new(0.7, RC.LimbFriction or 0.9, RC.LimbBounce or 0, 1, 100)

local ANIM = {} -- [key] = Animation
for key, a in A do
	local anim = Instance.new("Animation")
	anim.Name = key
	anim.AnimationId = a.Id
	ANIM[key] = anim
end

local function isRoot(m: Instance): boolean
	return m.Name == "Root" or m.Name == "RootJoint"
end

function BodyControl.say(player: Player, text: string)
	if RagdollState.notify then
		RagdollState.notify:FireClient(player, text)
	end
end

function BodyControl.rootOf(model: Model): BasePart?
	return model:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function BodyControl.torsoOf(model: Model): BasePart?
	return (
		model:FindFirstChild("UpperTorso")
		or model:FindFirstChild("Torso")
		or BodyControl.rootOf(model)
	) :: BasePart?
end

local function pick(list: { string }): string
	return list[math.random(1, #list)]
end

-- the body parts (not accessory handles, not the root)
function BodyControl.bodyParts(model: Model): { BasePart }
	local list = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			table.insert(list, p)
		end
	end
	return list
end

local function friction(name: string): number
	return (FRICTION[name] or 10) * (RC.JointFriction or 1)
end

function BodyControl.Prepare(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		hum.RequiresNeck = false
	end
	if model:GetAttribute("RagdollReady") then
		return
	end
	model:SetAttribute("RagdollReady", true)
	for _, m in model:GetDescendants() do
		local p0, p1
		if m:IsA("Motor6D") and not isRoot(m) and m.Part0 and m.Part1 then
			p0, p1 = m.Part0, m.Part1
			if not m:FindFirstChild("RagdollSocket") then
				local a0 = Instance.new("Attachment")
				a0.Name = "RagA_" .. m.Name
				a0.CFrame = m.C0 * DOWN_BONE
				a0.Parent = m.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "RagB_" .. m.Name
				a1.CFrame = m.C1 * DOWN_BONE
				a1.Parent = m.Part1
				local s = Instance.new("BallSocketConstraint")
				s.Name = "RagdollSocket"
				s.Attachment0 = a0
				s.Attachment1 = a1
				local lim = LIMITS[m.Name] or { 45, 20 }
				s.LimitsEnabled = true
				s.UpperAngle = lim[1]
				s.TwistLimitsEnabled = true
				s.TwistLowerAngle = -lim[2]
				s.TwistUpperAngle = lim[2]
				s.Enabled = false
				s.Parent = m
			end
		elseif m:IsA("AnimationConstraint") and not isRoot(m) and m.Attachment0 and m.Attachment1 then
			p0, p1 = m.Attachment0.Parent, m.Attachment1.Parent
		end
		-- the two parts of a joint never collide with each other (no jitter at the joint)
		if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") then
			local nc = Instance.new("NoCollisionConstraint")
			nc.Name = "RagdollNoCollide"
			nc.Part0 = p0
			nc.Part1 = p1
			nc.Parent = p1
		end
	end
end

function BodyControl.setOwner(model: Model, owner: Player?)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and not p.Anchored and p:IsDescendantOf(workspace) then
			pcall(p.SetNetworkOwner, p, owner)
		end
	end
end

function BodyControl.track(model: Model, key: string): AnimationTrack?
	local t = RagdollState.tracks[model]
	if not t then
		t = {}
		RagdollState.tracks[model] = t
	end
	if t[key] then
		return t[key]
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not (animator and ANIM[key]) then
		return nil
	end
	local ok, tr = pcall(animator.LoadAnimation, animator, ANIM[key])
	if ok and tr then
		tr.Priority = Enum.AnimationPriority.Action4
		tr.Looped = false
		t[key] = tr
		return tr
	end
	return nil
end

-- play a slice [from, to] of a long generated clip
function BodyControl.playSlice(model: Model, key: string, from: number, to: number, speed: number, fadeOut: number?)
	local tr = BodyControl.track(model, key)
	if not tr then
		return nil
	end
	tr:Play(0.05, 1, speed)
	tr.TimePosition = from
	local stamp = os.clock()
	tr:SetAttribute("Stamp", stamp)
	task.delay((to - from) / speed, function()
		if tr:GetAttribute("Stamp") == stamp and tr.IsPlaying then
			tr:Stop(fadeOut or 0.2)
		end
	end)
	return tr
end

function BodyControl.stopTracks(model: Model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, tr in animator:GetPlayingAnimationTracks() do
			tr:Stop(0.1)
		end
	end
end

-- a dummy's own sounds (played on the server, everyone hears them)
function BodyControl.sfx(model: Model, list: { string }, volume: number, part: BasePart?)
	local at = part or BodyControl.torsoOf(model)
	if not at then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = pick(list)
	s.Volume = volume
	s.PlaybackSpeed = 0.9 + math.random() * 0.25
	s.RollOffMaxDistance = 110
	s.RollOffMinDistance = 8
	s.Parent = at
	s:Play()
	task.delay(3, function()
		s:Destroy()
	end)
end

function BodyControl.isRagdolled(model: Model): boolean
	return RagdollState.active[model] ~= nil
end
BodyControl.IsRagdolled = BodyControl.isRagdolled

-- the push: the hit limb flies most, the torso follows, the rest trails -> the body twists the way
-- it was hit (a plank flies when every part gets the same speed)
function BodyControl.shove(model: Model, J: Vector3, hitPart: BasePart?, hitPos: Vector3?)
	local torso = BodyControl.torsoOf(model)
	local lower = model:FindFirstChild("LowerTorso")
	for _, p in BodyControl.bodyParts(model) do
		local k = 0.45
		if p == hitPart then
			k = 1.25
		elseif p == torso or p == lower then
			k = 0.85
		end
		local jitter = Vector3.new(math.random() - 0.5, math.random() * 0.4, math.random() - 0.5) * 4
		p.AssemblyLinearVelocity = p.AssemblyLinearVelocity * 0.25 + J * k + jitter
	end
	if torso and J.Magnitude > 1 then
		local arm = (hitPos or (hitPart and hitPart.Position) or torso.Position) - torso.Position
		local spin = arm:Cross(J.Unit) * (J.Magnitude * 0.18)
		local wob = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (RC.SelfPush.Spin or 6)
		torso.AssemblyAngularVelocity = torso.AssemblyAngularVelocity * 0.3 + spin + wob
	end
end

function BodyControl.loosen(model: Model, st)
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") and not isRoot(d) then
			local s = d:FindFirstChild("RagdollSocket")
			if s then
				d.Enabled = false
				local b = s :: BallSocketConstraint
				b.Enabled = true
				st.fric[b] = b.MaxFrictionTorque
				b.MaxFrictionTorque = friction(d.Name)
			end
		elseif d:IsA("AnimationConstraint") and not isRoot(d) then
			d.Enabled = false
		elseif d:IsA("BallSocketConstraint") and d.Name ~= "RagdollSocket" then
			st.fric[d] = d.MaxFrictionTorque
			d.MaxFrictionTorque = friction((string.gsub(d.Name, "BallSocket$", "")))
		end
	end
	local root = BodyControl.rootOf(model)
	for _, p in BodyControl.bodyParts(model) do
		st.saved[p] = p.CanCollide
		st.props[p] = p.CustomPhysicalProperties or false
		p.CanCollide = true
		p.CustomPhysicalProperties = LIMP
	end
	if root then
		st.saved[root] = root.CanCollide
		root.CanCollide = false
	end
end

function BodyControl.tighten(model: Model, st)
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local s = d:FindFirstChild("RagdollSocket")
			if s then
				(s :: BallSocketConstraint).Enabled = false
				d.Enabled = true
			end
		elseif d:IsA("AnimationConstraint") then
			d.Enabled = true
		end
	end
	for b, v in st.fric do
		if b.Parent then
			b.MaxFrictionTorque = v
		end
	end
	for p, cc in st.saved do
		if p.Parent then
			p.CanCollide = cc
		end
	end
	for p, pp in st.props do
		if p.Parent then
			p.CustomPhysicalProperties = pp or nil
		end
	end
end

return BodyControl
