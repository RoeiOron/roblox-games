--!strict
-- 3D pictures of the drinks.

local Parts = require(script.Parent.Parts)
local Items = require(script.Parent.Items)

local Drinks = {}

local METAL = Parts.rgb(205, 210, 225)
Drinks.DRINK = {} :: { [number]: (Model) -> () }

Drinks.DRINK[1] = function(m) -- Fizz Pop: red soda can with a wave band and a pull tab
	local red = Parts.rgb(232, 52, 60)
	Parts.upright(m, 4.2, 2.6, 0, red)
	Parts.upright(m, 1.4, 2.64, 0.1, Parts.WHITE)
	Parts.upright(m, 0.25, 2.68, 0.95, Parts.rgb(40, 110, 230))
	Parts.upright(m, 0.25, 2.68, -0.75, Parts.rgb(40, 110, 230))
	Parts.upright(m, 0.3, 2.3, 2.25, METAL, Enum.Material.Metal)
	Parts.upright(m, 0.2, 2.0, 2.42, Parts.rgb(170, 176, 196), Enum.Material.Metal)
	Parts.upright(m, 0.3, 2.3, -2.25, METAL, Enum.Material.Metal)
	Parts.part(m, Parts.BLOCK, Vector3.new(0.9, 0.12, 0.5), CFrame.new(0, 2.56, 0.1), METAL, Enum.Material.Metal)
	Parts.glow(m, Vector3.new(0.18, 3.4, 0.12), CFrame.new(-1.0, 0, 1.2), 0.5)
	Parts.foam(m, 2.7)
end

Drinks.DRINK[2] = function(m) -- Frosty Flask: ice-blue glass flask, frozen cap, snow glints
	Parts.orb(m, 3.8, Vector3.new(0, -0.5, 0), Parts.rgb(150, 220, 255), Enum.Material.Glass, 0.2)
	Parts.orb(m, 3.0, Vector3.new(0, -0.8, 0), Parts.rgb(70, 170, 255))
	Parts.upright(m, 1.4, 1.1, 1.6, Parts.rgb(190, 235, 255), Enum.Material.Glass)
	Parts.upright(m, 0.7, 1.7, 2.5, Parts.WHITE) -- frozen cap
	for _, p in ipairs({ { -0.9, -0.2, 1.7 }, { 0.8, -1.3, 1.8 }, { 1.0, 0.6, 1.7 } }) do
		Parts.spark(m, Vector3.new(p[1], p[2], p[3]), 0.6, Parts.WHITE)
	end
	Parts.spark(m, Vector3.new(1.7, 2.6, 0), 0.9, Parts.rgb(190, 240, 255))
end

Drinks.DRINK[3] = function(m) -- Lime Blaster: tall green bottle, black pour cap, citrus label
	local lime = Parts.rgb(96, 220, 56)
	Parts.upright(m, 0.35, 2.3, -2.3, Parts.darken(lime, 0.4))
	Parts.upright(m, 4.0, 2.4, 0, lime)
	Parts.upright(m, 1.6, 2.44, 0.1, Parts.rgb(255, 238, 90))
	Parts.upright(m, 0.3, 2.48, 0.7, Parts.rgb(30, 30, 36))
	Parts.upright(m, 0.7, 2.0, 2.25, lime)
	Parts.upright(m, 0.7, 1.4, 2.8, lime)
	Parts.upright(m, 0.9, 1.0, 3.35, Parts.lighten(lime, 0.3), Enum.Material.Glass)
	Parts.upright(m, 0.7, 1.35, 4.05, Parts.rgb(30, 30, 36))
	Parts.orb(m, 1.0, Vector3.new(0, 0.1, 1.25), Parts.rgb(150, 235, 60)) -- lime slice
	Parts.glow(m, Vector3.new(0.18, 3.2, 0.12), CFrame.new(-0.8, 0.1, 1.1), 0.5)
end

Drinks.DRINK[4] = function(m) -- Disco Keg: purple barrel, gold hoops, tap, mirror ball
	local pur = Parts.rgb(150, 70, 230)
	Parts.upright(m, 3.4, 3.4, 0, pur)
	Parts.upright(m, 0.3, 3.5, 1.0, Parts.rgb(255, 205, 50), Enum.Material.Metal)
	Parts.upright(m, 0.3, 3.5, -1.0, Parts.rgb(255, 205, 50), Enum.Material.Metal)
	Parts.upright(m, 0.35, 3.1, 1.75, Parts.darken(pur, 0.3))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.5, 0.5, 0.9), CFrame.new(0, -0.4, 1.9), METAL, Enum.Material.Metal)
	Parts.part(m, Parts.BLOCK, Vector3.new(0.35, 0.8, 0.35), CFrame.new(0, -0.9, 2.2), Parts.rgb(255, 90, 90))
	Parts.orb(m, 1.6, Vector3.new(0, 2.8, 0), Parts.rgb(220, 226, 240), Enum.Material.Neon, 0.1)
	for i, col in ipairs({
		Parts.rgb(255, 80, 200),
		Parts.rgb(80, 220, 255),
		Parts.rgb(255, 230, 70),
		Parts.rgb(120, 255, 120),
	}) do
		Parts.neon(m, Vector3.new(0.4, 0.4, 0.2), CFrame.new((i - 2.5) * 0.45, 2.6 + (i % 2) * 0.35, 0.8), col)
	end
	Parts.spark(m, Vector3.new(-1.9, 1.2, 1.5), 0.8, Parts.WHITE)
	Parts.spark(m, Vector3.new(1.9, 2.4, 0.8), 0.7, Parts.rgb(255, 230, 70))
end

Drinks.DRINK[5] = function(m) -- Foam Cannon: red extinguisher with a hose and a foam puff
	Parts.upright(m, 4.0, 2.4, -0.2, Parts.rgb(220, 40, 44))
	Parts.orb(m, 2.4, Vector3.new(0, 1.8, 0), Parts.rgb(220, 40, 44))
	Parts.upright(m, 0.5, 1.2, 2.9, Parts.rgb(40, 40, 46))
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(1.8, 0.35, 0.5),
		CFrame.new(0.3, 3.35, 0) * CFrame.Angles(0, 0, math.rad(10)),
		Parts.rgb(40, 40, 46)
	)
	Parts.orb(m, 0.9, Vector3.new(0.5, 2.5, 1.0), Parts.WHITE) -- gauge
	Parts.orb(m, 0.55, Vector3.new(0.5, 2.5, 1.35), Parts.rgb(255, 80, 70))
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.3, 2.6, 0.3),
		CFrame.new(-1.6, 1.6, 0) * CFrame.Angles(0, 0, math.rad(-14)),
		Parts.rgb(40, 40, 46)
	) -- hose
	Parts.part(m, Parts.BLOCK, Vector3.new(1.3, 0.3, 0.3), CFrame.new(-2.0, 2.9, 0), Parts.rgb(40, 40, 46))
	for _, b in ipairs({ { -3.2, 3.3, 0.9 }, { -3.7, 2.8, 0.7 }, { -3.4, 2.1, 0.55 } }) do
		Parts.orb(m, b[3], Vector3.new(b[1], b[2], 0.3), Parts.WHITE, Enum.Material.Neon, 0.1)
	end
	Parts.upright(m, 1.0, 2.44, -0.9, Parts.rgb(255, 232, 60)) -- hazard band
end

Drinks.DRINK[6] = function(m) -- Arctic Tank: water-cooler jug on a white stand with a tap
	Parts.part(m, Parts.BLOCK, Vector3.new(3.2, 1.7, 2.8), CFrame.new(0, -1.9, 0), Parts.rgb(236, 242, 250))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.6, -1.7, 1.55), Parts.rgb(70, 140, 240))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.5, 0.5, 0.5), CFrame.new(-0.6, -1.7, 1.55), Parts.rgb(250, 90, 90))
	Parts.upright(m, 3.2, 2.9, 0.5, Parts.rgb(150, 220, 255), Enum.Material.Glass, 0, 0).Transparency = 0.25
	Parts.upright(m, 2.5, 2.5, 0.2, Parts.rgb(60, 180, 255))
	Parts.orb(m, 2.9, Vector3.new(0, 2.1, 0), Parts.rgb(150, 220, 255), Enum.Material.Glass, 0.25)
	Parts.upright(m, 0.7, 1.1, 3.6, Parts.rgb(240, 248, 255))
	Parts.glow(m, Vector3.new(0.18, 2.6, 0.12), CFrame.new(-1.1, 0.6, 1.5), 0.45)
	Parts.spark(m, Vector3.new(1.9, 1.6, 1.2), 0.8, Parts.WHITE)
end

Drinks.DRINK[7] = function(m) -- Golden Nectar: round gold potion, cork crown, glitter
	local gold = Parts.rgb(255, 196, 40)
	Parts.orb(m, 3.8, Vector3.new(0, -0.6, 0), gold, Enum.Material.Metal)
	Parts.orb(m, 3.1, Vector3.new(0, -0.6, 0.4), Parts.rgb(255, 226, 110), Enum.Material.Neon, 0.35)
	Parts.upright(m, 1.3, 1.2, 1.5, Parts.darken(gold, 0.1), Enum.Material.Metal)
	Parts.upright(m, 0.5, 1.7, 2.35, Parts.rgb(255, 232, 120), Enum.Material.Metal)
	for i = -1, 1 do
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(0.35, 0.8, 0.35),
			CFrame.new(i * 0.6, 2.95, 0),
			Parts.rgb(255, 232, 120),
			Enum.Material.Metal
		)
	end
	Parts.orb(m, 0.45, Vector3.new(0, 3.5, 0), Parts.rgb(255, 80, 120), Enum.Material.Neon)
	Parts.spark(m, Vector3.new(-1.9, 0.8, 1.2), 0.9, Parts.WHITE)
	Parts.spark(m, Vector3.new(1.8, -1.2, 1.3), 0.7, Parts.rgb(255, 250, 170))
	Parts.spark(m, Vector3.new(1.4, 1.8, 0.8), 0.6, Parts.WHITE)
end

Drinks.DRINK[8] = function(m) -- Rainbow Rocket: white rocket with rainbow bands, red nose, fins and a flame
	Parts.upright(m, 4.4, 2.1, 0, Parts.WHITE)
	for i, col in ipairs({
		Parts.rgb(255, 70, 70),
		Parts.rgb(255, 170, 50),
		Parts.rgb(255, 230, 60),
		Parts.rgb(80, 220, 90),
		Parts.rgb(70, 160, 255),
	}) do
		Parts.upright(m, 0.4, 2.14, -1.4 + i * 0.55, col)
	end
	Parts.upright(m, 0.9, 1.5, 2.55, Parts.rgb(240, 60, 70))
	Parts.orb(m, 1.6, Vector3.new(0, 3.0, 0), Parts.rgb(240, 60, 70))
	Parts.orb(m, 0.9, Vector3.new(0, 1.3, 1.0), Parts.rgb(110, 200, 255), Enum.Material.Glass)
	for _, s in ipairs({ -1, 1 }) do -- side fins (wedges leaning out at the tail)
		Parts.wedge(
			m,
			Vector3.new(0.3, 1.6, 1.3),
			CFrame.new(s * 1.4, -1.6, 0) * CFrame.Angles(0, if s < 0 then math.rad(90) else math.rad(-90), 0),
			Parts.rgb(240, 60, 70)
		)
	end
	Parts.wedge(
		m,
		Vector3.new(0.3, 1.6, 1.3),
		CFrame.new(0, -1.6, 1.4) * CFrame.Angles(0, math.rad(180), 0),
		Parts.rgb(240, 60, 70)
	)
	Parts.neon(m, Vector3.new(0.9, 1.6, 0.9), CFrame.new(0, -3.1, 0), Parts.rgb(255, 170, 50))
	Parts.neon(m, Vector3.new(0.5, 1.1, 0.5), CFrame.new(0, -3.4, 0), Parts.rgb(255, 235, 110))
end

Drinks.DRINK[9] = function(m) -- Pumpkin Spice: orange pumpkin with a stem, a cream swirl and a cinnamon stick
	local org = Parts.rgb(255, 128, 30)
	Parts.part(m, Parts.BALL, Vector3.new(4.0, 3.4, 4.0), CFrame.new(0, -0.5, 0), org)
	for _, a in ipairs({ -50, -20, 20, 50 }) do
		local r = math.rad(a)
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(0.18, 3.0, 0.35),
			CFrame.new(math.sin(r) * 2.0, -0.5, math.cos(r) * 1.9) * CFrame.Angles(0, r, 0),
			Parts.darken(org, 0.18)
		)
	end
	Parts.upright(m, 0.9, 0.7, 1.5, Parts.rgb(90, 150, 50), nil, 0.1, 0).CFrame *= CFrame.Angles(0, 0, math.rad(8))
	Parts.orb(m, 1.5, Vector3.new(0, 1.9, 0.2), Parts.rgb(255, 244, 220))
	Parts.orb(m, 1.0, Vector3.new(0.1, 2.6, 0.2), Parts.rgb(255, 250, 235))
	Parts.part(
		m,
		Parts.BLOCK,
		Vector3.new(0.3, 2.2, 0.3),
		CFrame.new(1.0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(-30)),
		Parts.rgb(130, 70, 36)
	)
end

Drinks.DRINK[10] = function(m) -- Lava Surge: charcoal can cracked with glowing lava, flames on top
	Parts.upright(m, 4.2, 2.6, 0, Parts.rgb(46, 40, 50))
	Parts.upright(m, 0.3, 2.3, 2.25, Parts.rgb(70, 64, 74), Enum.Material.Metal)
	Parts.upright(m, 0.3, 2.3, -2.25, Parts.rgb(70, 64, 74), Enum.Material.Metal)
	for _, c in ipairs({ { 0.2, 1.0, 22 }, { -0.4, 0.1, -30 }, { 0.5, -0.8, 40 }, { -0.1, -1.6, -18 } }) do
		Parts.neon(
			m,
			Vector3.new(0.18, 1.2, 0.12),
			CFrame.new(c[1], c[2], 1.33) * CFrame.Angles(0, 0, math.rad(c[3])),
			Parts.rgb(255, 140, 30)
		)
	end
	Parts.neon(m, Vector3.new(1.6, 0.25, 0.12), CFrame.new(0, 0.2, 1.34), Parts.rgb(255, 210, 60))
	for i, f in ipairs({ { -0.7, 3.0, 1.0 }, { 0.1, 3.5, 1.5 }, { 0.8, 3.0, 1.0 } }) do
		local fl = Parts.wedge(
			m,
			Vector3.new(0.5, f[3] * 1.6, 0.9),
			CFrame.new(f[1], f[2], 0),
			if i == 2 then Parts.rgb(255, 214, 70) else Parts.rgb(255, 110, 30)
		)
		fl.Material = Enum.Material.Neon
	end
end

Drinks.DRINK[11] = function(m) -- Toxic Brew: neon-green potion flask with a skull
	Parts.orb(m, 3.8, Vector3.new(0, -0.6, 0), Parts.rgb(80, 230, 60), Enum.Material.Glass, 0.15)
	Parts.orb(m, 3.0, Vector3.new(0, -0.9, 0), Parts.rgb(120, 255, 70), Enum.Material.Neon, 0.1)
	Parts.upright(m, 1.5, 1.1, 1.5, Parts.rgb(150, 245, 120), Enum.Material.Glass)
	Parts.upright(m, 0.7, 1.4, 2.45, Parts.rgb(40, 40, 48)) -- cork
	Parts.orb(m, 1.5, Vector3.new(0, -0.5, 1.5), Parts.rgb(245, 245, 235)) -- skull
	Parts.part(m, Parts.BLOCK, Vector3.new(1.0, 0.7, 0.8), CFrame.new(0, -1.3, 1.45), Parts.rgb(245, 245, 235))
	Parts.orb(m, 0.5, Vector3.new(-0.38, -0.5, 2.1), Parts.rgb(30, 30, 36))
	Parts.orb(m, 0.5, Vector3.new(0.38, -0.5, 2.1), Parts.rgb(30, 30, 36))
	Parts.part(m, Parts.BLOCK, Vector3.new(0.2, 0.35, 0.2), CFrame.new(0, -0.95, 2.2), Parts.rgb(30, 30, 36))
	for _, b in ipairs({ { 0.3, 3.2, 0.5 }, { -0.5, 3.8, 0.7 }, { 0.6, 4.3, 0.4 } }) do
		Parts.orb(m, b[3], Vector3.new(b[1], b[2], 0), Parts.rgb(150, 255, 90), Enum.Material.Neon, 0.2)
	end
end

Drinks.DRINK[12] = function(m) -- Galaxy Jug: indigo jug with stars, a ringed planet and a handle
	local ind = Parts.rgb(54, 40, 132)
	Parts.upright(m, 3.2, 3.2, -0.3, ind)
	Parts.orb(m, 3.2, Vector3.new(0, 1.3, 0), ind)
	Parts.upright(m, 0.9, 1.3, 2.4, Parts.rgb(120, 90, 220))
	Parts.upright(m, 0.5, 1.7, 3.0, Parts.rgb(255, 205, 50), Enum.Material.Metal)
	for _, s in ipairs({ -1, 1 }) do
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(0.35, 1.8, 0.35),
			CFrame.new(s * 1.9, 0.3, 0) * CFrame.Angles(0, 0, s * math.rad(-14)),
			Parts.rgb(120, 90, 220)
		)
	end
	for _, p in ipairs({ { -0.9, 0.3, 1.65 }, { 0.8, -0.9, 1.65 }, { 0.2, 1.6, 1.4 }, { -0.4, -1.4, 1.6 } }) do
		Parts.spark(m, Vector3.new(p[1], p[2], p[3]), 0.55, Parts.rgb(255, 244, 150))
	end
	local planet = Parts.orb(m, 1.2, Vector3.new(0.7, -0.3, 1.75), Parts.rgb(255, 120, 220), Enum.Material.Neon)
	planet.Transparency = 0.1
	local ring = Parts.part(
		m,
		Parts.CYL,
		Vector3.new(0.1, 2.2, 2.2),
		CFrame.new(0.7, -0.3, 1.75) * CFrame.Angles(0, math.rad(80), math.rad(20)),
		Parts.rgb(150, 240, 255),
		Enum.Material.Neon
	)
	ring.Transparency = 0.3
end

Drinks.DRINK[13] = function(m) -- Royal Fizz: magenta bottle wearing a gold crown with gems
	local mag = Parts.rgb(236, 64, 190)
	Items.bottleOne(mag).Parent = m
	local crown = Parts.rgb(255, 205, 50)
	Parts.upright(m, 0.5, 1.9, 4.3, crown, Enum.Material.Metal)
	for i = -2, 2 do
		Parts.part(
			m,
			Parts.BLOCK,
			Vector3.new(0.4, 0.9 + (if i == 0 then 0.4 else 0), 0.4),
			CFrame.new(i * 0.42, 4.95 + (if i == 0 then 0.2 else 0), 0),
			crown,
			Enum.Material.Metal
		)
	end
	Parts.orb(m, 0.4, Vector3.new(0, 5.8, 0), Parts.rgb(255, 80, 80), Enum.Material.Neon)
	Parts.orb(m, 0.3, Vector3.new(-0.84, 5.4, 0), Parts.rgb(80, 220, 255), Enum.Material.Neon)
	Parts.orb(m, 0.3, Vector3.new(0.84, 5.4, 0), Parts.rgb(120, 255, 120), Enum.Material.Neon)
end

return Drinks
