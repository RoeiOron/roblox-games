--!strict
-- Heroic warrior Titan statue: armoured colossus with crested helmet, shield, greatsword and cape.
-- Smooth primitives only. Build(model) keeps the model's Trigger / TitanSign / Pedestal and rebuilds
-- "Sculpt". Safe to re-run.
local Builder = {}

local CX = -1.1
local FLOOR = -16.3
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SKIN = rgb(226, 170, 112)
local SKIN_D = rgb(196, 138, 90)
local BRONZE = rgb(196, 140, 52)
local GOLD = rgb(255, 205, 50)
local STEEL = rgb(150, 160, 176)
local STEEL_D = rgb(96, 104, 120)
local LEATHER = rgb(84, 56, 40)
local DARK = rgb(52, 42, 46)
local CAPE = rgb(160, 30, 42)
local CREST = rgb(214, 40, 48)
local BEARD = rgb(92, 58, 34)
local METAL, FABRIC = Enum.Material.Metal, Enum.Material.Fabric

local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

function Builder.Build(model)
	local cf0 = model:GetPivot()
	for _, n in ipairs({ "Face", "ArmL", "ArmR", "LegL", "LegR", "Belly", "Body", "Head", "Plate", "Burger", "Sculpt" }) do
		local o = model:FindFirstChild(n)
		if o then
			o:Destroy()
		end
	end
	local sculpt = Instance.new("Model")
	sculpt.Name = "Sculpt"
	local count = 0
	local UP = 5 -- everything above h 9 is lifted: longer legs = heroic proportions
	local function at(x, h, z)
		return cf0 * CFrame.new(x, h + FLOOR + (h > 9 and UP or 0), z)
	end
	local function bl(name, size, x, h, z, color, mat) -- ellipsoid
		count += 1
		return part(sculpt, name, size, at(x, h, z), color, mat, Enum.PartType.Ball)
	end
	local function blk(name, size, x, h, z, color, mat, rot)
		count += 1
		return part(sculpt, name, size, at(x, h, z) * (rot or CFrame.new()), color, mat)
	end
	local function capsule(name, ax, ah, az, bx, bh, bz, r, color, mat)
		local A, B = at(ax, ah, az).Position, at(bx, bh, bz).Position
		part(
			sculpt,
			name,
			Vector3.new((B - A).Magnitude, r * 2, r * 2),
			CFrame.lookAt((A + B) / 2, B) * CFrame.Angles(0, math.pi / 2, 0),
			color,
			mat,
			Enum.PartType.Cylinder
		)
		part(sculpt, name .. "A", Vector3.new(r * 2, r * 2, r * 2), CFrame.new(A), color, mat, Enum.PartType.Ball)
		part(sculpt, name .. "B", Vector3.new(r * 2, r * 2, r * 2), CFrame.new(B), color, mat, Enum.PartType.Ball)
		count += 3
	end
	local function disc(name, height, dx, dz, x, h, z, color, mat) -- vertical axis
		count += 1
		return part(
			sculpt,
			name,
			Vector3.new(height, dx, dz),
			at(x, h, z) * CFrame.Angles(0, 0, math.pi / 2),
			color,
			mat,
			Enum.PartType.Cylinder
		)
	end
	local function discZ(name, thick, diam, x, h, z, color, mat) -- axis along Z (faces front)
		count += 1
		return part(
			sculpt,
			name,
			Vector3.new(thick, diam, diam),
			at(x, h, z) * CFrame.Angles(0, math.pi / 2, 0),
			color,
			mat,
			Enum.PartType.Cylinder
		)
	end
	local function hz(dx, h)
		return -6.3 * math.sqrt(math.max(0.02, 1 - (dx / 6.2) ^ 2 - ((h - 30.5) / 6.5) ^ 2))
	end

	-- cape (behind)
	for i = -4, 4 do
		local ang = -(0.09 + 0.012 * math.abs(i)) - (i % 2) * 0.03
		local top = at(CX + i * 2.4, 27, 6.4 + (math.abs(i) > 2 and -0.6 * (math.abs(i) - 2) or 0))
		count += 1
		part(
			sculpt,
			"Cape",
			Vector3.new(2.55, 29, 0.6),
			top * CFrame.Angles(ang, math.rad(-i * 3), 0) * CFrame.new(0, -14.5, 0),
			CAPE,
			FABRIC
		)
	end
	blk("CapeTrim", Vector3.new(19.6, 1.3, 1.6), CX, 27.2, 6.2, GOLD, METAL)

	-- legs: armoured boots, greaves, knee guards, leather thighs
	for _, sd in ipairs({ -1, 1 }) do
		local lx = CX + sd * 5
		blk("BootSole", Vector3.new(7.2, 1.0, 11.6), lx, 0.5, -2.2, DARK)
		bl("Boot", Vector3.new(7.4, 6.0, 10.4), lx, 3.4, -1.2, LEATHER)
		blk("Toe", Vector3.new(5.6, 2.6, 4.0), lx, 2.0, -6.0, LEATHER)
		blk("ToePlate", Vector3.new(5.0, 1.0, 3.4), lx, 3.5, -6.0, STEEL, METAL, CFrame.Angles(0.35, 0, 0))
		blk("BootTrim", Vector3.new(6.8, 0.7, 6.4), lx, 4.5, -0.5, GOLD, METAL)
		capsule("Greave", lx, 5, -0.6, lx, 9.6, -0.5, 3.2, STEEL, METAL)
		capsule("Greave2", lx, 9.6, -0.5, lx, 12, -0.7, 3.2, STEEL, METAL)
		bl("Knee", Vector3.new(5.6, 5.6, 5.2), lx, 10.4, -2.3, GOLD, METAL)
		capsule("Thigh", CX + sd * 4.8, 11.5, -0.4, CX + sd * 4.5, 14.2, -0.3, 4.1, LEATHER)
	end
	-- waist, belt, skirt
	bl("Pelvis", Vector3.new(16.6, 6.2, 11.4), CX, 14.6, -0.3, LEATHER)
	disc("Belt", 1.7, 16.9, 12.2, CX, 16.2, -0.4, DARK)
	bl("Buckle", Vector3.new(3.8, 3.6, 1.4), CX, 16.2, -6.3, GOLD, METAL)
	for i = -4, 4 do
		local th = i * 0.33
		local px, pz = CX + math.sin(th) * 7.6, -math.cos(th) * 5.7 - 0.3
		blk("Strap", Vector3.new(1.9, 5.4, 0.5), px, 12.9, pz, LEATHER, nil, CFrame.Angles(0, -th, 0))
		blk("StrapTip", Vector3.new(1.95, 0.55, 0.55), px, 10.3, pz, GOLD, METAL, CFrame.Angles(0, -th, 0))
	end
	-- torso: cuirass
	bl("Waist", Vector3.new(13.2, 7.4, 9.8), CX, 19.2, -0.4, LEATHER)
	for k = 0, 2 do
		blk("AbPlate", Vector3.new(9.4 - k * 0.5, 1.8, 1.2), CX, 17.8 + k * 2.2, -4.7 + k * 0.2, BRONZE, METAL)
	end
	bl("Chest", Vector3.new(18.4, 12.2, 12.6), CX, 23.4, -0.6, BRONZE, METAL)
	for _, sd in ipairs({ -1, 1 }) do
		bl("Pec", Vector3.new(8.6, 6.8, 5.6), CX + sd * 4.5, 24.2, -5.2, rgb(214, 158, 66), METAL)
	end
	bl("ChestGem", Vector3.new(2.6, 2.6, 1.4), CX, 24.0, -7.9, rgb(70, 180, 255), Enum.Material.Neon)
	for _, sd in ipairs({ -1, 1 }) do
		blk("ChestTrim", Vector3.new(5.6, 0.7, 0.8), CX + sd * 4.6, 21.0, -7.1, GOLD, METAL)
	end
	disc("Gorget", 2.4, 10.8, 9.2, CX, 28.4, -0.3, STEEL, METAL)
	capsule("Neck", CX, 28, 0, CX, 30, -0.2, 2.9, SKIN)
	-- pauldrons
	for _, sd in ipairs({ -1, 1 }) do
		bl("Pauldron", Vector3.new(9.2, 6.8, 9.2), CX + sd * 10.9, 26.2, -0.4, GOLD, METAL)
		disc("PauldronRim", 1.0, 9.6, 9.4, CX + sd * 11, 24.1, -0.4, STEEL, METAL)
		bl("Spike", Vector3.new(2.2, 4.2, 2.2), CX + sd * 11.2, 30.1, -0.4, STEEL, METAL)
	end
	-- left arm + shield
	capsule("UpperL", CX - 11, 23.4, -0.4, CX - 14, 19, -1.6, 3.2, SKIN)
	capsule("ForeL", CX - 14, 19, -1.6, CX - 12.6, 19.6, -6, 2.7, SKIN)
	capsule("BracerL", CX - 13.9, 19.1, -2.6, CX - 12.8, 19.5, -5.4, 3.05, STEEL, METAL)
	bl("HandL", Vector3.new(4.4, 4.4, 4.4), CX - 12.4, 19.7, -6.8, SKIN)
	local sx, sh = CX - 12.6, 20.4
	discZ("ShieldRim", 1.9, 15.6, sx, sh, -9.0, GOLD, METAL)
	discZ("Shield", 1.6, 14.2, sx, sh, -9.7, STEEL_D, METAL)
	blk("ShieldV", Vector3.new(1.4, 12.6, 0.5), sx, sh, -10.6, CREST, nil)
	blk("ShieldH", Vector3.new(12.6, 1.4, 0.5), sx, sh, -10.65, CREST, nil)
	bl("ShieldBoss", Vector3.new(5, 5, 2.8), sx, sh, -11, GOLD, METAL)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		bl("Rivet", Vector3.new(1.0, 1.0, 0.8), sx + math.cos(a) * 6.1, sh + math.sin(a) * 6.1, -10.55, GOLD, METAL)
	end
	-- right arm + greatsword
	capsule("UpperR", CX + 11, 23.4, -0.4, CX + 14, 19.4, -2.2, 3.2, SKIN)
	capsule("ForeR", CX + 14, 19.4, -2.2, CX + 13.6, 20.8, -6, 2.7, SKIN)
	capsule("BracerR", CX + 14, 19.5, -2.8, CX + 13.7, 20.5, -5.4, 3.05, STEEL, METAL)
	bl("HandR", Vector3.new(4.6, 4.6, 4.6), CX + 13.6, 21, -6.7, SKIN)
	local wx, wz = CX + 13.6, -6.7
	blk("Grip", Vector3.new(1.4, 6, 1.4), wx, 21, wz, LEATHER)
	bl("Pommel", Vector3.new(2.6, 2.6, 2.6), wx, 17.6, wz, GOLD, METAL)
	blk("Guard", Vector3.new(10, 1.3, 2), wx, 24.4, wz, GOLD, METAL)
	bl("GuardL", Vector3.new(2, 2, 2.4), wx - 5, 24.4, wz, GOLD, METAL)
	bl("GuardR", Vector3.new(2, 2, 2.4), wx + 5, 24.4, wz, GOLD, METAL)
	blk("Blade", Vector3.new(1.6, 22, 4.4), wx, 36, wz, STEEL, METAL)
	blk("Fuller", Vector3.new(1.75, 20, 1.3), wx, 35.5, wz, STEEL_D, METAL)
	blk("BladeTip", Vector3.new(1.6, 3.2, 3.2), wx, 47.2, wz, STEEL, METAL, CFrame.Angles(math.pi / 4, 0, 0))
	bl("SwordGem", Vector3.new(1.8, 1.8, 2.6), wx, 24.4, wz, rgb(70, 180, 255), Enum.Material.Neon)
	-- muscle + hand detail
	for _, sd in ipairs({ -1, 1 }) do
		bl("Bicep", Vector3.new(5.0, 5.8, 5.0), CX + sd * 12.9, 22.2, -1.4, SKIN)
		bl("Tricep", Vector3.new(4.6, 5.0, 4.4), CX + sd * 13.0, 21.8, 1.2, SKIN_D)
		bl("Calf", Vector3.new(5.0, 5.0, 4.4), CX + sd * 5, 8.2, 1.4, STEEL_D, METAL)
		blk(
			"KneeSpike",
			Vector3.new(1.2, 1.2, 2.6),
			CX + sd * 5,
			10.6,
			-5.4,
			STEEL,
			METAL,
			CFrame.Angles(math.pi / 4, 0, 0)
		)
		bl("ClaspBall", Vector3.new(2.2, 2.2, 1.6), CX + sd * 7.0, 28.2, -5.4, GOLD, METAL)
	end
	for i = -1.5, 1.5 do
		bl("FingerR", Vector3.new(1.1, 1.1, 1.5), CX + 13.6 + i * 1.05, 22.3, -8.8, SKIN)
		bl("FingerL", Vector3.new(1.1, 1.1, 1.5), CX - 12.4 + i * 1.05, 21.2, -8.6, SKIN)
	end
	bl("ThumbR", Vector3.new(1.3, 1.3, 2.0), CX + 15.6, 21.4, -7.2, SKIN)
	for i = -2, 2 do
		bl("Scale", Vector3.new(2.6, 2.6, 0.7), CX + i * 2.9, 14.2 + (i % 2) * 0.01, -6.0, GOLD, METAL) -- belt studs
	end
	local headStart = #sculpt:GetChildren()
	-- head: face, beard, helmet, crest
	bl("Head", Vector3.new(12.4, 13, 12.6), CX, 30.5, 0, SKIN)
	bl("Jaw", Vector3.new(10.6, 5.4, 10), CX, 27.4, -0.9, SKIN)
	bl("Beard", Vector3.new(9.8, 5.2, 6.4), CX, 25.8, -3.4, BEARD)
	bl("Moustache", Vector3.new(7.6, 1.3, 1.6), CX, 27.7, hz(0, 27.7) - 0.3, rgb(70, 42, 24))
	bl("Nose", Vector3.new(2.0, 3.2, 2.6), CX, 29.0, hz(0, 29.0) - 0.6, SKIN_D)
	for _, sd in ipairs({ -1, 1 }) do
		bl(
			"Eye",
			Vector3.new(2.7, 0.9, 0.9),
			CX + sd * 2.5,
			30.6,
			hz(2.5, 30.6) - 0.15,
			rgb(255, 236, 170),
			Enum.Material.Neon
		)
		blk(
			"Brow",
			Vector3.new(3.8, 1.1, 1.2),
			CX + sd * 2.6,
			31.7,
			hz(2.6, 31.7) + 0.1,
			SKIN_D,
			nil,
			CFrame.Angles(0, 0, sd * 0.22)
		)
		bl("CheekGuard", Vector3.new(2.4, 6.4, 5.8), CX + sd * 6.3, 29.6, -1.0, STEEL, METAL)
	end
	bl("Helmet", Vector3.new(14, 10.6, 14), CX, 34.2, 0.4, STEEL, METAL)
	disc("HelmBand", 1.4, 13.8, 14.2, CX, 32.9, 0.4, GOLD, METAL)
	blk("NasalGuard", Vector3.new(0.9, 3.2, 0.8), CX, 31.0, hz(0, 30.6) - 1.0, GOLD, METAL)
	bl("HelmGem", Vector3.new(1.9, 1.9, 1.3), CX, 33.0, -7.2, rgb(230, 40, 60), Enum.Material.Neon)
	blk("CrestBase", Vector3.new(1.4, 1.2, 13), CX, 39.0, 0.8, GOLD, METAL)
	for i = 0, 10 do
		local t = i / 10
		bl(
			"Crest",
			Vector3.new(2.2, 3.4 + math.sin(t * math.pi) * 2.6, 3.6),
			CX,
			40.2 + math.sin(t * math.pi) * 1.5 - t * 3.6,
			-5.2 + t * 13.2,
			CREST
		)
	end

	do -- shrink the whole head group to 84% around the head centre (heroic proportions)
		local HS = 0.84
		local P = at(CX, 30.5, 0).Position
		for i, d in ipairs(sculpt:GetChildren()) do
			if i > headStart and d:IsA("BasePart") then
				local c = d.CFrame
				d.Size = d.Size * HS
				d.CFrame = CFrame.new(P + (c.Position - P) * HS) * (c - c.Position)
			end
		end
	end
	-- invisible colliders
	for _, c in ipairs({
		{ "ColLegL", Vector3.new(7, 16, 8), CX - 5, 8, -0.6 },
		{ "ColLegR", Vector3.new(7, 16, 8), CX + 5, 8, -0.6 },
		{ "ColTorso", Vector3.new(17, 16, 12), CX, 21, -0.8 },
		{ "ColHead", Vector3.new(12, 13, 12), CX, 31, 0 },
	}) do
		local p = part(sculpt, c[1], c[2], at(c[3], c[4], c[5]), SKIN)
		p.Transparency = 1
		p.CanCollide = true
	end

	sculpt.Parent = model
	local sign = model:FindFirstChild("TitanSign")
	if sign and not sign:GetAttribute("Raised3") then
		sign.CFrame = sign.CFrame + Vector3.new(0, 5, 0)
		sign:SetAttribute("Raised3", true)
	end
	local ped = model:FindFirstChild("Pedestal")
	if ped then
		local pc, ps = ped.CFrame, ped.Size
		local trim = model:FindFirstChild("PedestalTrim")
		if trim then
			trim:Destroy()
		end
		trim = Instance.new("Model")
		trim.Name = "PedestalTrim"
		for _, s in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } }) do
			local sz = if s[1] == 0 then Vector3.new(ps.X + 0.8, 0.6, 0.6) else Vector3.new(0.6, 0.6, ps.Z + 0.8)
			part(trim, "Trim", sz, pc * CFrame.new(s[1] * ps.X / 2, ps.Y / 2 - 0.3, s[2] * ps.Z / 2), GOLD, METAL)
		end
		trim.Parent = model
	end
	return count
end

return Builder
