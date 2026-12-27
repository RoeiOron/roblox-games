--!strict
-- Effects for hits, sprays and reactions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = SkyTree:WaitForChild("Remotes")
local toysFx = remotes:WaitForChild("ToysFx") :: RemoteEvent
local bugsFx = remotes:WaitForChild("BugsFx", 30) :: RemoteEvent?
local ragdollFx = remotes:WaitForChild("RagdollFx") :: RemoteEvent
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local RC = Config.Ragdoll
local INK = Color3.fromRGB(15, 15, 22)
local rgb = Color3.fromRGB

local ToyParts = require(script.Parent.ToyParts)
local BugSpray = require(script.Parent.BugSpray)

local ToyEffects = {}

-- effects
local function popText(pos: Vector3, text: string, color: Color3, size: number, rise: number, life: number)
	local a = Instance.new("Part")
	a.Anchored = true
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.Transparency = 1
	a.Size = Vector3.new(0.2, 0.2, 0.2)
	a.CFrame = CFrame.new(pos)
	a.Parent = workspace
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(220, size + 10)
	g.LightInfluence = 0
	g.MaxDistance = 220
	g.Adornee = a
	g.Parent = a
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = Config.FONT
	l.Text = text
	l.TextColor3 = color
	l.TextSize = size
	l.Parent = g
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2.5
	s.Parent = l
	TweenService
		:Create(a, TweenInfo.new(life, Enum.EasingStyle.Quad), { CFrame = CFrame.new(pos + Vector3.new(0, rise, 0)) })
		:Play()
	task.delay(life * 0.6, function()
		TweenService:Create(l, TweenInfo.new(life * 0.4), { TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(life * 0.4), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(a, life + 0.2)
end

local function burst(pos: Vector3, color: Color3, count: number, speed: number)
	for _ = 1, count do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * (0.25 + math.random() * 0.35)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.CFrame = CFrame.new(pos)
		p.Parent = workspace
		local dir = Vector3.new(math.random() - 0.5, math.random() * 0.8 + 0.2, math.random() - 0.5)
		p.AssemblyLinearVelocity = (dir.Magnitude > 0 and dir.Unit or Vector3.yAxis)
			* speed
			* (0.6 + math.random() * 0.6)
		TweenService:Create(p, TweenInfo.new(0.7), { Transparency = 1, Size = p.Size * 0.4 }):Play()
		Debris:AddItem(p, 0.75)
	end
end

local function sparkle(pos: Vector3, color: Color3, n: number)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 0
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Speed = NumberRange.new(6, 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new(0.9, 0)
	pe.LightEmission = 1
	pe.Color = ColorSequence.new(color)
	pe.Parent = a
	pe:Emit(n)
	Debris:AddItem(a, 1.2)
end

-- soap bubbles: glassy balls that drift up, swell and pop
local function bubbles(pos: Vector3, n: number, size: number)
	for _ = 1, n do
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		local s = size * (0.35 + math.random() * 0.65)
		p.Size = Vector3.one * s
		p.Color = rgb(215, 245, 255)
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.45
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		local start = pos + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 1.6
		p.CFrame = CFrame.new(start)
		p.Parent = workspace
		local life = 0.5 + math.random() * 0.5
		TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Sine), {
			CFrame = CFrame.new(
				start + Vector3.new((math.random() - 0.5) * 2, 2 + math.random() * 2.5, (math.random() - 0.5) * 2)
			),
			Size = p.Size * 1.5,
			Transparency = 1,
		}):Play()
		Debris:AddItem(p, life + 0.05)
	end
end

-- a sprayed bug: smaller with every puff, inside a growing soap bubble
local function onSprayed(bug: Instance)
	if not bug:IsA("Model") then
		return
	end
	local hits = bug:GetAttribute("Sprayed") or 0
	local k = math.clamp(hits / math.max(BugSpray.S.Puffs, 1), 0, 1)
	pcall(function()
		(bug :: Model):ScaleTo(math.max(0.3, 1 - 0.7 * k))
	end)
	local shell = bug:FindFirstChild("SoapBubble") :: BasePart?
	if not shell then
		local p = Instance.new("Part")
		p.Name = "SoapBubble"
		p.Shape = Enum.PartType.Ball
		p.Color = rgb(215, 245, 255)
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 0.55
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = bug
		shell = p
	end
	local base = (bug :: Model):GetPivot()
	local s = Config.Bugs.Scale * (1.6 + 0.9 * k);
	(shell :: BasePart).Size = Vector3.one * s;
	(shell :: BasePart).CFrame = base * CFrame.new(0, 0.4 * Config.Bugs.Scale, 0)
	bubbles(base.Position + Vector3.new(0, 0.6, 0), 3, 0.6)
end
local function watchBug(bug: Instance)
	bug:GetAttributeChangedSignal("Sprayed"):Connect(function()
		onSprayed(bug)
	end)
end
task.spawn(function()
	local f = workspace:WaitForChild("SkyTreeBugs", 60)
	if f then
		for _, b in f:GetChildren() do
			watchBug(b)
		end
		f.ChildAdded:Connect(watchBug)
	end
end)

if bugsFx then
	bugsFx.OnClientEvent:Connect(function(kind: string, pos: any, a: any, b: any, c: any, d: any)
		if typeof(pos) ~= "Vector3" then
			return
		end
		if kind == "Swat" and d == "Spray" then
			-- popped in a burst of soap bubbles
			local gold = b == true
			bubbles(pos, 12, 1.6)
			sparkle(pos, gold and rgb(255, 220, 90) or rgb(200, 240, 255), gold and 30 or 12)
			popText(pos + Vector3.new(0, 1.5, 0), gold and "✨ GOLDEN POP!" or "POP!", rgb(200, 240, 255), 32, 4, 1.1)
			ToyParts.sound(BugSpray.S.Pop, pos, 0.8)
			if c == player.UserId and typeof(a) == "number" then
				popText(pos + Vector3.new(0, 3.5, 0), "+$" .. Config.Abbrev(a), rgb(255, 225, 60), 34, 6, 1.4)
			end
		elseif kind == "Swat" then
			local gold = b == true
			burst(pos, gold and rgb(255, 210, 60) or rgb(255, 255, 255), 9, 18)
			sparkle(pos, gold and rgb(255, 220, 90) or rgb(255, 255, 200), gold and 30 or 14)
			popText(
				pos + Vector3.new(0, 1.5, 0),
				gold and "✨ GOLDEN SPLAT!" or "SPLAT!",
				rgb(255, 255, 255),
				30,
				4,
				1.1
			)
			ToyParts.sound(RC.Sfx.PunchHit, pos, 0.8, 1.15)
			if c == player.UserId and typeof(a) == "number" then
				popText(pos + Vector3.new(0, 3.5, 0), "+$" .. Config.Abbrev(a), rgb(255, 225, 60), 34, 6, 1.4)
			end
		elseif kind == "Eat" then
			burst(pos, rgb(240, 200, 150), 6, 8)
			if a == player.UserId then
				player:SetAttribute("BugsAteWave", (player:GetAttribute("BugsAteWave") or 0) + 1) -- (the alert reads it)
				popText(pos + Vector3.new(0, 1.5, 0), "😋 nom! a bug ate your fruit", rgb(255, 170, 120), 24, 3, 1.6)
			end
		end
	end)
end

toysFx.OnClientEvent:Connect(function(kind: string, pos: any, color: any)
	if kind == "Splat" and typeof(pos) == "Vector3" then
		local c = typeof(color) == "Color3" and color or rgb(220, 60, 50)
		burst(pos, c, 10, 16)
		ToyParts.sound(RC.Sfx.Thud, pos, 0.5, 1.4)
	end
end)

-- dizzy stars over a dummy knocked by the bat / a fruit
ragdollFx.OnClientEvent:Connect(function(kind: string, model: any)
	if kind ~= "Dizzy" or typeof(model) ~= "Instance" then
		return
	end
	local head = model:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Dizzy"
	g.Size = UDim2.fromOffset(90, 40)
	g.StudsOffset = Vector3.new(0, 2, 0)
	g.LightInfluence = 0
	g.MaxDistance = 150
	g.Adornee = head
	g.Parent = head
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.TextScaled = true
	l.FontFace = Config.FONT
	l.Text = "💫⭐💫"
	l.Parent = g
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if t > 3 or not g.Parent then
			conn:Disconnect()
			g:Destroy()
			return
		end
		l.Rotation = math.sin(t * 6) * 15
		g.StudsOffset = Vector3.new(math.cos(t * 5) * 0.4, 2 + math.sin(t * 7) * 0.2, 0)
	end)
end)

-- a hit dummy reaches a hand to the hurt limb (both hands to the face), bends / looks toward it, then
-- lets go. IK on this screen only: the server just names the limb ("Hurt", dummy, limb, afterGetUp) {
-- chain root, hand, target part, offset in that part (-Z = its front) }
local REACH = {
	Head = {
		{ "RightUpperArm", "RightHand", "Head", Vector3.new(0.32, -0.15, -0.7) },
		{ "LeftUpperArm", "LeftHand", "Head", Vector3.new(-0.32, -0.15, -0.7) },
	},
	Torso = { { "RightUpperArm", "RightHand", "UpperTorso", Vector3.new(0.2, -0.35, -0.8) } },
	LArm = { { "RightUpperArm", "RightHand", "LeftUpperArm", Vector3.new(0, -0.15, -0.55) } },
	RArm = { { "LeftUpperArm", "LeftHand", "RightUpperArm", Vector3.new(0, -0.15, -0.55) } },
	LLeg = { { "LeftUpperArm", "LeftHand", "LeftUpperLeg", Vector3.new(0, -0.2, -0.65) } },
	RLeg = { { "RightUpperArm", "RightHand", "RightUpperLeg", Vector3.new(0, -0.2, -0.65) } },
}
-- where the head looks (and the back bends): { part, offset, weight }
local LOOK = {
	Head = { "UpperTorso", Vector3.new(0, -1.5, -3), 0.6 },
	Torso = { "LowerTorso", Vector3.new(0, -1, -1.6), 0.8 },
	LArm = { "LeftUpperArm", Vector3.new(0, 0, -0.4), 0.7 },
	RArm = { "RightUpperArm", Vector3.new(0, 0, -0.4), 0.7 },
	LLeg = { "LeftLowerLeg", Vector3.new(0, 0, -0.6), 0.9 },
	RLeg = { "RightLowerLeg", Vector3.new(0, 0, -0.6), 0.9 },
}
local reacting = {} -- [dummy] = { items = { Instance } }
local function stopReact(model: Model)
	local r = reacting[model]
	if r then
		reacting[model] = nil
		for _, x in r.items do
			x:Destroy()
		end
	end
end
local function react(model: Model, limb: string, hold: number)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local list = REACH[limb]
	if not (hum and root and list) or model:GetAttribute("Ragdolled") or model:GetAttribute("GettingUp") then
		return -- (not while it lies there or plays its get-up)
	end
	if (root.Position - camera.CFrame.Position).Magnitude > 220 then
		return
	end
	stopReact(model)
	local items, iks = {}, {}
	local function add(
		kind: Enum.IKControlType,
		chainRoot: string,
		eff: string,
		at: string,
		off: Vector3,
		w: number,
		prio: number
	)
		local a, b, p = model:FindFirstChild(chainRoot), model:FindFirstChild(eff), model:FindFirstChild(at)
		if not (a and b and p and p:IsA("BasePart")) then
			return
		end
		local target = Instance.new("Attachment")
		target.Name = "HurtTarget"
		target.Position = off
		target.Parent = p
		local ik = Instance.new("IKControl")
		ik.Name = "HurtIK"
		ik.Type = kind
		ik.ChainRoot = a
		ik.EndEffector = b
		ik.Target = target
		ik.Priority = prio
		ik.SmoothTime = 0.06
		ik.Weight = 0
		ik.Parent = hum
		table.insert(items, target)
		table.insert(items, ik)
		table.insert(iks, { ik = ik, w = w })
	end
	for _, r in list do
		add(Enum.IKControlType.Position, r[1], r[2], r[3], r[4], 1, 2)
	end
	local lk = LOOK[limb]
	if lk then
		add(Enum.IKControlType.LookAt, "UpperTorso", "Head", lk[1], lk[2], lk[3], 1)
	end
	local r = { items = items }
	reacting[model] = r
	local t0 = os.clock()
	local conn
	conn = RunService.Heartbeat:Connect(function()
		local t = os.clock() - t0
		if
			reacting[model] ~= r
			or not model.Parent
			or model:GetAttribute("Ragdolled")
			or model:GetAttribute("GettingUp")
			or t > hold + 0.45
		then
			conn:Disconnect()
			if reacting[model] == r then
				stopReact(model)
			end
			return
		end
		local k = if t < 0.15 then t / 0.15 elseif t < hold then 1 else 1 - (t - hold) / 0.45
		k = math.clamp(k, 0, 1)
		k = k * k * (3 - 2 * k) -- ease in / out
		for _, x in iks do
			x.ik.Weight = x.w * k
		end
	end)
end
ragdollFx.OnClientEvent:Connect(function(kind: string, model: any, limb: any, afterGetUp: any)
	if kind ~= "Hurt" or typeof(model) ~= "Instance" or not model:IsA("Model") or typeof(limb) ~= "string" then
		return
	end
	local hold = (RC.HurtHold or 1.2) * (afterGetUp and 1.5 or 1)
	task.delay(afterGetUp and 0.12 or 0.08, react, model, limb, hold) -- (the flinch shows first)
end)

-- a wrecked arm hangs: DummyBrain sets "ArmHang" = "L" / "R" / "LR"; we pull that hand down beside the
-- thigh with IK (low priority: the "hold where it hurts" reach still wins)
local HANG = {
	L = { "LeftUpperArm", "LeftHand", "LeftUpperLeg", Vector3.new(-0.55, 0.35, 0) },
	R = { "RightUpperArm", "RightHand", "RightUpperLeg", Vector3.new(0.55, 0.35, 0) },
}
local function refreshHang(d: Model)
	local hum = d:FindFirstChildOfClass("Humanoid")
	if not hum then
		return
	end
	local want = d:GetAttribute("ArmHang") or ""
	local off = d:GetAttribute("Ragdolled") or d:GetAttribute("GettingUp")
	for side, h in HANG do
		local ik = hum:FindFirstChild("HangIK" .. side)
		local on = not off and string.find(want, side, 1, true) ~= nil
		if on and not ik then
			local a, b, p = d:FindFirstChild(h[1]), d:FindFirstChild(h[2]), d:FindFirstChild(h[3])
			if a and b and p then
				local at = Instance.new("Attachment")
				at.Name = "HangTarget" .. side
				at.Position = h[4]
				at.Parent = p
				local k = Instance.new("IKControl")
				k.Name = "HangIK" .. side
				k.Type = Enum.IKControlType.Position
				k.ChainRoot = a
				k.EndEffector = b
				k.Target = at
				k.Priority = 0
				k.SmoothTime = 0.15
				k.Weight = 0.9
				k.Parent = hum
			end
		elseif not on and ik then
			local t = (ik :: IKControl).Target
			ik:Destroy()
			if t then
				t:Destroy()
			end
		end
	end
end
task.spawn(function()
	local folder = workspace:WaitForChild("RagdollDummies", 120)
	if not folder then
		return
	end
	local function watchDummy(d: Instance)
		if not d:IsA("Model") then
			return
		end
		for _, a in { "ArmHang", "Ragdolled", "GettingUp" } do
			d:GetAttributeChangedSignal(a):Connect(function()
				refreshHang(d)
			end)
		end
		refreshHang(d)
	end
	for _, d in folder:GetChildren() do
		watchDummy(d)
	end
	folder.ChildAdded:Connect(watchDummy)
end)

return ToyEffects
