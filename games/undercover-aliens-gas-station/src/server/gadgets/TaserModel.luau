--!strict
-- TaserModel: the hand-held look of the Prank Taser (a chunky alien stun gun: yellow body, black grip, two prongs
-- with a crackling blue arc between the tips). Adds a Handle + parts to a Tool (set RequiresHandle = true).

local M = {}

-- cosmetic skins: "classic" is free, the rest are bought with Halloween candy
-- (server/events/halloween/CandyShop). body / stripe / grip / glow colours; `cost` in candy;
-- `order` for the shop list
M.SKINS = {
	classic = {
		name = "Classic",
		cost = 0,
		order = 1,
		body = Color3.fromRGB(255, 205, 40),
		stripe = Color3.fromRGB(28, 28, 34),
		grip = Color3.fromRGB(28, 28, 34),
		glow = Color3.fromRGB(110, 220, 255),
	},
	candycorn = {
		name = "Candy Corn",
		cost = 25,
		order = 2,
		body = Color3.fromRGB(255, 140, 30),
		stripe = Color3.fromRGB(250, 250, 240),
		grip = Color3.fromRGB(255, 220, 60),
		glow = Color3.fromRGB(255, 230, 90),
	},
	pumpkin = {
		name = "Pumpkin",
		cost = 40,
		order = 3,
		body = Color3.fromRGB(240, 110, 20),
		stripe = Color3.fromRGB(60, 40, 20),
		grip = Color3.fromRGB(70, 120, 40),
		glow = Color3.fromRGB(255, 160, 50),
	},
	ghost = {
		name = "Ghost",
		cost = 60,
		order = 4,
		body = Color3.fromRGB(240, 242, 250),
		stripe = Color3.fromRGB(180, 190, 230),
		grip = Color3.fromRGB(150, 160, 200),
		glow = Color3.fromRGB(170, 255, 210),
	},
	vampire = {
		name = "Vampire",
		cost = 90,
		order = 5,
		body = Color3.fromRGB(30, 24, 34),
		stripe = Color3.fromRGB(170, 20, 40),
		grip = Color3.fromRGB(100, 12, 28),
		glow = Color3.fromRGB(255, 50, 70),
	},
	gold = {
		name = "Golden",
		cost = 150,
		order = 6,
		body = Color3.fromRGB(235, 190, 60),
		stripe = Color3.fromRGB(255, 240, 160),
		grip = Color3.fromRGB(160, 110, 30),
		glow = Color3.fromRGB(255, 235, 120),
	},
} :: { [string]: any }

function M.paint(tool: Tool, skinId: string?)
	local s = M.SKINS[skinId or "classic"] or M.SKINS.classic
	local function col(name: string, c: Color3)
		local p = tool:FindFirstChild(name) :: BasePart?
		if p then
			p.Color = c
		end
	end
	col("Handle", s.grip)
	col("Body", s.body)
	col("Stripe", s.stripe)
	col("TipL", s.glow)
	col("TipR", s.glow)
	local arc = tool:FindFirstChild("Arc") :: BasePart?
	if arc then
		arc.Color = s.glow
		local l = arc:FindFirstChildOfClass("PointLight")
		if l then
			l.Color = s.glow
		end
		local e = arc:FindFirstChildOfClass("ParticleEmitter")
		if e then
			e.Color = ColorSequence.new(s.glow)
		end
	end
end

local function part(
	tool: Tool,
	name: string,
	size: Vector3,
	color: Color3,
	mat: Enum.Material,
	offset: CFrame,
	handle: BasePart?
): BasePart
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if handle then
		p.CFrame = handle.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = p
		w.Parent = p
	end
	p.Parent = tool
	return p
end

function M.addTo(tool: Tool, skin: string?)
	if tool:FindFirstChild("Handle") then
		return
	end
	local YELLOW = Color3.fromRGB(255, 205, 40)
	local BLACK = Color3.fromRGB(28, 28, 34)
	local BLUE = Color3.fromRGB(110, 220, 255)
	-- the grip is the Handle (held in the fist); the body and prongs point forward (-Z)
	local handle =
		part(tool, "Handle", Vector3.new(0.5, 1.1, 0.6), BLACK, Enum.Material.SmoothPlastic, CFrame.new(), nil)
	handle.Name = "Handle"
	part(
		tool,
		"Body",
		Vector3.new(0.62, 0.7, 1.7),
		YELLOW,
		Enum.Material.SmoothPlastic,
		CFrame.new(0, 0.85, -0.55),
		handle
	)
	part(
		tool,
		"Stripe",
		Vector3.new(0.66, 0.16, 1.2),
		BLACK,
		Enum.Material.SmoothPlastic,
		CFrame.new(0, 0.85, -0.55),
		handle
	)
	part(
		tool,
		"Trigger",
		Vector3.new(0.2, 0.35, 0.18),
		Color3.fromRGB(220, 50, 50),
		Enum.Material.SmoothPlastic,
		CFrame.new(0, 0.35, -0.35),
		handle
	)
	local pl = part(
		tool,
		"ProngL",
		Vector3.new(0.14, 0.14, 0.9),
		BLACK,
		Enum.Material.Metal,
		CFrame.new(-0.2, 0.95, -1.9),
		handle
	)
	local pr = part(
		tool,
		"ProngR",
		Vector3.new(0.14, 0.14, 0.9),
		BLACK,
		Enum.Material.Metal,
		CFrame.new(0.2, 0.95, -1.9),
		handle
	)
	part(tool, "TipL", Vector3.new(0.2, 0.2, 0.2), BLUE, Enum.Material.Neon, CFrame.new(-0.2, 0.95, -2.4), handle)
	part(tool, "TipR", Vector3.new(0.2, 0.2, 0.2), BLUE, Enum.Material.Neon, CFrame.new(0.2, 0.95, -2.4), handle)
	local arc =
		part(tool, "Arc", Vector3.new(0.4, 0.06, 0.06), BLUE, Enum.Material.Neon, CFrame.new(0, 0.95, -2.4), handle)
	arc.Transparency = 0.2
	local light = Instance.new("PointLight")
	light.Color = BLUE
	light.Range = 6
	light.Brightness = 1.2
	light.Parent = arc
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(BLUE)
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.25, 0)
	sparks.Lifetime = NumberRange.new(0.15, 0.3)
	sparks.Rate = 14
	sparks.Speed = NumberRange.new(1, 3)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Parent = arc
	pl.Name, pr.Name = "ProngL", "ProngR"
	tool.RequiresHandle = true
	tool.GripPos = Vector3.new(0, -0.1, 0)
	if skin and skin ~= "classic" then
		M.paint(tool, skin)
	end
end

return M
