--!strict
-- HalloweenMasks: 12 original Halloween masks that fit the alien's tall, long-chinned head, plus how each one is unlocked.
--   pumpkin                 FREE for members of the Oron Labs group
--   ghost, skeleton, mummy  bought with candy (from trick-or-treaters and cobwebs)
--   vampire ... clown       limited edition, 149 R$ each (Developer Products: paste their ids into PRODUCTS below)
-- build(id) returns parts in "head centre" space (the alien head's centre, facing -Z, built for a size-1 head).

local M = {}

M.GROUP_ID = 298821039 -- Oron Labs
-- Developer Product ids for the 149 R$ masks (create 8 products at 149 R$ in Creator Hub, paste ids here; 0 = not on sale yet)
M.PRODUCTS = {
	vampire = 3721842436,
	werewolf = 3721867555,
	frankenstein = 3721867607,
	witch = 3721867666,
	plague = 3721867724,
	reaper = 3721867784,
	devil = 3721867814,
	clown = 3721867859,
}

-- shape helpers
local function P(size: Vector3, cf: CFrame, color: Color3, kind: string?, mat: Enum.Material?, tr: number?): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Transparency = tr or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if kind == "ball" then
		local s = Instance.new("SpecialMesh")
		s.MeshType = Enum.MeshType.Sphere
		s.Parent = p
	elseif kind == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	return p
end
local function glow(p: Part, color: Color3, range: number, bright: number)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, range, bright
	l.Parent = p
end
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- cylinder axis X -> up (a disc lying flat)

-- the mask shell: a tall egg around the alien head (head is ~1.8 wide, 2.5 tall + chin, 2.3 deep)
local RX, RY, RZ, CY = 1.45, 1.8, 1.45, -0.15
local function shell(color: Color3, mat: Enum.Material?, tr: number?): Part
	return P(Vector3.new(RX * 2, RY * 2, RZ * 2), CFrame.new(0, CY, 0), color, "ball", mat, tr)
end
-- z of the shell's surface in front at (x, y)
local function surf(x: number, y: number): number
	local t = 1 - (x / RX) ^ 2 - ((y - CY) / RY) ^ 2
	return -RZ * math.sqrt(math.max(t, 0.04))
end
-- a feature stuck on the front of the shell at (x, y); lift = how far it stands off the surface
local function F(
	list: { Part },
	x: number,
	y: number,
	size: Vector3,
	color: Color3,
	kind: string?,
	mat: Enum.Material?,
	lift: number?,
	rot: CFrame?
): Part
	local p = P(size, CFrame.new(x, y, surf(x, y) - (lift or 0.03)) * (rot or CFrame.new()), color, kind, mat)
	table.insert(list, p)
	return p
end
local function add(list: { Part }, p: Part): Part
	table.insert(list, p)
	return p
end
local function rz(deg: number): CFrame
	return CFrame.Angles(0, 0, math.rad(deg))
end

-- the masks
local B: { [string]: () -> { Part } } = {}

B.pumpkin = function()
	local l: { Part } = {}
	local orange, rib = rgb(240, 120, 20), rgb(190, 80, 10)
	add(l, shell(orange))
	for _, a in { -70, -35, 0, 35, 70 } do
		add(
			l,
			P(
				Vector3.new(0.14, RY * 2 + 0.05, RZ * 2 + 0.05),
				CFrame.new(0, CY, 0) * CFrame.Angles(0, math.rad(a), 0),
				rib,
				"ball"
			)
		)
	end
	add(l, P(Vector3.new(0.45, 0.75, 0.45), CFrame.new(0, 1.75, -0.05) * rz(8), rgb(80, 130, 40)))
	add(l, P(Vector3.new(0.28, 0.5, 0.28), CFrame.new(0.2, 2.2, -0.05) * rz(35), rgb(80, 130, 40)))
	local lit = rgb(255, 215, 80)
	local e1 = F(l, -0.55, 0.45, Vector3.new(0.55, 0.55, 0.2), lit, nil, Enum.Material.Neon, 0.03, rz(45))
	F(l, 0.55, 0.45, Vector3.new(0.55, 0.55, 0.2), lit, nil, Enum.Material.Neon, 0.03, rz(45))
	F(l, 0, -0.1, Vector3.new(0.28, 0.28, 0.2), lit, nil, Enum.Material.Neon, 0.03, rz(45))
	local mouth = F(l, 0, -0.8, Vector3.new(1.5, 0.2, 0.2), rgb(255, 170, 40), nil, Enum.Material.Neon)
	for i, x in { -0.65, -0.22, 0.22, 0.65 } do
		F(l, x, if i % 2 == 0 then -0.66 else -0.94, Vector3.new(0.2, 0.26, 0.26), rgb(8, 4, 2), nil, nil, 0.1)
	end
	glow(mouth, rgb(255, 150, 40), 6, 0.6)
	glow(e1, rgb(255, 150, 40), 5, 0.5)
	return l
end

B.ghost = function()
	local l: { Part } = {}
	local white = rgb(244, 244, 250)
	add(l, shell(white, Enum.Material.Fabric, 0.1))
	add(l, P(Vector3.new(2.5, 2.6, 2.4), CFrame.new(0, -1.55, 0.05), white, "ball", Enum.Material.Fabric, 0.15))
	add(l, P(Vector3.new(2.1, 2.2, 2.0), CFrame.new(0, -2.0, 0.1), white, "ball", Enum.Material.Fabric, 0.3))
	local black = rgb(12, 12, 18)
	F(l, -0.5, 0.35, Vector3.new(0.5, 0.9, 0.2), black, "ball")
	F(l, 0.5, 0.35, Vector3.new(0.5, 0.9, 0.2), black, "ball")
	F(l, 0, -0.55, Vector3.new(0.55, 0.8, 0.2), black, "ball")
	return l
end

B.skeleton = function()
	local l: { Part } = {}
	local bone, black = rgb(238, 232, 212), rgb(14, 14, 16)
	add(l, shell(bone))
	F(l, -0.52, 0.3, Vector3.new(0.78, 0.9, 0.26), black, "ball")
	F(l, 0.52, 0.3, Vector3.new(0.78, 0.9, 0.26), black, "ball")
	F(l, -0.07, -0.3, Vector3.new(0.2, 0.36, 0.2), black, "ball", nil, 0.03, rz(10))
	F(l, 0.07, -0.3, Vector3.new(0.2, 0.36, 0.2), black, "ball", nil, 0.03, rz(-10))
	F(l, 0, -0.98, Vector3.new(1.5, 0.45, 0.18), black)
	for i = 0, 5 do
		F(l, -0.65 + i * 0.26, -0.98, Vector3.new(0.2, 0.36, 0.22), bone, nil, nil, 0.06)
	end
	F(l, 0.35, 1.0, Vector3.new(0.6, 0.05, 0.12), rgb(120, 110, 95), nil, nil, 0.03, rz(25))
	F(l, 0.62, 0.9, Vector3.new(0.35, 0.05, 0.12), rgb(120, 110, 95), nil, nil, 0.03, rz(-35))
	return l
end

B.mummy = function()
	local l: { Part } = {}
	local cloth, band = rgb(205, 190, 150), rgb(232, 222, 188)
	add(l, shell(cloth, Enum.Material.Fabric))
	local i = 0
	for y = -1.5, 1.4, 0.34 do
		i += 1
		if y < -0.05 or y > 0.7 then
			local t = 1 - ((y - CY) / RY) ^ 2
			local w = RX * 2 * math.sqrt(math.max(t, 0.02)) + 0.1
			add(
				l,
				P(
					Vector3.new(0.14, w, w * (RZ / RX)),
					CFrame.new(0, y, 0)
						* FLAT
						* CFrame.Angles(
							math.rad(if i % 2 == 0 then 6 else -6),
							0,
							math.rad(if i % 3 == 0 then 4 else -3)
						),
					if i % 2 == 0 then band else cloth,
					"cyl",
					Enum.Material.Fabric
				)
			)
		end
	end
	F(l, 0, 0.32, Vector3.new(1.9, 0.5, 0.22), rgb(10, 8, 8), nil, nil, 0.02)
	F(l, -0.42, 0.32, Vector3.new(0.3, 0.3, 0.2), rgb(255, 250, 200), "ball", Enum.Material.Neon, 0.05)
	F(l, 0.42, 0.32, Vector3.new(0.3, 0.3, 0.2), rgb(255, 250, 200), "ball", Enum.Material.Neon, 0.05)
	F(l, 0.9, -0.6, Vector3.new(0.16, 0.9, 0.04), band, nil, Enum.Material.Fabric, 0.1, rz(-12))
	return l
end

B.vampire = function()
	local l: { Part } = {}
	local pale, black = rgb(226, 226, 238), rgb(14, 12, 18)
	add(l, shell(pale))
	add(l, P(Vector3.new(3.0, 1.7, 3.1), CFrame.new(0, 0.95, 0.4), black, "ball"))
	add(l, P(Vector3.new(0.8, 0.8, 0.5), CFrame.new(0, 1.05, -1.05) * rz(45), black))
	for _, s in { -1, 1 } do
		add(l, P(Vector3.new(0.5, 1.4, 1.4), CFrame.new(s * 1.3, 0.1, 0.4), black, "ball"))
		add(l, P(Vector3.new(0.25, 1.7, 1.3), CFrame.new(s * 1.35, -1.3, 0.55) * rz(-s * 20), black))
		add(l, P(Vector3.new(0.12, 1.5, 1.1), CFrame.new(s * 1.22, -1.3, 0.35) * rz(-s * 20), rgb(150, 15, 25)))
	end
	for _, s in { -1, 1 } do
		F(l, s * 0.5, 0.3, Vector3.new(0.45, 0.22, 0.16), rgb(255, 40, 50), "ball", Enum.Material.Neon)
		F(l, s * 0.5, 0.58, Vector3.new(0.65, 0.1, 0.16), black, nil, nil, 0.03, rz(-s * 14))
	end
	F(l, 0, -0.75, Vector3.new(1.0, 0.12, 0.16), rgb(140, 20, 35))
	F(l, -0.28, -0.95, Vector3.new(0.14, 0.4, 0.14), rgb(252, 252, 250), nil, nil, 0.08)
	F(l, 0.28, -0.95, Vector3.new(0.14, 0.4, 0.14), rgb(252, 252, 250), nil, nil, 0.08)
	return l
end

B.werewolf = function()
	local l: { Part } = {}
	local fur, light = rgb(122, 82, 52), rgb(168, 124, 88)
	add(l, shell(fur, Enum.Material.Fabric))
	for _, s in { -1, 1 } do
		add(
			l,
			P(Vector3.new(0.6, 1.1, 0.3), CFrame.new(s * 0.9, 1.9, 0.1) * rz(-s * 18), fur, nil, Enum.Material.Fabric)
		)
		add(l, P(Vector3.new(0.3, 0.7, 0.32), CFrame.new(s * 0.9, 1.85, -0.04) * rz(-s * 18), rgb(220, 150, 150)))
	end
	add(l, P(Vector3.new(1.1, 0.9, 1.3), CFrame.new(0, -0.5, -1.55), light, "ball", Enum.Material.Fabric))
	add(l, P(Vector3.new(0.5, 0.42, 0.45), CFrame.new(0, -0.25, -2.15), rgb(12, 10, 10), "ball"))
	add(l, P(Vector3.new(0.9, 0.07, 0.9), CFrame.new(0, -0.8, -1.7), rgb(30, 14, 14)))
	for _, x in { -0.3, 0.3 } do
		add(l, P(Vector3.new(0.13, 0.3, 0.1), CFrame.new(x, -0.95, -2.05), rgb(252, 252, 245)))
	end
	for _, s in { -1, 1 } do
		F(l, s * 0.55, 0.45, Vector3.new(0.4, 0.24, 0.16), rgb(255, 215, 50), "ball", Enum.Material.Neon)
		F(l, s * 0.55, 0.72, Vector3.new(0.65, 0.12, 0.16), rgb(50, 30, 20), nil, nil, 0.03, rz(s * 20))
	end
	return l
end

B.frankenstein = function()
	local l: { Part } = {}
	local green = rgb(124, 174, 104)
	add(l, shell(green))
	add(l, P(Vector3.new(2.5, 0.8, 2.6), CFrame.new(0, 1.55, 0.1), rgb(20, 16, 18)))
	for _, x in { -0.9, -0.45, 0.1, 0.65 } do
		add(l, P(Vector3.new(0.4, 0.35, 0.3), CFrame.new(x, 1.2, -1.0), rgb(20, 16, 18)))
	end
	F(l, 0, 0.68, Vector3.new(2.0, 0.3, 0.26), rgb(60, 90, 50), nil, nil, 0.04)
	for _, s in { -1, 1 } do
		F(l, s * 0.5, 0.3, Vector3.new(0.42, 0.42, 0.2), rgb(245, 245, 235), "ball", nil, 0.04)
		F(l, s * 0.5, 0.26, Vector3.new(0.18, 0.18, 0.2), rgb(20, 20, 20), "ball", nil, 0.09)
		F(l, s * 0.5, 0.44, Vector3.new(0.55, 0.16, 0.24), green, nil, nil, 0.1)
		add(
			l,
			P(
				Vector3.new(0.7, 0.34, 0.34),
				CFrame.new(s * 1.62, -0.35, 0),
				rgb(150, 156, 164),
				"cyl",
				Enum.Material.Metal
			)
		)
		add(
			l,
			P(
				Vector3.new(0.14, 0.72, 0.72),
				CFrame.new(s * 1.45, -0.35, 0),
				rgb(120, 126, 134),
				"cyl",
				Enum.Material.Metal
			)
		)
	end
	F(l, 0.6, 0.98, Vector3.new(0.9, 0.09, 0.12), rgb(110, 40, 40), nil, nil, 0.03, rz(-15))
	for k = 0, 3 do
		F(l, 0.3 + k * 0.22, 0.98 - k * 0.058, Vector3.new(0.06, 0.3, 0.14), rgb(40, 20, 20), nil, nil, 0.05)
	end
	F(l, 0, -0.8, Vector3.new(1.0, 0.1, 0.14), rgb(40, 50, 35))
	for k = 0, 4 do
		F(l, -0.4 + k * 0.2, -0.8, Vector3.new(0.05, 0.28, 0.16), rgb(40, 50, 35), nil, nil, 0.05)
	end
	return l
end

B.witch = function()
	local l: { Part } = {}
	local green, hat = rgb(112, 174, 82), rgb(26, 20, 36)
	add(l, shell(green))
	add(l, P(Vector3.new(0.16, 3.7, 3.7), CFrame.new(0, 1.35, 0) * FLAT, hat, "cyl", Enum.Material.Fabric))
	add(l, P(Vector3.new(1.0, 2.1, 2.1), CFrame.new(0, 1.85, 0) * FLAT, hat, "cyl", Enum.Material.Fabric))
	add(
		l,
		P(Vector3.new(0.5, 2.15, 2.15), CFrame.new(0, 1.55, 0) * FLAT, rgb(130, 50, 180), "cyl", Enum.Material.Fabric)
	)
	add(
		l,
		P(
			Vector3.new(0.9, 1.5, 1.5),
			CFrame.new(0.05, 2.7, 0.05) * FLAT * CFrame.Angles(0, 0, 0),
			hat,
			"cyl",
			Enum.Material.Fabric
		)
	)
	add(l, P(Vector3.new(0.8, 0.9, 0.9), CFrame.new(0.3, 3.4, 0.2) * FLAT, hat, "cyl", Enum.Material.Fabric))
	for _, s in { -1, 1 } do
		add(l, P(Vector3.new(0.3, 1.5, 0.3), CFrame.new(s * 1.35, -0.7, 0.2) * rz(s * 8), rgb(230, 100, 30), "ball"))
		F(l, s * 0.5, 0.35, Vector3.new(0.4, 0.26, 0.16), rgb(220, 255, 90), "ball", Enum.Material.Neon)
		F(l, s * 0.5, 0.35, Vector3.new(0.07, 0.24, 0.18), rgb(10, 10, 10), nil, nil, 0.08)
	end
	add(
		l,
		P(
			Vector3.new(0.6, 0.65, 0.95),
			CFrame.new(0.05, -0.2, surf(0, -0.2) - 0.35) * CFrame.Angles(math.rad(-15), 0, 0),
			green,
			"ball"
		)
	)
	add(l, P(Vector3.new(0.14, 0.14, 0.14), CFrame.new(0.12, -0.3, surf(0, -0.2) - 0.8), rgb(70, 110, 40), "ball"))
	F(l, 0, -0.85, Vector3.new(1.1, 0.12, 0.14), rgb(50, 20, 40), nil, nil, 0.03, rz(-5))
	F(l, 0.15, -0.98, Vector3.new(0.14, 0.22, 0.12), rgb(240, 235, 200), nil, nil, 0.07)
	return l
end

B.plague = function()
	local l: { Part } = {}
	local leather, brass = rgb(54, 40, 32), rgb(190, 150, 70)
	add(l, shell(leather, Enum.Material.Leather))
	add(l, P(Vector3.new(0.14, 3.9, 3.9), CFrame.new(0, 1.3, 0) * FLAT, rgb(18, 16, 20), "cyl", Enum.Material.Fabric))
	add(l, P(Vector3.new(1.0, 2.2, 2.2), CFrame.new(0, 1.8, 0) * FLAT, rgb(18, 16, 20), "cyl", Enum.Material.Fabric))
	add(l, P(Vector3.new(0.9, 1.0, 1.0), CFrame.new(0, -0.35, -1.7), leather, "ball", Enum.Material.Leather))
	add(
		l,
		P(
			Vector3.new(0.72, 0.75, 1.0),
			CFrame.new(0, -0.55, -2.3) * CFrame.Angles(math.rad(8), 0, 0),
			leather,
			"ball",
			Enum.Material.Leather
		)
	)
	add(
		l,
		P(
			Vector3.new(0.4, 0.4, 0.8),
			CFrame.new(0, -0.85, -2.9) * CFrame.Angles(math.rad(14), 0, 0),
			leather,
			"ball",
			Enum.Material.Leather
		)
	)
	for _, s in { -1, 1 } do
		add(
			l,
			P(
				Vector3.new(0.95, 0.95, 0.3),
				CFrame.new(s * 0.58, 0.5, surf(s * 0.58, 0.5) - 0.05),
				brass,
				"ball",
				Enum.Material.Metal
			)
		)
		add(
			l,
			P(
				Vector3.new(0.7, 0.7, 0.3),
				CFrame.new(s * 0.58, 0.5, surf(s * 0.58, 0.5) - 0.12),
				rgb(255, 170, 40),
				"ball",
				Enum.Material.Glass,
				0.2
			)
		)
	end
	add(l, P(Vector3.new(0.12, 0.12, 1.6), CFrame.new(0, -0.1, -2.0), brass, nil, Enum.Material.Metal))
	add(l, P(Vector3.new(3.1, 0.18, 0.2), CFrame.new(0, -0.9, -0.25), rgb(30, 22, 18), nil, Enum.Material.Leather))
	return l
end

B.reaper = function()
	local l: { Part } = {}
	local cloth = rgb(14, 12, 20)
	add(l, P(Vector3.new(3.3, 4.0, 3.4), CFrame.new(0, -0.1, 0.1), cloth, "ball", Enum.Material.Fabric))
	add(
		l,
		P(
			Vector3.new(2.8, 1.5, 3.2),
			CFrame.new(0, 1.85, 0.2) * CFrame.Angles(math.rad(-12), 0, 0),
			cloth,
			"ball",
			Enum.Material.Fabric
		)
	)
	add(l, P(Vector3.new(1.5, 2.0, 0.3), CFrame.new(0, 0.05, -1.45), rgb(2, 2, 4), "ball"))
	for _, s in { -1, 1 } do
		local e = add(
			l,
			P(
				Vector3.new(0.42, 0.26, 0.2),
				CFrame.new(s * 0.42, 0.3, -1.52),
				rgb(255, 40, 30),
				"ball",
				Enum.Material.Neon
			)
		)
		glow(e, rgb(255, 50, 40), 6, 0.9)
	end
	for k = 0, 6 do
		add(l, P(Vector3.new(0.12, 0.2, 0.1), CFrame.new(-0.45 + k * 0.15, -0.62, -1.5), rgb(210, 205, 190)))
	end
	return l
end

B.devil = function()
	local l: { Part } = {}
	local red = rgb(196, 32, 32)
	add(l, shell(red))
	for _, s in { -1, 1 } do
		add(
			l,
			P(
				Vector3.new(1.0, 0.45, 0.45),
				CFrame.new(s * 0.7, 1.3, -0.05) * rz(s * -40) * CFrame.new(0.2, 0.2, 0),
				rgb(40, 14, 14),
				"cyl",
				Enum.Material.SmoothPlastic
			)
		)
		add(l, P(Vector3.new(0.85, 0.3, 0.3), CFrame.new(s * 1.2, 1.85, -0.05) * rz(s * -75), rgb(30, 8, 8), "cyl"))
		F(l, s * 0.52, 0.4, Vector3.new(0.45, 0.2, 0.14), rgb(255, 235, 50), "ball", Enum.Material.Neon)
		F(l, s * 0.52, 0.4, Vector3.new(0.07, 0.22, 0.16), rgb(10, 10, 10), nil, nil, 0.08)
		F(l, s * 0.5, 0.7, Vector3.new(0.7, 0.14, 0.18), rgb(110, 12, 12), nil, nil, 0.04, rz(s * 25))
	end
	F(l, 0, -0.75, Vector3.new(1.4, 0.14, 0.16), rgb(60, 6, 10))
	for _, x in { -0.45, -0.15, 0.15, 0.45 } do
		F(l, x, -0.84, Vector3.new(0.1, 0.16, 0.14), rgb(250, 250, 245), nil, nil, 0.06)
	end
	add(l, P(Vector3.new(0.5, 0.75, 0.35), CFrame.new(0, -1.3, surf(0, -1.3) - 0.1), rgb(24, 8, 10), "ball"))
	return l
end

B.clown = function()
	local l: { Part } = {}
	local white = rgb(246, 246, 246)
	add(l, shell(white))
	local cols = { rgb(255, 90, 30), rgb(255, 210, 40), rgb(60, 190, 90), rgb(80, 130, 240) }
	for k, s in { -1, 1 } do
		add(l, P(Vector3.new(1.0, 1.0, 1.0), CFrame.new(s * 1.45, 0.65, 0.15), cols[1], "ball"))
		add(l, P(Vector3.new(0.8, 0.8, 0.8), CFrame.new(s * 1.25, 1.35, 0.1), cols[2], "ball"))
		F(l, s * 0.52, 0.8, Vector3.new(0.6, 0.6, 0.14), cols[4], nil, nil, 0.03, rz(45))
		F(l, s * 0.52, 0.32, Vector3.new(0.3, 0.5, 0.16), rgb(14, 14, 14), "ball", nil, 0.06)
		local _ = k
	end
	add(l, P(Vector3.new(0.75, 0.75, 0.75), CFrame.new(0, -0.1, surf(0, -0.1) - 0.3), rgb(240, 30, 40), "ball"))
	for k = -2, 2 do
		local x = k * 0.3
		F(
			l,
			x,
			-0.95 + 0.42 * (x / 0.6) ^ 2 * 0.5,
			Vector3.new(0.38, 0.2, 0.14),
			rgb(235, 25, 40),
			nil,
			nil,
			0.04,
			rz(-k * 10)
		)
	end
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		add(
			l,
			P(
				Vector3.new(0.6, 0.6, 0.6),
				CFrame.new(math.cos(a) * 1.35, -1.75, math.sin(a) * 1.25 + 0.05),
				cols[k % 4 + 1],
				"ball"
			)
		)
	end
	return l
end

-- four more masks bought with candy only: black cat, bat, spider, zombie
B.blackcat = function()
	local l: { Part } = {}
	local fur, pink = rgb(26, 26, 32), rgb(255, 150, 190)
	add(l, shell(fur, Enum.Material.Fabric))
	for _, s in { -1, 1 } do
		add(
			l,
			P(
				Vector3.new(0.9, 1.3, 0.35),
				CFrame.new(s * 0.85, 1.75, 0.1) * rz(-s * 18),
				fur,
				nil,
				Enum.Material.Fabric
			)
		)
		add(l, P(Vector3.new(0.5, 0.85, 0.38), CFrame.new(s * 0.85, 1.7, -0.02) * rz(-s * 18), pink))
		F(l, s * 0.5, 0.4, Vector3.new(0.55, 0.5, 0.16), rgb(255, 215, 40), "ball", Enum.Material.Neon)
		F(l, s * 0.5, 0.4, Vector3.new(0.12, 0.5, 0.18), rgb(10, 10, 12), nil, nil, 0.05)
		for k = 0, 2 do
			F(
				l,
				s * 1.0,
				-0.55 - k * 0.14,
				Vector3.new(1.0, 0.04, 0.05),
				rgb(240, 240, 240),
				nil,
				nil,
				0.05,
				rz(-s * (6 - k * 6))
			)
		end
	end
	F(l, 0, -0.2, Vector3.new(0.34, 0.24, 0.16), pink, "ball")
	F(l, 0, -0.62, Vector3.new(0.6, 0.06, 0.12), rgb(240, 240, 240))
	F(l, -0.14, -0.78, Vector3.new(0.12, 0.2, 0.12), rgb(250, 250, 250), nil, nil, 0.05)
	F(l, 0.14, -0.78, Vector3.new(0.12, 0.2, 0.12), rgb(250, 250, 250), nil, nil, 0.05)
	return l
end

B.bat = function()
	local l: { Part } = {}
	local fur, dark = rgb(70, 50, 95), rgb(25, 18, 38)
	add(l, shell(fur, Enum.Material.Fabric))
	for _, s in { -1, 1 } do
		add(
			l,
			P(Vector3.new(0.9, 2.1, 0.3), CFrame.new(s * 0.95, 2.0, 0.15) * rz(-s * 12), fur, nil, Enum.Material.Fabric)
		)
		add(l, P(Vector3.new(0.5, 1.4, 0.34), CFrame.new(s * 0.95, 1.95, 0.0) * rz(-s * 12), rgb(255, 150, 180)))
		-- wing flaps at the sides of the head
		add(
			l,
			P(
				Vector3.new(0.14, 1.6, 1.8),
				CFrame.new(s * 1.55, 0.2, 0.3) * CFrame.Angles(0, math.rad(s * 25), math.rad(s * 18)),
				dark,
				nil,
				Enum.Material.Fabric
			)
		)
		F(l, s * 0.5, 0.4, Vector3.new(0.4, 0.34, 0.16), rgb(255, 60, 60), "ball", Enum.Material.Neon)
		F(l, s * 0.22, -0.82, Vector3.new(0.13, 0.42, 0.13), rgb(252, 252, 250), nil, nil, 0.06, rz(s * 6))
	end
	F(l, 0, -0.1, Vector3.new(0.4, 0.3, 0.18), dark, "ball")
	F(l, 0, -0.62, Vector3.new(0.8, 0.12, 0.14), rgb(40, 10, 20))
	return l
end

B.spider = function()
	local l: { Part } = {}
	local body, red = rgb(18, 16, 22), rgb(255, 40, 40)
	add(l, shell(body))
	add(l, P(Vector3.new(1.6, 1.6, 1.6), CFrame.new(0, 1.5, 0.5), body, "ball"))
	add(l, P(Vector3.new(0.5, 0.3, 0.1), CFrame.new(0, 1.6, -0.3), red, "ball", Enum.Material.Neon))
	F(l, -0.4, 0.45, Vector3.new(0.55, 0.55, 0.2), red, "ball", Enum.Material.Neon)
	F(l, 0.4, 0.45, Vector3.new(0.55, 0.55, 0.2), red, "ball", Enum.Material.Neon)
	F(l, -0.9, 0.55, Vector3.new(0.3, 0.3, 0.16), red, "ball", Enum.Material.Neon)
	F(l, 0.9, 0.55, Vector3.new(0.3, 0.3, 0.16), red, "ball", Enum.Material.Neon)
	F(l, -0.3, 1.0, Vector3.new(0.22, 0.22, 0.14), red, "ball", Enum.Material.Neon)
	F(l, 0.3, 1.0, Vector3.new(0.22, 0.22, 0.14), red, "ball", Enum.Material.Neon)
	F(l, -0.2, -0.55, Vector3.new(0.2, 0.7, 0.2), rgb(60, 55, 70), nil, nil, 0.06, rz(12))
	F(l, 0.2, -0.55, Vector3.new(0.2, 0.7, 0.2), rgb(60, 55, 70), nil, nil, 0.06, rz(-12))
	for _, s in { -1, 1 } do
		for k = 0, 3 do
			local y = 0.9 - k * 0.55
			add(l, P(Vector3.new(1.5, 0.14, 0.14), CFrame.new(s * 1.9, y, 0.1) * rz(s * (-25 + k * 18)), body))
			add(l, P(Vector3.new(0.14, 0.9, 0.14), CFrame.new(s * 2.5, y - 0.45, 0.1), body))
		end
	end
	return l
end

B.zombie = function()
	local l: { Part } = {}
	local skin, dark = rgb(120, 150, 100), rgb(35, 50, 30)
	add(l, shell(skin))
	-- exposed brain on top
	for _, p in { Vector3.new(-0.4, 1.7, -0.1), Vector3.new(0.35, 1.8, 0.2), Vector3.new(0, 1.95, -0.3) } do
		add(l, P(Vector3.new(0.7, 0.55, 0.7), CFrame.new(p), rgb(235, 140, 160), "ball"))
	end
	F(l, -0.5, 0.35, Vector3.new(0.6, 0.6, 0.2), rgb(245, 245, 235), "ball")
	F(l, -0.5, 0.35, Vector3.new(0.2, 0.2, 0.22), rgb(130, 20, 20), "ball", nil, 0.1)
	F(l, 0.5, 0.3, Vector3.new(0.5, 0.35, 0.2), dark, "ball")
	F(l, 0.5, 0.3, Vector3.new(0.14, 0.14, 0.2), rgb(255, 245, 160), "ball", Enum.Material.Neon, 0.06)
	F(l, 0, -0.15, Vector3.new(0.2, 0.34, 0.16), dark, "ball")
	F(l, 0, -0.85, Vector3.new(1.3, 0.3, 0.16), rgb(70, 20, 25))
	for i = 0, 3 do
		F(l, -0.5 + i * 0.33, -0.75, Vector3.new(0.18, 0.2, 0.18), rgb(225, 220, 180), nil, nil, 0.08)
	end
	-- stitches across the forehead and the cheek
	F(l, 0.2, 0.95, Vector3.new(0.95, 0.06, 0.12), dark, nil, nil, 0.03, rz(-8))
	for i = 0, 4 do
		F(l, -0.2 + i * 0.18, 0.95 - i * 0.025, Vector3.new(0.05, 0.28, 0.12), dark, nil, nil, 0.03)
	end
	F(l, 0.75, -0.2, Vector3.new(0.7, 0.06, 0.12), dark, nil, nil, 0.03, rz(40))
	return l
end

M.IDS = {
	"pumpkin",
	"ghost",
	"skeleton",
	"mummy",
	"vampire",
	"werewolf",
	"frankenstein",
	"witch",
	"plague",
	"reaper",
	"devil",
	"clown",
	"blackcat",
	"bat",
	"spider",
	"zombie",
}

function M.build(id: string): { Part }?
	local f = B[id]
	if not f then
		return nil
	end
	return f()
end

return M
