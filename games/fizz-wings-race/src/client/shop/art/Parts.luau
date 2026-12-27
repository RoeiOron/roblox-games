--!strict
-- The pieces a small 3D shop picture is made of.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local Parts = {}

Parts.A = ShopUiConfig.Art3d
Parts.CYL = Enum.PartType.Cylinder
Parts.BALL = Enum.PartType.Ball
Parts.BLOCK = Enum.PartType.Block
Parts.WHITE = Color3.new(1, 1, 1)
Parts.Kinds = {
	"dumbbell",
	"bottle",
	"trophy",
	"bolt",
	"crown",
	"globe",
	"ring",
	"paw",
	"coins",
	"gift",
	"pad",
	"clock",
	"cog",
	"house",
	"egg",
	"wing",
	"pumpkin",
	"backpack",
	"basket",
	"drink",
	"wings",
}

function Parts.lighten(c: Color3, t: number): Color3
	return c:Lerp(Parts.WHITE, t)
end

function Parts.darken(c: Color3, t: number): Color3
	return c:Lerp(Color3.new(0, 0, 0), t)
end

function Parts.part(
	model: Model,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

function Parts.wedge(model: Model, size: Vector3, cf: CFrame, color: Color3): WedgePart
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = false
	w.CanTouch = false
	w.CanQuery = false
	w.CastShadow = false
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Enum.Material.SmoothPlastic
	w.Parent = model
	return w
end

-- A cylinder standing up (Roblox cylinders lie along X): height h, diameter d, centre at (x, y, z).
function Parts.upright(
	model: Model,
	h: number,
	d: number,
	y: number,
	color: Color3,
	material: Enum.Material?,
	x: number?,
	z: number?
): Part
	return Parts.part(
		model,
		Parts.CYL,
		Vector3.new(h, d, d),
		CFrame.new(x or 0, y, z or 0) * CFrame.Angles(0, 0, math.pi / 2),
		color,
		material
	)
end

function Parts.glow(model: Model, size: Vector3, cf: CFrame, alpha: number): Part
	local p = Parts.part(model, Parts.BLOCK, size, cf, Parts.WHITE, Enum.Material.Neon)
	p.Transparency = alpha
	return p
end

-- Turns / moves every part of a model about the origin. (PivotTo would take the first part's cylinder roll as the pivot orientation and lay the icon on its side.)
function Parts.tilt(model: Model, cf: CFrame)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CFrame = cf * d.CFrame
		end
	end
end

-- One design per drink / wings.
--   builders.drink  n = Config.Bottles index (1 can, 2 flask, 3 lime bottle, 4 disco keg, 5 foam cannon, 6 arctic tank, 7 golden nectar, 8 rainbow rocket,
--                   9 pumpkin jar, 10 lava can, 11 toxic flask, 12 galaxy jug, 13 royal bottle)
--   builders.wings  n = Config.Flight.Wings index (1 cardboard, 2 paper plane, 3 wooden, 4 feather, 5 metal, 6 jet, 7 dragon, 8 rainbow, 9 bat,
--                   10 angel, 11 crystal, 12 phoenix, 13 galaxy)
function Parts.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

function Parts.neon(m: Model, size: Vector3, cf: CFrame, color: Color3, alpha: number?): Part
	local p = Parts.part(m, Parts.BLOCK, size, cf, color, Enum.Material.Neon)
	if alpha then
		p.Transparency = alpha
	end
	return p
end

function Parts.orb(m: Model, d: number, pos: Vector3, color: Color3, material: Enum.Material?, alpha: number?): Part
	local p = Parts.part(m, Parts.BALL, Vector3.new(d, d, d), CFrame.new(pos), color, material)
	if alpha then
		p.Transparency = alpha
	end
	return p
end

function Parts.spark(m: Model, pos: Vector3, size: number, color: Color3) -- little four-point glint
	Parts.neon(m, Vector3.new(size, size * 0.22, size * 0.22), CFrame.new(pos), color)
	Parts.neon(m, Vector3.new(size * 0.22, size, size * 0.22), CFrame.new(pos), color)
end

function Parts.foam(m: Model, y: number)
	for _, b in ipairs({ { 0.3, 0.2, 0.6 }, { -0.5, 0.7, 0.45 }, { 0.6, 1.1, 0.35 } }) do
		Parts.orb(m, b[3], Vector3.new(b[1], y + b[2], 0.2), Parts.WHITE, Enum.Material.Neon, 0.15)
	end
end

return Parts
