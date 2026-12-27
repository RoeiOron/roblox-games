--!strict
-- Leaves, fruit, sparkles and lights a tree top is made of.

local CollectionService = game:GetService("CollectionService")

export type Ctx = {
	top: Model,
	canopyF: Folder,
	rng: Random,
	T: number,
	R: number,
	room: number,
	above: number,
	depth: number,
	fadeInner: number,
	fadeRX: number,
	fadeRY: number,
	fadeCY: number,
	fadeTop: number,
}

local CanopyParts = {}

CanopyParts.V = Vector3.new
CanopyParts.TAU = math.pi * 2
CanopyParts.BLOCK, CanopyParts.BALL, CanopyParts.CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
CanopyParts.M = Enum.Material
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

function CanopyParts.hex(list: { string }): { Color3 }
	local out = {}
	for _, h in list do
		table.insert(out, Color3.fromHex(h))
	end
	return out
end

-- Palettes (taken from the tree templates' own branches)
CanopyParts.LEAF_GREENS = CanopyParts.hex({
	"2c7427",
	"2f7b2a",
	"307e2b",
	"3b812b",
	"3e892d",
	"408c2e",
	"4b9333",
	"509c36",
	"58a23a",
	"5caa3d",
	"60b03f",
})
CanopyParts.MANGO_LEAVES =
	CanopyParts.hex({ "298033", "2f913b", "41b14a", "75c336", "277b31", "41b14a", "2f913b", "ad4f2c", "bc562f" })
CanopyParts.BLOSSOM =
	CanopyParts.hex({ "e8508f", "f78fb8", "ff9ec7", "ffb7d5", "ffd1e3", "fff0f5", "ffffff", "ffffff" })
CanopyParts.CLOUD = CanopyParts.hex({ "ffffff", "ffffff", "ffffff", "f2f8ff", "e6f2ff" })
CanopyParts.CANDY = CanopyParts.hex({ "ffb3d9", "ffc7e5", "ffd6ec", "a8dcff", "c2e6ff", "d9f0ff" })
CanopyParts.ICE = CanopyParts.hex({ "9fe0ff", "bfefff", "dff6ff", "bfefff" })
CanopyParts.MOON = CanopyParts.hex({ "dfe3ea", "c9ced6", "b9bec8", "a7adb8", "dfe3ea" })
CanopyParts.GOLD = CanopyParts.hex({ "ffd23f", "ffd23f", "f2c230", "e5b137", "eab438", "fff2a8" })
CanopyParts.NEBULA = CanopyParts.hex({ "2b1d6b", "3a2a8f", "4b2fb0", "5c35c9", "1d1650", "3a2a8f" })
CanopyParts.RAINBOW = CanopyParts.hex({ "9b5cff", "3aa0ff", "4cd964", "ffe23a", "ff9a2e", "ff3b3b" }) -- inner -> outer

function CanopyParts.newPart(
	parent: Instance,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?,
	transparency: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or CanopyParts.M.SmoothPlastic
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Parent = parent
	return p
end

function CanopyParts.pick(rng: Random, list: { any }): any
	return list[rng:NextInteger(1, #list)]
end

-- Points spread evenly over a unit sphere (golden spiral)
local function spherePoints(n: number): { Vector3 }
	local pts = table.create(n)
	local golden = math.pi * (3 - math.sqrt(5))
	for i = 0, n - 1 do
		local y = 1 - (i + 0.5) / n * 2
		local r = math.sqrt(1 - y * y)
		pts[i + 1] = CanopyParts.V(math.cos(golden * i) * r, y, math.sin(golden * i) * r)
	end
	return pts
end

function CanopyParts.grow(ctx: Ctx, y: number)
	ctx.above = math.max(ctx.above, y)
end

--[[
 CANOPY: pieces on an ellipsoid shell around the trunk top, plus a smaller inner shell so you
 can't see through it.
]]
function CanopyParts.canopy(ctx: Ctx, spec): { Vector3 }
	local rng, T = ctx.rng, ctx.T
	local up = math.min(spec.up, ctx.room - spec.max / 2 - 0.5)
	local spots = {}
	local shells = { { k = 1, n = spec.n }, { k = 0.7, n = math.floor(spec.n * (spec.inner or 0.45)) } }
	for si, shell in shells do
		for _, d in spherePoints(shell.n) do
			local j = shell.k * (1 + rng:NextNumber(-0.07, 0.07))
			local pos = CanopyParts.V(d.X * spec.rx * j, spec.cy + d.Y * spec.ry * j, d.Z * spec.rx * j)
			local flat = math.sqrt(pos.X * pos.X + pos.Z * pos.Z)
			local keep = pos.Y <= up
				and not (pos.Y > -2.5 and flat < spec.open) -- the standing spot on the trunk
				and flat > ctx.R * 0.55 -- inside the trunk nobody sees it
			if keep then
				local size = rng:NextNumber(spec.min, spec.max)
				local cf = CFrame.new(0, T, 0) + pos
				local color = CanopyParts.pick(rng, spec.colors)
				if spec.shape == CanopyParts.BALL then
					CanopyParts.newPart(
						ctx.canopyF,
						spec.name,
						CanopyParts.BALL,
						CanopyParts.V(size, size, size),
						cf,
						color,
						spec.material,
						spec.transparency
					)
				else
					local tilt = CFrame.Angles(
						rng:NextNumber(-0.6, 0.6),
						rng:NextNumber(0, CanopyParts.TAU),
						rng:NextNumber(-0.6, 0.6)
					)
					local t = spec.flat or 0.28
					CanopyParts.newPart(
						ctx.canopyF,
						spec.name,
						CanopyParts.BLOCK,
						CanopyParts.V(
							size * rng:NextNumber(0.95, 1.25),
							size * t * rng:NextNumber(0.8, 1.2),
							size * rng:NextNumber(0.75, 1)
						),
						cf * tilt,
						color,
						spec.material,
						spec.transparency
					)
				end
				CanopyParts.grow(ctx, pos.Y + size / 2)
				if si == 1 and pos.Y < up - 1 then
					table.insert(spots, pos)
				end
			end
		end
	end
	ctx.depth = math.max(ctx.depth, -(spec.cy - spec.ry))
	ctx.fadeInner = math.max(0, spec.open - 2)
	ctx.fadeRX = spec.rx + spec.max / 2 + 1
	ctx.fadeRY = spec.ry + spec.max / 2 + 1
	ctx.fadeCY = spec.cy
	ctx.fadeTop = up + spec.max / 2 + 1
	-- shuffle the spots so fruit/extras spread all around
	for i = #spots, 2, -1 do
		local k = rng:NextInteger(1, i)
		spots[i], spots[k] = spots[k], spots[i]
	end
	return spots
end

-- n things on canopy spots, pushed out of the leaves by `out` studs
function CanopyParts.onSpots(
	ctx: Ctx,
	spots: { Vector3 },
	n: number,
	out: number,
	maxUp: number?,
	make: (CFrame, Vector3) -> ()
)
	local placed = 0
	for _, pos in spots do
		if placed >= n then
			break
		end
		if not maxUp or pos.Y <= maxUp then
			local dir = CanopyParts.V(pos.X, 0, pos.Z)
			dir = dir.Magnitude > 0.1 and dir.Unit or CanopyParts.V(1, 0, 0)
			make(CFrame.new(0, ctx.T, 0) + pos + dir * out, dir)
			placed += 1
		end
	end
end

function CanopyParts.fruitBalls(ctx: Ctx, spots, n: number, colors: { Color3 }, min: number, max: number, name: string)
	CanopyParts.onSpots(ctx, spots, n, 3, -1, function(cf)
		local s = ctx.rng:NextNumber(min, max)
		CanopyParts.newPart(
			ctx.canopyF,
			name,
			CanopyParts.BALL,
			CanopyParts.V(s, s, s),
			cf,
			CanopyParts.pick(ctx.rng, colors)
		)
	end)
end

-- slow sparkles all over the canopy: "this tree is complete"
function CanopyParts.twinkles(ctx: Ctx, rx: number, ry: number, cy: number, color: Color3)
	local box = CanopyParts.newPart(
		ctx.top,
		"Twinkles",
		CanopyParts.BLOCK,
		CanopyParts.V(rx * 2, ry * 1.6, rx * 2),
		CFrame.new(0, ctx.T + cy, 0),
		Color3.new(1, 1, 1),
		CanopyParts.M.SmoothPlastic,
		1
	)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.35, 1.8),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new(0.1)
	e.Lifetime = NumberRange.new(1, 1.8)
	e.Rate = 6
	e.Speed = NumberRange.new(0.4, 1.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Parent = box
	return box
end

function CanopyParts.light(parent: Instance, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

-- A Model that the client turns slowly around the vertical axis through `center`
function CanopyParts.spinner(ctx: Ctx, name: string, center: CFrame, speed: number): (Model, Part)
	local m = Instance.new("Model")
	m.Name = name
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local core = CanopyParts.newPart(
		m,
		"SpinCore",
		CanopyParts.BALL,
		CanopyParts.V(1, 1, 1),
		center,
		Color3.new(1, 1, 1),
		nil,
		1
	)
	m.PrimaryPart = core
	m:SetAttribute("Spin", speed)
	CollectionService:AddTag(m, "TreeTopSpin")
	m.Parent = ctx.top
	return m, core
end

-- Shapes

-- Flat 5-point star, facing +Z in `cf`'s frame (Ro = tip radius, Ri = inner radius)
function CanopyParts.star(parent: Instance, cf: CFrame, Ro: number, Ri: number, depth: number, color: Color3, material)
	CanopyParts.newPart(
		parent,
		"StarCore",
		CanopyParts.CYL,
		CanopyParts.V(depth, Ri * 2.15, Ri * 2.15),
		cf * CFrame.Angles(0, math.pi / 2, 0),
		color,
		material
	)
	local normal = cf.LookVector
	for k = 0, 4 do
		local a = math.pi / 2 + k * CanopyParts.TAU / 5
		local axis = cf.RightVector * math.cos(a) + cf.UpVector * math.sin(a)
		local perp = normal:Cross(axis) -- in the star's plane, 90° from the arm
		local B = cf.Position + axis * (Ri * math.cos(math.pi / 5))
		local half = Ri * math.sin(math.pi / 5)
		local L = Ro - Ri * math.cos(math.pi / 5)
		for _, side in { 1, -1 } do
			-- WedgePart: right angle at (-Y, +Z); the slope runs to the sharp edge at -Z.
			-- Local -Z = arm axis (to the tip), local +Y = toward the base corner.
			local yAxis = perp * side
			local zAxis = -axis
			local xAxis = yAxis:Cross(zAxis)
			local center = B + yAxis * (half / 2) + axis * (L / 2)
			local w = Instance.new("WedgePart")
			w.Name = "StarArm"
			w.Size = CanopyParts.V(depth, half, L)
			w.CFrame = CFrame.fromMatrix(center, xAxis, yAxis, zAxis)
			w.Color = color
			w.Material = material or CanopyParts.M.SmoothPlastic
			w.Anchored = true
			w.CanCollide = false
			w.CanTouch = false
			w.CanQuery = false
			w.Parent = parent
		end
	end
end

return CanopyParts
