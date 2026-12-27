--!strict
--[[
	BasketLook: builds the BASKET (open box, rim, band, fruit balls) in a STYLE. Used by
	BackBasket (the basket on every player's back) and the 3D previews (Shop > Baskets, the
	Robux info card, Upgrade Gear). Client cosmetics only.
	  • SIZE comes from the basket capacity (Scale): 2 -> 0.8, 8 -> 1.0, 16 -> 1.15, 32 -> 1.3, 64 -> 1.45
	  • LOOK comes from the style. "Classic" = the old look by capacity (wicker, silver trim at 32,
	    golden at 64). Unknown / missing style = Classic.
	  • Effects (sparkles, stars, flames) only when asked (the back basket): ViewportFrames don't
	    draw particles anyway.
	LIGHT: 7 basket parts + 9 fruit balls; striped styles add 3 thin parts per stripe, the crate 4 posts.
	All Massless, no collision, no queries, no shadows.
]]
local Config = require(script.Parent.Parent.settings)

local BasketLook = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local M = Enum.Material
local WICKER, WICKER_DARK = rgb(196, 138, 72), rgb(135, 88, 45)

BasketLook.BALLS = 8 -- most fruit balls we ever draw (+ the heaped "FruitTop" one when FULL)

-- the look of each style (Classic is computed from the capacity, see look())
--   wall / rim / band: color + material; stripes: colors bottom -> top, laid over the 3 outside
--   walls; posts: corner posts (crate); fx: "sparkle" | "rainbow" | "stars" | "flames"
local LOOKS = {
	Wicker = { wall = rgb(234, 198, 132), wallMat = M.Fabric, rim = rgb(170, 118, 60), rimMat = M.Fabric },
	Crate = {
		wall = rgb(158, 106, 58),
		wallMat = M.WoodPlanks,
		rim = rgb(84, 86, 94),
		rimMat = M.DiamondPlate,
		posts = rgb(104, 66, 34),
	},
	Picnic = {
		wall = rgb(250, 248, 240),
		wallMat = M.Fabric,
		rim = rgb(205, 40, 48),
		rimMat = M.Fabric,
		stripes = { rgb(214, 45, 52), rgb(250, 248, 240), rgb(214, 45, 52), rgb(250, 248, 240), rgb(214, 45, 52) },
	},
	Golden = {
		wall = rgb(255, 192, 40),
		wallMat = M.Metal,
		rim = rgb(255, 232, 125),
		rimMat = M.Neon,
		band = rgb(255, 214, 90),
		bandMat = M.Neon,
		fx = "sparkle",
		fxColor = rgb(255, 228, 110),
	},
	Rainbow = {
		wall = rgb(255, 255, 255),
		wallMat = M.SmoothPlastic,
		rim = rgb(255, 255, 255),
		rimMat = M.Neon,
		stripes = {
			rgb(170, 90, 255),
			rgb(70, 160, 255),
			rgb(80, 215, 100),
			rgb(255, 225, 60),
			rgb(255, 160, 45),
			rgb(255, 75, 80),
		},
		fx = "rainbow",
	},
	Galaxy = {
		wall = rgb(40, 16, 92),
		wallMat = M.SmoothPlastic,
		rim = rgb(180, 115, 255),
		rimMat = M.Neon,
		band = rgb(90, 175, 255),
		bandMat = M.Neon,
		fx = "stars",
		fxColor = rgb(225, 210, 255),
	},
	Candy = {
		wall = rgb(255, 160, 210),
		wallMat = M.SmoothPlastic,
		rim = rgb(120, 235, 200),
		rimMat = M.SmoothPlastic,
		stripes = { rgb(255, 255, 255), rgb(255, 85, 155), rgb(255, 255, 255), rgb(255, 85, 155), rgb(255, 255, 255) },
	},
	Lava = {
		wall = rgb(52, 40, 40),
		wallMat = M.Basalt,
		rim = rgb(255, 120, 30),
		rimMat = M.Neon,
		band = rgb(255, 75, 20),
		bandMat = M.Neon,
		fx = "flames",
	},
}

-- size for a basket capacity (1 = an 8 basket, ~1.7 studs wide)
function BasketLook.Scale(cap: number): number
	if cap >= 64 then
		return 1.45
	elseif cap >= 32 then
		return 1.3
	elseif cap >= 16 then
		return 1.15
	end
	-- coin baskets grow a little with each doubling: 2 -> 0.8, 4 -> 0.9, 8 -> 1.0
	local steps = math.log(math.max(2, cap) / 2, 2)
	return 0.8 + 0.1 * math.clamp(steps, 0, 2)
end

-- the basket's box: scale, width, height, depth, wall thickness
function BasketLook.Dims(cap: number): (number, number, number, number, number)
	local s = BasketLook.Scale(cap)
	return s, 1.7 * s, 1.3 * s, 0.95 * s, 0.14 * s
end

local function look(cap: number, styleKey: string?)
	local l = styleKey and LOOKS[styleKey]
	if l then
		return l
	end
	-- Classic: the look grows with the basket
	if cap >= 64 then -- golden planks (keeps the basket texture) + glowing trim
		return { wall = rgb(226, 168, 48), wallMat = M.WoodPlanks, rim = rgb(255, 214, 92), rimMat = M.Neon }
	elseif cap >= 32 then -- wicker with silver trim
		return { wall = WICKER, wallMat = M.WoodPlanks, rim = rgb(205, 212, 222), rimMat = M.Metal }
	end
	return { wall = WICKER, wallMat = M.WoodPlanks, rim = WICKER_DARK, rimMat = M.WoodPlanks }
end

function BasketLook.Part(model: Instance, name: string, size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true -- never changes how the character moves or climbs
	p.Parent = model
	return p
end

-- 8 ball spots, in fill order (spread out so 3 fruit don't all sit on one side).
-- { x across the basket (-0.5..0.5 of the inside width), row (-1 = body side, 1 = outside) }
local LAYOUT = {
	{ -0.375, -1 },
	{ 0.125, 1 },
	{ 0.375, -1 },
	{ -0.125, 1 },
	{ -0.125, -1 },
	{ 0.375, 1 },
	{ 0.125, -1 },
	{ -0.375, 1 },
}
local JITTER = { 0.02, -0.04, 0.05, 0, -0.03, 0.04, -0.01, 0.03 } -- small height differences = a pile

local function emitter(parent: Instance, l): ParticleEmitter?
	local fx = l.fx
	if not fx then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = "BasketFx"
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-90, 90)
	if fx == "flames" then
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Color = ColorSequence.new(rgb(255, 210, 80), rgb(255, 60, 20))
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
		e.Lifetime = NumberRange.new(0.35, 0.6)
		e.Rate = 22
		e.Speed = NumberRange.new(1.5, 3)
		e.SpreadAngle = Vector2.new(12, 12)
		e.EmissionDirection = Enum.NormalId.Top
		e.Acceleration = Vector3.new(0, 2, 0)
	else
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		if fx == "rainbow" then
			e.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, rgb(255, 80, 80)),
				ColorSequenceKeypoint.new(0.25, rgb(255, 220, 60)),
				ColorSequenceKeypoint.new(0.5, rgb(80, 220, 110)),
				ColorSequenceKeypoint.new(0.75, rgb(70, 160, 255)),
				ColorSequenceKeypoint.new(1, rgb(190, 90, 255)),
			})
		else
			e.Color = ColorSequence.new(l.fxColor or Color3.new(1, 1, 1))
		end
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, fx == "stars" and 0.22 or 0.3),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Rate = fx == "stars" and 10 or 7
		e.Speed = NumberRange.new(0.3, 1.2)
		e.SpreadAngle = Vector2.new(180, 180)
	end
	e.Parent = parent
	return e
end

export type Built = { parts: { BasePart }, balls: { BasePart }, extra: BasePart, fx: ParticleEmitter? }

-- Build the basket into `model` around `center` (+Z of center = the OUTSIDE of the basket, the side
-- other players see). effects = sparkles / stars / flames (the back basket only).
function BasketLook.Build(
	model: Instance,
	center: CFrame,
	cap: number,
	styleKey: string?,
	fruitColor: Color3,
	effects: boolean?
): Built
	local s, W, H, D, t = BasketLook.Dims(cap)
	local l = look(cap, styleKey)
	local parts = {}
	local function add(name: string, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material): Part
		local p = BasketLook.Part(model, name, size, color, mat)
		p.CFrame = cf
		table.insert(parts, p)
		return p
	end

	-- the basket: open box (bottom + 4 walls) with a rim and one band on the outside
	add("Bottom", Vector3.new(W, t, D), center * CFrame.new(0, -H / 2 + t / 2, 0), l.wall, l.wallMat)
	add("Left", Vector3.new(t, H, D), center * CFrame.new(-(W / 2 - t / 2), 0, 0), l.wall, l.wallMat)
	add("Right", Vector3.new(t, H, D), center * CFrame.new(W / 2 - t / 2, 0, 0), l.wall, l.wallMat)
	add("Inner", Vector3.new(W - 2 * t, H, t), center * CFrame.new(0, 0, -(D / 2 - t / 2)), l.wall, l.wallMat)
	add("Outer", Vector3.new(W - 2 * t, H, t), center * CFrame.new(0, 0, D / 2 - t / 2), l.wall, l.wallMat)
	local rim = add(
		"Rim",
		Vector3.new(W + 0.06 * s, 0.16 * s, t + 0.06 * s),
		center * CFrame.new(0, H / 2 - 0.08 * s, D / 2 - t / 2),
		l.rim,
		l.rimMat
	)

	if l.stripes then
		-- stripes bottom -> top under the rim, on the 3 walls people see (outside + both ends)
		local n = #l.stripes
		local top = H / 2 - 0.16 * s
		local h = (top + H / 2) / n
		local e = 0.03 * s -- proud of the wall so they never flicker
		for i, c in l.stripes do
			local y = -H / 2 + h * (i - 0.5)
			add("Stripe", Vector3.new(W + 2 * e, h, 2 * e), center * CFrame.new(0, y, D / 2), c, l.wallMat)
			add("Stripe", Vector3.new(2 * e, h, D + 2 * e), center * CFrame.new(-W / 2, y, 0), c, l.wallMat)
			add("Stripe", Vector3.new(2 * e, h, D + 2 * e), center * CFrame.new(W / 2, y, 0), c, l.wallMat)
		end
	else
		add(
			"Band",
			Vector3.new(W + 0.04 * s, 0.1 * s, t + 0.04 * s),
			center * CFrame.new(0, -H * 0.12, D / 2 - t / 2),
			l.band or l.rim,
			l.bandMat or l.rimMat
		)
	end
	if l.posts then -- crate: 4 corner posts
		local p = 0.18 * s
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				add(
					"Post",
					Vector3.new(p, H + 0.04 * s, p),
					center * CFrame.new(x * (W / 2 - p / 2 + 0.02 * s), 0.02 * s, z * (D / 2 - p / 2 + 0.02 * s)),
					l.posts,
					M.WoodPlanks
				)
			end
		end
	end

	-- fruit balls: centers just under the rim, so the top half peeks out
	local innerW, innerD = W - 2 * t, D - 2 * t
	local balls = {}
	for i, spot in LAYOUT do
		local b = add(
			"Fruit",
			Vector3.one * 0.5 * s,
			center * CFrame.new(spot[1] * innerW, H / 2 - 0.06 * s + JITTER[i] * s, spot[2] * innerD * 0.2),
			fruitColor,
			M.SmoothPlastic
		)
		b.Shape = Enum.PartType.Ball
		b.Transparency = 1
		balls[i] = b
	end
	local extra = add(
		"FruitTop",
		Vector3.one * 0.55 * s,
		center * CFrame.new(0, H / 2 + 0.16 * s, 0),
		fruitColor,
		M.SmoothPlastic
	)
	extra.Shape = Enum.PartType.Ball
	extra.Transparency = 1

	local fx = effects and emitter(rim, l) or nil
	return { parts = parts, balls = balls, extra = extra, fx = fx }
end

-- A PREVIEW model for a ViewportFrame: the basket at the origin (anchored), facing +Z, with
-- `fruit` balls showing. Returns the model and its size (the camera's distance).
function BasketLook.Preview(styleKey: string?, cap: number?, fruit: number?, fruitColor: Color3?): (Model, number)
	local c = cap or 16
	local m = Instance.new("Model")
	m.Name = "BasketPreview"
	local built = BasketLook.Build(m, CFrame.new(), c, styleKey, fruitColor or rgb(235, 60, 60), false)
	for _, p in built.parts do
		p.Anchored = true
	end
	for i, b in built.balls do
		b.Transparency = i <= (fruit or 5) and 0 or 1
	end
	local _, W, H = BasketLook.Dims(c)
	return m, math.max(W, H)
end

-- the style key players actually see (unknown / missing = Classic)
function BasketLook.Valid(styleKey: any): string
	if typeof(styleKey) == "string" and Config.BasketStyleByKey(styleKey) then
		return styleKey
	end
	return "Classic"
end

return BasketLook
