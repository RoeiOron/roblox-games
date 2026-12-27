--!strict
-- 3D pictures of shop items: trophy, coins, gift, egg and others.

local Parts = require(script.Parent.Parts)

local Items = {}

Items.builders = {} :: { [string]: (Color3, number) -> Model }

-- Gym dumbbell in the tier colour: steel bar, two stacked plates each side with light faces (lies along X, tilted).
Items.builders.dumbbell = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	Parts.part(m, Parts.CYL, Vector3.new(6.4, 0.8, 0.8), CFrame.new(), Parts.A.Metal, Enum.Material.Metal)
	for _, s in ipairs({ -1, 1 }) do
		Parts.part(m, Parts.CYL, Vector3.new(0.5, 2.1, 2.1), CFrame.new(s * 0.5, 0, 0), Parts.darken(c, 0.3)) -- inner collar
		Parts.part(m, Parts.CYL, Vector3.new(1.0, 3.7, 3.7), CFrame.new(s * 1.2, 0, 0), c) -- big plate
		Parts.part(m, Parts.CYL, Vector3.new(0.14, 3.2, 3.2), CFrame.new(s * 1.75, 0, 0), Parts.lighten(c, 0.55)) -- plate face
		Parts.part(m, Parts.CYL, Vector3.new(0.8, 2.9, 2.9), CFrame.new(s * 2.2, 0, 0), Parts.darken(c, 0.12)) -- small plate
		Parts.part(m, Parts.CYL, Vector3.new(0.14, 2.45, 2.45), CFrame.new(s * 2.65, 0, 0), Parts.lighten(c, 0.45))
		Parts.part(
			m,
			Parts.CYL,
			Vector3.new(0.5, 1.2, 1.2),
			CFrame.new(s * 2.95, 0, 0),
			Parts.A.Metal,
			Enum.Material.Metal
		) -- end cap
	end
	Parts.tilt(m, CFrame.Angles(math.rad(12), math.rad(-26), math.rad(-34)))
	return m
end

function Items.bottleOne(c: Color3): Model
	local m = Instance.new("Model")
	Parts.upright(m, 0.35, 2.0, -1.65, Parts.darken(c, 0.3)) -- base
	Parts.upright(m, 3.1, 2.3, 0, c) -- body
	Parts.upright(m, 1.25, 2.34, 0, Parts.WHITE) -- label band
	Parts.upright(m, 0.22, 2.38, 0.5, Parts.darken(c, 0.15))
	Parts.upright(m, 0.22, 2.38, -0.5, Parts.darken(c, 0.15))
	Parts.upright(m, 0.6, 1.9, 1.85, c) -- shoulder
	Parts.upright(m, 0.5, 1.4, 2.4, c)
	Parts.upright(m, 0.9, 0.9, 3.0, Parts.lighten(c, 0.3), Enum.Material.Glass) -- neck
	Parts.upright(m, 0.5, 1.25, 3.65, Color3.fromRGB(226, 48, 48)) -- cap
	Parts.glow(m, Vector3.new(0.18, 2.6, 0.12), CFrame.new(-0.75, 0.1, 1.0), 0.5) -- gloss strip
	for _, b in ipairs({ { 0.3, 4.4, 0.2, 0.55 }, { -0.4, 4.9, -0.1, 0.4 }, { 0.5, 5.3, 0.1, 0.3 } }) do
		local bubble = Parts.part(
			m,
			Parts.BALL,
			Vector3.new(b[4], b[4], b[4]),
			CFrame.new(b[1], b[2], b[3]),
			Parts.WHITE,
			Enum.Material.Neon
		)
		bubble.Transparency = 0.15
	end
	return m
end

-- Fizz bottle: coloured body with a white label band, shoulder, neck, red cap and foam bubbles. n = 1..3 bottles.
Items.builders.bottle = function(c: Color3, n: number): Model
	local m = Instance.new("Model")
	local offsets = if n >= 3
		then { Vector3.new(-2.6, -0.2, -0.6), Vector3.new(2.6, -0.2, -0.6), Vector3.new(0, 0, 0.6) }
		elseif n == 2 then { Vector3.new(-1.5, -0.2, -0.3), Vector3.new(1.5, 0, 0.3) }
		else { Vector3.zero }
	for _, off in ipairs(offsets) do
		local one = Items.bottleOne(c)
		Parts.tilt(one, CFrame.new(off))
		for _, p in ipairs(one:GetChildren()) do
			p.Parent = m
		end
		one:Destroy()
	end
	Parts.tilt(m, CFrame.Angles(math.rad(8), math.rad(-18), math.rad(10)))
	return m
end

-- Trophy cup: bowl, rim, handles, stem and a dark base.
Items.builders.trophy = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	Parts.upright(m, 0.7, 3.0, -2.3, Color3.fromRGB(90, 56, 36)) -- base block
	Parts.upright(m, 0.5, 2.0, -1.8, Parts.darken(c, 0.2))
	Parts.upright(m, 1.5, 0.7, -1.0, Parts.darken(c, 0.1)) -- stem
	Parts.part(m, Parts.BALL, Vector3.new(2.8, 2.8, 2.8), CFrame.new(0, 0.15, 0), c) -- bowl bottom
	Parts.upright(m, 1.6, 2.8, 0.95, c) -- bowl
	Parts.upright(m, 0.22, 3.05, 1.8, Parts.lighten(c, 0.45)) -- rim
	for _, s in ipairs({ -1, 1 }) do
		Parts.part(
			m,
			Parts.BALL,
			Vector3.new(0.7, 1.5, 0.5),
			CFrame.new(s * 1.75, 1.0, 0) * CFrame.Angles(0, 0, s * math.rad(-18)),
			Parts.darken(c, 0.1)
		)
	end
	Parts.glow(m, Vector3.new(0.2, 2.0, 0.12), CFrame.new(-0.7, 0.9, 1.35), 0.55)
	Parts.tilt(m, CFrame.Angles(math.rad(6), math.rad(-14), math.rad(6)))
	return m
end

-- Globe (server-wide): ball with green land patches and a light ring.
Items.builders.globe = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	Parts.part(m, Parts.BALL, Vector3.new(4.4, 4.4, 4.4), CFrame.new(), c)
	for _, p in ipairs({ { -0.9, 0.9, 1.9, 1.5, 1.0 }, { 0.8, -0.7, 1.95, 1.7, 1.2 }, { 1.7, 1.2, 1.2, 0.9, 0.8 } }) do
		Parts.part(
			m,
			Parts.BALL,
			Vector3.new(p[4], p[5], 0.5),
			CFrame.lookAt(Vector3.new(p[1], p[2], p[3]), Vector3.zero),
			Color3.fromRGB(86, 214, 96)
		)
	end
	local ring = Parts.part(
		m,
		Parts.CYL,
		Vector3.new(0.18, 5.4, 5.4),
		CFrame.Angles(0, math.pi / 2, math.rad(25)),
		Parts.lighten(c, 0.6),
		Enum.Material.Neon
	)
	ring.Transparency = 0.6
	Parts.tilt(m, CFrame.Angles(math.rad(15), math.rad(-20), 0))
	return m
end

-- Recycle ring (Auto Rebirth): blocks round a circle and an arrow head.
Items.builders.ring = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local count = 14
	for i = 0, count - 3 do
		local a = (i / count) * math.pi * 2
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(1.0, 0.75, 0.9),
			CFrame.new(math.cos(a) * 2.1, math.sin(a) * 2.1, 0) * CFrame.Angles(0, 0, a + math.pi / 2),
			c
		)
	end
	Parts.wedge(
		m,
		Vector3.new(0.9, 1.5, 1.6),
		CFrame.new(2.3, 0.2, 0) * CFrame.Angles(0, 0, math.rad(-90)),
		Parts.lighten(c, 0.25)
	)
	Parts.tilt(m, CFrame.Angles(math.rad(10), math.rad(-20), math.rad(20)))
	return m
end

-- Paw (pets): one pad and four toes.
Items.builders.paw = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	Parts.part(m, Parts.BALL, Vector3.new(3.4, 2.8, 1.6), CFrame.new(0, -0.8, 0), c)
	for _, t in ipairs({
		{ -1.7, 0.9, 0.9, 1.3 },
		{ -0.6, 1.8, 1.0, 1.4 },
		{ 0.6, 1.8, 1.0, 1.4 },
		{ 1.7, 0.9, 0.9, 1.3 },
	}) do
		Parts.part(m, Parts.BALL, Vector3.new(t[3], t[4], 1.1), CFrame.new(t[1], t[2], 0.1), Parts.lighten(c, 0.15))
	end
	Parts.tilt(m, CFrame.Angles(math.rad(10), math.rad(-18), math.rad(12)))
	return m
end

-- Coin stack (Wins packs): n coins high.
Items.builders.coins = function(c: Color3, n: number): Model
	local m = Instance.new("Model")
	local height = math.clamp(n, 2, 6)
	for i = 0, height - 1 do
		local y = -1.4 + i * 0.62
		local jitter = if i % 2 == 0 then 0.12 else -0.12
		Parts.upright(m, 0.55, 3.0, y, Parts.darken(c, 0.12), nil, jitter, 0)
		Parts.upright(m, 0.58, 2.5, y, Parts.lighten(c, 0.3), nil, jitter, 0)
	end
	Parts.upright(m, 0.12, 2.0, -1.4 + (height - 1) * 0.62 + 0.3, Parts.lighten(c, 0.6), Enum.Material.Neon)
	Parts.tilt(m, CFrame.Angles(math.rad(22), math.rad(-14), math.rad(6)))
	return m
end

-- Gift box (shop header): coloured box and lid, gold ribbon cross and a bow.
Items.builders.gift = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local gold = Color3.fromRGB(255, 214, 60)
	Parts.part(m, Parts.BLOCK, Vector3.new(4, 3, 4), CFrame.new(0, -0.6, 0), c)
	Parts.part(m, Parts.BLOCK, Vector3.new(4.4, 1.1, 4.4), CFrame.new(0, 1.4, 0), Parts.lighten(c, 0.12))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.9, 3.05, 4.05), CFrame.new(0, -0.6, 0), gold)
	Parts.part(m, Parts.BLOCK, Vector3.new(4.05, 3.05, 0.9), CFrame.new(0, -0.6, 0), gold)
	Parts.part(m, Parts.BLOCK, Vector3.new(0.9, 1.15, 4.45), CFrame.new(0, 1.4, 0), gold)
	Parts.part(m, Parts.BLOCK, Vector3.new(4.45, 1.15, 0.9), CFrame.new(0, 1.4, 0), gold)
	Parts.part(
		m,
		Parts.BALL,
		Vector3.new(1.8, 1.4, 1.2),
		CFrame.new(-0.9, 2.5, 0) * CFrame.Angles(0, 0, math.rad(25)),
		gold
	)
	Parts.part(
		m,
		Parts.BALL,
		Vector3.new(1.8, 1.4, 1.2),
		CFrame.new(0.9, 2.5, 0) * CFrame.Angles(0, 0, math.rad(-25)),
		gold
	)
	Parts.part(m, Parts.BALL, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, 2.3, 0), Parts.darken(gold, 0.1))
	Parts.tilt(m, CFrame.Angles(math.rad(22), math.rad(-24), math.rad(4)))
	return m
end

-- Teleporter pad: dark base, glowing discs and a faint light beam.
Items.builders.pad = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	Parts.upright(m, 0.7, 4.8, -1.3, Color3.fromRGB(70, 76, 98))
	Parts.upright(m, 0.35, 4.2, -0.8, Parts.lighten(c, 0.2), Enum.Material.Neon)
	Parts.upright(m, 0.15, 3.2, -0.55, Parts.WHITE, Enum.Material.Neon)
	local beam = Parts.upright(m, 3.4, 2.8, 1.1, c, Enum.Material.Neon)
	beam.Transparency = 0.55
	Parts.tilt(m, CFrame.Angles(math.rad(16), math.rad(-20), 0))
	return m
end

-- Alarm clock (offline earnings): white face in a coloured rim, two hands, two bells.
Items.builders.clock = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local face = CFrame.Angles(0, math.pi / 2, 0) -- cylinder axis towards the camera
	local dark = Color3.fromRGB(40, 42, 64)
	Parts.part(m, Parts.CYL, Vector3.new(1.0, 4.6, 4.6), face, c)
	Parts.part(m, Parts.CYL, Vector3.new(1.1, 3.9, 3.9), CFrame.new(0, 0, 0.08) * face, Parts.WHITE)
	Parts.part(m, Parts.BLOCK, Vector3.new(0.3, 1.6, 0.2), CFrame.new(0, 0.7, 0.7), dark)
	Parts.part(m, Parts.BLOCK, Vector3.new(1.2, 0.3, 0.2), CFrame.new(0.5, 0, 0.7), dark)
	Parts.part(m, Parts.BALL, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0, 0.75), Color3.fromRGB(226, 48, 48))
	Parts.part(m, Parts.BALL, Vector3.new(1.4, 1.2, 0.8), CFrame.new(-1.7, 2.1, 0), Parts.darken(c, 0.12))
	Parts.part(m, Parts.BALL, Vector3.new(1.4, 1.2, 0.8), CFrame.new(1.7, 2.1, 0), Parts.darken(c, 0.12))
	Parts.tilt(m, CFrame.Angles(math.rad(10), math.rad(-18), math.rad(6)))
	return m
end

-- Cog (settings): disc with eight teeth and a dark centre.
Items.builders.cog = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local face = CFrame.Angles(0, math.pi / 2, 0)
	Parts.part(m, Parts.CYL, Vector3.new(1.0, 3.6, 3.6), face, c)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(1.0, 1.1, 1.0),
			CFrame.new(math.cos(a) * 2.1, math.sin(a) * 2.1, 0) * CFrame.Angles(0, 0, a),
			c
		)
	end
	Parts.part(m, Parts.CYL, Vector3.new(1.1, 1.5, 1.5), CFrame.new(0, 0, 0.06) * face, Parts.darken(c, 0.55))
	Parts.tilt(m, CFrame.Angles(math.rad(14), math.rad(-18), math.rad(8)))
	return m
end

-- House (spawn): cream walls, two roof slabs leaning together, door and window.
Items.builders.house = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local a = math.rad(38)
	Parts.part(m, Parts.BLOCK, Vector3.new(3.6, 2.4, 3.0), CFrame.new(0, -0.6, 0), Color3.fromRGB(255, 244, 214))
	Parts.part(m, Parts.BLOCK, Vector3.new(2.7, 0.6, 3.6), CFrame.new(-1.0, 1.25, 0) * CFrame.Angles(0, 0, a), c)
	Parts.part(m, Parts.BLOCK, Vector3.new(2.7, 0.6, 3.6), CFrame.new(1.0, 1.25, 0) * CFrame.Angles(0, 0, -a), c)
	Parts.part(m, Parts.BLOCK, Vector3.new(0.9, 1.5, 0.2), CFrame.new(0.5, -1.05, 1.55), Parts.darken(c, 0.3))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.9, 0.9, 0.2), CFrame.new(-1.0, -0.2, 1.55), Color3.fromRGB(120, 196, 255))
	Parts.tilt(m, CFrame.Angles(math.rad(14), math.rad(-24), 0))
	return m
end

-- Egg: cream shell from two balls, coloured spots.
Items.builders.egg = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local shell = Color3.fromRGB(255, 246, 226)
	Parts.part(m, Parts.BALL, Vector3.new(3.6, 3.6, 3.6), CFrame.new(0, -0.35, 0), shell)
	Parts.part(m, Parts.BALL, Vector3.new(2.8, 2.8, 2.8), CFrame.new(0, 0.85, 0), shell)
	Parts.part(m, Parts.BALL, Vector3.new(0.8, 0.8, 0.8), CFrame.new(-0.6, 1.2, 1.2), c)
	Parts.part(m, Parts.BALL, Vector3.new(0.7, 0.7, 0.7), CFrame.new(0.55, 0.5, 1.24), Parts.lighten(c, 0.2))
	Parts.part(m, Parts.BALL, Vector3.new(0.9, 0.9, 0.9), CFrame.new(0.2, -0.9, 1.7), c)
	Parts.part(m, Parts.BALL, Vector3.new(0.7, 0.7, 0.7), CFrame.new(-1.0, -0.3, 1.5), Parts.lighten(c, 0.2))
	Parts.tilt(m, CFrame.Angles(math.rad(8), math.rad(-22), math.rad(10)))
	return m
end

-- Pumpkin (Halloween event): three ribbed lobes, a green stem and a glowing jack-o'-lantern face.
Items.builders.pumpkin = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local green = Color3.fromRGB(80, 150, 56)
	local glowColor = Color3.fromRGB(255, 214, 60)
	Parts.part(m, Parts.BALL, Vector3.new(3.8, 3.2, 3.2), CFrame.new(0, -0.2, 0), Parts.darken(c, 0.12))
	Parts.part(m, Parts.BALL, Vector3.new(3.0, 3.4, 3.4), CFrame.new(-0.9, -0.2, 0.25), c)
	Parts.part(m, Parts.BALL, Vector3.new(3.0, 3.4, 3.4), CFrame.new(0.9, -0.2, 0.25), c)
	Parts.part(m, Parts.BALL, Vector3.new(2.6, 3.5, 3.6), CFrame.new(0, -0.2, 0.45), Parts.lighten(c, 0.12))
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.7, 1.1, 0.7),
		CFrame.new(0.1, 1.9, 0) * CFrame.Angles(0, 0, math.rad(-12)),
		green
	)
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.6, 0.6, 0.3),
		CFrame.new(-0.8, 0.3, 1.8) * CFrame.Angles(0, 0, math.rad(45)),
		glowColor,
		Enum.Material.Neon
	)
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.6, 0.6, 0.3),
		CFrame.new(0.8, 0.3, 1.8) * CFrame.Angles(0, 0, math.rad(45)),
		glowColor,
		Enum.Material.Neon
	)
	Parts.part(m, Parts.BLOCK, Vector3.new(1.8, 0.45, 0.3), CFrame.new(0, -0.8, 2.0), glowColor, Enum.Material.Neon)
	Parts.tilt(m, CFrame.Angles(math.rad(12), math.rad(-18), math.rad(4)))
	return m
end

-- Wing (gear): five feathers fanned from one root, white with a coloured tip band.
Items.builders.wing = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local white = Color3.fromRGB(250, 250, 255)
	for i = 0, 4 do
		local a = math.rad(-18 + i * 24)
		local len = 3.8 - i * 0.3
		local dir = Vector3.new(math.cos(a), math.sin(a), 0)
		local turn = CFrame.Angles(0, 0, a)
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(len, 0.95, 0.5),
			CFrame.new(dir * (len / 2)) * turn,
			if i % 2 == 0 then white else Parts.lighten(c, 0.8)
		)
		Parts.part(m, Parts.BLOCK, Vector3.new(len * 0.34, 0.97, 0.56), CFrame.new(dir * (len * 0.83)) * turn, c)
	end
	Parts.part(m, Parts.BALL, Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 0, 0), Parts.darken(c, 0.15))
	Parts.tilt(m, CFrame.Angles(math.rad(10), math.rad(-22), math.rad(12)))
	return m
end

-- Backpack (HUD Backpack / Inventory button): rounded body, lighter flap with a metal buckle, darker front pocket, top handle.
Items.builders.backpack = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local dark = Parts.darken(c, 0.28)
	local metal = Color3.fromRGB(214, 220, 236)
	Parts.part(m, Parts.BLOCK, Vector3.new(3.6, 3.6, 2.2), CFrame.new(0, -0.6, 0), c) -- body
	Parts.part(m, Parts.BALL, Vector3.new(3.6, 2.4, 2.2), CFrame.new(0, 1.2, 0), c) -- round top
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(3.75, 1.9, 0.5),
		CFrame.new(0, 0.9, 1.0) * CFrame.Angles(math.rad(-6), 0, 0),
		Parts.lighten(c, 0.12)
	) -- flap
	Parts.part(
		m,
		Parts.BALL,
		Vector3.new(3.75, 1.2, 0.5),
		CFrame.new(0, 1.8, 0.9) * CFrame.Angles(math.rad(-6), 0, 0),
		Parts.lighten(c, 0.12)
	)
	Parts.part(m, Parts.BLOCK, Vector3.new(2.7, 1.7, 0.7), CFrame.new(0, -1.5, 1.2), dark) -- pocket
	Parts.part(m, Parts.BLOCK, Vector3.new(0.8, 0.7, 0.3), CFrame.new(0, 0.2, 1.4), metal, Enum.Material.Metal) -- buckle
	Parts.part(m, Parts.BLOCK, Vector3.new(0.4, 0.4, 0.32), CFrame.new(0, 0.2, 1.5), dark)
	for _, s in ipairs({ -1, 1 }) do
		Parts.part(m, Parts.BLOCK, Vector3.new(0.35, 1.0, 0.35), CFrame.new(s * 0.6, 2.6, 0), dark) -- handle posts
	end
	Parts.part(m, Parts.BLOCK, Vector3.new(1.55, 0.35, 0.35), CFrame.new(0, 3.0, 0), dark) -- handle bar
	Parts.tilt(m, CFrame.Angles(math.rad(8), math.rad(-22), math.rad(6)))
	return m
end

-- Shopping basket (HUD Shop button): open box with a slanted rim and a metal handle arching over it.
Items.builders.basket = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local metal = Color3.fromRGB(150, 196, 226)
	Parts.part(m, Parts.BLOCK, Vector3.new(4.6, 2.6, 3.2), CFrame.new(0, -0.8, 0), c) -- tub
	Parts.part(m, Parts.BLOCK, Vector3.new(4.9, 0.5, 3.5), CFrame.new(0, 0.6, 0), Parts.lighten(c, 0.2)) -- rim
	Parts.part(m, Parts.BLOCK, Vector3.new(4.0, 0.25, 0.2), CFrame.new(0, -0.5, 1.62), Parts.lighten(c, 0.55)) -- shine stripe
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.9, 1.6, 0.2),
		CFrame.new(0, -1.0, 1.65) * CFrame.Angles(0, 0, math.rad(180)),
		Parts.WHITE
	) -- white tick on the front
	for _, s in ipairs({ -1, 1 }) do
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(0.35, 2.4, 0.35),
			CFrame.new(s * 1.6, 1.8, 0) * CFrame.Angles(0, 0, s * math.rad(-12)),
			metal,
			Enum.Material.Metal
		)
	end
	Parts.part(m, Parts.BLOCK, Vector3.new(2.6, 0.35, 0.35), CFrame.new(0, 2.95, 0), metal, Enum.Material.Metal)
	Parts.tilt(m, CFrame.Angles(math.rad(18), math.rad(-24), math.rad(4)))
	return m
end

-- Lightning bolt (Fast Auto-Shake), remade a dark outline slab behind, the glossy bolt, a bright neon
-- core, a soft glow disc and four sparks.
Items.builders.bolt = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local function shape(grow: number, color: Color3, z: number, depth: number, material: Enum.Material?): { Part }
		local made = {}
		table.insert(
			made,
			Parts.part(
				m,
				Parts.BLOCK,
				Vector3.new(2.0 + grow, 3.7 + grow, depth),
				CFrame.new(0.6, 1.6, z) * CFrame.Angles(0, 0, math.rad(24)),
				color,
				material
			)
		)
		table.insert(
			made,
			Parts.part(
				m,
				Parts.BLOCK,
				Vector3.new(3.5 + grow, 1.0 + grow, depth),
				CFrame.new(0.05, -0.1, z),
				color,
				material
			)
		)
		table.insert(
			made,
			Parts.part(
				m,
				Parts.BLOCK,
				Vector3.new(2.0 + grow, 3.5 + grow, depth),
				CFrame.new(-0.55, -1.9, z) * CFrame.Angles(0, 0, math.rad(24)),
				color,
				material
			)
		)
		table.insert(
			made,
			Parts.part(
				m,
				Parts.BLOCK,
				Vector3.new(1.55 + grow, 1.55 + grow, depth),
				CFrame.new(-1.5, -3.4, z) * CFrame.Angles(0, 0, math.rad(45)),
				color,
				material
			)
		)
		return made
	end
	local halo = Parts.orb(m, 7.4, Vector3.new(0, 0, -1.6), Parts.lighten(c, 0.3), Enum.Material.Neon, 0.82)
	halo.Name = "Halo"
	shape(0.75, Parts.darken(c, 0.62), -0.2, 1.3) -- the thick dark outline
	shape(0, c, 0.05, 1.3)
	for _, p in ipairs(shape(-0.85, Parts.lighten(c, 0.7), 0.7, 0.3, Enum.Material.Neon)) do -- the hot core on the front face
		p.Transparency = 0.12
	end
	Parts.spark(m, Vector3.new(2.7, 3.3, 0.6), 0.9, Parts.WHITE)
	Parts.spark(m, Vector3.new(-2.6, 1.7, 0.6), 0.65, Parts.lighten(c, 0.5))
	Parts.spark(m, Vector3.new(2.5, -1.6, 0.6), 0.7, Parts.lighten(c, 0.5))
	Parts.spark(m, Vector3.new(-2.2, -3.9, 0.6), 0.55, Parts.WHITE)
	Parts.tilt(m, CFrame.Angles(math.rad(6), math.rad(-14), math.rad(6)))
	return m
end

-- Crown (VIP), remade gold band with a red velvet rim, five tall spikes with pearls, gems on the band
-- and a star glint.
Items.builders.crown = function(c: Color3, _n: number): Model
	local m = Instance.new("Model")
	local gold = c
	local velvet = Parts.rgb(210, 40, 70)
	Parts.upright(m, 0.7, 4.3, -1.5, velvet, nil, 0, 0) -- velvet rim (stands up like a drum: a flat disc seen from the side)
	Parts.part(m, Parts.BLOCK, Vector3.new(4.6, 1.3, 1.5), CFrame.new(0, -0.7, 0), gold, Enum.Material.Metal)
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(4.8, 0.3, 1.6),
		CFrame.new(0, -1.4, 0),
		Parts.darken(gold, 0.25),
		Enum.Material.Metal
	)
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(4.8, 0.3, 1.6),
		CFrame.new(0, -0.0, 0),
		Parts.lighten(gold, 0.35),
		Enum.Material.Metal
	)
	for i = -2, 2 do
		local tall = if i == 0 then 3.0 elseif math.abs(i) == 1 then 2.5 else 2.0
		Parts.wedge(
			m,
			Vector3.new(1.5, tall, 1.5),
			CFrame.new(i * 1.0, 0.1 + tall / 2, 0) * CFrame.Angles(0, math.pi / 2, 0),
			gold
		).Material =
			Enum.Material.Metal
		Parts.orb(m, 0.7, Vector3.new(i * 1.0, 0.25 + tall, 0), Parts.WHITE, Enum.Material.SmoothPlastic) -- pearl on the tip
	end
	for i, col in ipairs({
		Parts.rgb(255, 70, 90),
		Parts.rgb(80, 200, 255),
		Parts.rgb(120, 255, 130),
		Parts.rgb(80, 200, 255),
		Parts.rgb(255, 70, 90),
	}) do
		Parts.orb(m, 0.6, Vector3.new((i - 3) * 0.95, -0.7, 0.8), col, Enum.Material.Neon)
	end
	Parts.glow(m, Vector3.new(0.16, 1.0, 0.1), CFrame.new(-2.0, -0.7, 0.78), 0.45)
	Parts.spark(m, Vector3.new(2.9, 2.9, 0.7), 0.9, Parts.WHITE)
	Parts.spark(m, Vector3.new(-3.0, 1.4, 0.7), 0.6, Parts.rgb(255, 244, 150))
	Parts.tilt(m, CFrame.Angles(math.rad(12), math.rad(-18), 0))
	return m
end

return Items
