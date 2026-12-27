--!strict
-- How a thief looks on each kind of tree.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local B = Config.Bully

local ThiefState = require(script.Parent.ThiefState)
type Trunk = { c: Vector3, r: number, base: number }
type Climb = { trunk: Trunk, a: number, y: number, R: number, bottom: number }
type Bully = ThiefState.Bully

local ThiefLook = {}

-- the look (by tree): body colour, headband / Santa hat, basket / sack, angry face, name + HP + count
local function corner(p: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = p
end
local function prop(
	m: Model,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	material: Enum.Material,
	to: BasePart,
	cf: CFrame
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = material
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = to.CFrame * cf
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = p
	w.Parent = p
	p.Parent = m
	return p
end
function ThiefLook.updateTag(b: Bully)
	local head = b.model:FindFirstChild("Head")
	local g = head and head:FindFirstChild("BossTag")
	local bl = g and g:FindFirstChild("Basket") :: TextLabel?
	if bl then
		bl.Text = b.mode == "Troll" and ""
			or string.format("%s %d/%d", B.Christmas and "🎁" or "🧺", #b.stolen, b.cap)
	end
end
function ThiefLook.dress(b: Bully)
	local m = b.model
	local tier = b.tier
	local s = b.scale
	local X = B.Christmas and B.Xmas
	local body = B.Colors[tier] or B.Colors[1]
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			local c = body
			if X then
				-- elf: skin head + hands, green coat (a bit darker each tree), red legs
				local n = p.Name
				if n == "Head" or n:find("Hand") then
					c = X.Skin
				elseif n:find("Leg") or n:find("Foot") then
					c = X.Legs
				else
					c = X.Coat:Lerp(Color3.new(0, 0, 0), (tier - 1) * 0.035)
				end
			end
			p.Color = c
			p:SetAttribute("BaseColor", c) -- (bruises fade back to this colour)
		end
	end
	local head = m:FindFirstChild("Head") :: BasePart?
	local torso = m:FindFirstChild("UpperTorso") :: BasePart?
	if not (head and torso) then
		return
	end
	if ThiefState.Brain and ThiefState.Brain.MakeFace then
		pcall(ThiefState.Brain.MakeFace, m)
	end
	ThiefState.face(m, "Angry")
	local back = CFrame.new(0, -0.15 * s, torso.Size.Z / 2 + 0.75 * s)
	if X then
		-- a Santa hat (white brim, red cone in 3 steps that flops back, white pompom)
		local hs = head.Size
		local w = hs.X * 1.12
		prop(
			m,
			"HatBrim",
			Enum.PartType.Cylinder,
			Vector3.new(hs.Y * 0.22, w, w),
			Color3.fromRGB(245, 245, 245),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, hs.Y * 0.34, 0) * CFrame.Angles(0, 0, math.pi / 2)
		)
		local y, z, d = hs.Y * 0.55, 0, w * 0.92
		for i = 1, 3 do
			prop(
				m,
				"Hat" .. i,
				Enum.PartType.Cylinder,
				Vector3.new(hs.Y * 0.3, d, d),
				X.Hat,
				Enum.Material.Fabric,
				head,
				CFrame.new(0, y, z) * CFrame.Angles(-0.35 * i, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
			)
			y += hs.Y * 0.2
			z += hs.Z * 0.12 * i
			d *= 0.68
		end
		prop(
			m,
			"HatPom",
			Enum.PartType.Ball,
			Vector3.new(hs.X * 0.32, hs.X * 0.32, hs.X * 0.32),
			Color3.fromRGB(255, 255, 255),
			Enum.Material.Fabric,
			head,
			CFrame.new(0, y - hs.Y * 0.05, z + hs.Z * 0.15)
		)
		-- a big sack on his back (tied at the top)
		local sack = prop(
			m,
			"Sack",
			Enum.PartType.Ball,
			Vector3.new(1.9 * s, 1.9 * s, 1.9 * s),
			X.Sack,
			Enum.Material.Fabric,
			torso,
			back
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(0.85, 1.05, 0.8)
		mesh.Parent = sack
		prop(
			m,
			"SackTie",
			Enum.PartType.Cylinder,
			Vector3.new(0.35 * s, 0.6 * s, 0.6 * s),
			X.Tie,
			Enum.Material.Fabric,
			torso,
			back * CFrame.new(0, 1.05 * s, 0) * CFrame.Angles(0, 0, math.pi / 2)
		)
		-- a black belt with a gold buckle
		prop(
			m,
			"Belt",
			Enum.PartType.Block,
			Vector3.new(torso.Size.X * 1.04, 0.22 * s, torso.Size.Z * 1.06),
			Color3.fromRGB(30, 30, 30),
			Enum.Material.SmoothPlastic,
			torso,
			CFrame.new(0, -torso.Size.Y * 0.38, 0)
		)
		prop(
			m,
			"Buckle",
			Enum.PartType.Block,
			Vector3.new(0.4 * s, 0.3 * s, 0.08),
			Color3.fromRGB(255, 205, 60),
			Enum.Material.Metal,
			torso,
			CFrame.new(0, -torso.Size.Y * 0.38, -torso.Size.Z * 0.54)
		)
	else
		prop(
			m,
			"Headband",
			Enum.PartType.Cylinder,
			Vector3.new(head.Size.Y * 0.24, head.Size.X * 1.08, head.Size.X * 1.08),
			B.Bands[tier] or B.Bands[1],
			Enum.Material.SmoothPlastic,
			head,
			CFrame.new(0, head.Size.Y * 0.2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		)
		-- the basket on his back
		prop(
			m,
			"Basket",
			Enum.PartType.Cylinder,
			Vector3.new(1.1 * s, 1.5 * s, 1.5 * s),
			Color3.fromRGB(170, 118, 62),
			Enum.Material.WoodPlanks,
			torso,
			back * CFrame.Angles(0, 0, math.pi / 2)
		)
		prop(
			m,
			"BasketRim",
			Enum.PartType.Cylinder,
			Vector3.new(0.18 * s, 1.62 * s, 1.62 * s),
			Color3.fromRGB(120, 80, 40),
			Enum.Material.Wood,
			torso,
			CFrame.new(0, 0.42 * s, torso.Size.Z / 2 + 0.75 * s) * CFrame.Angles(0, 0, math.pi / 2)
		)
	end
	-- name + health bar + basket count
	local g = Instance.new("BillboardGui")
	g.Name = "BossTag"
	g.Adornee = head
	g.Size = UDim2.fromOffset(220, 70)
	g.StudsOffset = Vector3.new(0, 2.2 + s, 0)
	g.MaxDistance = 160
	g.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, 0, 26)
	l.FontFace = Config.FONT
	l.TextSize = 24
	l.TextColor3 = B.Bands[tier] or Color3.fromRGB(255, 85, 70)
	l.TextStrokeTransparency = 0.1
	l.Text = b.name
	l.Parent = g
	local bar = Instance.new("Frame")
	bar.Name = "Bar"
	bar.Position = UDim2.fromOffset(35, 29)
	bar.Size = UDim2.fromOffset(150, 13)
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	bar.BorderSizePixel = 0
	bar.Parent = g
	corner(bar)
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(15, 15, 22)
	st.Thickness = 2
	st.Parent = bar
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(255, 70, 60)
	fill.BorderSizePixel = 0
	fill.Parent = bar
	corner(fill)
	local bl = Instance.new("TextLabel")
	bl.Name = "Basket"
	bl.BackgroundTransparency = 1
	bl.Position = UDim2.fromOffset(0, 44)
	bl.Size = UDim2.new(1, 0, 0, 22)
	bl.FontFace = Config.FONT
	bl.TextSize = 20
	bl.TextColor3 = Color3.fromRGB(255, 230, 140)
	bl.TextStrokeTransparency = 0.2
	bl.Text = ""
	bl.Parent = g
	g.Parent = head
	local function upd()
		local hp = m:GetAttribute("Health") or b.maxHp
		fill.Size = UDim2.fromScale(math.clamp(hp / b.maxHp, 0, 1), 1)
	end
	m:GetAttributeChangedSignal("Health"):Connect(upd)
	upd()
	ThiefLook.updateTag(b)
end

return ThiefLook
