--!strict
-- LobbyEffects: makes the lobby feel alive. Everything here is created locally (nothing replicates, nothing
-- is saved in the place)
--   * glowing orbs orbiting the holo globe, bigger ghostly floaters drifting under the ceiling
--   * drifting sparkles all over the room, light strips slowly cycling colour, spinning globe + ring
--   * the toilet stalls shake now and then, light flickering inside, with a little "someone's stuck" bubble
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Lobby" then
	return nil
end

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local lobby = Workspace:WaitForChild("Lobby")
local globe = lobby:WaitForChild("HoloGlobe") :: BasePart
local ring = lobby:FindFirstChild("HoloRing") :: BasePart?

local fx = Instance.new("Folder")
fx.Name = "LobbyFX"
fx.Parent = Workspace

local COLORS = {
	Color3.fromRGB(120, 255, 140), -- alien green
	Color3.fromRGB(255, 90, 210), -- magenta
	Color3.fromRGB(90, 200, 255), -- cyan
	Color3.fromRGB(255, 220, 90), -- yellow
}
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function ghostPart(size: Vector3, color: Color3, shape: Enum.PartType): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Parent = fx
	return p
end

-- Orbs around the globe
local center = globe.Position
local orbs: { { part: Part, r: number, y: number, speed: number, phase: number, bob: number } } = {}
for i = 1, 14 do
	local color = COLORS[(i - 1) % #COLORS + 1]
	local s = 0.9 + (i % 3) * 0.5
	local p = ghostPart(Vector3.new(s, s, s), color, Enum.PartType.Ball)
	p.Transparency = 0.1
	if i <= 6 then
		local l = Instance.new("PointLight")
		l.Color = color
		l.Range = 13
		l.Brightness = 1.4
		l.Parent = p
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(0.5, 2)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 5
	e.Parent = p
	table.insert(orbs, {
		part = p,
		r = 8 + (i % 5) * 3.6,
		y = -2 + (i % 4) * 3.2,
		speed = (0.22 + (i % 4) * 0.1) * (if i % 2 == 0 then 1 else -1),
		phase = i * 0.9,
		bob = 0.7 + (i % 3) * 0.4,
	})
end

-- Big ghostly floaters under the ceiling
local floaters: { { part: Part, base: Vector3, sx: number, sy: number, sz: number, ph: number } } = {}
for i = 1, 6 do
	local color = COLORS[(i + 1) % #COLORS + 1]
	local s = 3 + (i % 3) * 1.2
	local p = ghostPart(Vector3.new(s, s, s), color, Enum.PartType.Ball)
	p.Material = Enum.Material.ForceField
	p.Transparency = 0.25
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = 18
	l.Brightness = 0.9
	l.Parent = p
	table.insert(floaters, {
		part = p,
		base = Vector3.new(0, center.Y + 14, 0),
		sx = 0.07 + i * 0.013,
		sy = 0.18 + i * 0.02,
		sz = 0.06 + i * 0.011,
		ph = i * 1.7,
	})
end

-- Sparkles drifting everywhere
do
	local vol = ghostPart(Vector3.new(104, 26, 78), Color3.new(1, 1, 1), Enum.PartType.Block)
	vol.Transparency = 1
	vol.Position = Vector3.new(0, center.Y + 8, 0)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 255, 140)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 120, 220)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 210, 255)),
	})
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.3, 0.55),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.15)
	e.Lifetime = NumberRange.new(5, 9)
	e.Speed = NumberRange.new(0.4, 1.8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Rate = 22
	e.Parent = vol
end

-- Stalls that rattle
local LINES = {
	"*thump thump*",
	"hello?? I'm stuck!",
	"uhhhh...",
	"don't come in!",
	"👽 HELP",
	"*muffled alien noises*",
	"it's locked from... inside?",
}
local booths: {
	{
		model: Model,
		base: CFrame,
		next: number,
		until_: number,
		seed: number,
		light: PointLight,
		glow: Part,
		bubble: TextLabel,
	}
} =
	{}
for _, c in lobby:GetChildren() do
	if c:IsA("Model") and c.Name == "PadBooth" then
		local base = c:GetPivot()
		local glow = ghostPart(Vector3.new(0.4, 0.4, 0.4), Color3.new(1, 1, 1), Enum.PartType.Ball)
		glow.Transparency = 1
		glow.Position = base.Position + Vector3.new(0, 1, 0)
		local light = Instance.new("PointLight")
		light.Range = 12
		light.Brightness = 0
		light.Color = COLORS[1]
		light.Parent = glow
		local gui = Instance.new("BillboardGui")
		gui.Size = UDim2.fromOffset(240, 40)
		gui.StudsOffset = Vector3.new(0, 6, 0)
		gui.MaxDistance = 90
		gui.Adornee = glow
		gui.Parent = glow
		local label = Instance.new("TextLabel")
		label.Size = UDim2.fromScale(1, 1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.GothamBold
		label.TextColor3 = Color3.fromRGB(255, 255, 255)
		label.TextStrokeTransparency = 0.3
		label.TextTransparency = 1
		label.TextStrokeTransparency = 1
		label.Parent = gui
		table.insert(booths, {
			model = c,
			base = base,
			next = os.clock() + 1 + math.random() * 6,
			until_ = 0,
			seed = math.random() * 100,
			light = light,
			glow = glow,
			bubble = label,
		})
	end
end

local function say(b: { bubble: TextLabel }, text: string)
	b.bubble.Text = text
	b.bubble.TextTransparency = 0
	b.bubble.TextStrokeTransparency = 0.3
	TweenService:Create(
		b.bubble,
		TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
end

local strips: { BasePart } = {}
for _, c in lobby:GetChildren() do
	if c.Name == "LightStrip" and c:IsA("BasePart") then
		table.insert(strips, c)
	end
end
local globeBase = globe.CFrame
local ringBase = if ring then ring.CFrame else nil

-- the Halloween switch (ReplicatedStorage.Halloween): orange/purple strips while the event is on
local halloweenOn = require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on()

RunService.Heartbeat:Connect(function()
	local t = os.clock()

	for _, o in orbs do
		local a = t * o.speed + o.phase
		o.part.Position = Vector3.new(
			center.X + math.cos(a) * o.r,
			center.Y + o.y + math.sin(t * 1.3 + o.phase) * o.bob,
			center.Z + math.sin(a) * o.r * 0.8
		)
	end

	for _, f in floaters do
		f.part.Position = f.base
			+ Vector3.new(math.sin(t * f.sx + f.ph) * 44, math.sin(t * f.sy + f.ph) * 4, math.cos(t * f.sz + f.ph) * 30)
	end

	for i, s in strips do
		if halloweenOn then
			s.Color = Color3.fromRGB(255, 130, 30)
				:Lerp(Color3.fromRGB(150, 70, 230), (math.sin(t * 0.5 + i * 1.3) + 1) / 2)
		else
			s.Color = Color3.fromHSV((t * 0.04 + i * 0.13) % 1, 0.42, 1)
		end
	end

	globe.CFrame = globeBase * CFrame.new(0, math.sin(t * 1.1) * 0.35, 0) * CFrame.Angles(0, t * 0.5, 0)
	if ring and ringBase then
		ring.CFrame = ringBase * CFrame.Angles(t * 0.9, 0, 0)
	end

	for _, b in booths do
		if t >= b.next and t > b.until_ then
			b.until_ = t + 0.8 + math.random() * 0.9
			b.next = b.until_ + 2.5 + math.random() * 6
			say(b, LINES[math.random(#LINES)])
		end
		if t < b.until_ then
			local k = 1 - math.clamp((t - (b.until_ - 0.3)) / 0.3, 0, 1) -- settle in the last 0.3 s
			local nx = math.noise(t * 22, b.seed, 0) * 0.32 * k
			local nz = math.noise(t * 22, 0, b.seed) * 0.32 * k
			local roll = math.noise(t * 18, b.seed, b.seed) * 0.09 * k
			b.model:PivotTo(b.base * CFrame.new(nx, 0, nz) * CFrame.Angles(0, 0, roll))
			b.light.Brightness = if math.random() > 0.45 then 2.4 else 0
			b.light.Color = if math.random() > 0.7 then Color3.fromRGB(255, 70, 70) else COLORS[1]
		elseif b.light.Brightness ~= 0 then
			b.light.Brightness = 0
			b.model:PivotTo(b.base)
		end
	end
end)

return nil
