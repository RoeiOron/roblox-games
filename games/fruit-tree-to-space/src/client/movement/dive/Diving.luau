--!strict
-- The dive itself: camera, steering, rings and landing.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local diveRemote = remotes:WaitForChild("Dive") :: RemoteEvent
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local D = Config.Dive

local Tunnels = require(script.Parent.Tunnels)
type Tunnel = Tunnels.Tunnel

type Dive = Tunnels.Dive

local Rings = require(script.Parent.Rings)
local Portals = require(script.Parent.Portals)
local DiveReward = require(script.Parent.DiveReward)
local DiveLesson = require(script.Parent.DiveLesson)

local Diving = {}

local dive: Dive? = nil
local lastEnd = 0
local lastTreeContact = 0
local CHASE_BIND = "SkyTreeDiveChase"

local function setCharacterGroup(character: Model, group: string)
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = group
		end
	end
end

-- the real ground under the tunnel: floors (World.Layers) and branches / roots don't count
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
groundParams.CollisionGroup = "Climber"
local function groundBelow(character: Model, pos: Vector3): number?
	local ignore: { Instance } = { character }
	local world = workspace:FindFirstChild("World")
	local layers = world and world:FindFirstChild("Layers")
	if layers then
		table.insert(ignore, layers)
	end
	groundParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(pos, Vector3.new(0, -4000, 0), groundParams)
	return hit and hit.Position.Y or nil
end

-- chase camera: above you and out to the side, looking down along the trunk, so the bark rushes past
-- on one side of the screen. A slight sway.
local function chaseCFrame(d: Dive): CFrame
	local at = d.root.Position
	local side = d.facing:Cross(Vector3.yAxis)
	local pos = at + Vector3.new(0, D.ChaseUp, 0) - d.facing * D.ChaseOut + side * D.ChaseSide
	-- top speed = a little shake
	local shake = math.max(0, d.k - 0.55) * 0.9
	if shake > 0 then
		pos += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * shake
	end
	local look = CFrame.lookAt(pos, at - Vector3.new(0, 20, 0) + d.facing * 5)
	return look * CFrame.Angles(0, 0, math.sin((os.clock() - d.t0) * 1.8) * 0.05)
end

-- the comet: a wide glowing trail + sparkles + a light, all on the root
local function addComet(root: BasePart, hue: number): { Instance }
	local fx = {}
	local a0 = Instance.new("Attachment")
	a0.Name = "DiveTrailA"
	a0.Position = Vector3.new(-2.2, 0, 0)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "DiveTrailB"
	a1.Position = Vector3.new(2.2, 0, 0)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.FaceCamera = true
	trail.Lifetime = 0.45
	trail.MinLength = 0.05
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.35, Color3.fromHSV(hue, 0.45, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV((hue + 0.12) % 1, 0.7, 1)),
	})
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.15) })
	trail.Parent = root
	local sparkAtt = Instance.new("Attachment")
	sparkAtt.Name = "DiveSparks"
	sparkAtt.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 70
	pe.Speed = NumberRange.new(2, 7)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.35, 0.7)
	pe.Size = NumberSequence.new(1, 0)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromHSV(hue, 0.5, 1))
	pe.Parent = sparkAtt
	local light = Instance.new("PointLight")
	light.Name = "DiveLight"
	light.Color = Color3.fromHSV(hue, 0.4, 1)
	light.Brightness = 3
	light.Range = 18
	light.Parent = root
	for _, x in { a0, a1, trail, sparkAtt, light } do
		table.insert(fx, x)
	end
	return fx
end

local function startDive(t: Tunnel, character: Model, hum: Humanoid, root: BasePart)
	local from = Vector3.new(t.axis.X, root.Position.Y, t.axis.Z)
	-- (the ground may not be streamed in yet when you're way up: then the tree's base height)
	local groundY = groundBelow(character, from) or t.bottomY
	if root.Position.Y - groundY < D.MinDrop + 14 then
		return
	end
	local drop = root.Position.Y - groundY
	-- acceleration: start slow, speed up the whole way, same total time as a steady dive
	local vavg = math.max(D.MinSpeed, drop / D.Duration)
	local T = drop / vavg
	local v0 = vavg * D.StartSpeed
	local acc = 2 * (drop - v0 * T) / (T * T)
	local speed = v0
	local facing = Vector3.new(t.center.X - t.axis.X, 0, t.center.Z - t.axis.Z)
	facing = facing.Magnitude > 0.1 and facing.Unit or Vector3.new(0, 0, -1)

	player:SetAttribute("DivingNow", true) -- (local only: the HUD leaves the collision group alone)
	setCharacterGroup(character, "Diver") -- through the floors, branches, everything
	hum.PlatformStand = true

	local att = Instance.new("Attachment")
	att.Name = "DiveAttachment"
	att.Parent = root
	local linear = Instance.new("LinearVelocity")
	linear.Attachment0 = att
	linear.MaxForce = math.huge
	linear.RelativeTo = Enum.ActuatorRelativeTo.World
	linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	linear.VectorVelocity = Vector3.new(0, -speed, 0)
	linear.Parent = root
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.RigidityEnabled = true
	align.CFrame = CFrame.lookAt(Vector3.zero, facing) * CFrame.Angles(math.rad(-160), 0, 0) -- head first
	align.Parent = root

	local d: Dive = {
		tunnel = t,
		t0 = os.clock(),
		groundY = groundY,
		speed = speed,
		lastY = root.Position.Y,
		facing = facing,
		v0 = v0,
		acc = acc,
		vEnd = v0 + acc * T,
		k = 0,
		linear = linear,
		align = align,
		att = att,
		fx = addComet(root, t.hue),
		fov0 = camera.FieldOfView,
		hum = hum,
		root = root,
		character = character,
	}
	dive = d
	DiveReward.earn.Visible = false
	DiveLesson.tip.Enabled = false

	if camera.CameraType == Enum.CameraType.Custom then
		local fromCf = camera.CFrame
		camera.CameraType = Enum.CameraType.Scriptable
		RunService:BindToRenderStep(CHASE_BIND, Enum.RenderPriority.Camera.Value + 1, function()
			if not d.root.Parent then
				return
			end
			local k = math.clamp((os.clock() - d.t0) / 0.3, 0, 1)
			local target = chaseCFrame(d)
			camera.CFrame = k < 1 and fromCf:Lerp(target, k * k * (3 - 2 * k)) or target
			-- the view widens as you speed up
			local fov = D.ChaseFov + (D.FovMax - D.ChaseFov) * d.k
			camera.FieldOfView = k < 1 and d.fov0 + (fov - d.fov0) * k or fov
		end)
	end
	diveRemote:FireServer("Start")
end

local function endDive()
	local d = dive
	if not d then
		return
	end
	dive = nil
	lastEnd = os.clock()
	d.linear:Destroy()
	d.align:Destroy()
	d.att:Destroy()
	for _, x in d.fx do
		if x:IsA("ParticleEmitter") then
			x.Enabled = false
		end
	end
	for _, x in d.fx do
		local pe = x:FindFirstChildOfClass("ParticleEmitter")
		if pe then
			pe.Enabled = false
		end
	end
	task.delay(0.5, function()
		for _, x in d.fx do
			x:Destroy()
		end
	end)

	local hum, root = d.hum, d.root
	if hum.Parent and root.Parent then
		-- back on your feet (facing the tree) for the last few studs. Faller group: the HUD's
		-- fall-through code lands you and puts you back in Default once you're clear of the roots
		hum.PlatformStand = false
		setCharacterGroup(d.character, "Faller")
		root.CFrame = CFrame.lookAt(root.Position, root.Position + d.facing)
		root.AssemblyLinearVelocity = Vector3.new(0, -45, 0)
		root.AssemblyAngularVelocity = Vector3.zero
		task.spawn(function()
			local t = os.clock()
			while hum.Parent and hum.FloorMaterial == Enum.Material.Air and os.clock() - t < 2 do
				task.wait()
			end
			diveRemote:FireServer("Land") -- the server measures the drop itself, then sends "Reward"
		end)
	end
	player:SetAttribute("DivingNow", false)

	-- the camera pulls back out, then Roblox's camera takes over again
	RunService:UnbindFromRenderStep(CHASE_BIND)
	if camera.CameraType == Enum.CameraType.Scriptable then
		local fromCf = camera.CFrame
		local t0 = os.clock()
		RunService:BindToRenderStep(CHASE_BIND, Enum.RenderPriority.Camera.Value + 1, function()
			local k = math.clamp((os.clock() - t0) / 0.35, 0, 1)
			local at = root.Parent and root.Position or fromCf.Position
			local back = CFrame.lookAt(at + Vector3.new(0, 12, 0) - d.facing * 18, at)
			camera.CFrame = fromCf:Lerp(back, k * k * (3 - 2 * k))
			if k >= 1 then
				RunService:UnbindFromRenderStep(CHASE_BIND)
				camera.CameraType = Enum.CameraType.Custom
			end
		end)
	end
	TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { FieldOfView = d.fov0 }):Play()
end

-- tunnels / portals / rings: 4x a second (every frame while diving)
task.spawn(function()
	while true do
		if not dive then
			local ok, err = pcall(Portals.refreshWorld)
			if not ok then
				warn("[Dive] refresh:", err)
			end
		end
		task.wait(0.25)
	end
end)

-- was I just ON a tree? (climbing, or standing on any part of a tree: its top, a branch...)
local downParams = RaycastParams.new()
downParams.FilterType = Enum.RaycastFilterType.Exclude
local lastContactCheck = 0
local function updateTreeContact(character: Model, hum: Humanoid, root: BasePart)
	if player:GetAttribute("ClimbingNow") then
		lastTreeContact = os.clock()
		return
	end
	if hum.FloorMaterial == Enum.Material.Air or os.clock() - lastContactCheck < 0.1 then
		return
	end
	lastContactCheck = os.clock()
	downParams.FilterDescendantsInstances = { character }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), downParams)
	local plots = workspace:FindFirstChild("SkyTreePlots")
	local tree = hit and hit.Instance:FindFirstAncestor("Tree")
	if tree and plots and tree:IsDescendantOf(plots) then
		lastTreeContact = os.clock()
	end
end

-- "Jump to earn $X": up on a tree (or on a floor near a portal), high enough
local lastEarn = 0
local function updateEarn(root: BasePart)
	if os.clock() - lastEarn < 0.2 then
		return
	end
	lastEarn = os.clock()
	local pos = root.Position
	local best: Tunnel? = nil
	local nearPortal = false
	for _, t in Tunnels.tunnelList do
		local flat = Vector3.new(pos.X - t.center.X, 0, pos.Z - t.center.Z).Magnitude
		if flat < D.TreeReach then
			best = t
			for _, y in t.floors do
				if math.abs(pos.Y - y) < 8 and Vector3.new(pos.X - t.axis.X, 0, pos.Z - t.axis.Z).Magnitude < 22 then
					nearPortal = true
				end
			end
		end
	end
	local onTree = player:GetAttribute("ClimbingNow") == true or os.clock() - lastTreeContact < 1
	local drop = best and (pos.Y - best.bottomY) or 0
	if best and (onTree or nearPortal) and drop >= D.EarnLabelMin then
		local tier = math.max(player:GetAttribute("TreeTier") or 1, 1)
		local level = math.max(player:GetAttribute("TreeLevel") or 1, 1)
		-- someone else's tree: priced by THEIR tree (server does the same)
		local oid = best.plot:GetAttribute("OwnerId")
		if oid and oid ~= 0 and oid ~= player.UserId and best.plot:GetAttribute("TreeTier") then
			tier = math.max(best.plot:GetAttribute("TreeTier") or 1, 1)
			level = math.max(best.plot:GetAttribute("TreeLevel") or 1, 1)
		end
		local coins = Config.DiveReward(tier, level, drop) * Config.SellMultiplier(player)
		DiveReward.earnValue.Text = "$" .. Config.Abbrev(coins)
		-- (on the rings' side the sign can be behind your camera: the label says it too)
		local aligned = DiveLesson.showLesson(onTree and best or nil, pos)
		DiveReward.earnTop.Text = DiveLesson.diveLearned() and "🪂 Jump to earn"
			or (aligned and "🪂 JUMP NOW into the rings to earn" or "🪂 Jump into the rings to earn")
		DiveReward.placeEarn()
		DiveReward.earn.Visible = true
	else
		DiveReward.earn.Visible = false
		DiveLesson.showLesson(nil, pos)
	end
end

local function inPortal(pos: Vector3): Tunnel?
	for _, t in Tunnels.tunnelList do
		if Vector3.new(pos.X - t.axis.X, 0, pos.Z - t.axis.Z).Magnitude < D.PortalRadius then
			for _, y in t.floors do
				if pos.Y > y - 1 and pos.Y < y + 7 then
					return t
				end
			end
		end
	end
	return nil
end

RunService.Heartbeat:Connect(function()
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?

	if dive then
		if not (hum and root) or hum.Health <= 0 or hum ~= dive.hum then
			endDive()
			return
		end
		Portals.refreshWorld()
		local pos = root.Position
		local axis = dive.tunnel.axis
		-- speeding up
		dive.speed = math.min(dive.v0 + dive.acc * (os.clock() - dive.t0), dive.vEnd)
		dive.k = math.clamp((dive.speed - dive.v0) / math.max(dive.vEnd - dive.v0, 1), 0, 1)
		-- straight down the middle of the tunnel
		dive.linear.VectorVelocity = Vector3.new((axis.X - pos.X) * 8, -dive.speed, (axis.Z - pos.Z) * 8)
		for _, ring in Rings.used do
			if ring.plotName == dive.tunnel.plot.Name and ring.y <= dive.lastY + 1 and ring.y > pos.Y then
				ring.flashAt = os.clock()
			end
		end
		dive.lastY = pos.Y
		if pos.Y <= dive.groundY + 12 or os.clock() - dive.t0 > 15 then
			endDive()
		end
		return
	end

	if not (hum and root) or hum.Health <= 0 then
		DiveReward.earn.Visible = false
		return
	end
	updateTreeContact(character :: Model, hum, root)
	updateEarn(root)
	if player:GetAttribute("ClimbingNow") or os.clock() - lastEnd < 0.8 then
		return
	end
	-- a ragdolled body just falls (RagdollService); it never starts a dive
	if (character :: Model):GetAttribute("Ragdolled") then
		return
	end

	-- 1) a floor portal: walk or jump in
	local portalTunnel = inPortal(root.Position)
	if portalTunnel then
		startDive(portalTunnel, character :: Model, hum, root)
		return
	end
	if hum.FloorMaterial ~= Enum.Material.Air then
		return
	end

	-- 2) launched by a Grow: dive at the top of the arc, in that tree's tunnel
	local launchedAt = player:GetAttribute("LaunchedAt")
	if typeof(launchedAt) == "number" and os.clock() - launchedAt < 4 then
		if root.AssemblyLinearVelocity.Y < 0 then
			player:SetAttribute("LaunchedAt", nil)
			for _, t in Tunnels.tunnelList do
				if t.plot.Name == player:GetAttribute("LaunchPlot") then
					startDive(t, character :: Model, hum, root)
					return
				end
			end
		end
		return
	end

	-- 3) jumped off a tree INTO its tunnel
	if os.clock() - lastTreeContact > D.EnterSeconds then
		return
	end
	local pos = root.Position
	for _, t in Tunnels.tunnelList do
		local flat = Vector3.new(pos.X - t.axis.X, 0, pos.Z - t.axis.Z).Magnitude
		if flat < D.RingRadius + 1 and pos.Y < t.topY + 12 and pos.Y > t.bottomY + D.MinDrop then
			startDive(t, character :: Model, hum, root)
			return
		end
	end
end)

player.CharacterRemoving:Connect(function()
	if dive then
		endDive()
	end
	player:SetAttribute("DivingNow", false)
end)

return Diving
