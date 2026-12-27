--!strict
-- 3D pictures of the wings.

local Parts = require(script.Parent.Parts)
local Items = require(script.Parent.Items)
local Drinks = require(script.Parent.Drinks)

local Wings = {}

Items.builders.drink = function(_c: Color3, n: number): Model
	local m = Instance.new("Model");
	(Drinks.DRINK[n] or Drinks.DRINK[1])(m)
	Parts.tilt(m, CFrame.Angles(math.rad(8), math.rad(-18), math.rad(10)))
	return m
end

-- one wing of a pair, drawn at +X and mirrored to -X: parts are built for the right side by `side(sx)`, sx = +1 / -1
local WINGS: { [number]: (Model, number) -> () } = {}

local function feather(
	m: Model,
	sx: number,
	len: number,
	ang: number,
	root: Vector3,
	color: Color3,
	tip: Color3?,
	material: Enum.Material?
)
	local a = math.rad(ang)
	local dir = Vector3.new(math.cos(a) * sx, math.sin(a), 0)
	local cf = CFrame.new(root + dir * (len / 2)) * CFrame.Angles(0, 0, if sx > 0 then a else math.pi - a)
	Parts.part(m, Parts.BLOCK, Vector3.new(len, 0.85, 0.4), cf, color, material)
	if tip then
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(len * 0.3, 0.87, 0.44),
			CFrame.new(root + dir * (len * 0.85)) * CFrame.Angles(0, 0, if sx > 0 then a else math.pi - a),
			tip,
			material
		)
	end
end

WINGS[1] = function(m, sx) -- Cardboard: three taped flaps
	local tan, edge = Parts.rgb(205, 156, 100), Parts.rgb(150, 108, 64)
	for i = 0, 2 do
		feather(m, sx, 3.6 - i * 0.6, 8 + i * 26, Vector3.new(sx * 0.6, -0.4, 0), tan, nil)
		feather(
			m,
			sx,
			0.9,
			8 + i * 26,
			Vector3.new(
				sx * (0.6 + (3.6 - i * 0.6) * math.cos(math.rad(8 + i * 26)) * 0.5),
				-0.4 + (3.6 - i * 0.6) * math.sin(math.rad(8 + i * 26)) * 0.5,
				0.01
			),
			Parts.rgb(245, 225, 160)
		)
		feather(m, sx, 3.6 - i * 0.6, 8 + i * 26, Vector3.new(sx * 0.6, -0.55, -0.1), edge, nil)
	end
end

WINGS[2] = function(m, sx) -- Paper Plane: folded white sheets with a crease
	local back = Parts.wedge(
		m,
		Vector3.new(0.3, 4.4, 3.2),
		CFrame.new(sx * 2.0, 0.55, -0.32)
			* CFrame.Angles(0, if sx > 0 then math.rad(90) else math.rad(-90), math.rad(if sx > 0 then 18 else -18)),
		Parts.rgb(120, 140, 182)
	)
	back.Material = Enum.Material.SmoothPlastic
	for i = 0, 1 do
		local w = Parts.wedge(
			m,
			Vector3.new(0.3, 4.2 - i * 1.0, 3.0 - i * 0.8),
			CFrame.new(sx * (1.9 + i * 0.1), 0.6 + i * 0.4, 0)
				* CFrame.Angles(0, if sx > 0 then math.rad(90) else math.rad(-90), math.rad(if sx > 0 then 18 else -18)),
			if i == 0 then Parts.WHITE else Parts.rgb(206, 218, 244)
		)
		w.Material = Enum.Material.SmoothPlastic
	end
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(4.2, 0.14, 0.34),
		CFrame.new(sx * 1.9, 0.35, 0.2) * CFrame.Angles(0, 0, math.rad(if sx > 0 then 8 else -8)),
		Parts.rgb(120, 146, 205)
	)
end

WINGS[3] = function(m, sx) -- Wooden: four planks with nails
	local wood, dark = Parts.rgb(176, 118, 64), Parts.rgb(110, 70, 36)
	for i = 0, 3 do
		feather(
			m,
			sx,
			3.8 - i * 0.55,
			-6 + i * 22,
			Vector3.new(sx * 0.6, -0.5, 0),
			if i % 2 == 0 then wood else Parts.lighten(wood, 0.12),
			nil
		)
		Parts.orb(
			m,
			0.22,
			Vector3.new(sx * (0.9 + i * 0.1), -0.5 + math.sin(math.rad(-6 + i * 22)) * 0.5, 0.3),
			dark,
			Enum.Material.Metal
		)
	end
end

WINGS[4] = function(m, sx) -- Feather: white feathers with soft blue tips
	for i = 0, 4 do
		feather(
			m,
			sx,
			3.9 - i * 0.3,
			-14 + i * 24,
			Vector3.new(sx * 0.6, -0.4, 0),
			Parts.WHITE,
			Parts.rgb(140, 200, 255)
		)
	end
end

WINGS[5] = function(m, sx) -- Metal: steel plates with rivets and a blue edge light
	local steel = Parts.rgb(176, 186, 206)
	for i = 0, 3 do
		feather(
			m,
			sx,
			3.9 - i * 0.45,
			-10 + i * 22,
			Vector3.new(sx * 0.6, -0.4, 0),
			steel,
			Parts.rgb(90, 200, 255),
			Enum.Material.Metal
		)
		Parts.orb(
			m,
			0.2,
			Vector3.new(sx * (1.0 + i * 0.12), -0.4 + math.sin(math.rad(-10 + i * 22)) * 0.6, 0.28),
			Parts.rgb(70, 76, 96),
			Enum.Material.Metal
		)
	end
end

WINGS[6] = function(m, sx) -- Jet: swept silver wing with a red stripe, an engine and a blue flame
	local w = Parts.wedge(
		m,
		Vector3.new(0.5, 4.2, 2.9),
		CFrame.new(sx * 2.1, 0.1, 0)
			* CFrame.Angles(0, if sx > 0 then math.rad(90) else math.rad(-90), math.rad(if sx > 0 then 14 else -14)),
		Parts.rgb(214, 222, 238)
	)
	w.Material = Enum.Material.Metal
	Parts.part(m, Parts.BLOCK, Vector3.new(3.0, 0.26, 0.6), CFrame.new(sx * 2.3, 0.8, 0.4), Parts.rgb(255, 64, 64)) -- stripe
	Parts.part(m, Parts.BLOCK, Vector3.new(2.0, 0.14, 0.62), CFrame.new(sx * 2.2, 0.35, 0.42), Parts.WHITE) -- white band under it
	Parts.part(
		m,
		Parts.CYL,
		Vector3.new(1.9, 1.0, 1.0),
		CFrame.new(sx * 1.9, -1.0, 0.7),
		Parts.rgb(150, 160, 184),
		Enum.Material.Metal
	)
	Parts.neon(m, Vector3.new(1.3, 0.7, 0.7), CFrame.new(sx * 0.6, -1.0, 0.7), Parts.rgb(90, 200, 255))
	Parts.neon(m, Vector3.new(0.7, 0.4, 0.4), CFrame.new(sx * 0.35, -1.0, 0.7), Parts.WHITE)
end

WINGS[7] = function(m, sx) -- Dragon: red membrane on dark bone fingers
	local red, bone = Parts.rgb(200, 44, 62), Parts.rgb(70, 24, 40)
	for i = 0, 2 do
		local ang = 10 + i * 30
		feather(m, sx, 3.9 - i * 0.5, ang, Vector3.new(sx * 0.6, -0.3, 0), bone, nil)
		local w = Parts.wedge(
			m,
			Vector3.new(0.25, 2.2 - i * 0.2, 1.8),
			CFrame.new(sx * (1.6 + i * 0.1), -0.3 + i * 0.6, 0.05)
				* CFrame.Angles(
					0,
					if sx > 0 then math.rad(90) else math.rad(-90),
					math.rad(if sx > 0 then ang - 40 else 40 - ang)
				),
			red
		)
		w.Material = Enum.Material.SmoothPlastic
	end
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.35, 0.9, 0.3),
		CFrame.new(sx * 3.2, 1.6, 0) * CFrame.Angles(0, 0, math.rad(if sx > 0 then -20 else 20)),
		Parts.rgb(250, 220, 120)
	)
end

WINGS[8] = function(m, sx) -- Rainbow: five neon feathers in the colours of the rainbow
	local cols = {
		Parts.rgb(255, 70, 70),
		Parts.rgb(255, 170, 50),
		Parts.rgb(255, 230, 60),
		Parts.rgb(80, 220, 90),
		Parts.rgb(90, 160, 255),
	}
	for i = 0, 4 do
		feather(
			m,
			sx,
			3.9 - i * 0.3,
			-14 + i * 24,
			Vector3.new(sx * 0.6, -0.4, 0),
			cols[i + 1],
			Parts.lighten(cols[i + 1], 0.5),
			Enum.Material.Neon
		)
	end
end

WINGS[9] = function(m, sx) -- Bat: purple scalloped membrane
	local pur, bone = Parts.rgb(110, 50, 170), Parts.rgb(48, 22, 70)
	for i = 0, 2 do
		local ang = 6 + i * 32
		feather(m, sx, 3.7 - i * 0.4, ang, Vector3.new(sx * 0.6, -0.3, 0), bone, nil)
		local w = Parts.wedge(
			m,
			Vector3.new(0.22, 2.0, 1.7),
			CFrame.new(sx * (1.5 + i * 0.1), -0.4 + i * 0.5, 0.05)
				* CFrame.Angles(
					0,
					if sx > 0 then math.rad(90) else math.rad(-90),
					math.rad(if sx > 0 then ang - 40 else 40 - ang)
				),
			pur
		)
		w.Material = Enum.Material.SmoothPlastic
	end
	Parts.orb(m, 0.5, Vector3.new(sx * 3.6, 1.4, 0.1), Parts.rgb(255, 150, 40), Enum.Material.Neon)
end

WINGS[10] = function(m, sx) -- Angel: white feathers, golden tips, a halo
	for i = 0, 4 do
		feather(
			m,
			sx,
			3.9 - i * 0.3,
			-14 + i * 24,
			Vector3.new(sx * 0.6, -0.4, 0),
			Parts.WHITE,
			Parts.rgb(255, 215, 90),
			Enum.Material.SmoothPlastic
		)
	end
end

WINGS[11] = function(m, sx) -- Crystal: ice shards of glass
	for i = 0, 3 do
		local sh = Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(3.6 - i * 0.6, 0.7, 0.5),
			CFrame.new(
				sx * (0.6 + (3.6 - i * 0.6) / 2 * math.cos(math.rad(i * 26))),
				-0.3 + (3.6 - i * 0.6) / 2 * math.sin(math.rad(i * 26)),
				0
			) * CFrame.Angles(0, 0, if sx > 0 then math.rad(i * 26) else math.pi - math.rad(i * 26)),
			Parts.rgb(130, 220, 255),
			Enum.Material.Glass
		)
		sh.Transparency = 0.15
		Parts.neon(
			m,
			Vector3.new(3.0 - i * 0.55, 0.12, 0.2),
			sh.CFrame * CFrame.new(0, 0, 0.26),
			Parts.rgb(220, 250, 255),
			0.2
		)
	end
	Parts.spark(m, Vector3.new(sx * 3.2, 1.8, 0.4), 0.8, Parts.WHITE)
end

WINGS[12] = function(m, sx) -- Phoenix: feathers burning from red to yellow
	local cols = {
		Parts.rgb(200, 30, 30),
		Parts.rgb(250, 90, 30),
		Parts.rgb(255, 150, 40),
		Parts.rgb(255, 205, 60),
		Parts.rgb(255, 240, 130),
	}
	for i = 0, 4 do
		feather(
			m,
			sx,
			4.1 - i * 0.3,
			-14 + i * 24,
			Vector3.new(sx * 0.6, -0.4, 0),
			cols[i + 1],
			cols[math.min(5, i + 2)],
			Enum.Material.Neon
		)
	end
end

WINGS[13] = function(m, sx) -- Galaxy: indigo feathers sprinkled with stars
	for i = 0, 4 do
		feather(
			m,
			sx,
			3.9 - i * 0.3,
			-14 + i * 24,
			Vector3.new(sx * 0.6, -0.4, 0),
			if i % 2 == 0 then Parts.rgb(54, 40, 132) else Parts.rgb(86, 56, 176),
			Parts.rgb(255, 120, 220),
			Enum.Material.SmoothPlastic
		)
		Parts.spark(m, Vector3.new(sx * (1.6 + i * 0.3), -0.3 + i * 0.55, 0.32), 0.5, Parts.rgb(255, 244, 150))
	end
end

Items.builders.wings = function(c: Color3, n: number): Model
	local m = Instance.new("Model")
	local side = WINGS[n] or WINGS[4]
	for _, sx in ipairs({ 1, -1 }) do -- each wing is lifted about the clasp so the pair makes a V and fills the square
		local sub = Instance.new("Model")
		side(sub, sx)
		Parts.tilt(sub, CFrame.Angles(0, 0, sx * math.rad(24)))
		sub.Parent = m
	end
	if n == 10 then -- the angel's halo floats above the clasp
		local halo = Parts.part(
			m,
			Parts.CYL,
			Vector3.new(0.18, 2.2, 2.2),
			CFrame.new(0, 4.0, 0) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, math.rad(90), math.rad(-20)),
			Parts.rgb(255, 232, 110),
			Enum.Material.Neon
		)
		halo.Transparency = 0.1
	end
	Parts.orb(m, 1.1, Vector3.new(0, -0.4, 0), Parts.darken(c, 0.2)) -- the body clasp between the wings
	Parts.tilt(m, CFrame.Angles(math.rad(10), math.rad(-14), math.rad(0)))
	return m
end

return Wings
