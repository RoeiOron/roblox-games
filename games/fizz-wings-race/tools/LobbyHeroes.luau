--!strict
--   the Titan statue (right of the road, Workspace.Map.TitanStatue, moved here) with a golden aura, and
--   the EXCLUSIVE PET podium (left of the road): a stepped purple/gold podium, the pet model scaled up, sparkles, a light and a title.
-- Config.Flight.Lobby.Heroes (lobby-local positions). LobbyHeroes.Build() rebuilds Workspace.Map.LobbyHeroes and the Titan's Aura
-- (run it again after the pet model changes). Lives outside FlightCourses.MainLobby, so LobbyBuilder.Build() does not wipe it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config: any = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local L = Config.Flight.Lobby
local LobbyHeroes = {}

local PURPLE = Color3.fromRGB(150, 70, 230)
local DEEP = Color3.fromRGB(90, 40, 160)
local GOLD = Color3.fromRGB(255, 200, 60)
local PINK = Color3.fromRGB(255, 120, 220)
local WHITE = Color3.new(1, 1, 1)

local function W(v: Vector3): Vector3
	return L.Center + v
end

local function seq(list: { Color3 }): ColorSequence
	local keys = {}
	for i, c in ipairs(list) do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(#list - 1, 1), c))
	end
	return ColorSequence.new(keys)
end

local function holder(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-60, 60)
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.15),
		NumberSequenceKeypoint.new(1, 1),
	})
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function ring(parent: Instance, cf: CFrame, diameter: number, color: Color3, name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Size = Vector3.new(0.5, diameter, diameter)
	p.CFrame = cf * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = parent
	return p
end

local function title(parent: Instance, adornee: BasePart, text: string, sub: string, color: Color3)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Title"
	bb.Adornee = adornee
	bb.Size = UDim2.fromScale(22, 6)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
	bb.LightInfluence = 0
	bb.MaxDistance = 300
	bb.Parent = parent
	for i, t in ipairs({ text, sub }) do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, if i == 1 then 0.6 else 0.4)
		l.Position = UDim2.fromScale(0, if i == 1 then 0 else 0.6)
		l.Text = t
		l.TextScaled = true
		l.FontFace = Font.new(Config.UiStyle.Font, Enum.FontWeight.Heavy)
		l.TextColor3 = if i == 1 then color else WHITE
		local s = Instance.new("UIStroke")
		s.Thickness = 3
		s.Color = Color3.fromRGB(20, 20, 28)
		s.Parent = l
		if i == 1 then
			local g = Instance.new("UIGradient")
			g.Color = seq({ GOLD, PINK, GOLD })
			g.Parent = l
		end
		l.Parent = bb
	end
end

-- the exclusive pet podium
local function buildExclusive(root: Model, X: any)
	local m = Instance.new("Model")
	m.Name = "ExclusivePet"
	m.Parent = root
	local at = W(X.At)
	local face = W(L.SpawnAt) -- look at the spawn
	local look = CFrame.lookAt(at, Vector3.new(face.X, at.Y, face.Z))
	-- stepped podium: purple base, gold step, white top, neon rings
	K.RoundBox(m, look + Vector3.new(0, 1, 0), Vector3.new(24, 2, 24), DEEP, 2, "Base")
	K.RoundBox(m, look + Vector3.new(0, 3, 0), Vector3.new(19, 2, 19), GOLD, 2, "Step")
	K.RoundBox(m, look + Vector3.new(0, 5, 0), Vector3.new(14, 2, 14), PURPLE, 1, "Top")
	ring(m, CFrame.new(at + Vector3.new(0, 6.05, 0)), 11, PINK, "GlowRing")
	ring(m, CFrame.new(at + Vector3.new(0, 2.05, 0)), 25, GOLD, "OuterRing")
	for _, sx in ipairs({ -1, 1 }) do -- two low gold pillars with a glowing gem at the back corners (the front stays open: the pet is the show)
		local p = (look * CFrame.new(sx * 9.5, 0, 9.5)).Position
		K.Part(
			m,
			{ Name = "Post", Size = Vector3.new(2, 5, 2), CFrame = CFrame.new(p + Vector3.new(0, 6.5, 0)), Color = GOLD }
		)
		K.Deco(
			m,
			{
				Name = "Gem",
				Size = Vector3.new(1.8, 1.8, 1.8),
				CFrame = CFrame.new(p + Vector3.new(0, 10, 0)) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
				Color = PINK,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	-- the pet
	local models = ReplicatedStorage:FindFirstChild("PetModels")
	local template = models and models:FindFirstChild(X.Pet)
	local top = 6
	if template and template:IsA("Model") then
		local pet = template:Clone()
		pet.Name = "Pet"
		pet:ScaleTo(X.Scale)
		for _, d in ipairs(pet:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		local _, size = pet:GetBoundingBox()
		pet:PivotTo(CFrame.new(at + Vector3.new(0, top, 0)) * (look - look.Position)) -- the pet faces -Z = the trunk road
		local cf2, size2 = pet:GetBoundingBox()
		pet:PivotTo(pet:GetPivot() + Vector3.new(0, top - (cf2.Y - size2.Y / 2), 0)) -- feet on the podium
		pet.Parent = m
		top += size.Y
	end
	-- fx: sparkles round the pet, rising hearts of light, a soft glow
	local fx = holder(
		m,
		"Fx",
		CFrame.new(at + Vector3.new(0, 6 + (top - 6) / 2, 0)),
		Vector3.new(10, math.max(top - 6, 4), 10)
	)
	emitter(fx, {
		Name = "Sparkles",
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = seq({ PINK, GOLD, WHITE }),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2),
			NumberSequenceKeypoint.new(0.5, 1.2),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Lifetime = NumberRange.new(1, 2),
		Rate = 26,
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
	})
	local base = holder(m, "FxBase", CFrame.new(at + Vector3.new(0, 6.3, 0)), Vector3.new(12, 0.2, 12))
	emitter(base, {
		Name = "Rise",
		Color = seq({ PURPLE, PINK }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(2, 3.5),
		Rate = 14,
		Speed = NumberRange.new(3, 6),
		Acceleration = Vector3.new(0, 1, 0),
		EmissionDirection = Enum.NormalId.Top,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
	})
	local light = Instance.new("PointLight")
	light.Color = PINK
	light.Brightness = 2
	light.Range = 22
	light.Parent = fx
	local head = holder(m, "TitleAnchor", CFrame.new(at + Vector3.new(0, top + 2, 0)), Vector3.new(1, 1, 1))
	title(m, head, X.Title, X.Sub, GOLD)
end

-- the Titan's aura: golden sparks rising from the plinth, a slow glow round the body, a light and a neon ring
local function titanAura(titan: Model)
	local old = titan:FindFirstChild("Aura")
	if old then
		old:Destroy()
	end
	local aura = Instance.new("Folder")
	aura.Name = "Aura"
	aura.Parent = titan
	local plinth = titan:FindFirstChild("PedestalMesh")
	local cf, size = titan:GetBoundingBox()
	local topY = if plinth and plinth:IsA("BasePart")
		then plinth.Position.Y + plinth.Size.Y / 2
		else cf.Y - size.Y / 2 + 10
	local c = Vector3.new(cf.X, topY, cf.Z)
	local bodyH = (cf.Y + size.Y / 2) - topY
	ring(aura, CFrame.new(c + Vector3.new(0, 0.1, 0)), 22, GOLD, "AuraRing")
	local floor = holder(aura, "AuraBase", CFrame.new(c + Vector3.new(0, 0.4, 0)), Vector3.new(20, 0.2, 20))
	emitter(floor, {
		Name = "Sparks",
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = seq({ GOLD, Color3.fromRGB(255, 240, 160), WHITE }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(2, 3.5),
		Rate = 30,
		Speed = NumberRange.new(4, 9),
		EmissionDirection = Enum.NormalId.Top,
		Shape = Enum.ParticleEmitterShape.Cylinder,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
	})
	local body = holder(
		aura,
		"AuraBody",
		CFrame.new(c + Vector3.new(0, bodyH / 2, 0)),
		Vector3.new(size.X * 0.7, bodyH, size.Z * 0.7)
	)
	emitter(body, {
		Name = "Glow",
		Color = seq({ GOLD, Color3.fromRGB(255, 170, 40) }),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 8) }),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.4, 0.82),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(1.5, 2.5),
		Rate = 10,
		Speed = NumberRange.new(0.5, 1.5),
		Shape = Enum.ParticleEmitterShape.Box,
		ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		LightEmission = 0.8,
	})
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Brightness = 2.5
	light.Range = 34
	light.Parent = body
end

function LobbyHeroes.Build(): string
	local H = L.Heroes
	if not H then
		return "no Lobby.Heroes"
	end
	local map = Workspace:FindFirstChild("Map") :: Instance
	local old = map:FindFirstChild("LobbyHeroes")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Model")
	root.Name = "LobbyHeroes"
	buildExclusive(root, H.Exclusive)
	root.Parent = map
	local titan = map:FindFirstChild("TitanStatue")
	if titan and titan:IsA("Model") then
		local cf = titan:GetPivot()
		local at = W(H.Titan)
		local spawn = W(L.SpawnAt)
		titan:PivotTo(CFrame.lookAt(Vector3.new(at.X, cf.Y, at.Z), Vector3.new(spawn.X, cf.Y, spawn.Z))) -- the statue's front (its pivot LookVector) faces the spawn
		titanAura(titan)
	end
	return "ok"
end

return LobbyHeroes
