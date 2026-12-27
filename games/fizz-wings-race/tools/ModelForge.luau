--!strict
-- Builds every bottle, pet and egg model from plain Parts. Run once from the Command Bar (safe to
-- re-run, it replaces the old models)
--     require(script.Parent.ModelForge).Build()
--
-- Output:
--   ServerStorage.BottleModels.<BottleId>   PrimaryPart "Handle" (invisible, unanchored) + Attachment "Nozzle"
--   ReplicatedStorage.PetModels.<PetId>     PrimaryPart "Body" (anchored, everything welded, no collisions)
--   ServerStorage.EggModels.<EggId>         PrimaryPart "Shell" (anchored, for the egg stands)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)

local ModelForge = {}

local UP = CFrame.Angles(0, 0, math.rad(90)) -- turns a Roblox cylinder (X axis) upright

local RAINBOW = {
	Color3.fromRGB(255, 70, 70),
	Color3.fromRGB(255, 160, 50),
	Color3.fromRGB(255, 230, 60),
	Color3.fromRGB(80, 220, 90),
	Color3.fromRGB(70, 150, 255),
	Color3.fromRGB(170, 90, 255),
}

-- Part helpers
local function newPart(
	model: Model,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	p.Parent = model
	return p
end

local function box(model, name, size, position, color, material)
	return newPart(model, name, size, CFrame.new(position), color, material)
end

-- Upright cylinder: height along Y.
local function cyl(model, name, height, diameter, position, color, material)
	local p = newPart(model, name, Vector3.new(height, diameter, diameter), CFrame.new(position) * UP, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(model, name, diameter, position, color, material)
	local p = newPart(model, name, Vector3.new(diameter, diameter, diameter), CFrame.new(position), color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function finish(model: Model, primary: BasePart, anchorPrimary: boolean)
	model.PrimaryPart = primary
	for _, child in ipairs(model:GetDescendants()) do
		if child:IsA("BasePart") and child ~= primary then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = primary
			weld.Part1 = child
			weld.Parent = child
		end
	end
	primary.Anchored = anchorPrimary
	return model
end

local function resetFolder(parent: Instance, name: string): Folder
	local old = parent:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

-- Bottles (Handle = invisible center part at the origin; the hand holds it)
local function startBottle(id: string): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = id
	local handle = box(model, "Handle", Vector3.new(0.5, 0.5, 0.5), Vector3.zero, Color3.new(1, 1, 1))
	handle.Transparency = 1
	return model, handle
end

local function addNozzle(handle: BasePart, topY: number)
	local nozzle = Instance.new("Attachment")
	nozzle.Name = "Nozzle"
	nozzle.Position = Vector3.new(0, topY, 0)
	nozzle.Parent = handle
end

local BOTTLE_BUILDERS = {}

BOTTLE_BUILDERS.SodaCan = function(m, h)
	cyl(m, "Can", 1.2, 0.8, Vector3.zero, Color3.fromRGB(220, 40, 40))
	cyl(m, "Label", 0.4, 0.82, Vector3.new(0, 0.05, 0), Color3.fromRGB(255, 255, 255))
	cyl(m, "Rim", 0.1, 0.7, Vector3.new(0, 0.65, 0), Color3.fromRGB(190, 190, 200), Enum.Material.Metal)
	addNozzle(h, 0.7)
end

BOTTLE_BUILDERS.GlassBottle = function(m, h)
	local glass = cyl(m, "Body", 1.5, 0.8, Vector3.zero, Color3.fromRGB(80, 200, 120), Enum.Material.Glass)
	glass.Transparency = 0.25
	local neck = cyl(m, "Neck", 0.6, 0.35, Vector3.new(0, 1.05, 0), Color3.fromRGB(80, 200, 120), Enum.Material.Glass)
	neck.Transparency = 0.25
	cyl(m, "Cap", 0.15, 0.4, Vector3.new(0, 1.42, 0), Color3.fromRGB(230, 50, 50))
	cyl(m, "Label", 0.5, 0.82, Vector3.new(0, 0, 0), Color3.fromRGB(255, 240, 200))
	addNozzle(h, 1.5)
end

BOTTLE_BUILDERS.TwoLiter = function(m, h)
	local body = cyl(m, "Body", 2, 1, Vector3.zero, Color3.fromRGB(90, 45, 20), Enum.Material.Glass)
	body.Transparency = 0.15
	cyl(m, "Label", 0.6, 1.02, Vector3.new(0, 0.1, 0), Color3.fromRGB(220, 30, 30))
	cyl(m, "Shoulder", 0.4, 0.6, Vector3.new(0, 1.2, 0), Color3.fromRGB(90, 45, 20), Enum.Material.Glass)
	cyl(m, "Cap", 0.25, 0.4, Vector3.new(0, 1.52, 0), Color3.fromRGB(230, 50, 50))
	addNozzle(h, 1.7)
end

BOTTLE_BUILDERS.PartyKeg = function(m, h)
	cyl(m, "Keg", 2, 1.6, Vector3.zero, Color3.fromRGB(190, 190, 200), Enum.Material.Metal)
	cyl(m, "BandTop", 0.15, 1.65, Vector3.new(0, 0.7, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	cyl(m, "BandBottom", 0.15, 1.65, Vector3.new(0, -0.7, 0), Color3.fromRGB(60, 60, 70), Enum.Material.Metal)
	box(m, "Tap", Vector3.new(0.3, 0.4, 0.3), Vector3.new(0, 1.15, 0), Color3.fromRGB(40, 40, 45))
	box(m, "TapHandle", Vector3.new(0.6, 0.15, 0.15), Vector3.new(0.25, 1.35, 0), Color3.fromRGB(230, 50, 50))
	addNozzle(h, 1.4)
end

BOTTLE_BUILDERS.FireExtinguisher = function(m, h)
	cyl(m, "Tank", 2.4, 1, Vector3.zero, Color3.fromRGB(220, 30, 30))
	cyl(m, "Label", 0.6, 1.02, Vector3.new(0, 0.1, 0), Color3.fromRGB(255, 255, 255))
	cyl(m, "Valve", 0.35, 0.45, Vector3.new(0, 1.37, 0), Color3.fromRGB(40, 40, 45), Enum.Material.Metal)
	box(
		m,
		"Lever",
		Vector3.new(0.9, 0.12, 0.2),
		Vector3.new(0.25, 1.6, 0),
		Color3.fromRGB(40, 40, 45),
		Enum.Material.Metal
	)
	box(m, "Hose", Vector3.new(0.15, 1.6, 0.15), Vector3.new(0.6, 0.6, 0), Color3.fromRGB(30, 30, 30))
	box(m, "HoseTip", Vector3.new(0.25, 0.35, 0.25), Vector3.new(0.6, -0.3, 0), Color3.fromRGB(30, 30, 30))
	addNozzle(h, 1.7)
end

BOTTLE_BUILDERS.WaterCooler = function(m, h)
	local jug = cyl(m, "Jug", 2, 1.7, Vector3.zero, Color3.fromRGB(110, 190, 255), Enum.Material.Glass)
	jug.Transparency = 0.3
	cyl(m, "Water", 1.6, 1.5, Vector3.new(0, -0.15, 0), Color3.fromRGB(60, 140, 255), Enum.Material.Neon).Transparency =
		0.5
	cyl(m, "Neck", 0.4, 0.6, Vector3.new(0, 1.2, 0), Color3.fromRGB(110, 190, 255), Enum.Material.Glass).Transparency =
		0.3
	cyl(m, "Cap", 0.2, 0.65, Vector3.new(0, 1.5, 0), Color3.fromRGB(40, 90, 200))
	addNozzle(h, 1.6)
end

BOTTLE_BUILDERS.GoldenSoda = function(m, h)
	local gold = Color3.fromRGB(255, 200, 40)
	local body = cyl(m, "Body", 2.2, 1.1, Vector3.zero, gold, Enum.Material.Foil)
	body.Reflectance = 0.2
	cyl(m, "Label", 0.6, 1.12, Vector3.new(0, 0.1, 0), Color3.fromRGB(255, 255, 255))
	cyl(m, "Shoulder", 0.4, 0.65, Vector3.new(0, 1.3, 0), gold, Enum.Material.Foil)
	cyl(m, "Cap", 0.25, 0.45, Vector3.new(0, 1.62, 0), Color3.fromRGB(255, 255, 255), Enum.Material.Neon)
	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = gold
	sparkles.Parent = body
	addNozzle(h, 1.8)
end

BOTTLE_BUILDERS.RainbowRocket = function(m, h)
	cyl(m, "Body", 3, 1.2, Vector3.zero, Color3.fromRGB(245, 245, 250))
	for i, color in ipairs(RAINBOW) do
		cyl(m, "Band" .. i, 0.18, 1.22, Vector3.new(0, -1.1 + (i - 1) * 0.36, 0), color, Enum.Material.Neon)
	end
	cyl(m, "NoseLow", 0.5, 0.9, Vector3.new(0, 1.75, 0), Color3.fromRGB(255, 70, 70))
	cyl(m, "NoseMid", 0.4, 0.55, Vector3.new(0, 2.2, 0), Color3.fromRGB(255, 70, 70))
	cyl(m, "NoseTip", 0.3, 0.25, Vector3.new(0, 2.55, 0), Color3.fromRGB(255, 230, 60), Enum.Material.Neon)
	for i = 0, 2 do
		local angle = math.rad(i * 120)
		local offset = Vector3.new(math.cos(angle) * 0.75, -1.3, math.sin(angle) * 0.75)
		local fin = newPart(
			m,
			"Fin" .. (i + 1),
			Vector3.new(0.12, 0.8, 0.6),
			CFrame.new(offset) * CFrame.Angles(0, -angle, 0),
			Color3.fromRGB(255, 70, 70)
		)
		fin.Name = "Fin" .. (i + 1)
	end
	addNozzle(h, 2.7)
end

-- Halloween 2026: orange bottle with a little pumpkin for a cap
BOTTLE_BUILDERS.PumpkinSpice = function(m, h)
	local orange = Color3.fromRGB(255, 140, 30)
	cyl(m, "Body", 2.1, 1.05, Vector3.zero, orange)
	cyl(m, "Label", 0.6, 1.07, Vector3.new(0, 0.05, 0), Color3.fromRGB(70, 40, 100))
	cyl(m, "Band", 0.12, 1.08, Vector3.new(0, 0.42, 0), Color3.fromRGB(255, 214, 80), Enum.Material.Neon)
	cyl(m, "Shoulder", 0.4, 0.6, Vector3.new(0, 1.25, 0), orange)
	ball(m, "Cap", 0.62, Vector3.new(0, 1.62, 0), Color3.fromRGB(240, 110, 20))
	box(m, "Stem", Vector3.new(0.12, 0.25, 0.12), Vector3.new(0, 1.98, 0), Color3.fromRGB(70, 120, 40))
	addNozzle(h, 1.9)
end

local function buildBottles()
	-- Bottles without a builder here (LavaSurge, ToxicBrew, GalaxyJug, RoyalFizz were made in Studio) keep
	-- their existing model instead of being wiped by the reset below
	local kept: { [string]: Instance } = {}
	local old = ServerStorage:FindFirstChild("BottleModels")
	if old then
		for _, bottle in ipairs(Config.Bottles) do
			local existing = old:FindFirstChild(bottle.Id)
			if existing and not BOTTLE_BUILDERS[bottle.Id] then
				kept[bottle.Id] = existing
			end
		end
		for _, existing in pairs(kept) do
			existing.Parent = nil
		end
	end
	local folder = resetFolder(ServerStorage, "BottleModels")
	for _, bottle in ipairs(Config.Bottles) do
		local builder = BOTTLE_BUILDERS[bottle.Id]
		if builder then
			local model, handle = startBottle(bottle.Id)
			builder(model, handle)
			finish(model, handle, false)
			model.Parent = folder
		elseif kept[bottle.Id] then
			kept[bottle.Id].Parent = folder
		else
			warn("[ModelForge] No bottle builder for", bottle.Id)
		end
	end
	return folder
end

-- Pets (front = -Z, Body = PrimaryPart at the origin)
local BLACK = Color3.fromRGB(25, 25, 30)
local WHITE = Color3.fromRGB(255, 255, 255)
local PINK = Color3.fromRGB(255, 140, 170)

local PET_SPECS = {
	FizzyCat = { Kind = "Cat", Body = Color3.fromRGB(240, 240, 245), Accent = Color3.fromRGB(110, 190, 255) },
	BubbleDog = { Kind = "Dog", Body = Color3.fromRGB(150, 210, 255), Accent = WHITE },
	ColaBunny = { Kind = "Bunny", Body = Color3.fromRGB(110, 60, 30), Accent = Color3.fromRGB(220, 40, 40) },
	LimeFox = { Kind = "Fox", Body = Color3.fromRGB(140, 230, 60), Accent = WHITE },
	GoldenFizzDragon = {
		Kind = "Dragon",
		Body = Color3.fromRGB(255, 200, 40),
		Accent = Color3.fromRGB(255, 120, 20),
		Material = Enum.Material.Foil,
		Glow = true,
	},

	GoldCat = { Kind = "Cat", Body = Color3.fromRGB(255, 200, 40), Accent = WHITE, Material = Enum.Material.Foil },
	GoldDog = { Kind = "Dog", Body = Color3.fromRGB(255, 200, 40), Accent = WHITE, Material = Enum.Material.Foil },
	GoldBunny = { Kind = "Bunny", Body = Color3.fromRGB(255, 200, 40), Accent = PINK, Material = Enum.Material.Foil },
	DiamondFox = {
		Kind = "Fox",
		Body = Color3.fromRGB(150, 240, 255),
		Accent = WHITE,
		Material = Enum.Material.Glass,
		Transparency = 0.15,
		Glow = true,
	},
	RainbowUnicorn = {
		Kind = "Unicorn",
		Body = WHITE,
		Accent = Color3.fromRGB(255, 230, 60),
		Rainbow = true,
		Glow = true,
	},

	DailyFizzFox = {
		Kind = "Fox",
		Body = Color3.fromRGB(255, 140, 40),
		Accent = Color3.fromRGB(110, 190, 255),
		Glow = true,
	},
	UltraColaCat = {
		Kind = "Cat",
		Body = Color3.fromRGB(150, 20, 30),
		Accent = Color3.fromRGB(255, 200, 40),
		AccentNeon = true,
		Glow = true,
	},

	-- Halloween 2026 (Haunted Egg); Event = built by ModelForge.BuildEvent without touching the other models
	PumpkinCat = {
		Kind = "Cat",
		Body = Color3.fromRGB(255, 140, 30),
		Accent = Color3.fromRGB(40, 30, 50),
		Event = true,
	},
	GhostDog = {
		Kind = "Dog",
		Body = Color3.fromRGB(235, 240, 255),
		Accent = Color3.fromRGB(170, 200, 255),
		Material = Enum.Material.Glass,
		Transparency = 0.25,
		AccentNeon = true,
		Event = true,
	},
	BatBunny = {
		Kind = "Bunny",
		Body = Color3.fromRGB(70, 44, 100),
		Accent = Color3.fromRGB(190, 110, 255),
		AccentNeon = true,
		Event = true,
	},
	CandyFox = {
		Kind = "Fox",
		Body = Color3.fromRGB(255, 140, 30),
		Accent = Color3.fromRGB(255, 232, 110),
		Glow = true,
		Event = true,
	},
	JackDragon = {
		Kind = "Dragon",
		Body = Color3.fromRGB(255, 130, 20),
		Accent = Color3.fromRGB(120, 255, 90),
		Glow = true,
		Event = true,
	},
}

local function buildPet(petId: string, spec): Model
	local m = Instance.new("Model")
	m.Name = petId

	local material = spec.Material or Enum.Material.SmoothPlastic
	local accentMaterial = if spec.AccentNeon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	local kind = spec.Kind

	-- upright biped (front = -Z): torso at the origin, head on top, two legs, two arms holding a soda can
	local bodySize = Vector3.new(1.6, 1.8, 1.2)
	if kind == "Dragon" or kind == "Unicorn" then
		bodySize = Vector3.new(1.8, 1.9, 1.3)
	end
	local body = box(m, "Body", bodySize, Vector3.zero, spec.Body, material)
	local headY = bodySize.Y / 2 + 0.7
	local headTop = headY + 0.7
	box(
		m,
		"Belly",
		Vector3.new(bodySize.X * 0.6, bodySize.Y * 0.55, 0.1),
		Vector3.new(0, -0.1, -bodySize.Z / 2 - 0.04),
		spec.Accent,
		accentMaterial
	)
	box(m, "Head", Vector3.new(1.5, 1.4, 1.4), Vector3.new(0, headY, 0), spec.Body, material)

	-- face
	box(m, "EyeL", Vector3.new(0.25, 0.35, 0.1), Vector3.new(-0.35, headY + 0.15, -0.71), BLACK)
	box(m, "EyeR", Vector3.new(0.25, 0.35, 0.1), Vector3.new(0.35, headY + 0.15, -0.71), BLACK)
	box(m, "Nose", Vector3.new(0.25, 0.18, 0.12), Vector3.new(0, headY - 0.15, -0.72), PINK)

	-- legs (two, standing)
	local legH = 1
	for i, x in ipairs({ -0.4, 0.4 }) do
		box(
			m,
			"Leg" .. i,
			Vector3.new(0.6, legH, 0.6),
			Vector3.new(x, -bodySize.Y / 2 - legH / 2, -0.05),
			spec.Body,
			material
		)
		box(
			m,
			"Foot" .. i,
			Vector3.new(0.7, 0.25, 0.9),
			Vector3.new(x, -bodySize.Y / 2 - legH + 0.12, -0.2),
			spec.Accent,
			accentMaterial
		)
	end

	-- arms forward, holding a soda can at chest height
	local canY, canZ = 0.1, -bodySize.Z / 2 - 0.65
	for i, x in ipairs({ -0.55, 0.55 }) do
		box(m, "Arm" .. i, Vector3.new(0.4, 0.4, 1.1), Vector3.new(x, canY, -bodySize.Z / 2 - 0.1), spec.Body, material)
		box(m, "Hand" .. i, Vector3.new(0.45, 0.45, 0.4), Vector3.new(x * 0.62, canY, canZ), spec.Body, material)
	end
	cyl(m, "Can", 1.2, 0.7, Vector3.new(0, canY, canZ), Color3.fromRGB(220, 40, 40))
	cyl(m, "CanLabel", 0.4, 0.72, Vector3.new(0, canY, canZ), WHITE)
	cyl(m, "CanRim", 0.1, 0.6, Vector3.new(0, canY + 0.65, canZ), Color3.fromRGB(190, 190, 200), Enum.Material.Metal)

	local backZ = bodySize.Z / 2
	if kind == "Cat" then
		box(m, "EarL", Vector3.new(0.4, 0.45, 0.2), Vector3.new(-0.45, headTop + 0.22, 0), spec.Accent, accentMaterial)
		box(m, "EarR", Vector3.new(0.4, 0.45, 0.2), Vector3.new(0.45, headTop + 0.22, 0), spec.Accent, accentMaterial)
		box(m, "Tail", Vector3.new(0.3, 1.1, 0.3), Vector3.new(0, -0.6, backZ + 0.2), spec.Accent, accentMaterial)
	elseif kind == "Dog" then
		box(m, "EarL", Vector3.new(0.3, 0.8, 0.5), Vector3.new(-0.9, headY, 0), spec.Accent, accentMaterial)
		box(m, "EarR", Vector3.new(0.3, 0.8, 0.5), Vector3.new(0.9, headY, 0), spec.Accent, accentMaterial)
		box(m, "Snout", Vector3.new(0.8, 0.5, 0.4), Vector3.new(0, headY - 0.2, -0.85), spec.Accent, accentMaterial)
		box(m, "Tail", Vector3.new(0.3, 0.3, 0.8), Vector3.new(0, -0.5, backZ + 0.4), spec.Body, material)
	elseif kind == "Bunny" then
		box(m, "EarL", Vector3.new(0.3, 1.3, 0.2), Vector3.new(-0.35, headTop + 0.65, 0), spec.Body, material)
		box(m, "EarR", Vector3.new(0.3, 1.3, 0.2), Vector3.new(0.35, headTop + 0.65, 0), spec.Body, material)
		box(
			m,
			"EarInL",
			Vector3.new(0.15, 1, 0.05),
			Vector3.new(-0.35, headTop + 0.65, -0.12),
			spec.Accent,
			accentMaterial
		)
		box(
			m,
			"EarInR",
			Vector3.new(0.15, 1, 0.05),
			Vector3.new(0.35, headTop + 0.65, -0.12),
			spec.Accent,
			accentMaterial
		)
		ball(m, "Tail", 0.6, Vector3.new(0, -0.6, backZ + 0.2), WHITE)
	elseif kind == "Fox" then
		box(m, "EarL", Vector3.new(0.45, 0.65, 0.2), Vector3.new(-0.45, headTop + 0.3, 0), spec.Body, material)
		box(m, "EarR", Vector3.new(0.45, 0.65, 0.2), Vector3.new(0.45, headTop + 0.3, 0), spec.Body, material)
		box(m, "Snout", Vector3.new(0.6, 0.4, 0.5), Vector3.new(0, headY - 0.2, -0.9), spec.Accent, accentMaterial)
		box(m, "Tail", Vector3.new(0.6, 0.6, 1.4), Vector3.new(0, -0.6, backZ + 0.7), spec.Body, material)
		box(m, "TailTip", Vector3.new(0.62, 0.62, 0.4), Vector3.new(0, -0.6, backZ + 1.5), spec.Accent, accentMaterial)
	elseif kind == "Dragon" then
		box(
			m,
			"HornL",
			Vector3.new(0.2, 0.6, 0.2),
			Vector3.new(-0.4, headTop + 0.3, 0.3),
			spec.Accent,
			Enum.Material.Neon
		)
		box(
			m,
			"HornR",
			Vector3.new(0.2, 0.6, 0.2),
			Vector3.new(0.4, headTop + 0.3, 0.3),
			spec.Accent,
			Enum.Material.Neon
		)
		newPart(
			m,
			"WingL",
			Vector3.new(1.6, 1.6, 0.1),
			CFrame.new(-1.3, 0.5, backZ + 0.25) * CFrame.Angles(0, math.rad(-25), math.rad(20)),
			spec.Accent,
			Enum.Material.Neon
		)
		newPart(
			m,
			"WingR",
			Vector3.new(1.6, 1.6, 0.1),
			CFrame.new(1.3, 0.5, backZ + 0.25) * CFrame.Angles(0, math.rad(25), math.rad(-20)),
			spec.Accent,
			Enum.Material.Neon
		)
		for i = 1, 3 do
			box(
				m,
				"Spike" .. i,
				Vector3.new(0.25, 0.4, 0.25),
				Vector3.new(0, 0.6 - (i - 1) * 0.6, backZ + 0.15),
				spec.Accent,
				Enum.Material.Neon
			)
		end
		box(m, "Tail", Vector3.new(0.5, 0.5, 1.6), Vector3.new(0, -0.7, backZ + 0.8), spec.Body, material)
		box(m, "Snout", Vector3.new(0.7, 0.45, 0.4), Vector3.new(0, headY - 0.2, -0.85), spec.Accent, accentMaterial)
	elseif kind == "Unicorn" then
		cyl(m, "Horn", 1, 0.25, Vector3.new(0, headTop + 0.5, -0.3), spec.Accent, Enum.Material.Neon)
		box(m, "EarL", Vector3.new(0.3, 0.45, 0.2), Vector3.new(-0.5, headTop + 0.15, 0.2), spec.Body, material)
		box(m, "EarR", Vector3.new(0.3, 0.45, 0.2), Vector3.new(0.5, headTop + 0.15, 0.2), spec.Body, material)
		for i, color in ipairs(RAINBOW) do
			box(
				m,
				"Mane" .. i,
				Vector3.new(0.3, 0.3, 0.4),
				Vector3.new(0, headTop - 0.1 - (i - 1) * 0.3, 0.75 + (i - 1) * 0.1),
				color,
				Enum.Material.Neon
			)
		end
		box(m, "Tail", Vector3.new(0.4, 0.9, 0.4), Vector3.new(0, -0.6, backZ + 0.3), RAINBOW[5], Enum.Material.Neon)
	end

	if spec.Transparency then
		for _, child in ipairs(m:GetChildren()) do
			if child:IsA("BasePart") and child.Material == Enum.Material.Glass then
				child.Transparency = spec.Transparency
			end
		end
	end

	if spec.Glow then
		local light = Instance.new("PointLight")
		light.Color = spec.Accent
		light.Brightness = 1.5
		light.Range = 8
		light.Parent = body
	end

	m:ScaleTo(0.7)
	return finish(m, body, true)
end

local function buildPets()
	local folder = resetFolder(ReplicatedStorage, "PetModels")
	for petId in pairs(Config.Pets) do
		local spec = PET_SPECS[petId]
		if spec then
			buildPet(petId, spec).Parent = folder
		else
			warn("[ModelForge] No pet spec for", petId)
		end
	end
	return folder
end

-- Eggs (display models for the stands)
local EGG_SPECS = {
	SodaEgg = { Shell = Color3.fromRGB(150, 210, 255), Spots = WHITE, Material = Enum.Material.SmoothPlastic },
	GoldenEgg = { Shell = Color3.fromRGB(255, 200, 40), Spots = WHITE, Material = Enum.Material.Foil, Sparkle = true },
	HauntedEgg = {
		Shell = Color3.fromRGB(46, 32, 66),
		Spots = Color3.fromRGB(190, 110, 255),
		Material = Enum.Material.SmoothPlastic,
		Sparkle = true,
	},
}

local function buildEgg(eggId: string, spec): Model
	local m = Instance.new("Model")
	m.Name = eggId

	local shell = box(m, "Shell", Vector3.new(4, 5, 4), Vector3.zero, spec.Shell, spec.Material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shell

	local spots = {
		Vector3.new(1.6, 0.8, -0.8),
		Vector3.new(-1.5, 0.3, -1),
		Vector3.new(0.6, -1, -1.75),
		Vector3.new(-0.7, 1.5, -1.4),
		Vector3.new(1.2, -0.5, 1.4),
		Vector3.new(-1.4, -0.8, 1.2),
	}
	for i, pos in ipairs(spots) do
		ball(m, "Spot" .. i, 0.7, pos, spec.Spots, Enum.Material.Neon)
	end

	if spec.Sparkle then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = spec.Shell
		sparkles.Parent = shell
	end

	return finish(m, shell, true)
end

local function buildEggs()
	local folder = resetFolder(ServerStorage, "EggModels")
	for _, egg in ipairs(Config.Eggs) do
		local spec = EGG_SPECS[egg.Id]
		if spec then
			buildEgg(egg.Id, spec).Parent = folder
		else
			warn("[ModelForge] No egg spec for", egg.Id)
		end
	end
	return folder
end

-- Entry point
function ModelForge.Build()
	local bottles = buildBottles()
	local pets = buildPets()
	local eggs = buildEggs()
	ModelForge.AddStickers()
	print(
		string.format(
			"[ModelForge] Built %d bottles, %d pets, %d eggs",
			#bottles:GetChildren(),
			#pets:GetChildren(),
			#eggs:GetChildren()
		)
	)
end

-- Event models only (Config entries with Event, specs with Event): added to / replaced in the existing folders, nothing else
-- is rebuilt. Run once in Edit after an event adds models: require(script.Parent.ModelForge).BuildEvent()
function ModelForge.BuildEvent()
	local function folderOf(parent: Instance, name: string): Instance
		local f = parent:FindFirstChild(name)
		if not f then
			f = Instance.new("Folder")
			f.Name = name
			f.Parent = parent
		end
		return f :: Instance
	end
	local function put(folder: Instance, m: Model)
		local old = folder:FindFirstChild(m.Name)
		if old then
			old:Destroy()
		end
		m.Parent = folder
	end
	local nb, np, ne = 0, 0, 0
	local bottles = folderOf(ServerStorage, "BottleModels")
	for _, bottle in ipairs(Config.Bottles) do
		local builder = BOTTLE_BUILDERS[bottle.Id]
		if bottle.Event and builder then
			local model, handle = startBottle(bottle.Id)
			builder(model, handle)
			finish(model, handle, false)
			put(bottles, model)
			nb += 1
		end
	end
	local pets = folderOf(ReplicatedStorage, "PetModels")
	for petId in pairs(Config.Pets) do
		local spec = PET_SPECS[petId]
		if spec and spec.Event then
			put(pets, buildPet(petId, spec))
			np += 1
		end
	end
	local eggs = folderOf(ServerStorage, "EggModels")
	for _, egg in ipairs(Config.Eggs) do
		local spec = EGG_SPECS[egg.Id]
		if egg.Event and spec then
			put(eggs, buildEgg(egg.Id, spec))
			ne += 1
		end
	end
	print(string.format("[ModelForge] Event models: %d bottles, %d pets, %d eggs", nb, np, ne))
end

-- A printed "FIZZ" sticker on the front and back of every bottle's label band (the bottles
-- now grow up to x5 with the Fizz bar, so the print reads). Added to the existing BottleModels in
-- place (welded to the Handle); safe to re-run.
--   require(script.Parent.ModelForge).AddStickers()
local STICKERS = {
	-- y = label band centre (Handle space, scale 1), h = sticker height, d = the bottle's diameter there
	SodaCan = {
		y = 0.05,
		h = 0.32,
		d = 0.82,
		plate = Color3.fromRGB(255, 255, 255),
		text = Color3.fromRGB(225, 45, 45),
		word = "FIZZ",
	},
	GlassBottle = {
		y = 0,
		h = 0.4,
		d = 0.82,
		plate = Color3.fromRGB(255, 240, 200),
		text = Color3.fromRGB(60, 170, 90),
		word = "FIZZ",
	},
	TwoLiter = {
		y = 0.1,
		h = 0.46,
		d = 1.02,
		plate = Color3.fromRGB(220, 30, 30),
		text = Color3.fromRGB(255, 255, 255),
		word = "FIZZ",
	},
	PartyKeg = {
		y = 0,
		h = 0.5,
		d = 1.6,
		plate = Color3.fromRGB(60, 60, 70),
		text = Color3.fromRGB(255, 205, 50),
		word = "FIZZ",
	},
	FireExtinguisher = {
		y = 0.1,
		h = 0.46,
		d = 1.02,
		plate = Color3.fromRGB(255, 255, 255),
		text = Color3.fromRGB(220, 30, 30),
		word = "FIZZ",
	},
	WaterCooler = {
		y = -0.1,
		h = 0.5,
		d = 1.7,
		plate = Color3.fromRGB(200, 236, 255),
		text = Color3.fromRGB(40, 110, 220),
		word = "FIZZ",
	},
	GoldenSoda = {
		y = 0.1,
		h = 0.46,
		d = 1.12,
		plate = Color3.fromRGB(255, 255, 255),
		text = Color3.fromRGB(230, 170, 20),
		word = "FIZZ",
	},
	PumpkinSpice = {
		y = 0.05,
		h = 0.46,
		d = 1.07,
		plate = Color3.fromRGB(70, 40, 100),
		text = Color3.fromRGB(255, 160, 50),
		word = "SPICE",
	},
}

function ModelForge.AddStickers(): number
	local folder = ServerStorage:FindFirstChild("BottleModels")
	if not folder then
		return 0
	end
	local count = 0
	for _, model in ipairs(folder:GetChildren()) do
		local spec = STICKERS[model.Name]
		local handle = model:IsA("Model") and model.PrimaryPart
		if spec and handle then
			for _, old in ipairs(model:GetChildren()) do
				if old.Name == "Sticker" then
					old:Destroy()
				end
			end
			local scale = (model :: Model):GetScale()
			local w = spec.d * 0.45 * scale
			for _, side in ipairs({ -1, 1 }) do
				local p = Instance.new("Part")
				p.Name = "Sticker"
				p.Size = Vector3.new(w, spec.h * scale, 0.03 * scale)
				p.CFrame = handle.CFrame * CFrame.new(0, spec.y * scale, side * (spec.d / 2 + 0.012) * scale)
				p.Color = spec.plate
				p.Material = Enum.Material.SmoothPlastic
				p.TopSurface = Enum.SurfaceType.Smooth
				p.BottomSurface = Enum.SurfaceType.Smooth
				p.Anchored = false
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
				p.Massless = true
				p.CastShadow = false
				p.Parent = model
				local weld = Instance.new("WeldConstraint")
				weld.Part0 = handle
				weld.Part1 = p
				weld.Parent = p
				local sg = Instance.new("SurfaceGui")
				sg.Face = if side < 0 then Enum.NormalId.Front else Enum.NormalId.Back
				sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				sg.PixelsPerStud = 220
				sg.LightInfluence = 1
				sg.MaxDistance = 120
				sg.Parent = p
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromScale(0.94, 0.9)
				l.Position = UDim2.fromScale(0.03, 0.05)
				l.Font = Enum.Font.FredokaOne
				l.TextScaled = true
				l.Text = spec.word
				l.TextColor3 = spec.text
				local st = Instance.new("UIStroke")
				st.Thickness = 2
				st.Color = Color3.fromRGB(28, 22, 40)
				st.Parent = l
				l.Parent = sg
				count += 1
			end
		end
	end
	print(`[ModelForge] {count} bottle stickers`)
	return count
end

function ModelForge.BuildPets()
	local pets = buildPets()
	print(string.format("[ModelForge] Rebuilt %d pets", #pets:GetChildren()))
end

return ModelForge
