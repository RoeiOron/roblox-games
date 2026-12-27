--!strict
-- Step 2b: blocky set pieces for every lane zone (Config.Worlds[w].Zones[i].Scene) and the giant Moon.
-- Called by MapBuilder. All parts are anchored, non-colliding and not queryable (decoration only).
-- Small pieces stand in the lane edge band (|x| >= ~46, the pads end at 42), big ones outside the lane wall:
-- nothing is ever above the flight path. Sizes of single pieces live here, layout knobs and colours in Config.Scenery.
--
--   Scenery.BuildZone(sceneName, ctx)     ctx = { parent, cx, z0, zc, L, W, thickness, gy }
--   Scenery.BuildMoon(parent, laneEnd, targetWorld)   laneEnd = lane centre at ground level, z = end of the last zone

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)

local SCN = Config.Scenery
local C = SCN.Colors
local V = Vector3.new
local CF = CFrame.new

export type Ctx = {
	parent: Instance,
	cx: number,
	z0: number,
	zc: number,
	L: number,
	W: number,
	thickness: number,
	gy: number,
}

local Scenery = {}

-- Helpers
-- The default look is the LegoKit stud plastic (Plastic + Studs on every face), like the
-- lobby, the caves and the meadow (SmoothPlastic made the plaza and the lane the only flat-looking
-- places). Physics stay SmoothPlastic's.
local STUD_FACES = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
local SMOOTH_PHYSICS = PhysicalProperties.new(Enum.Material.SmoothPlastic)
local function studify(p: BasePart)
	p.Material = Enum.Material.Plastic
	for _, face in ipairs(STUD_FACES) do
		(p :: any)[face] = Enum.SurfaceType.Studs
	end
	p.CustomPhysicalProperties = SMOOTH_PHYSICS
end

local function mk(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	if material then
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	else
		studify(p)
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

-- Block inside a piece: `offset` = bottom-centre of the block in the piece's frame (x toward the lane, y up, z along the lane).
local function B(
	parent: Instance,
	name: string,
	base: CFrame,
	offset: Vector3,
	size: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	return mk(parent, name, size, base * CF(offset.X, offset.Y + size.Y / 2, offset.Z), color, material)
end

local function group(c: Ctx, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = c.parent
	return m
end

local function yawFor(side: number): CFrame
	return CFrame.Angles(0, if side < 0 then 0 else math.pi, 0)
end

-- Frame of a piece inside the lane against the wall. Local +X looks at the lane centre.
local function innerBase(c: Ctx, side: number, halfWidth: number, z: number): CFrame
	return CF(c.cx + side * (c.W / 2 - SCN.InnerMargin - halfWidth), c.gy, z) * yawFor(side)
end

-- Frame of a piece outside the wall; `centerOffset` = distance from the wall's outer face to the piece centre.
local function outerBase(c: Ctx, side: number, centerOffset: number, z: number): CFrame
	return CF(c.cx + side * (c.W / 2 + c.thickness + centerOffset), c.gy, z) * yawFor(side)
end

local function worldX(c: Ctx, side: number, centerOffset: number): number
	return c.cx + side * (c.W / 2 + c.thickness + centerOffset)
end

local function signText(board: BasePart, face: Enum.NormalId, text: string, pixelsPerStud: number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud
	gui.LightInfluence = 0
	gui.MaxDistance = Config.Map.SignMaxDistance
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(0.94, 0.8)
	label.Position = UDim2.fromScale(0.03, 0.1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.FontFace = Font.new(Config.UiStyle.Font)
	label.TextColor3 = Config.UiStyle.TextColor
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = Config.UiStyle.StrokeColor
	stroke.Thickness = Config.UiStyle.StrokeThickness
	stroke.Parent = label
	label.Parent = gui
end

-- Zone 1: Backyard
local function kiddiePool(c: Ctx, side: number, z: number)
	local m = group(c, "KiddiePool")
	local base = innerBase(c, side, 6.4, z)
	B(m, "Water", base, V(0, 0, 0), V(11, 1.2, 11), C.Water).Transparency = 0.15
	for s = -1, 1, 2 do
		B(m, "RimX", base, V(s * 5.8, 0, 0), V(1.2, 2.2, 12.8), C.PoolRim)
		B(m, "RimZ", base, V(0, 0, s * 5.8), V(10.4, 2.2, 1.2), C.PoolRim)
	end
	B(m, "Ring", base, V(1.5, 1.2, -1.5), V(3.2, 0.8, 3.2), C.Yellow)
	B(m, "DuckBody", base, V(-2, 1.2, 2), V(1.8, 1, 1.4), C.Yellow)
	B(m, "DuckHead", base, V(-2, 2.2, 2.7), V(1, 1, 1), C.Yellow)
	B(m, "DuckBeak", base, V(-2, 2.3, 3.4), V(0.6, 0.4, 0.5), C.Orange)
end

local function shed(c: Ctx, side: number, z: number)
	local m = group(c, "Shed")
	local base = outerBase(c, side, 22, z)
	B(m, "Body", base, V(0, 0, 0), V(16, 10, 16), C.WoodRed)
	B(m, "Roof", base, V(0, 10, 0), V(18, 1.6, 18), C.RoofDark)
	B(m, "RoofTop", base, V(0, 11.6, 0), V(12, 1.6, 18), C.RoofDark)
	B(m, "Door", base, V(8.1, 0, 0), V(0.4, 7, 5), C.WoodDark)
	B(m, "Knob", base, V(8.4, 3, 1.6), V(0.3, 0.6, 0.6), C.Yellow)
	B(m, "Window", base, V(8.1, 4, -5.5), V(0.3, 3, 3), C.Glass)
end

local function picnicTable(c: Ctx, side: number, z: number)
	local m = group(c, "PicnicTable")
	local base = innerBase(c, side, 5, z)
	B(m, "Top", base, V(0, 3, 0), V(4.4, 0.6, 9), C.Wood)
	for s = -1, 1, 2 do
		B(m, "Bench", base, V(s * 3.2, 1.8, 0), V(1.6, 0.5, 9), C.Wood)
		B(m, "Leg", base, V(0, 0, s * 3.5), V(8.2, 3, 0.6), C.WoodDark)
	end
end

-- Zone 2: Garden fence
local function picketFence(c: Ctx, z1: number, z2: number)
	local m = group(c, "GardenFence")
	for side = -1, 1, 2 do
		local base = CF(c.cx + side * (c.W / 2 - 0.7), c.gy, 0)
		local mid = (z1 + z2) / 2
		B(m, "RailLow", base, V(0, 1, mid), V(0.4, 0.5, z2 - z1), C.Fence)
		B(m, "RailHigh", base, V(0, 2.8, mid), V(0.4, 0.5, z2 - z1), C.Fence)
		local z = z1 + 1
		while z < z2 do
			B(m, "Picket", base, V(0, 0, z), V(0.5, 3.8, 0.9), C.Fence)
			z += 2
		end
	end
end

local function trampoline(c: Ctx, side: number, z: number)
	local m = group(c, "Trampoline")
	local base = innerBase(c, side, 6.4, z)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			B(m, "Leg", base, V(sx * 5, 0, sz * 5), V(0.8, 3, 0.8), C.Gray)
			B(m, "Post", base, V(sx * 5.6, 3.8, sz * 5.6), V(0.4, 5, 0.4), C.Gray)
		end
	end
	B(m, "Frame", base, V(0, 3, 0), V(12, 0.8, 12), C.Blue)
	B(m, "Mat", base, V(0, 3.8, 0), V(10, 0.3, 10), C.Black)
	for s = -1, 1, 2 do
		B(m, "NetX", base, V(s * 5.7, 3.8, 0), V(0.2, 5, 11.4), C.White).Transparency = 0.7
		B(m, "NetZ", base, V(0, 3.8, s * 5.7), V(11.4, 5, 0.2), C.White).Transparency = 0.7
	end
end

local function flowerBed(c: Ctx, side: number, z: number)
	local m = group(c, "FlowerBed")
	local base = outerBase(c, side, 14, z)
	B(m, "Soil", base, V(0, 0, 0), V(14, 1.4, 8), C.Dirt)
	local colors: { Color3 } = C.Flowers
	for i = 0, 5 do
		local fx = -4 + (i % 3) * 4
		local fz = -2.5 + (i // 3) * 5
		B(m, "Stem", base, V(fx, 1.4, fz), V(0.3, 2.2, 0.3), C.Green)
		B(m, "Flower", base, V(fx, 3.6, fz), V(1.4, 1.4, 1.4), colors[(i % #colors) + 1])
	end
end

-- Zone 3: Street
local function car(c: Ctx, side: number, z: number, color: Color3, name: string)
	local m = group(c, name)
	local base = innerBase(c, side, 4, z)
	B(m, "Chassis", base, V(0, 0.8, 0), V(6.4, 2, 12.4), color)
	B(m, "Windows", base, V(0, 3, -0.6), V(5.6, 1.2, 6.4), C.Glass).Transparency = 0.2
	B(m, "Cabin", base, V(0, 2.8, -0.6), V(5.4, 1.8, 6.2), color)
	B(m, "Roof", base, V(0, 4.6, -0.6), V(5.6, 0.4, 6.4), color)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			B(m, "Wheel", base, V(sx * 3.3, 0, sz * 4), V(0.8, 1.8, 1.8), C.Black)
		end
		B(m, "Headlight", base, V(sx * 2, 1.4, 6.3), V(1, 0.8, 0.3), C.Yellow, Enum.Material.Neon)
		B(m, "Taillight", base, V(sx * 2, 1.4, -6.3), V(1, 0.8, 0.3), C.Red, Enum.Material.Neon)
	end
end

local function hydrant(c: Ctx, side: number, z: number)
	local m = group(c, "Hydrant")
	local base = innerBase(c, side, 1.5, z)
	B(m, "Foot", base, V(0, 0, 0), V(2.4, 0.6, 2.4), C.Gray)
	B(m, "Body", base, V(0, 0.6, 0), V(1.8, 2.6, 1.8), C.Red)
	B(m, "Cap", base, V(0, 3.2, 0), V(2.2, 0.7, 2.2), C.Red)
	B(m, "Top", base, V(0, 3.9, 0), V(0.8, 0.6, 0.8), C.Red)
	B(m, "NozzleA", base, V(0, 1.8, -1.2), V(0.8, 0.8, 0.8), C.Yellow)
	B(m, "NozzleB", base, V(0, 1.8, 1.2), V(0.8, 0.8, 0.8), C.Yellow)
	B(m, "NozzleC", base, V(1.1, 1.8, 0), V(0.8, 0.8, 0.8), C.Yellow)
end

local function lampPost(c: Ctx, side: number, z: number)
	local m = group(c, "LampPost")
	local base = innerBase(c, side, 1.5, z)
	B(m, "Foot", base, V(0, 0, 0), V(2, 1, 2), C.DarkGray)
	B(m, "Pole", base, V(0, 0, 0), V(0.8, 15, 0.8), C.DarkGray)
	B(m, "Arm", base, V(0.8, 14.6, 0), V(2.4, 0.6, 0.6), C.DarkGray)
	B(m, "Lamp", base, V(2, 13.6, 0), V(1.8, 1, 1.8), C.LampLight, Enum.Material.Neon)
end

-- Zone 4: School
local function school(c: Ctx, side: number, z: number)
	local m = group(c, "School")
	local base = outerBase(c, side, 24, z)
	B(m, "Main", base, V(0, 0, 0), V(28, 20, 44), C.Brick)
	B(m, "Roof", base, V(0, 20, 0), V(30, 1.6, 46), C.RoofDark)
	B(m, "Tower", base, V(2, 21.6, 0), V(14, 8, 14), C.Brick)
	B(m, "TowerRoof", base, V(2, 29.6, 0), V(16, 1.4, 16), C.RoofDark)
	for row = 0, 1 do
		for col = -3, 3 do
			if not (row == 0 and col == 0) then
				B(m, "Window", base, V(14, 4 + row * 8, col * 5.6), V(0.4, 4, 3.2), C.Glass)
			end
		end
	end
	B(m, "Door", base, V(14, 0, 0), V(0.5, 6.5, 5), C.WoodDark)
	B(m, "Steps", base, V(15, 0, 0), V(2, 0.8, 9), C.Concrete)
	local sign = B(m, "Sign", base, V(14.2, 13.2, 0), V(0.6, 4, 18), C.Sign)
	signText(sign, Enum.NormalId.Right, SCN.Signs.School, 12)
	B(m, "FlagPole", base, V(17, 0, -26), V(0.6, 22, 0.6), C.Gray)
	B(m, "Flag", base, V(17, 16, -28.5), V(0.3, 4, 5), C.Red)
end

local function basketballCourt(c: Ctx, side: number, z: number)
	local m = group(c, "BasketballCourt")
	local base = outerBase(c, side, 25, z)
	B(m, "Floor", base, V(0, 0, 0), V(30, 0.5, 46), C.Court, Enum.Material.WoodPlanks)
	B(m, "CenterLine", base, V(0, 0.5, 0), V(29, 0.1, 0.6), C.White)
	for s = -1, 1, 2 do
		B(m, "SideLine", base, V(s * 14.5, 0.5, 0), V(0.6, 0.1, 45), C.White)
		B(m, "BaseLine", base, V(0, 0.5, s * 22.5), V(29, 0.1, 0.6), C.White)
		B(m, "KeyLine", base, V(0, 0.5, s * 13), V(10, 0.1, 0.6), C.White)
		B(m, "KeySide", base, V(5, 0.5, s * 17.5), V(0.6, 0.1, 9), C.White)
		B(m, "KeySide", base, V(-5, 0.5, s * 17.5), V(0.6, 0.1, 9), C.White)
		B(m, "Pole", base, V(0, 0, s * 25), V(1, 12, 1), C.Gray)
		B(m, "Arm", base, V(0, 11, s * 23.6), V(0.8, 0.8, 3.2), C.Gray)
		B(m, "Backboard", base, V(0, 8, s * 22.2), V(8, 5, 0.4), C.White)
		B(m, "Rim", base, V(0, 8.6, s * 21), V(2.6, 0.3, 2.6), C.Orange, Enum.Material.Neon)
	end
end

-- Zone 5: Park
local function playground(c: Ctx, side: number, z: number)
	local m = group(c, "Playground")
	local base = outerBase(c, side, 22, z)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			B(m, "Post", base, V(sx * 2.6, 0, sz * 2.6), V(0.8, 11.5, 0.8), C.Blue)
		end
	end
	B(m, "Platform", base, V(0, 7, 0), V(6, 0.6, 6), C.Wood)
	B(m, "Roof", base, V(0, 11.5, 0), V(7.4, 0.6, 7.4), C.Red)
	local rise, run = 7, 11
	local length = math.sqrt(rise * rise + run * run)
	mk(
		m,
		"Slide",
		V(3, 0.5, length),
		base * CF(0, rise / 2, 3 + run / 2) * CFrame.Angles(math.atan2(rise, run), 0, 0),
		C.Yellow
	)
	for i = 0, 4 do
		B(m, "Rung", base, V(0, 1.2 + i * 1.3, -3.2), V(3, 0.3, 0.3), C.Gray)
	end
	for s = -1, 1, 2 do
		B(m, "LadderRail", base, V(s * 1.4, 0, -3.2), V(0.3, 7, 0.3), C.Gray)
	end
end

local function swings(c: Ctx, side: number, z: number)
	local m = group(c, "SwingSet")
	local base = outerBase(c, side, 22, z)
	B(m, "Bar", base, V(0, 9, 0), V(0.8, 0.8, 14), C.DarkGray)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			B(m, "Post", base, V(sx * 1.6, 0, sz * 6.8), V(0.8, 9.4, 0.8), C.DarkGray)
		end
	end
	for s = -1, 1, 2 do
		B(m, "Chain", base, V(0, 3.4, s * 2.5), V(0.2, 5.6, 0.2), C.Gray)
		B(m, "Seat", base, V(0, 3, s * 2.5), V(1.6, 0.4, 2.4), C.Red)
	end
end

local function duckPond(c: Ctx, side: number, z: number)
	local m = group(c, "DuckPond")
	local base = outerBase(c, side, 24, z)
	B(m, "Water", base, V(0, 0, 0), V(26, 0.7, 20), C.Water).Transparency = 0.15
	for s = -1, 1, 2 do
		B(m, "RimX", base, V(s * 13.5, 0, 0), V(2, 1.4, 22), C.Gray)
		B(m, "RimZ", base, V(0, 0, s * 10.5), V(25, 1.4, 2), C.Gray)
	end
	local ducks: { any } = { { -5, -3 }, { 3, 4 }, { 6, -5 } }
	for i, d in ipairs(ducks) do
		B(m, "DuckBody" .. i, base, V(d[1], 0.7, d[2]), V(2.4, 1.2, 3), C.Yellow)
		B(m, "DuckHead" .. i, base, V(d[1], 1.9, d[2] + 1.4), V(1.3, 1.3, 1.3), C.Yellow)
		B(m, "DuckBeak" .. i, base, V(d[1], 2.1, d[2] + 2.3), V(0.8, 0.4, 0.7), C.Orange)
	end
	for i = 1, 3 do
		B(m, "LilyPad", base, V(-8 + i * 4, 0.7, 6 - i * 2), V(2.6, 0.1, 2.6), C.Green)
	end
end

-- Zone 6: Downtown
local function skyscraper(
	c: Ctx,
	side: number,
	off: number,
	z: number,
	width: number,
	depth: number,
	height: number,
	color: Color3
)
	local m = group(c, "Skyscraper")
	local base = outerBase(c, side, off, z)
	B(m, "Tower", base, V(0, 0, 0), V(depth, height, width), color)
	B(m, "Cap", base, V(0, height, 0), V(depth * 0.7, 3, width * 0.7), C.DarkGray)
	B(m, "Antenna", base, V(0, height + 3, 0), V(0.8, 10, 0.8), C.Gray)
	B(m, "Beacon", base, V(0, height + 13, 0), V(1.4, 1.4, 1.4), C.Red, Enum.Material.Neon)
	local y = 6
	while y < height - 6 do
		B(m, "Band", base, V(depth / 2, y, 0), V(0.4, 3, width * 0.8), C.Glass)
		B(m, "BandA", base, V(0, y, width / 2), V(depth * 0.8, 3, 0.4), C.Glass)
		B(m, "BandB", base, V(0, y, -width / 2), V(depth * 0.8, 3, 0.4), C.Glass)
		y += 7
	end
end

-- Zone 7: Beach
local function sandAndOcean(c: Ctx)
	local m = group(c, "SandAndOcean")
	for side = -1, 1, 2 do
		B(m, "Sand", outerBase(c, side, 23, c.zc), V(0, 0, 0), V(38, 0.5, c.L - 4), C.Sand)
		local ocean = outerBase(c, side, 52, c.zc)
		B(m, "Ocean", ocean, V(0, 0, 0), V(20, 0.9, c.L - 4), C.Water).Transparency = 0.1
		for i = -1, 1 do
			B(m, "Foam", ocean, V(i * 6, 0.9, 0), V(1.2, 0.2, c.L - 8), C.White)
		end
	end
end

local function beachUmbrella(c: Ctx, side: number, z: number)
	local m = group(c, "BeachUmbrella")
	local base = innerBase(c, side, 5, z)
	B(m, "SandPatch", base, V(0, 0, 0), V(11, 0.2, 11), C.Sand)
	B(m, "Towel", base, V(-1.5, 0.2, 0), V(4, 0.15, 7.5), C.Blue)
	B(m, "Pole", base, V(2.5, 0.2, 0), V(0.5, 9, 0.5), C.White)
	B(m, "Canopy", base, V(2.5, 9, 0), V(9, 0.8, 9), C.Red)
	B(m, "Stripe", base, V(2.5, 9.05, 0), V(9, 0.8, 3), C.White)
end

local function sandcastle(c: Ctx, side: number, z: number)
	local m = group(c, "Sandcastle")
	local base = innerBase(c, side, 4.5, z)
	B(m, "SandPatch", base, V(0, 0, 0), V(9, 0.2, 9), C.Sand)
	B(m, "Base", base, V(0, 0.2, 0), V(7, 2.5, 7), C.SandDark)
	B(m, "Mid", base, V(0, 2.7, 0), V(4.6, 2.5, 4.6), C.SandDark)
	B(m, "Top", base, V(0, 5.2, 0), V(2.4, 2.5, 2.4), C.SandDark)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			B(m, "Tower", base, V(sx * 3, 0.2, sz * 3), V(1.6, 3.8, 1.6), C.SandDark)
		end
	end
	B(m, "FlagPole", base, V(0, 7.7, 0), V(0.2, 3, 0.2), C.White)
	B(m, "Flag", base, V(0.7, 9.2, 0), V(1.4, 1, 0.2), C.Red)
end

local function palmTree(c: Ctx, side: number, off: number, z: number)
	local m = group(c, "PalmTree")
	local base = outerBase(c, side, off, z)
	local y = 0.5
	for i = 1, 4 do
		B(m, "Trunk" .. i, base, V(i * 0.35, y, 0), V(1.8 - i * 0.1, 4, 1.8 - i * 0.1), C.Wood)
		y += 4
	end
	B(m, "Crown", base, V(1.4, y, 0), V(3, 1.6, 3), C.DarkGreen)
	for i = 0, 4 do
		mk(
			m,
			"Leaf",
			V(9, 0.5, 2.4),
			base
				* CF(1.4, y + 1, 0)
				* CFrame.Angles(0, math.rad(i * 72), 0)
				* CF(4.5, -0.6, 0)
				* CFrame.Angles(0, 0, math.rad(-18)),
			C.Green
		)
	end
end

-- Zone 8: Snowy mountains
local function mountain(c: Ctx, side: number, off: number, z: number, w: number, h: number)
	local m = group(c, "Mountain")
	local base = outerBase(c, side, off, z)
	local tiers: { any } = { { 1, 0.45, 1 }, { 0.68, 0.35, 0.55 }, { 0.38, 0.3, 0 } } -- width, height (fractions), rock share
	local y = 0
	for i, t in ipairs(tiers) do
		local tw, th = w * t[1], h * t[2]
		local rockH = th * t[3]
		if rockH > 0 then
			B(m, "Rock" .. i, base, V(0, y, 0), V(tw, rockH, tw), if i == 1 then C.Rock else C.RockDark)
		end
		if rockH < th then
			B(m, "Snow" .. i, base, V(0, y + rockH, 0), V(tw + 0.3, th - rockH, tw + 0.3), C.Snow)
		end
		y += th
	end
end

local function pine(c: Ctx, side: number, off: number, z: number)
	local m = group(c, "SnowPine")
	local base = outerBase(c, side, off, z)
	B(m, "Trunk", base, V(0, 0, 0), V(1.4, 3, 1.4), C.WoodDark)
	local widths = { 8, 6, 4 }
	for i, w in ipairs(widths) do
		local y = 3 + (i - 1) * 3
		B(m, "Layer" .. i, base, V(0, y, 0), V(w, 2.4, w), C.DarkGreen)
		B(m, "Snow" .. i, base, V(0, y + 2.4, 0), V(w + 0.2, 0.6, w + 0.2), C.Snow)
	end
end

local function snowman(c: Ctx, side: number, z: number)
	local m = group(c, "Snowman")
	local base = innerBase(c, side, 3, z)
	B(m, "Bottom", base, V(0, 0, 0), V(5, 4, 5), C.Snow)
	B(m, "Middle", base, V(0, 4, 0), V(3.6, 3, 3.6), C.Snow)
	B(m, "Head", base, V(0, 7, 0), V(2.6, 2.4, 2.6), C.Snow)
	B(m, "Scarf", base, V(0, 6.9, 0), V(3.9, 0.7, 3.9), C.Red)
	B(m, "Carrot", base, V(1.3, 8.1, 0), V(1.4, 0.4, 0.4), C.Orange)
	for s = -1, 1, 2 do
		B(m, "Eye", base, V(1.3, 8.5, s * 0.6), V(0.3, 0.5, 0.5), C.Black)
	end
	B(m, "HatBrim", base, V(0, 9.4, 0), V(2.8, 0.3, 2.8), C.Black)
	B(m, "Hat", base, V(0, 9.7, 0), V(1.8, 1.6, 1.8), C.Black)
end

-- Zone 9: Clouds
local function island(c: Ctx, side: number, off: number, y: number, z: number, scale: number)
	local m = group(c, "FloatingIsland")
	local x = worldX(c, side, off)
	local tiers: { any } = {
		{ 26, 3, 22, C.Grass },
		{ 22, 3, 18, C.Dirt },
		{ 16, 4, 12, C.Rock },
		{ 9, 4, 8, C.Rock },
		{ 4, 4, 4, C.RockDark },
	}
	local top = y
	for i, t in ipairs(tiers) do
		local h = t[2] * scale
		mk(m, "Tier" .. i, V(t[1] * scale, h, t[3] * scale), CF(x, top - h / 2, z), t[4])
		top -= h
	end
	mk(
		m,
		"Trunk",
		V(1.6 * scale, 5 * scale, 1.6 * scale),
		CF(x + 4 * scale, y + 2.5 * scale, z - 2 * scale),
		C.WoodDark
	)
	mk(m, "Leaves", V(7 * scale, 6 * scale, 7 * scale), CF(x + 4 * scale, y + 8 * scale, z - 2 * scale), C.DarkGreen)
end

local function balloon(c: Ctx, side: number, off: number, y: number, z: number, colorA: Color3, colorB: Color3)
	local m = group(c, "HotAirBalloon")
	local x = worldX(c, side, off)
	mk(m, "Basket", V(3.6, 2.6, 3.6), CF(x, y + 1.3, z), C.Wood)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			mk(m, "Rope", V(0.25, 5, 0.25), CF(x + sx * 1.5, y + 5.1, z + sz * 1.5), C.DarkGray)
		end
	end
	local layers: { any } = {
		{ 8, 3, colorA },
		{ 11, 3.5, colorB },
		{ 13, 4, colorA },
		{ 11, 3.5, colorB },
		{ 7, 3, colorA },
		{ 3, 1.5, colorB },
	}
	local top = y + 7.6
	for i, l in ipairs(layers) do
		mk(m, "Envelope" .. i, V(l[1], l[2], l[1]), CF(x, top + l[2] / 2, z), l[3])
		top += l[2]
	end
end

local function cloudCluster(c: Ctx, side: number, off: number, y: number, z: number, scale: number)
	local m = group(c, "Cloud")
	local x = worldX(c, side, off)
	local puffs: { any } =
		{ { 0, 0, 0, 16, 6, 10 }, { -9, -1, 2, 10, 5, 8 }, { 9, -1, -1, 11, 5, 9 }, { 2, 3, 0, 10, 5, 8 } }
	for _, p in ipairs(puffs) do
		mk(
			m,
			"Puff",
			V(p[4] * scale, p[5] * scale, p[6] * scale),
			CF(x + p[1] * scale, y + p[2] * scale, z + p[3] * scale),
			C.Cloud
		).CastShadow =
			false
	end
end

-- Scenes (Config.Worlds[w].Zones[i].Scene) - 2 to 4 set pieces per zone
local SCENES: { [string]: (Ctx) -> () } = {}

SCENES.Backyard = function(c)
	kiddiePool(c, -1, c.zc - 26)
	shed(c, 1, c.zc - 20)
	picnicTable(c, 1, c.zc + 30)
end

SCENES.Garden = function(c)
	picketFence(c, c.z0 + 4, c.z0 + c.L - 4)
	trampoline(c, 1, c.zc - 12)
	flowerBed(c, -1, c.zc - 8)
	flowerBed(c, 1, c.zc + 34)
end

SCENES.Street = function(c)
	car(c, -1, c.zc - 28, C.Red, "CarRed")
	car(c, 1, c.zc + 6, C.Blue, "CarBlue")
	hydrant(c, 1, c.zc + 42)
	lampPost(c, -1, c.zc + 22)
	lampPost(c, 1, c.zc - 30)
end

SCENES.School = function(c)
	school(c, -1, c.zc)
	basketballCourt(c, 1, c.zc)
end

SCENES.Park = function(c)
	playground(c, -1, c.zc - 30)
	swings(c, -1, c.zc + 26)
	duckPond(c, 1, c.zc)
end

SCENES.Downtown = function(c)
	skyscraper(c, -1, 21, c.zc - 32, 24, 22, 120, C.Concrete)
	skyscraper(c, -1, 21, c.zc + 30, 26, 22, 80, C.BuildingBlue)
	skyscraper(c, 1, 21, c.zc - 32, 24, 22, 95, C.BuildingBlue)
	skyscraper(c, 1, 21, c.zc + 30, 26, 22, 140, C.Concrete)
end

SCENES.Beach = function(c)
	sandAndOcean(c)
	beachUmbrella(c, -1, c.zc - 22)
	sandcastle(c, 1, c.zc + 16)
	palmTree(c, 1, 24, c.zc - 30)
	palmTree(c, -1, 24, c.zc + 28)
end

SCENES.Mountains = function(c)
	mountain(c, -1, 33, c.zc - 28, 46, 90)
	mountain(c, -1, 27, c.zc + 30, 34, 60)
	mountain(c, 1, 27, c.zc - 28, 34, 60)
	mountain(c, 1, 33, c.zc + 30, 46, 90)
	snowman(c, 1, c.zc + 2)
	for side = -1, 1, 2 do
		pine(c, side, 36, c.zc + 3)
		for _, dz in ipairs({ 3, -57, 57 }) do
			pine(c, side, 16, c.zc + dz)
		end
	end
end

SCENES.Clouds = function(c)
	island(c, -1, 38, 30, c.zc - 22, 1)
	island(c, 1, 44, 40, c.zc + 28, 1.2)
	balloon(c, -1, 30, 58, c.zc + 30, C.Balloons[1], C.Balloons[2])
	balloon(c, 1, 28, 66, c.zc - 28, C.Balloons[3], C.Balloons[4])
	cloudCluster(c, -1, 16, 24, c.zc + 5, 1)
	cloudCluster(c, 1, 20, 36, c.zc - 10, 1.1)
	cloudCluster(c, -1, 70, 48, c.zc - 40, 1.4)
	cloudCluster(c, 1, 80, 30, c.zc + 45, 1.3)
end

function Scenery.BuildZone(sceneName: string, ctx: Ctx)
	local build = SCENES[sceneName]
	if not build then
		warn(`[Scenery] Unknown scene "{sceneName}" (Config.Worlds[..].Zones[..].Scene)`)
		return
	end
	build(ctx)
end

-- The Moon
function Scenery.BuildMoon(parent: Instance, laneEnd: Vector3, targetWorld: any)
	local M = Config.Moon
	local model = Instance.new("Model")
	model.Name = "Moon"
	local center = Vector3.new(laneEnd.X, laneEnd.Y + M.CenterHeight, laneEnd.Z + M.Distance)
	local unit = M.Unit
	local radius = M.Radius
	for i = -radius, radius do
		local half = math.floor(math.sqrt((radius + 0.5) ^ 2 - i * i))
		mk(
			model,
			"Row",
			V((2 * half + 1) * unit, unit, M.Depth),
			CF(center.X, center.Y + i * unit, center.Z),
			M.Color,
			Enum.Material.SmoothPlastic
		).CastShadow =
			false -- (far away: no studs)
	end
	for _, crater in ipairs(M.Craters) do
		local size = crater[3] * unit
		mk(
			model,
			"Crater",
			V(size, size, 6),
			CF(center.X + crater[1] * unit, center.Y + crater[2] * unit, center.Z - M.Depth / 2 - 3),
			M.CraterColor,
			Enum.Material.SmoothPlastic
		).CastShadow =
			false
	end
	local label = M.LabelSize
	local plate = mk(
		model,
		"Sign",
		label,
		CF(center.X, center.Y - (radius + 0.5) * unit - M.LabelGap - label.Y / 2, center.Z - M.Depth / 2),
		Config.Map.Colors.Sign
	)
	plate.CastShadow = false
	signText(plate, Enum.NormalId.Front, string.upper(targetWorld.Name), M.LabelPixelsPerStud)
	model.Parent = parent
end

return Scenery
