--!strict
-- Pumpkins, spooky trees, graves, webs and other props.

local K: any = require(script.Parent.Parent.LegoKit)

local KitBasics = require(script.Parent.KitBasics)

local HalloweenProps = {}

-- Pieces (cf = bottom centre, LookVector = the side people look at)
-- A jack-o'-lantern: pixel-rounded orange box, two ribs, stem, glowing face. s = width.
function HalloweenProps.jack(parent: Instance, cf: CFrame, s: number, glow: boolean?, name: string?): Model
	local m = KitBasics.model(parent, name or "Jack")
	local h = s * 0.82
	local body = cf * CFrame.new(0, h / 2, 0)
	K.RoundBox(m, body, Vector3.new(s, h, s), KitBasics.ORANGE, math.max(0.2, s * 0.08), "Pumpkin")
	for side = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Rib",
				Size = Vector3.new(s * 0.08, h * 0.92, s + 0.1),
				CFrame = body * CFrame.new(side * s * 0.22, 0, 0),
				Color = KitBasics.ORANGE_DARK,
				CastShadow = false,
			}
		)
		-- ribs on the other two faces too
		K.Deco(
			m,
			{
				Name = "Rib",
				Size = Vector3.new(s + 0.1, h * 0.92, s * 0.08),
				CFrame = body * CFrame.new(0, 0, side * s * 0.22) * CFrame.new(0, 0, if side < 0 then -0.02 else 0.02),
				Color = KitBasics.ORANGE_DARK,
				CastShadow = false,
			}
		)
	end
	K.Deco(
		m,
		{
			Name = "Leaf",
			Size = Vector3.new(s * 0.3, s * 0.05, s * 0.18),
			CFrame = body * CFrame.new(s * 0.14, h / 2 + s * 0.03, s * 0.06) * CFrame.Angles(0, 0.5, 0.2),
			Color = KitBasics.STEM,
			CastShadow = false,
		}
	)
	K.Deco(
		m,
		{
			Name = "Stem",
			Size = Vector3.new(s * 0.16, s * 0.24, s * 0.16),
			CFrame = body * CFrame.new(0, h / 2 + s * 0.1, 0) * CFrame.Angles(0, 0, 0.18),
			Color = KitBasics.STEM,
			CastShadow = false,
		}
	)
	-- face on the front (-Z of the frame = toward the viewer)
	local z = -s / 2 - 0.06
	local eye = Vector3.new(s * 0.2, s * 0.16, 0.2)
	for side = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Eye",
				Size = eye,
				CFrame = body * CFrame.new(side * s * 0.2, h * 0.14, z) * CFrame.Angles(0, 0, side * 0.4),
				Color = KitBasics.FACE,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	K.Deco(
		m,
		{
			Name = "Nose",
			Size = Vector3.new(s * 0.1, s * 0.1, 0.2),
			CFrame = body * CFrame.new(0, -h * 0.02, z) * CFrame.Angles(0, 0, math.rad(45)),
			Color = KitBasics.FACE,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	K.Deco(
		m,
		{
			Name = "Mouth",
			Size = Vector3.new(s * 0.56, s * 0.13, 0.2),
			CFrame = body * CFrame.new(0, -h * 0.22, z),
			Color = KitBasics.FACE,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	for side = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Tooth",
				Size = Vector3.new(s * 0.09, s * 0.07, 0.26),
				CFrame = body * CFrame.new(side * s * 0.11, -h * 0.19, z),
				Color = KitBasics.ORANGE,
				CastShadow = false,
			}
		)
	end
	if glow then
		local core = K.Deco(
			m,
			{
				Name = "Core",
				Size = Vector3.new(0.2, 0.2, 0.2),
				CFrame = body,
				Color = KitBasics.ORANGE,
				Transparency = 1,
				CastShadow = false,
			}
		)
		KitBasics.light(core, KitBasics.rgb(255, 160, 60), math.min(s * 3.2, 26), 1.2)
	end
	return m
end

-- A bare spooky tree (dark trunk, crooked branches)
function HalloweenProps.spookyTree(parent: Instance, at: Vector3, seed: number, scale: number): Model
	local m = KitBasics.model(parent, "SpookyTree")
	local rng = Random.new(seed)
	local h = 14 * scale
	local w = 2.4 * scale
	local base = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	K.Part(
		m,
		{
			Name = "Trunk",
			Size = Vector3.new(w, h, w),
			CFrame = base * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, rng:NextNumber(-0.06, 0.06)),
			Color = KitBasics.BARK,
		}
	)
	for i = 1, 2 do
		K.Deco(
			m,
			{
				Name = "Root",
				Size = Vector3.new(w * 0.7, w * 0.5, w * 1.6),
				CFrame = base * CFrame.Angles(0, i * 2.3, 0) * CFrame.new(0, w * 0.25, w * 0.9),
				Color = KitBasics.BARK2,
			}
		)
	end
	local treeColor = KitBasics.LED_COLORS[seed % #KitBasics.LED_COLORS + 1]
	for i = 1, 3 do
		KitBasics.led(m, base * CFrame.new(0, h * (0.12 + 0.17 * i), 0), Vector3.new(w + 0.2, 0.3, w + 0.2), treeColor)
	end
	for i = 1, 5 do
		local y = h * (0.45 + 0.11 * i)
		local yaw = i * 2.4 + rng:NextNumber(-0.4, 0.4)
		local len = (8 - i * 0.7) * scale
		local tilt = rng:NextNumber(0.55, 0.95)
		local b = base * CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, tilt)
		local branch = b * CFrame.new(0, len / 2, 0)
		K.Deco(
			m,
			{
				Name = "Branch",
				Size = Vector3.new(w * 0.45, len, w * 0.45),
				CFrame = branch,
				Color = if i % 2 == 0 then KitBasics.BARK2 else KitBasics.BARK,
			}
		)
		K.Deco(
			m,
			{
				Name = "Twig",
				Size = Vector3.new(w * 0.25, len * 0.45, w * 0.25),
				CFrame = b * CFrame.new(0, len * 0.85, 0) * CFrame.Angles(0, 0, -0.9) * CFrame.new(0, len * 0.2, 0),
				Color = KitBasics.BARK,
			}
		)
	end
	return m
end

-- A gravestone (rounded top, "RIP"), slightly crooked, with a dirt mound in front
function HalloweenProps.grave(parent: Instance, cf: CFrame, seed: number): Model
	local m = KitBasics.model(parent, "Grave")
	local rng = Random.new(seed)
	local tall = rng:NextNumber(4, 5.5)
	local slab = cf * CFrame.Angles(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.1, 0.1))
	local stone = K.Part(
		m,
		{
			Name = "Stone",
			Size = Vector3.new(4, tall, 1.2),
			CFrame = slab * CFrame.new(0, tall / 2, 0),
			Color = if seed % 2 == 0 then KitBasics.STONE else KitBasics.STONE2,
		}
	)
	K.Deco(
		m,
		{
			Name = "Cap",
			Size = Vector3.new(3, 1, 1.2),
			CFrame = slab * CFrame.new(0, tall + 0.4, 0),
			Color = stone.Color,
		}
	)
	local gc = KitBasics.LED_COLORS[seed % #KitBasics.LED_COLORS + 1]
	for side = -1, 1, 2 do
		KitBasics.led(m, slab * CFrame.new(side * 1.9, tall / 2, -0.62), Vector3.new(0.18, tall, 0.12), gc)
	end
	KitBasics.led(m, slab * CFrame.new(0, tall + 0.95, -0.62), Vector3.new(3, 0.18, 0.12), gc)
	K.Deco(
		m,
		{
			Name = "Mound",
			Size = Vector3.new(3.6, 0.6, 4),
			CFrame = cf * CFrame.new(0, 0.3, -2.8),
			Color = KitBasics.DIRT,
			CastShadow = false,
		}
	)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.LightInfluence = 0.6
	gui.MaxDistance = 140
	gui.Parent = stone
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 0.4)
	label.Position = UDim2.fromScale(0, 0.15)
	label.Font = K.Font
	label.TextScaled = true
	label.Text = "RIP"
	label.TextColor3 = KitBasics.rgb(70, 70, 80)
	label.Parent = gui
	return m
end

-- A cobweb in a corner: radial strands + two rings. cf = the corner, X = into the opening, -Y = down.
function HalloweenProps.cobweb(parent: Instance, cf: CFrame, size: number): Model
	local m = KitBasics.model(parent, "Cobweb")
	local props =
		{ Color = KitBasics.WEB, Transparency = 0.3, Material = Enum.Material.SmoothPlastic, CastShadow = false }
	for i = 0, 3 do
		local a = math.rad(i * 30)
		local dir = Vector3.new(math.cos(a), -math.sin(a), 0)
		local mid = dir * size / 2
		local strand = CFrame.lookAt(cf:PointToWorldSpace(mid), cf:PointToWorldSpace(mid + dir), cf.UpVector)
		local p = table.clone(props)
		p.Name = "Strand"
		p.Size = Vector3.new(0.15, 0.15, size)
		p.CFrame = strand
		K.Deco(m, p)
	end
	for _, r in ipairs({ 0.45, 0.8 }) do
		for i = 0, 2 do
			local a1, a2 = math.rad(i * 30), math.rad((i + 1) * 30)
			local p1 = Vector3.new(math.cos(a1), -math.sin(a1), 0) * size * r
			local p2 = Vector3.new(math.cos(a2), -math.sin(a2), 0) * size * r
			local w1, w2 = cf:PointToWorldSpace(p1), cf:PointToWorldSpace(p2)
			local p = table.clone(props)
			p.Name = "Ring"
			p.Size = Vector3.new(0.12, 0.12, (w2 - w1).Magnitude)
			p.CFrame = CFrame.lookAt((w1 + w2) / 2, w2, cf.UpVector)
			K.Deco(m, p)
		end
	end
	return m
end

-- A pile of candy corn (white / orange / yellow layered kernels)
function HalloweenProps.candyCorn(parent: Instance, at: Vector3, seed: number): Model
	local m = KitBasics.model(parent, "CandyCorn")
	local rng = Random.new(seed)
	for i = 1, 6 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = if i == 1 then 0 else rng:NextNumber(1.2, 2.4)
		local base = CFrame.new(at + Vector3.new(math.cos(a) * d, if i == 1 then 1.4 else 0, math.sin(a) * d))
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3))
		K.Deco(
			m,
			{
				Name = "Corn",
				Size = Vector3.new(1.6, 0.7, 1.4),
				CFrame = base * CFrame.new(0, 0.35, 0),
				Color = KitBasics.rgb(255, 230, 90),
			}
		)
		K.Deco(
			m,
			{
				Name = "Corn",
				Size = Vector3.new(1.2, 0.7, 1.1),
				CFrame = base * CFrame.new(0, 1.05, 0),
				Color = KitBasics.ORANGE,
			}
		)
		K.Deco(
			m,
			{
				Name = "Corn",
				Size = Vector3.new(0.7, 0.6, 0.7),
				CFrame = base * CFrame.new(0, 1.7, 0),
				Color = KitBasics.rgb(250, 250, 250),
			}
		)
	end
	return m
end

-- A scarecrow: post, crossbar, plaid shirt, straw head with a witch hat
function HalloweenProps.witchHat(parent: Instance, cf: CFrame, s: number): Model
	local m = KitBasics.model(parent, "WitchHat")
	K.Deco(
		m,
		{
			Name = "Brim",
			Size = Vector3.new(s * 1.6, s * 0.12, s * 1.6),
			CFrame = cf * CFrame.new(0, s * 0.06, 0),
			Color = KitBasics.rgb(52, 30, 74),
		}
	)
	K.Deco(
		m,
		{
			Name = "Cone",
			Size = Vector3.new(s * 0.9, s * 0.45, s * 0.9),
			CFrame = cf * CFrame.new(0, s * 0.34, 0),
			Color = KitBasics.rgb(64, 36, 92),
		}
	)
	K.Deco(
		m,
		{
			Name = "Band",
			Size = Vector3.new(s * 0.94, s * 0.12, s * 0.94),
			CFrame = cf * CFrame.new(0, s * 0.18, 0),
			Color = KitBasics.ORANGE,
		}
	)
	K.Deco(
		m,
		{
			Name = "Cone",
			Size = Vector3.new(s * 0.6, s * 0.45, s * 0.6),
			CFrame = cf * CFrame.new(0, s * 0.74, 0) * CFrame.Angles(0, 0, 0.12),
			Color = KitBasics.rgb(64, 36, 92),
		}
	)
	K.Deco(
		m,
		{
			Name = "Tip",
			Size = Vector3.new(s * 0.3, s * 0.4, s * 0.3),
			CFrame = cf * CFrame.new(s * 0.08, s * 1.1, 0) * CFrame.Angles(0, 0, 0.35),
			Color = KitBasics.rgb(64, 36, 92),
		}
	)
	return m
end

function HalloweenProps.scarecrow(parent: Instance, cf: CFrame): Model
	local m = KitBasics.model(parent, "Scarecrow")
	K.Part(
		m,
		{
			Name = "Post",
			Size = Vector3.new(1, 12, 1),
			CFrame = cf * CFrame.new(0, 6, 0),
			Color = KitBasics.rgb(120, 82, 48),
		}
	)
	K.Deco(
		m,
		{
			Name = "Bar",
			Size = Vector3.new(9, 0.8, 0.8),
			CFrame = cf * CFrame.new(0, 9, 0),
			Color = KitBasics.rgb(120, 82, 48),
		}
	)
	K.Deco(
		m,
		{
			Name = "Shirt",
			Size = Vector3.new(4.4, 4.4, 2),
			CFrame = cf * CFrame.new(0, 8, 0),
			Color = KitBasics.rgb(196, 54, 46),
		}
	)
	K.Deco(
		m,
		{
			Name = "Plaid",
			Size = Vector3.new(4.5, 0.5, 2.1),
			CFrame = cf * CFrame.new(0, 8.6, 0),
			Color = KitBasics.rgb(60, 40, 40),
		}
	)
	K.Deco(
		m,
		{
			Name = "Plaid",
			Size = Vector3.new(0.5, 4.5, 2.1),
			CFrame = cf * CFrame.new(0.8, 8, 0),
			Color = KitBasics.rgb(60, 40, 40),
		}
	)
	for side = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Straw",
				Size = Vector3.new(1.2, 1, 1),
				CFrame = cf * CFrame.new(side * 4.8, 9, 0) * CFrame.Angles(0, 0, side * 0.3),
				Color = KitBasics.STRAW,
			}
		)
	end
	K.RoundBox(m, cf * CFrame.new(0, 12, 0), Vector3.new(3, 3, 3), KitBasics.STRAW, 0.3, "Head")
	for side = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Eye",
				Size = Vector3.new(0.5, 0.5, 0.2),
				CFrame = cf * CFrame.new(side * 0.6, 12.3, -1.55),
				Color = KitBasics.BLACK,
				CastShadow = false,
			}
		)
	end
	K.Deco(
		m,
		{
			Name = "Mouth",
			Size = Vector3.new(1.4, 0.25, 0.2),
			CFrame = cf * CFrame.new(0, 11.4, -1.55),
			Color = KitBasics.BLACK,
			CastShadow = false,
		}
	)
	HalloweenProps.witchHat(m, cf * CFrame.new(0, 13.5, 0), 3)
	return m
end

-- A small DARK jack-o'-lantern to find (the hunt). Name "Hunt_<id>", attribute HuntId. Every part
-- carries DarkColor / LitColor (+ LitMaterial); EventController swaps them locally per player for the
-- pumpkins that player found today, and turns the "HuntGlow" light on. The server never changes it.
function HalloweenProps.huntPumpkin(parent: Instance, at: Vector3, id: string): Model
	local m = KitBasics.model(parent, "Hunt_" .. id)
	m:SetAttribute("HuntId", id)
	local s = 3
	local h = s * 0.85
	local cf = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, (#id * 1.7) % (math.pi * 2), 0)
	local function tag(p: BasePart, dark: Color3, lit: Color3, litMat: string?)
		p:SetAttribute("DarkColor", dark)
		p:SetAttribute("LitColor", lit)
		if litMat then
			p:SetAttribute("LitMaterial", litMat)
		end
		return p
	end
	local body = K.Deco(
		m,
		{
			Name = "Pumpkin",
			Size = Vector3.new(s, h, s * 0.9),
			CFrame = cf,
			Color = KitBasics.rgb(138, 64, 20),
			CastShadow = false,
		}
	)
	tag(body, KitBasics.rgb(138, 64, 20), KitBasics.rgb(255, 130, 30))
	tag(
		K.Deco(
			m,
			{
				Name = "Pumpkin",
				Size = Vector3.new(s * 0.9, h * 1.06, s),
				CFrame = cf,
				Color = KitBasics.rgb(124, 56, 18),
				CastShadow = false,
			}
		),
		KitBasics.rgb(124, 56, 18),
		KitBasics.rgb(240, 112, 24)
	)
	K.Deco(
		m,
		{
			Name = "Stem",
			Size = Vector3.new(0.4, 0.7, 0.4),
			CFrame = cf * CFrame.new(0, h / 2 + 0.3, 0),
			Color = KitBasics.STEM,
			CastShadow = false,
		}
	)
	-- the carved face on the front (local -Z): two diamond eyes + a smile of five blocks; dark until found, then glowing
	local front = -(s / 2) - 0.02
	local function face(name: string, size: Vector3, x: number, y: number, roll: number)
		local p = K.Deco(
			m,
			{
				Name = name,
				Size = size,
				CFrame = cf * CFrame.new(x * s / 3, y * s / 3, front) * CFrame.Angles(0, 0, roll),
				Color = KitBasics.rgb(22, 12, 8),
				CastShadow = false,
			}
		)
		return tag(p, KitBasics.rgb(22, 12, 8), KitBasics.rgb(255, 224, 70), "Neon")
	end
	face("Eye", Vector3.new(0.5, 0.5, 0.14), -0.62, 0.34, math.rad(45))
	face("Eye", Vector3.new(0.5, 0.5, 0.14), 0.62, 0.34, math.rad(45))
	for i = -2, 2 do
		local x = i * 0.42
		face("Mouth", Vector3.new(0.4, 0.26, 0.14), x, -0.2 - 0.32 * (1 - (x / 0.9) ^ 2), 0)
	end
	local light = Instance.new("PointLight")
	light.Name = "HuntGlow"
	light.Color = KitBasics.rgb(255, 170, 60)
	light.Range = 14
	light.Brightness = 1.6
	light.Enabled = false
	light.Parent = body
	m.PrimaryPart = body
	return m
end

return HalloweenProps
