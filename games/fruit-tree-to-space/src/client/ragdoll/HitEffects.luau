--!strict
-- What a hit looks and sounds like. Everyone sees it.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)

local RagdollState = require(script.Parent.RagdollState)

local HitEffects = {}

-- hits and landings (everyone sees them)
function HitEffects.shake(amount: number, time: number)
	local _, hum = RagdollState.charParts()
	if not hum then
		return
	end
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local k = 1 - (os.clock() - t0) / time
		if k <= 0 or not hum.Parent then
			conn:Disconnect()
			if hum.Parent then
				hum.CameraOffset = Vector3.zero
			end
			return
		end
		hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * amount * k
	end)
end

local function newPart(
	parent: Instance,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	transparency: number?,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Transparency = transparency or 0
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

local fxGui = Instance.new("ScreenGui")
fxGui.Name = "SkyTreeHitFX"
fxGui.ResetOnSpawn = false
fxGui.IgnoreGuiInset = true
fxGui.DisplayOrder = 2
fxGui.Parent = player:WaitForChild("PlayerGui")

-- white speed streaks at the screen edges
local function streaks(strong: boolean)
	local vs = camera.ViewportSize
	local n = strong and 16 or 10
	local R = math.min(vs.X, vs.Y) * 0.62
	for i = 1, n do
		local ang = (i / n) * math.pi * 2 + math.random() * 0.35
		local len = math.min(vs.X, vs.Y) * (0.14 + math.random() * 0.1)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BackgroundTransparency = strong and 0.15 or 0.35
		f.Size = UDim2.fromOffset(len, strong and 4 or 3)
		f.Rotation = math.deg(ang)
		local r = R * (0.95 + math.random() * 0.2)
		f.Position = UDim2.fromOffset(
			vs.X / 2 + math.cos(ang) * r * (vs.X / math.min(vs.X, vs.Y)) * 0.8,
			vs.Y / 2 + math.sin(ang) * r
		)
		f.Parent = fxGui
		local r2 = r * 0.9
		TweenService:Create(f, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(
				vs.X / 2 + math.cos(ang) * r2 * (vs.X / math.min(vs.X, vs.Y)) * 0.8,
				vs.Y / 2 + math.sin(ang) * r2
			),
		}):Play()
		Debris:AddItem(f, 0.3)
	end
end

-- the white impact flash + sparks where a fist lands
local function hitSpark(pos: Vector3, strong: boolean)
	local holder = newPart(workspace, Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), Color3.new(1, 1, 1), 1)
	holder.Name = "HitSpark"
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(strong and 3.4 or 2.4, strong and 3.4 or 2.4)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.Parent = holder
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(0.3, 0.3)
	ring.BackgroundColor3 = Color3.new(1, 1, 1)
	ring.BackgroundTransparency = 0.05
	ring.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = ring
	TweenService:Create(
		ring,
		TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }
	):Play()
	for i = 1, (strong and 8 or 5) do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromScale(0.05, 0.05)
		ray.BorderSizePixel = 0
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		ray.Rotation = (i / (strong and 8 or 5)) * 360 + math.random(-15, 15)
		ray.Parent = g
		TweenService:Create(
			ray,
			TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Size = UDim2.fromScale(0.5, 0.035), BackgroundTransparency = 1 }
		):Play()
	end
	Debris:AddItem(holder, 0.4)
end

local function crack(pos: Vector3, radius: number)
	RagdollState.rayParams.FilterDescendantsInstances = RagdollState.ignore()
	local hit = workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -8, 0), RagdollState.rayParams)
	local ground = hit and hit.Instance :: BasePart?
	local col = ground and ground.Color or Color3.fromRGB(110, 160, 80)
	local mat = ground and ground.Material or Enum.Material.Grass
	if hit then
		pos = hit.Position
	end
	local m = Instance.new("Model")
	m.Name = "FallCrack"
	local fade: { BasePart } = {}
	local base = CFrame.new(pos)
	local dent = newPart(
		m,
		Vector3.new(0.05, radius * 1.25, radius * 1.25),
		base * CFrame.new(0, 0.03, 0) * CFrame.Angles(0, 0, math.pi / 2),
		col:Lerp(Color3.new(0, 0, 0), 0.45),
		0.2,
		Enum.Material.Slate
	)
	dent.Shape = Enum.PartType.Cylinder
	table.insert(fade, dent)
	local dark = col:Lerp(Color3.new(0, 0, 0), 0.8)
	local n = 7 + math.floor(radius)
	local w0 = 0.32 * math.clamp(radius / 6, 0.6, 1.6)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + math.random() * 0.5
		local len = radius * (0.6 + math.random() * 0.55)
		local p0 = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * 0.12
		for s = 1, 3 do
			local aa = a + (math.random() - 0.5) * 0.7
			local dir = Vector3.new(math.cos(aa), 0, math.sin(aa))
			local sl = len / 3
			local p1 = p0 + dir * sl
			local mid = (p0 + p1) / 2 + Vector3.new(0, 0.06 + i * 0.0005, 0)
			local w = w0 * (1 - (s - 1) * 0.28)
			table.insert(fade, newPart(m, Vector3.new(w, 0.06, sl + w), CFrame.lookAt(mid, mid + dir), dark, 0))
			p0 = p1
		end
	end
	local ring = newPart(
		m,
		Vector3.new(0.08, 1, 1),
		base * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2),
		Color3.new(1, 1, 1),
		0.35,
		Enum.Material.Neon
	)
	ring.Shape = Enum.PartType.Cylinder
	local R = radius * RC.Shockwave.RadiusMult * 2
	TweenService:Create(
		ring,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.08, R, R), Transparency = 1 }
	):Play()
	local dustAt = newPart(m, Vector3.new(1, 1, 1), base * CFrame.new(0, 0.5, 0), col, 1)
	local att = Instance.new("Attachment")
	att.Parent = dustAt
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(col:Lerp(Color3.fromRGB(200, 190, 170), 0.6))
	dust.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, radius * 0.35),
		NumberSequenceKeypoint.new(1, radius * 0.9),
	})
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(0.8, 1.6)
	dust.Speed = NumberRange.new(radius * 1.2, radius * 3)
	dust.SpreadAngle = Vector2.new(80, 80)
	dust.EmissionDirection = Enum.NormalId.Top
	dust.Drag = 3
	dust.Rate = 0
	dust.Parent = att
	local chunks = math.clamp(math.floor(radius), 4, 12)
	for _ = 1, chunks do
		local s = 0.35 + math.random() * 0.6
		local c = Instance.new("Part")
		c.Size = Vector3.new(s, s, s)
		c.Color = col
		c.Material = mat
		c.CanQuery = false
		c.CanTouch = false
		c.CastShadow = false
		c.CFrame = base * CFrame.new((math.random() - 0.5) * radius * 0.5, 1, (math.random() - 0.5) * radius * 0.5)
		local a = math.random() * math.pi * 2
		c.AssemblyLinearVelocity = Vector3.new(math.cos(a), 0, math.sin(a)) * (10 + math.random() * 18)
			+ Vector3.new(0, 25 + math.random() * 25, 0)
		c.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 20
		c.Parent = m
		table.insert(fade, c)
	end
	m.Parent = workspace
	dust:Emit(math.clamp(math.floor(radius * 3), 10, 40))
	local C = RC.Crack
	task.delay(C.Life - C.Fade, function()
		for _, p in fade do
			if p.Parent then
				TweenService:Create(p, TweenInfo.new(C.Fade), { Transparency = 1 }):Play()
			end
		end
	end)
	Debris:AddItem(m, C.Life + 0.3)
end

local function fallText(pos: Vector3, drop: number, mine: boolean, coins: number?)
	local holder =
		newPart(workspace, Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos + Vector3.new(0, 4, 0)), Color3.new(1, 1, 1), 1)
	holder.Name = "FallText"
	local g = Instance.new("BillboardGui")
	g.Size = mine and UDim2.fromOffset(440, 92) or UDim2.fromOffset(300, 64)
	g.AlwaysOnTop = true
	g.MaxDistance = 320
	g.LightInfluence = 0
	g.Parent = holder
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = Config.FONT
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 214, 60)
	t.Text = "💥 " .. string.upper(Config.FormatHeight(drop, player:GetAttribute("Imperial") == true)) .. " FALL!"
	t.Parent = g
	-- your fall paid like a dive: "+$1.2K" under it
	if mine and coins and coins > 0 then
		g.Size = UDim2.fromOffset(440, 150)
		t.Size = UDim2.fromScale(1, 0.6)
		local m = Instance.new("TextLabel")
		m.BackgroundTransparency = 1
		m.Position = UDim2.fromScale(0, 0.6)
		m.Size = UDim2.fromScale(1, 0.4)
		m.FontFace = Config.FONT
		m.TextScaled = true
		m.TextColor3 = Color3.fromRGB(120, 255, 120)
		m.Text = "+$" .. (Config.Abbrev and Config.Abbrev(coins) or tostring(coins))
		m.Parent = g
		local ms = Instance.new("UIStroke")
		ms.Color = INK
		ms.Thickness = 4
		ms.Parent = m
		local msc = Instance.new("UIScale")
		msc.Scale = 0.3
		msc.Parent = m
		task.delay(0.15, function()
			TweenService:Create(msc, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end)
		task.delay(1.5, function()
			TweenService:Create(m, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
			TweenService:Create(ms, TweenInfo.new(0.9), { Transparency = 1 }):Play()
		end)
		if RC.Sfx.Coins then
			RagdollState.sound(RC.Sfx.Coins, pos, 0.8)
		end
	end
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = mine and 4 or 3
	s.Parent = t
	local sc = Instance.new("UIScale")
	sc.Scale = 0.4
	sc.Parent = t
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	TweenService:Create(
		g,
		TweenInfo.new(2.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffset = Vector3.new(0, 7, 0) }
	):Play()
	task.delay(1.5, function()
		TweenService:Create(t, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
		TweenService:Create(s, TweenInfo.new(0.9), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(holder, 2.6)
end

RagdollState.fx.OnClientEvent:Connect(function(kind: string, a: any, b: any, c: any, d: any, e: any)
	if kind == "Land" and typeof(a) == "Vector3" then
		crack(a, d or 4)
		fallText(a, b or 0, c == player.UserId, e)
		RagdollState.sound(RC.Sfx.BigFall, a, math.clamp((b or 50) / 220, 0.45, 1), 0.85)
	elseif kind == "Stomp" and typeof(a) == "Vector3" then
		-- the bully lands from the sky (BullyService)
		crack(a, typeof(b) == "number" and b or 6)
		RagdollState.sound(RC.Sfx.BigFall, a, 1, 0.7)
		local _, _, myRoot = RagdollState.charParts()
		if myRoot and (myRoot.Position - a).Magnitude < 70 then
			HitEffects.shake(0.6, 0.35)
		end
	elseif kind == "Hit" and typeof(a) == "Vector3" then
		hitSpark(a, d == true)
		RagdollState.sound(RC.Sfx.PunchHit, a, d and 1 or 0.75)
		if c == player.UserId then
			streaks(d == true)
			HitEffects.shake(d and 0.22 or 0.1, 0.12)
		end
	end
end)

return HitEffects
