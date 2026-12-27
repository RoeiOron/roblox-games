--!strict
-- Colours, sizes and the basic brick with studs.

local MaterialService = game:GetService("MaterialService")

export type FloorOpts = {
	ColorA: Color3?,
	ColorB: Color3?,
	Tile: number?,
	Thick: number?,
	Border: Color3?,
	BorderWidth: number?,
}

local Bricks = {}

Bricks.Material = Enum.Material.Plastic -- the stud material (Studs surfaces only draw on Plastic)
Bricks.VariantName = "LegoKitStud" -- optional MaterialVariant override (base Plastic); none by default
Bricks.Font = Enum.Font.FredokaOne

function Bricks.rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- Palette: the +1 Fat colors (Config.Map / Config.Colors / zone list) plus the frosting pinks.
-- Pairs (A/B) are the two checker tones.
Bricks.Palette = {
	DirtA = Bricks.rgb(176, 110, 62), -- cliff checker, light (+1 Fat Map.CliffDirt)
	DirtB = Bricks.rgb(150, 92, 52), -- cliff checker, dark (Map.CliffDirt2)
	Grass = Bricks.rgb(120, 205, 70), -- cliff cap + drips (Map.CliffGrass)
	GrassA = Bricks.rgb(116, 204, 80), -- lobby floor checker
	GrassB = Bricks.rgb(102, 190, 70),
	SandA = Bricks.rgb(240, 214, 140),
	SandB = Bricks.rgb(226, 196, 120),
	Snow = Bricks.rgb(244, 248, 255),
	SnowA = Bricks.rgb(226, 240, 255),
	SnowB = Bricks.rgb(205, 225, 248),
	Frosting = Bricks.rgb(246, 168, 190), -- pink drip tops (screenshots)
	PinkA = Bricks.rgb(255, 214, 226),
	PinkB = Bricks.rgb(248, 196, 212),
	PathA = Bricks.rgb(240, 212, 140), -- cream path (Map.PathColor family)
	PathB = Bricks.rgb(226, 196, 120),
	PathEdge = Bricks.rgb(196, 110, 60),
	StoneA = Bricks.rgb(160, 160, 166),
	StoneB = Bricks.rgb(130, 130, 138),
	StoneLight = Bricks.rgb(210, 206, 196),
	Dark = Bricks.rgb(20, 24, 28), -- tunnel mouths
	Trunk = Bricks.rgb(130, 84, 50),
	TrunkDark = Bricks.rgb(117, 75, 45),
	Leaf = Bricks.rgb(96, 190, 60),
	LeafPink = Bricks.rgb(238, 160, 186),
	Wood = Bricks.rgb(160, 110, 66), -- sign boards
	WoodDark = Bricks.rgb(110, 70, 40),
	Iron = Bricks.rgb(70, 70, 80),
	Gold = Bricks.rgb(255, 205, 50),
	White = Bricks.rgb(255, 255, 255),
	Ink = Bricks.rgb(28, 22, 40), -- text stroke
	Cream = Bricks.rgb(255, 246, 225),
}
Bricks.P = Bricks.Palette

-- Wall tops by biome: cap/drip color
Bricks.Tops = {
	Grass = Bricks.P.Grass,
	Snow = Bricks.P.Snow,
	Sand = Bricks.P.SandA,
	Frosting = Bricks.P.Frosting,
	Slime = Bricks.rgb(150, 220, 60),
}

-- Sizes (studs). Everything snaps to whole studs; big pieces repeat these modules.
Bricks.Sizes = {
	Grid = 1,
	FloorTile = 8, -- checker tile edge
	FloorThick = 2,
	WallCell = 12, -- checker block of a wall (length and height)
	WallHeight = 30,
	WallThick = 8,
	CapHeight = 3, -- grass/snow cap
	CapOverhang = 0.6, -- per side
	DripStep = 2, -- height of one drip step
	DripBand = 2, -- the band of cap color right under the cap
	BrickModule = 2, -- Brickify brick edge
	MaxBricks = 900, -- Brickify cap per model (module grows to fit)
}
Bricks.S = Bricks.Sizes

Bricks.KEEP = {
	[Enum.Material.Neon] = true,
	[Enum.Material.ForceField] = true,
	[Enum.Material.Glass] = true,
}

local SMOOTH = Enum.SurfaceType.Smooth
local STUDS = Enum.SurfaceType.Studs

local function hasVariant(): boolean
	local v = MaterialService:FindFirstChild(Bricks.VariantName, true)
	return v ~= nil and v:IsA("MaterialVariant")
end

-- Apply the one stud look to a part (glow / glass / see-through parts stay smooth)
function Bricks.Stud(p: BasePart)
	local surfaces = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
	if Bricks.KEEP[p.Material] or p.Transparency > 0.3 then
		for _, s in ipairs(surfaces) do
			(p :: any)[s] = SMOOTH
		end
		p.MaterialVariant = ""
		return
	end
	p.Material = Bricks.Material
	if hasVariant() then
		p.MaterialVariant = Bricks.VariantName
		for _, s in ipairs(surfaces) do
			(p :: any)[s] = SMOOTH
		end
	else
		p.MaterialVariant = ""
		for _, s in ipairs(surfaces) do
			(p :: any)[s] = STUDS
		end
	end
end

-- A block. Shape is always Block; non-glow materials become the stud Plastic.
function Bricks.Part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Bricks.Material
	p.TopSurface = SMOOTH
	p.BottomSurface = SMOOTH
	for k, v in pairs(props) do
		if k ~= "Shape" then
			(p :: any)[k] = v
		end
	end
	Bricks.Stud(p)
	p.Parent = parent
	return p
end

-- A decor block: no collision/query/touch, no shadow unless asked
function Bricks.Deco(parent: Instance, props: { [string]: any }): Part
	local p = Bricks.Part(parent, props)
	p.CanCollide = props.CanCollide == true
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = props.CastShadow ~= false
	return p
end

function Bricks.toCF(at: Vector3 | CFrame): CFrame
	if typeof(at) == "CFrame" then
		return at
	end
	return CFrame.new(at :: Vector3)
end

function Bricks.newModel(parent: Instance?, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m:SetAttribute("LegoKit", name)
	if parent then
		m.Parent = parent
	end
	return m
end

function Bricks.seedOf(v: Vector3): number
	return math.floor(v.X * 73.1 + v.Y * 19.7 + v.Z * 41.3) % 100000
end

function Bricks.snap(x: number): number
	return math.max(1, math.floor(x / Bricks.S.Grid + 0.5) * Bricks.S.Grid)
end

function Bricks.shade(c: Color3, k: number): Color3
	-- k > 0 lightens, k < 0 darkens
	if k >= 0 then
		return c:Lerp(Color3.new(1, 1, 1), k)
	end
	return c:Lerp(Color3.new(0, 0, 0), -k)
end
Bricks.Shade = Bricks.shade

-- A "pixel-rounded" box: three overlapping blocks, each one step shorter on two axes, so the
-- edges look bevelled in steps (the +1 Fat canopies, pads, rocks). cf = box center.
function Bricks.RoundBox(
	parent: Instance,
	cf: CFrame,
	size: Vector3,
	color: Color3,
	step: number?,
	name: string?
): { Part }
	local s = step or 1
	local n = name or "Block"
	local out = {}
	table.insert(
		out,
		Bricks.Deco(
			parent,
			{
				Name = n,
				Size = Vector3.new(size.X, size.Y - 2 * s, size.Z - 2 * s),
				CFrame = cf,
				Color = color,
				CanCollide = true,
			}
		)
	)
	table.insert(
		out,
		Bricks.Deco(
			parent,
			{
				Name = n,
				Size = Vector3.new(size.X - 2 * s, size.Y, size.Z - 2 * s),
				CFrame = cf,
				Color = color,
				CanCollide = true,
			}
		)
	)
	table.insert(
		out,
		Bricks.Deco(
			parent,
			{
				Name = n,
				Size = Vector3.new(size.X - 2 * s, size.Y - 2 * s, size.Z),
				CFrame = cf,
				Color = color,
				CanCollide = true,
			}
		)
	)
	return out
end

function Bricks.label(parent: Instance, text: string, color: Color3?, stroke: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Bricks.Font
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color or Bricks.P.White
	l.Size = UDim2.fromScale(0.94, 0.86)
	l.Position = UDim2.fromScale(0.03, 0.07)
	local st = Instance.new("UIStroke")
	st.Thickness = stroke or 5
	st.Color = Bricks.P.Ink
	st.Parent = l
	l.Parent = parent
	return l
end

-- Checker floor of size (x, z) centered on `at` (its top face at at.Y).
-- opts.Border adds a raised rim (like the +1 Fat path edges and upgrade rugs).
function Bricks.Floor(parent: Instance, at: Vector3 | CFrame, size: Vector2, opts: FloorOpts?): Model
	local o: FloorOpts = opts or {}
	local cf = Bricks.toCF(at)
	local tile = o.Tile or Bricks.S.FloorTile
	local th = o.Thick or Bricks.S.FloorThick
	local a = o.ColorA or Bricks.P.GrassA
	local b = o.ColorB or Bricks.P.GrassB
	local model = Bricks.newModel(nil, "Floor")
	local nx = math.max(1, math.floor(size.X / tile + 0.5))
	local nz = math.max(1, math.floor(size.Y / tile + 0.5))
	local tw, tl = size.X / nx, size.Y / nz
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			Bricks.Part(model, {
				Name = "Tile",
				Size = Vector3.new(tw, th, tl),
				CFrame = cf * CFrame.new(-size.X / 2 + tw * (ix + 0.5), -th / 2, -size.Y / 2 + tl * (iz + 0.5)),
				Color = if (ix + iz) % 2 == 0 then a else b,
			})
		end
	end
	if o.Border then
		local bw = o.BorderWidth or 1
		for s = -1, 1, 2 do
			Bricks.Part(
				model,
				{
					Name = "Rim",
					Size = Vector3.new(bw, 1, size.Y + 2 * bw),
					CFrame = cf * CFrame.new(s * (size.X / 2 + bw / 2), 0.5 - th / 2, 0),
					Color = o.Border,
				}
			)
			Bricks.Part(
				model,
				{
					Name = "Rim",
					Size = Vector3.new(size.X, 1, bw),
					CFrame = cf * CFrame.new(0, 0.5 - th / 2, s * (size.Y / 2 + bw / 2)),
					Color = o.Border,
				}
			)
		end
	end
	model.Parent = parent
	return model
end

return Bricks
