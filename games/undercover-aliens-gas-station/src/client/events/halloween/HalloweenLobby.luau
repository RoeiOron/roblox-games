--!strict
-- HalloweenLobby: the lobby hall in costume while the Halloween switch is on. Everything is local to
-- the player (nothing replicates, nothing is saved): orange floor lines, jack-o'-lanterns with glowing
-- faces, a candy stall, spider webs in the corners, drifting ghosts and flapping bats. Switch:
-- ReplicatedStorage.Halloween.HalloweenConfig.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil
end
local H = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any
if not H.on() then
	return nil
end

local lobby = Workspace:WaitForChild("Lobby")
local FLOOR = 500
local ORANGE = Color3.fromRGB(255, 130, 30)
local PURPLE = Color3.fromRGB(150, 70, 230)

local fx = Instance.new("Folder")
fx.Name = "LobbyHalloween"
fx.Parent = Workspace

local function block(size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, parent: Instance?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material
	p.Parent = parent or fx
	return p
end

-- 1. the hall's neon turns orange
for _, c in lobby:GetDescendants() do
	if c:IsA("BasePart") then
		if c.Name == "FloorLine" or c.Name == "Trim" then
			c.Color = ORANGE
		elseif c.Name == "LightStrip" then
			c.Color = Color3.fromRGB(255, 185, 110)
		end
	end
end

-- 2. jack-o'-lanterns
local function pumpkin(x: number, z: number, s: number)
	local m = Instance.new("Model")
	m.Name = "Pumpkin"
	local cf = CFrame.lookAt(Vector3.new(x, FLOOR + 1.3 * s, z), Vector3.new(0, FLOOR + 1.3 * s, 6))
	local body = block(Vector3.new(3.4, 2.8, 3.4) * s, cf, Color3.fromRGB(235, 105, 20), Enum.Material.SmoothPlastic, m)
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(3.4, 2.8, 3.4) * s
	block(
		Vector3.new(0.5, 0.9, 0.5) * s,
		cf * CFrame.new(0, 1.55 * s, 0) * CFrame.Angles(0, 0, math.rad(12)),
		Color3.fromRGB(70, 110, 40),
		Enum.Material.Wood,
		m
	)
	local face = Color3.fromRGB(255, 225, 90)
	-- the face pieces sit ON the curved skin, each turned along the surface normal, so nothing pokes out
	-- sideways (they used to stick out like flaps when seen from the side)
	local ra, rb = 1.4 * s, 1.4 * s -- (a Ball part is a sphere of the smallest size axis: 2.8)
	local function onSkin(dx: number, dy: number, size: Vector3, roll: number)
		local x, y = dx * s, dy * s
		local k = 1 - (x / ra) ^ 2 - (y / rb) ^ 2
		local z = -ra * math.sqrt(math.max(k, 0.05))
		local n = Vector3.new(x / (ra * ra), y / (rb * rb), z / (ra * ra)).Unit
		local p = Vector3.new(x, y, z) - n * 0.06 * s -- sunk a little into the skin
		block(size * s, cf * CFrame.lookAt(p, p - n) * CFrame.Angles(0, 0, math.rad(roll)), face, Enum.Material.Neon, m)
	end
	onSkin(-0.6, 0.35, Vector3.new(0.5, 0.5, 0.16), 45) -- eyes
	onSkin(0.6, 0.35, Vector3.new(0.5, 0.5, 0.16), 45)
	onSkin(0, 0.02, Vector3.new(0.3, 0.3, 0.16), 45) -- nose
	for i, dx in { -0.75, -0.38, 0, 0.38, 0.75 } do -- a jagged grin
		onSkin(dx, -0.42 + (if i % 2 == 0 then -0.07 else 0) + math.abs(dx) * 0.22, Vector3.new(0.4, 0.22, 0.16), 0)
	end
	local light = Instance.new("PointLight")
	light.Color = ORANGE
	light.Range = 14 * s
	light.Brightness = 1.8
	light.Parent = body
	m.Parent = fx
end
for _, p in
	{
		{ -50, 38, 1.4 },
		{ 50, 38, 1.4 },
		{ -50, -36, 1.4 },
		{ 50, -36, 1.4 },
		{ -14, -37, 1.2 },
		{ 14, -37, 1.2 },
		{ -36, 15, 1 },
		{ -24, 15, 1 },
		{ 21, 23, 1 },
		{ 39, 23, 1 },
		{ -8, 30, 0.9 },
		{ 8, 30, 0.9 },
	}
do
	pumpkin(p[1], p[2], p[3])
end

-- 3. candy stall
do
	local m = Instance.new("Model")
	m.Name = "CandyStall"
	local at = Vector3.new(-16, FLOOR, 37)
	local cf = CFrame.lookAt(at, Vector3.new(-16, FLOOR, 0))
	block(Vector3.new(12, 3.6, 3.6), cf * CFrame.new(0, 1.8, 0), Color3.fromRGB(70, 40, 25), Enum.Material.Wood, m)
	block(Vector3.new(12.6, 0.4, 4.2), cf * CFrame.new(0, 3.8, 0), Color3.fromRGB(110, 70, 40), Enum.Material.Wood, m)
	for _, dx in { -5.6, 5.6 } do
		block(Vector3.new(0.4, 8, 0.4), cf * CFrame.new(dx, 4, 1.6), Color3.fromRGB(60, 35, 20), Enum.Material.Wood, m)
	end
	for i = 1, 6 do -- striped awning
		local color = if i % 2 == 0 then ORANGE else PURPLE
		block(
			Vector3.new(2.1, 0.3, 5),
			cf * CFrame.new(-5.25 + (i - 1) * 2.1, 8.1, 0.2) * CFrame.Angles(math.rad(-14), 0, 0),
			color,
			Enum.Material.SmoothPlastic,
			m
		)
	end
	local jarColors = {
		Color3.fromRGB(255, 80, 120),
		Color3.fromRGB(110, 255, 140),
		Color3.fromRGB(255, 220, 70),
		Color3.fromRGB(150, 110, 255),
		Color3.fromRGB(255, 140, 40),
	}
	for i = 1, 5 do
		local j = block(
			Vector3.new(1.6, 1.6, 1.6),
			cf * CFrame.new(-4.4 + (i - 1) * 2.2, 4.8, 0),
			jarColors[i],
			Enum.Material.Glass,
			m
		)
		j.Shape = Enum.PartType.Ball
		j.Transparency = 0.2
		local inner = block(Vector3.new(1.0, 1.0, 1.0), j.CFrame, jarColors[i], Enum.Material.Neon, m)
		inner.Shape = Enum.PartType.Ball
	end
	local sign = block(Vector3.new(1, 1, 1), cf * CFrame.new(0, 11.5, 0), ORANGE, Enum.Material.Neon, m)
	sign.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Adornee = sign
	gui.Size = UDim2.fromScale(13, 4.6)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.MaxDistance = 160
	gui.Parent = sign
	local t1 = Instance.new("TextLabel")
	t1.Size = UDim2.fromScale(1, 0.5)
	t1.BackgroundTransparency = 1
	t1.Font = Enum.Font.FredokaOne
	t1.TextScaled = true
	t1.Text = "🍬 CANDY STALL"
	t1.TextColor3 = ORANGE
	t1.TextStrokeTransparency = 0
	t1.TextStrokeColor3 = Color3.fromRGB(50, 20, 0)
	t1.Parent = gui
	local t2 = Instance.new("TextLabel")
	t2.Position = UDim2.fromScale(0, 0.52)
	t2.Size = UDim2.fromScale(1, 0.42)
	t2.BackgroundTransparency = 1
	t2.Font = Enum.Font.FredokaOne
	t2.TextScaled = true
	t2.Text = "KIDS PAY IN CANDY AT YOUR STATION"
	t2.TextColor3 = Color3.new(1, 1, 1)
	t2.TextStrokeTransparency = 0.2
	t2.Parent = gui
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 170, 80)
	l.Range = 26
	l.Brightness = 1.6
	l.Parent = sign
	m.Parent = fx
end

-- 4. spider webs in the four top corners
local function strand(a: Vector3, b: Vector3)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	block(Vector3.new(0.12, 0.12, len), CFrame.lookAt(mid, b), Color3.fromRGB(235, 240, 255), Enum.Material.Neon).Transparency =
		0.55
end
local function web(corner: Vector3, d1: Vector3, d2: Vector3)
	for i = 1, 5 do
		strand(corner + d1 * (i * 3), corner + d2 * (i * 3))
	end
	strand(corner, corner + d1 * 16)
	strand(corner, corner + d2 * 16)
	strand(corner, corner + (d1 + d2).Unit * 16)
end
local TOP = 533
web(Vector3.new(-54, TOP, -41), Vector3.new(1, 0, 0), Vector3.new(0, 0, 1))
web(Vector3.new(54, TOP, -41), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1))
web(Vector3.new(-54, TOP, 41), Vector3.new(1, 0, 0), Vector3.new(0, 0, -1))
web(Vector3.new(54, TOP, 41), Vector3.new(-1, 0, 0), Vector3.new(0, 0, -1))

-- 5. ghosts and bats (emoji billboards drifting around the hall)
type Flyer = { part: Part, center: Vector3, rx: number, rz: number, speed: number, phase: number, bob: number }
local flyers: { Flyer } = {}
local function flyer(emoji: string, size: number, center: Vector3, rx: number, rz: number, speed: number, phase: number)
	local p = block(Vector3.new(1, 1, 1), CFrame.new(center), Color3.new(1, 1, 1), Enum.Material.Neon)
	p.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Adornee = p
	gui.Size = UDim2.fromScale(size, size)
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.MaxDistance = 220
	gui.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.Text = emoji
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextTransparency = if emoji == "👻" then 0.2 else 0
	l.Parent = gui
	table.insert(
		flyers,
		{ part = p, center = center, rx = rx, rz = rz, speed = speed, phase = phase, bob = 0.5 + phase % 1 }
	)
end
for i = 1, 5 do
	-- higher, smaller and around the edges of the hall: they used to bunch up over the spawn and the top
	-- buttons
	local a = (i - 1) / 5 * math.pi * 2 + 0.4
	flyer(
		"👻",
		3.2,
		Vector3.new(math.cos(a) * 36, 521 + (i % 3) * 3, math.sin(a) * 24),
		8,
		6,
		0.18 + i * 0.03,
		i * 1.3
	)
end
for i = 1, 9 do
	flyer("🦇", 2.6, Vector3.new(0, 526 + (i % 3), 0), 20 + i * 3, 12 + i * 2, 0.35 + (i % 4) * 0.12, i * 0.9)
end

-- 6. the mask mirror
local mirror = lobby:FindFirstChild("LabPad") or lobby:FindFirstChild("Mirror")
if mirror and mirror:IsA("BasePart") then
	local a =
		block(Vector3.new(1, 1, 1), CFrame.new(mirror.Position + Vector3.new(0, 12, 0)), ORANGE, Enum.Material.Neon)
	a.Transparency = 1
	local gui = Instance.new("BillboardGui")
	gui.Adornee = a
	gui.Size = UDim2.fromScale(11, 3.4)
	gui.LightInfluence = 0
	gui.Brightness = 2
	gui.MaxDistance = 160
	gui.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "🎃 NEW HALLOWEEN MASKS!"
	t.TextColor3 = ORANGE
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = Color3.fromRGB(50, 20, 0)
	t.Parent = gui
end

RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, f in flyers do
		local a = t * f.speed + f.phase
		f.part.Position = f.center
			+ Vector3.new(math.cos(a) * f.rx, math.sin(t * f.bob + f.phase) * 1.6, math.sin(a) * f.rz)
	end
end)

return nil
