--!strict
-- Builds one product from parts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any

local ProductStyles = require(script.Parent.ProductStyles)

local ProductBuilder = {}

function ProductBuilder.part(
	m: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	cf: CFrame,
	opts: { [string]: any }?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in opts or {} do
		(p :: any)[k] = v
	end
	p.Parent = m
	return p
end

-- an upright cylinder (Roblox cylinders run along X: turn it to stand on Y)
local UP = CFrame.Angles(0, 0, math.rad(90))
function ProductBuilder.cyl(
	m: Instance,
	name: string,
	d: number,
	h: number,
	color: Color3,
	at: Vector3,
	opts: { [string]: any }?
): Part
	local o = opts or {}
	o.Shape = Enum.PartType.Cylinder
	return ProductBuilder.part(m, name, Vector3.new(h, d, d), color, CFrame.new(at) * UP, o)
end

local function ball(
	m: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	at: Vector3,
	opts: { [string]: any }?
): Part
	local p = ProductBuilder.part(m, name, size, color, CFrame.new(at), opts)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

function ProductBuilder.text(
	parent: Instance,
	t: string,
	pos: UDim2,
	size: UDim2,
	color: Color3,
	font: Enum.Font?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.TextScaled = true
	l.Font = font or Enum.Font.FredokaOne
	l.TextColor3 = color
	l.Text = t
	l.Parent = parent
	return l
end

-- a printed package front: brand band at the top, a big picture, a small line at the bottom
local function label(
	p: BasePart,
	face: Enum.NormalId,
	bg: Color3?,
	brand: string?,
	fg: Color3?,
	icon: string?,
	sub: string?
)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 80
	g.LightInfluence = 1
	local root = Instance.new("Frame")
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = g
	local hasIcon = icon ~= nil
	if bg and brand then
		local band = Instance.new("Frame")
		band.BorderSizePixel = 0
		band.BackgroundColor3 = bg
		band.Size = UDim2.fromScale(1, if hasIcon then 0.26 else 0.42)
		band.Position = UDim2.fromScale(0, if hasIcon then 0.08 else 0.22)
		band.Parent = root
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.25, 0)
		corner.Parent = band
		local t = ProductBuilder.text(
			band,
			brand,
			UDim2.fromScale(0.05, 0.08),
			UDim2.fromScale(0.9, 0.84),
			fg or ProductStyles.C(30, 30, 34)
		)
		local st = Instance.new("UIStroke")
		st.Thickness = 1.5
		st.Color = ProductStyles.C(20, 20, 24)
		st.Transparency = 0.5
		st.Parent = t
	end
	if icon then
		ProductBuilder.text(
			root,
			icon,
			UDim2.fromScale(0.15, 0.36),
			UDim2.fromScale(0.7, if sub then 0.42 else 0.56),
			ProductStyles.WHITE
		)
	end
	if sub then
		ProductBuilder.text(
			root,
			sub,
			UDim2.fromScale(0.06, if hasIcon then 0.8 else 0.68),
			UDim2.fromScale(0.88, 0.13),
			fg or ProductStyles.WHITE,
			Enum.Font.GothamBold
		)
	end
	g.Parent = p
end

-- a flat invisible plate just in front of a round body, for printing a label on cans and bottles
local function plate(m: Instance, w: number, h: number, at: Vector3): Part
	return ProductBuilder.part(
		m,
		"LabelPlate",
		Vector3.new(w, h, 0.01),
		ProductStyles.WHITE,
		CFrame.new(at),
		{ Transparency = 1 }
	)
end

-- builds one product centred on the origin inside its Config size (W x H x D), front = -Z
function ProductBuilder.build(id: string): Model
	local prod = Config.Products[id]
	local st: any = ProductStyles.STYLES[id] or { kind = "box" }
	local col: Color3 = st.color or prod.color
	local acc: Color3 = st.accent or ProductStyles.WHITE
	local s: Vector3 = prod.size
	local W, H, D = s.X, s.Y, s.Z
	local m = Instance.new("Model")
	m.Name = id
	local bottom = -H / 2
	local k = st.kind
	local dark = col:Lerp(ProductStyles.C(0, 0, 0), 0.35)
	local metal = { Material = Enum.Material.Metal }

	if k == "box" then
		local b = ProductBuilder.part(m, "Body", Vector3.new(W, H * 0.985, D), col, CFrame.new(0, -H * 0.0075, 0))
		label(b, Enum.NormalId.Front, acc, st.label or prod.name, ProductStyles.WHITE, st.icon, st.sub)
		label(b, Enum.NormalId.Back, acc, st.label or prod.name, ProductStyles.WHITE, st.icon, st.sub)
		-- glued top flap seam and a side panel
		ProductBuilder.part(
			m,
			"Flap",
			Vector3.new(W * 1.002, H * 0.015, D * 1.002),
			dark,
			CFrame.new(0, H / 2 - H * 0.0075, 0)
		)
		local side = ProductBuilder.part(
			m,
			"Side",
			Vector3.new(0.01, H * 0.6, D * 0.8),
			ProductStyles.WHITE,
			CFrame.new(W / 2 + 0.005, 0, 0)
		)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Right
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 80
		ProductBuilder.text(
			g,
			"NUTRITION\n▬▬▬▬\n▬▬ ▬▬▬\n▬▬▬ ▬",
			UDim2.fromScale(0.05, 0.05),
			UDim2.fromScale(0.9, 0.9),
			ProductStyles.C(40, 40, 44),
			Enum.Font.GothamBold
		)
		g.Parent = side
		if st.window then -- a clear window showing what's inside
			ProductBuilder.part(
				m,
				"Window",
				Vector3.new(W * 0.5, H * 0.25, 0.01),
				ProductStyles.C(230, 190, 120),
				CFrame.new(0, -H * 0.05, -D / 2 - 0.006),
				{ Material = Enum.Material.Glass, Transparency = 0.2 }
			)
		end
	elseif k == "can" then
		local d = math.min(W, D) * 0.95
		local h = if st.flat then H * 0.62 else H
		local yb = bottom
		ProductBuilder.cyl(m, "Body", d, h * 0.84, col, Vector3.new(0, yb + h / 2, 0))
		ProductBuilder.cyl(m, "Paper", d * 1.012, h * 0.56, acc, Vector3.new(0, yb + h * 0.5, 0))
		ProductBuilder.cyl(
			m,
			"RimTop",
			d * 1.0,
			h * 0.06,
			ProductStyles.SILVER,
			Vector3.new(0, yb + h - h * 0.03, 0),
			metal
		)
		ProductBuilder.cyl(
			m,
			"Lid",
			d * 0.86,
			h * 0.02,
			ProductStyles.C(170, 172, 176),
			Vector3.new(0, yb + h - h * 0.005, 0),
			metal
		)
		ProductBuilder.cyl(
			m,
			"RimBottom",
			d * 0.96,
			h * 0.06,
			ProductStyles.SILVER,
			Vector3.new(0, yb + h * 0.03, 0),
			metal
		)
		ProductBuilder.part(
			m,
			"Tab",
			Vector3.new(d * 0.28, 0.015, d * 0.14),
			ProductStyles.C(180, 182, 186),
			CFrame.new(0, yb + h + 0.002, -d * 0.18),
			metal
		)
		label(
			plate(m, d * 0.8, h * 0.56, Vector3.new(0, yb + h * 0.5, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			col,
			st.label,
			ProductStyles.WHITE,
			if st.flat then nil else st.icon,
			st.sub
		)
	elseif k == "soda" then
		local d = math.min(W, D) * 0.95
		ProductBuilder.cyl(
			m,
			"Body",
			d,
			H * 0.86,
			col,
			Vector3.new(0, bottom + H * 0.47, 0),
			{ Material = Enum.Material.Metal, Reflectance = 0.05 }
		)
		ProductBuilder.cyl(m, "Wave", d * 1.01, H * 0.12, acc, Vector3.new(0, bottom + H * 0.42, 0))
		ProductBuilder.cyl(
			m,
			"Shoulder",
			d * 0.9,
			H * 0.06,
			ProductStyles.SILVER,
			Vector3.new(0, bottom + H * 0.93, 0),
			metal
		)
		ProductBuilder.cyl(
			m,
			"Rim",
			d * 0.82,
			H * 0.04,
			ProductStyles.SILVER,
			Vector3.new(0, bottom + H * 0.98, 0),
			metal
		)
		ProductBuilder.cyl(
			m,
			"Base",
			d * 0.85,
			H * 0.04,
			ProductStyles.SILVER,
			Vector3.new(0, bottom + H * 0.02, 0),
			metal
		)
		ProductBuilder.part(
			m,
			"Tab",
			Vector3.new(d * 0.3, 0.015, d * 0.16),
			ProductStyles.C(185, 187, 190),
			CFrame.new(0, bottom + H + 0.003, -d * 0.12),
			metal
		)
		label(
			plate(m, d * 0.85, H * 0.4, Vector3.new(0, bottom + H * 0.62, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			nil,
			nil,
			nil,
			nil,
			st.label
		)
	elseif k == "pack" then
		local d = math.min(W / 2, D / 2) * 0.95
		for ix = -1, 1, 2 do
			for iz = -1, 1, 2 do
				local x, z = ix * W / 4, iz * D / 4
				ProductBuilder.cyl(
					m,
					"Can",
					d,
					H * 0.93,
					col,
					Vector3.new(x, bottom + H * 0.465, z),
					{ Material = Enum.Material.Metal }
				)
				ProductBuilder.cyl(
					m,
					"Top",
					d * 0.88,
					H * 0.05,
					ProductStyles.SILVER,
					Vector3.new(x, bottom + H * 0.955, z),
					metal
				)
			end
		end
		-- cardboard sleeve with a finger hole on top
		local sleeve = ProductBuilder.part(
			m,
			"Sleeve",
			Vector3.new(W * 1.02, H * 0.5, D * 1.02),
			acc,
			CFrame.new(0, bottom + H * 0.42, 0),
			{ Material = Enum.Material.Cardboard }
		)
		label(sleeve, Enum.NormalId.Front, col, st.label, ProductStyles.WHITE, nil, st.sub)
		label(sleeve, Enum.NormalId.Back, col, st.label, ProductStyles.WHITE, nil, st.sub)
		ProductBuilder.part(
			m,
			"Grip",
			Vector3.new(W * 0.3, 0.02, D * 0.25),
			acc,
			CFrame.new(0, bottom + H * 0.99, 0),
			{ Material = Enum.Material.Cardboard }
		)
	elseif k == "bag" then
		-- a puffed foil bag: flat core + a pillow front and back, crimped zig-zag seals top and bottom
		ProductBuilder.part(
			m,
			"Core",
			Vector3.new(W * 0.96, H * 0.8, D * 0.45),
			col,
			CFrame.new(0, 0, 0),
			{ Material = Enum.Material.Foil }
		)
		ball(
			m,
			"Puff",
			Vector3.new(W * 0.95, H * 0.78, D * 0.95),
			col,
			Vector3.new(0, -H * 0.02, 0),
			{ Material = Enum.Material.Foil }
		)
		for _, y in { H / 2 - H * 0.06, -H / 2 + H * 0.06 } do
			ProductBuilder.part(
				m,
				"Seal",
				Vector3.new(W, H * 0.1, D * 0.12),
				col,
				CFrame.new(0, y, 0),
				{ Material = Enum.Material.Foil }
			)
			for i = 0, 7 do
				local x = -W / 2 + W * (i + 0.5) / 8
				ProductBuilder.part(
					m,
					"Crimp",
					Vector3.new(W / 12, W / 12, D * 0.13),
					acc,
					CFrame.new(x, y + (if y > 0 then H * 0.05 else -H * 0.05), 0) * CFrame.Angles(0, 0, math.rad(45))
				)
			end
		end
		local front = ProductBuilder.part(
			m,
			"Front",
			Vector3.new(W * 0.84, H * 0.66, 0.01),
			col,
			CFrame.new(0, -H * 0.02, -D * 0.48),
			{ Transparency = 1 }
		)
		label(front, Enum.NormalId.Front, acc, st.label, col, st.icon, st.sub)
	elseif k == "loaf" then
		ProductBuilder.part(
			m,
			"Loaf",
			Vector3.new(W * 0.92, H * 0.55, D * 0.92),
			col,
			CFrame.new(0, bottom + H * 0.28, 0),
			{ Material = Enum.Material.Sand }
		)
		ProductBuilder.part(
			m,
			"Crust",
			Vector3.new(W * 0.92, H * 0.6, D * 0.92),
			col:Lerp(ProductStyles.C(120, 70, 30), 0.35),
			CFrame.new(0, bottom + H * 0.52, 0),
			{ Shape = Enum.PartType.Cylinder, Material = Enum.Material.Sand }
		)
		for i = -2, 2 do -- score marks on the crust
			ProductBuilder.part(
				m,
				"Score",
				Vector3.new(0.04, 0.02, D * 0.5),
				col:Lerp(ProductStyles.WHITE, 0.4),
				CFrame.new(i * W * 0.15, bottom + H * 0.82, 0) * CFrame.Angles(0, math.rad(20), 0)
			)
		end
		-- the plastic bag around it, twisted shut at one end with a tag
		ProductBuilder.part(
			m,
			"Bag",
			Vector3.new(W, H, D),
			ProductStyles.WHITE,
			CFrame.new(0, 0, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.75 }
		)
		ProductBuilder.part(
			m,
			"Twist",
			Vector3.new(W * 0.06, H * 0.3, D * 0.3),
			ProductStyles.C(220, 40, 40),
			CFrame.new(W / 2 - W * 0.03, 0, 0)
		)
		local sleeve = ProductBuilder.part(
			m,
			"Sleeve",
			Vector3.new(W * 0.36, H * 0.62, 0.01),
			acc,
			CFrame.new(0, bottom + H * 0.42, -D / 2 - 0.006)
		)
		label(sleeve, Enum.NormalId.Front, ProductStyles.C(200, 40, 40), "BREAD", ProductStyles.WHITE, nil, st.label)
	elseif k == "fruit" then
		ProductBuilder.part(
			m,
			"Tray",
			Vector3.new(W, H * 0.12, D),
			ProductStyles.C(235, 235, 230),
			CFrame.new(0, bottom + H * 0.06, 0)
		)
		local r = math.min(W / 2, D) * 0.92
		for i = -1, 1, 2 do
			local at = Vector3.new(i * W / 4, bottom + H * 0.12 + r / 2, 0)
			ball(m, "Fruit", Vector3.new(r, r * (if st.tall then 1.25 else 1), r), col, at)
			ball(
				m,
				"Shine",
				Vector3.new(r * 0.25, r * 0.18, 0.04),
				col:Lerp(ProductStyles.WHITE, 0.6),
				at + Vector3.new(-r * 0.18, r * 0.2, -r * 0.47)
			)
			ProductBuilder.part(
				m,
				"Stem",
				Vector3.new(0.05, r * 0.25, 0.05),
				ProductStyles.C(90, 60, 30),
				CFrame.new(at + Vector3.new(0, r * (if st.tall then 0.68 else 0.55), 0))
			)
			ProductBuilder.part(
				m,
				"Leaf",
				Vector3.new(r * 0.28, 0.03, r * 0.13),
				ProductStyles.C(70, 150, 50),
				CFrame.new(at + Vector3.new(r * 0.13, r * (if st.tall then 0.72 else 0.6), 0))
					* CFrame.Angles(0, 0, math.rad(20))
			)
		end
		ProductBuilder.part(
			m,
			"Film",
			Vector3.new(W, H * 0.9, D),
			ProductStyles.WHITE,
			CFrame.new(0, bottom + H * 0.47, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.85 }
		)
		local tag = ProductBuilder.part(
			m,
			"Sticker",
			Vector3.new(W * 0.35, H * 0.18, 0.01),
			ProductStyles.C(250, 210, 60),
			CFrame.new(0, bottom + H * 0.25, -D / 2 - 0.006)
		)
		label(tag, Enum.NormalId.Front, nil, nil, nil, nil, "FRESH")
	elseif k == "carton" then
		local body =
			ProductBuilder.part(m, "Carton", Vector3.new(W, H * 0.76, D), col, CFrame.new(0, bottom + H * 0.38, 0))
		label(body, Enum.NormalId.Front, acc, st.label, ProductStyles.C(40, 40, 44), st.icon, st.sub)
		label(body, Enum.NormalId.Left, acc, st.label, ProductStyles.C(40, 40, 44))
		for i = -1, 1, 2 do
			ProductBuilder.part(
				m,
				"Roof",
				Vector3.new(W, H * 0.17, D / 2),
				col,
				CFrame.new(0, bottom + H * 0.845, i * D / 4) * CFrame.Angles(0, if i > 0 then math.rad(180) else 0, 0),
				{ Shape = Enum.PartType.Wedge }
			)
		end
		ProductBuilder.part(m, "Ridge", Vector3.new(W, H * 0.07, D * 0.08), col, CFrame.new(0, bottom + H * 0.96, 0))
		ProductBuilder.cyl(m, "Spout", D * 0.24, H * 0.06, acc, Vector3.new(0, bottom + H * 0.88, -D * 0.22))
	elseif k == "bottle" then
		local d = math.min(W, D) * 0.95
		ProductBuilder.cyl(
			m,
			"Water",
			d * 0.9,
			H * 0.6,
			col,
			Vector3.new(0, bottom + H * 0.33, 0),
			{ Transparency = 0.35 }
		)
		ProductBuilder.cyl(
			m,
			"Body",
			d,
			H * 0.66,
			col:Lerp(ProductStyles.WHITE, 0.4),
			Vector3.new(0, bottom + H * 0.33, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.45 }
		)
		for _, y in { 0.12, 0.2 } do -- ribs
			ProductBuilder.cyl(
				m,
				"Rib",
				d * 1.01,
				H * 0.015,
				col:Lerp(ProductStyles.WHITE, 0.6),
				Vector3.new(0, bottom + H * y, 0),
				{ Transparency = 0.3 }
			)
		end
		ProductBuilder.cyl(m, "Label", d * 1.02, H * 0.2, acc, Vector3.new(0, bottom + H * 0.4, 0))
		ball(
			m,
			"Shoulder",
			Vector3.new(d, H * 0.22, d),
			col:Lerp(ProductStyles.WHITE, 0.4),
			Vector3.new(0, bottom + H * 0.67, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.45 }
		)
		ProductBuilder.cyl(
			m,
			"Neck",
			d * 0.42,
			H * 0.12,
			col:Lerp(ProductStyles.WHITE, 0.4),
			Vector3.new(0, bottom + H * 0.83, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.4 }
		)
		ProductBuilder.cyl(m, "Ring", d * 0.5, H * 0.02, acc, Vector3.new(0, bottom + H * 0.88, 0))
		ProductBuilder.cyl(m, "Cap", d * 0.46, H * 0.1, acc, Vector3.new(0, bottom + H * 0.94, 0))
		label(
			plate(m, d * 0.85, H * 0.2, Vector3.new(0, bottom + H * 0.4, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			nil,
			nil,
			nil,
			nil,
			st.label
		)
	elseif k == "glassbottle" then
		local d = math.min(W, D) * 0.95
		ProductBuilder.cyl(
			m,
			"Body",
			d,
			H * 0.58,
			col,
			Vector3.new(0, bottom + H * 0.29, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.1 }
		)
		ProductBuilder.cyl(m, "Label", d * 1.02, H * 0.24, acc, Vector3.new(0, bottom + H * 0.3, 0))
		ball(
			m,
			"Shoulder",
			Vector3.new(d, H * 0.18, d),
			col,
			Vector3.new(0, bottom + H * 0.58, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.1 }
		)
		ProductBuilder.cyl(
			m,
			"Neck",
			d * 0.36,
			H * 0.3,
			col,
			Vector3.new(0, bottom + H * 0.78, 0),
			{ Material = Enum.Material.Glass, Transparency = 0.1 }
		)
		ProductBuilder.cyl(m, "NeckFoil", d * 0.38, H * 0.08, acc, Vector3.new(0, bottom + H * 0.88, 0))
		ProductBuilder.cyl(
			m,
			"Crown",
			d * 0.42,
			H * 0.05,
			ProductStyles.C(200, 40, 40),
			Vector3.new(0, bottom + H * 0.96, 0),
			metal
		)
		label(
			plate(m, d * 0.85, H * 0.24, Vector3.new(0, bottom + H * 0.3, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			nil,
			nil,
			nil,
			nil,
			st.label
		)
	elseif k == "carrier" then
		ProductBuilder.part(
			m,
			"Carrier",
			Vector3.new(W, H * 0.5, D),
			acc,
			CFrame.new(0, bottom + H * 0.25, 0),
			{ Material = Enum.Material.Cardboard }
		)
		ProductBuilder.part(
			m,
			"Handle",
			Vector3.new(W * 0.9, H * 0.35, 0.04),
			acc,
			CFrame.new(0, bottom + H * 0.62, 0),
			{ Material = Enum.Material.Cardboard }
		)
		ProductBuilder.part(
			m,
			"HandleHole",
			Vector3.new(W * 0.3, H * 0.08, 0.05),
			ProductStyles.C(60, 45, 30),
			CFrame.new(0, bottom + H * 0.72, 0)
		)
		for ix = -1, 1 do
			for iz = -1, 1, 2 do
				local x, z = ix * W / 3, iz * D / 4
				local nd = math.min(W / 3, D / 2) * 0.38
				ProductBuilder.cyl(
					m,
					"Neck",
					nd,
					H * 0.38,
					col,
					Vector3.new(x, bottom + H * 0.68, z),
					{ Material = Enum.Material.Glass, Transparency = 0.1 }
				)
				ProductBuilder.cyl(
					m,
					"Crown",
					nd * 1.15,
					H * 0.05,
					ProductStyles.C(200, 40, 40),
					Vector3.new(x, bottom + H * 0.89, z),
					metal
				)
			end
		end
		local side = ProductBuilder.part(
			m,
			"Side",
			Vector3.new(W, H * 0.4, 0.01),
			acc,
			CFrame.new(0, bottom + H * 0.25, -D / 2 - 0.006),
			{ Transparency = 1 }
		)
		label(side, Enum.NormalId.Front, col, st.label, ProductStyles.WHITE, nil, "6 BOTTLES")
	elseif k == "tub" then
		local d = math.min(W, D)
		ProductBuilder.cyl(m, "Tub", d * 0.88, H * 0.78, col, Vector3.new(0, bottom + H * 0.39, 0))
		ProductBuilder.cyl(m, "Lid", d, H * 0.14, acc, Vector3.new(0, bottom + H * 0.85, 0))
		ProductBuilder.cyl(
			m,
			"LidTop",
			d * 0.9,
			H * 0.04,
			acc:Lerp(ProductStyles.WHITE, 0.3),
			Vector3.new(0, bottom + H * 0.94, 0)
		)
		label(
			plate(m, d * 0.75, H * 0.62, Vector3.new(0, bottom + H * 0.4, -d * 0.44 - 0.02)),
			Enum.NormalId.Front,
			acc,
			st.label,
			ProductStyles.WHITE,
			st.icon,
			st.sub
		)
	elseif k == "flatbox" then
		local b = ProductBuilder.part(
			m,
			"Box",
			Vector3.new(W, H * 0.92, D),
			col,
			CFrame.new(0, -H * 0.04, 0),
			{ Material = Enum.Material.Cardboard }
		)
		ProductBuilder.part(m, "Lid", Vector3.new(W * 1.01, H * 0.1, D * 1.01), acc, CFrame.new(0, H / 2 - H * 0.05, 0))
		label(b, Enum.NormalId.Front, acc, st.label, col)
		local top = ProductBuilder.part(
			m,
			"TopPrint",
			Vector3.new(W * 0.8, 0.01, D * 0.8),
			col,
			CFrame.new(0, H / 2 + 0.006, 0),
			{ Transparency = 1 }
		)
		label(top, Enum.NormalId.Top, nil, nil, nil, st.icon)
	elseif k == "canister" then
		local d = math.min(W, D) * 0.95
		ProductBuilder.cyl(m, "Body", d, H * 0.66, col, Vector3.new(0, bottom + H * 0.35, 0), metal)
		ProductBuilder.cyl(
			m,
			"Foot",
			d * 0.95,
			H * 0.04,
			ProductStyles.C(40, 40, 44),
			Vector3.new(0, bottom + H * 0.02, 0)
		)
		ball(m, "Dome", Vector3.new(d, H * 0.3, d), col, Vector3.new(0, bottom + H * 0.68, 0), metal)
		ProductBuilder.cyl(m, "Valve", d * 0.3, H * 0.14, acc, Vector3.new(0, bottom + H * 0.86, 0), metal)
		ProductBuilder.cyl(
			m,
			"ValveCap",
			d * 0.34,
			H * 0.06,
			ProductStyles.C(30, 30, 34),
			Vector3.new(0, bottom + H * 0.95, 0)
		)
		label(
			plate(m, d * 0.8, H * 0.4, Vector3.new(0, bottom + H * 0.36, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			ProductStyles.C(250, 200, 30),
			st.label,
			ProductStyles.C(30, 30, 34),
			"🔥"
		)
	elseif k == "jug" then
		local body =
			ProductBuilder.part(m, "Jug", Vector3.new(W, H * 0.74, D), col, CFrame.new(0, bottom + H * 0.37, 0))
		label(body, Enum.NormalId.Front, acc, st.label, ProductStyles.C(30, 30, 34), nil, st.sub)
		ProductBuilder.part(
			m,
			"Level",
			Vector3.new(0.01, H * 0.6, D * 0.2),
			ProductStyles.C(200, 160, 40),
			CFrame.new(-W / 2 - 0.006, bottom + H * 0.37, 0),
			{ Transparency = 0.3 }
		) -- see-through level strip
		ProductBuilder.part(
			m,
			"Shoulder",
			Vector3.new(W * 0.9, H * 0.08, D * 0.9),
			col,
			CFrame.new(0, bottom + H * 0.78, 0)
		)
		-- loop handle at the back corner
		ProductBuilder.part(
			m,
			"HandleTop",
			Vector3.new(W * 0.35, H * 0.06, D * 0.3),
			col,
			CFrame.new(W * 0.25, bottom + H * 0.95, 0)
		)
		ProductBuilder.part(
			m,
			"HandlePost",
			Vector3.new(W * 0.08, H * 0.16, D * 0.3),
			col,
			CFrame.new(W * 0.4, bottom + H * 0.86, 0)
		)
		ProductBuilder.cyl(
			m,
			"Neck",
			math.min(W, D) * 0.32,
			H * 0.08,
			col,
			Vector3.new(-W * 0.22, bottom + H * 0.86, 0)
		)
		ProductBuilder.cyl(m, "Cap", math.min(W, D) * 0.38, H * 0.08, acc, Vector3.new(-W * 0.22, bottom + H * 0.94, 0))
	elseif k == "battery" then
		local body =
			ProductBuilder.part(m, "Battery", Vector3.new(W, H * 0.8, D), col, CFrame.new(0, bottom + H * 0.4, 0))
		label(body, Enum.NormalId.Front, acc, st.label, ProductStyles.C(30, 30, 34), "⚡", "CCA 650")
		ProductBuilder.part(
			m,
			"Cover",
			Vector3.new(W * 1.01, H * 0.06, D * 1.01),
			acc,
			CFrame.new(0, bottom + H * 0.82, 0)
		)
		for i, c in { ProductStyles.C(210, 40, 40), ProductStyles.C(60, 60, 64) } do
			local x = if i == 1 then -W * 0.32 else W * 0.32
			ProductBuilder.cyl(
				m,
				"Post",
				D * 0.16,
				H * 0.1,
				ProductStyles.C(190, 170, 120),
				Vector3.new(x, bottom + H * 0.9, 0),
				metal
			)
			ProductBuilder.cyl(m, "Cap", D * 0.22, H * 0.05, c, Vector3.new(x, bottom + H * 0.97, 0))
		end
		ProductBuilder.part(
			m,
			"Handle",
			Vector3.new(W * 0.4, H * 0.04, D * 0.1),
			ProductStyles.C(30, 30, 34),
			CFrame.new(0, bottom + H * 0.9, 0)
		)
	elseif k == "spray" then
		local body = ProductBuilder.part(
			m,
			"Bottle",
			Vector3.new(W * 0.9, H * 0.66, D * 0.9),
			col,
			CFrame.new(0, bottom + H * 0.33, 0),
			{ Transparency = 0.1 }
		)
		label(body, Enum.NormalId.Front, acc, st.label, ProductStyles.C(30, 30, 34), "✨")
		ProductBuilder.part(
			m,
			"Shoulder",
			Vector3.new(W * 0.7, H * 0.06, D * 0.7),
			col,
			CFrame.new(0, bottom + H * 0.69, 0)
		)
		ProductBuilder.cyl(
			m,
			"Neck",
			math.min(W, D) * 0.4,
			H * 0.08,
			ProductStyles.WHITE,
			Vector3.new(0, bottom + H * 0.75, 0)
		)
		ProductBuilder.part(
			m,
			"Head",
			Vector3.new(W * 0.42, H * 0.12, D * 0.95),
			ProductStyles.WHITE,
			CFrame.new(0, bottom + H * 0.86, -D * 0.05)
		)
		ProductBuilder.part(
			m,
			"Nozzle",
			Vector3.new(W * 0.2, H * 0.06, D * 0.12),
			ProductStyles.C(220, 60, 60),
			CFrame.new(0, bottom + H * 0.87, -D * 0.55)
		)
		ProductBuilder.part(
			m,
			"Trigger",
			Vector3.new(W * 0.12, H * 0.16, D * 0.1),
			ProductStyles.WHITE,
			CFrame.new(0, bottom + H * 0.74, -D * 0.38) * CFrame.Angles(math.rad(-15), 0, 0)
		)
	elseif k == "jar" then
		local d = math.min(W, D) * 0.95
		ProductBuilder.cyl(m, "Jar", d, H * 0.74, col, Vector3.new(0, bottom + H * 0.37, 0))
		ProductBuilder.cyl(m, "Label", d * 1.02, H * 0.36, acc, Vector3.new(0, bottom + H * 0.38, 0))
		for i = 0, 3 do -- ridged lid
			ProductBuilder.cyl(
				m,
				"Lid",
				d * (if i % 2 == 0 then 0.9 else 0.86),
				H * 0.05,
				acc,
				Vector3.new(0, bottom + H * (0.78 + i * 0.05), 0)
			)
		end
		label(
			plate(m, d * 0.85, H * 0.36, Vector3.new(0, bottom + H * 0.38, -d / 2 - 0.02)),
			Enum.NormalId.Front,
			nil,
			nil,
			nil,
			st.icon,
			st.label
		)
	elseif k == "tube" then
		local body = ProductBuilder.part(
			m,
			"Tube",
			Vector3.new(W * 0.9, H * 0.7, D * 0.7),
			col,
			CFrame.new(0, bottom + H * 0.5, 0)
		)
		label(body, Enum.NormalId.Front, acc, st.label, ProductStyles.C(200, 90, 130), "🧴")
		ProductBuilder.part(
			m,
			"Crimp",
			Vector3.new(W, H * 0.06, D * 0.12),
			col:Lerp(ProductStyles.WHITE, 0.3),
			CFrame.new(0, bottom + H * 0.88, 0)
		)
		ProductBuilder.part(
			m,
			"Taper",
			Vector3.new(W * 0.6, H * 0.08, D * 0.5),
			col,
			CFrame.new(0, bottom + H * 0.12, 0)
		)
		ProductBuilder.cyl(m, "Cap", math.min(W, D) * 0.6, H * 0.1, acc, Vector3.new(0, bottom + H * 0.05, 0))
	elseif k == "plush" then
		ball(
			m,
			"Body",
			Vector3.new(W * 0.75, H * 0.48, D * 0.75),
			col,
			Vector3.new(0, bottom + H * 0.26, 0),
			{ Material = Enum.Material.Fabric }
		)
		ball(
			m,
			"Head",
			Vector3.new(W * 0.9, H * 0.52, D * 0.85),
			col,
			Vector3.new(0, bottom + H * 0.66, 0),
			{ Material = Enum.Material.Fabric }
		)
		for i = -1, 1, 2 do
			ball(
				m,
				"Eye",
				Vector3.new(W * 0.24, H * 0.2, 0.06),
				acc,
				Vector3.new(i * W * 0.18, bottom + H * 0.68, -D * 0.4)
			)
			ball(
				m,
				"Glint",
				Vector3.new(W * 0.06, H * 0.05, 0.02),
				ProductStyles.WHITE,
				Vector3.new(i * W * 0.18 - W * 0.04, bottom + H * 0.72, -D * 0.43)
			)
			ball(
				m,
				"Arm",
				Vector3.new(W * 0.18, H * 0.28, D * 0.2),
				col,
				Vector3.new(i * W * 0.4, bottom + H * 0.3, 0),
				{ Material = Enum.Material.Fabric }
			)
			ball(
				m,
				"Foot",
				Vector3.new(W * 0.22, H * 0.1, D * 0.3),
				col:Lerp(ProductStyles.C(0, 0, 0), 0.15),
				Vector3.new(i * W * 0.18, bottom + H * 0.05, -D * 0.05),
				{ Material = Enum.Material.Fabric }
			)
			ProductBuilder.part(
				m,
				"Stalk",
				Vector3.new(0.04, H * 0.16, 0.04),
				col,
				CFrame.new(i * W * 0.17, bottom + H * 0.94, 0) * CFrame.Angles(0, 0, math.rad(-i * 20))
			)
			ball(
				m,
				"Antenna",
				Vector3.new(0.12, 0.12, 0.12),
				ProductStyles.C(250, 120, 200),
				Vector3.new(i * W * 0.21, bottom + H * 1.0, 0),
				{ Material = Enum.Material.Neon }
			)
		end
		ProductBuilder.part(
			m,
			"Smile",
			Vector3.new(W * 0.2, H * 0.03, 0.02),
			acc,
			CFrame.new(0, bottom + H * 0.56, -D * 0.42)
		)
		ProductBuilder.part(
			m,
			"Tag",
			Vector3.new(W * 0.14, H * 0.1, 0.02),
			ProductStyles.C(250, 250, 250),
			CFrame.new(W * 0.3, bottom + H * 0.2, -D * 0.33)
		)
	else
		ProductBuilder.part(m, "Body", s, col, CFrame.new())
	end
	local base = Instance.new("Part")
	base.Name = "Bounds"
	base.Size = s
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide = false
	base.CanQuery = false
	base.CanTouch = false
	base.Parent = m
	m.PrimaryPart = base
	return m
end

return ProductBuilder
