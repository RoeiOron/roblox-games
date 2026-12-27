--!strict
--[[
	BuildShopkeepers (EDIT-TIME TOOL, not used by the running game)
	Replaces every stall's "Shopkeeper" with a real Roblox avatar NPC (R15 rig) with
	its own outfit, a LEGO-style hat built from parts, and a pose; and restyles the
	stall titles (big outlined text that stays the SAME SIZE on screen at any distance).

	Run from the Studio command bar:
		require(script.Parent.BuildShopkeepers).Run()
	Then save the place. Safe to run again (it rebuilds).

	Why the title stays the same size: a BillboardGui sized in OFFSET (pixels) is drawn
	at a fixed pixel size no matter how far the camera is; Scale-sized ones shrink.
]]

local Players = game:GetService("Players")

local Build = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- Look of each stall's NPC + title. Key = stall model name.
local STYLES = {
	Stall_Trees = {
		Title = "Tree Shop",
		TitleTop = rgb(170, 255, 140),
		TitleBottom = rgb(40, 200, 80),
		Skin = rgb(255, 224, 189),
		Shirt = rgb(35, 40, 58),
		Sleeves = rgb(255, 224, 189),
		Pants = rgb(45, 45, 50),
		Shoes = rgb(30, 30, 30),
		Hat = "Safari",
		Pose = "Idle",
	},
	Stall_Sell = {
		Title = "Sell Fruit",
		TitleTop = rgb(255, 245, 140),
		TitleBottom = rgb(255, 180, 20),
		Skin = rgb(204, 142, 105),
		Shirt = rgb(40, 140, 70),
		Sleeves = rgb(245, 245, 245),
		Pants = rgb(110, 75, 50),
		Shoes = rgb(40, 30, 25),
		Hat = "TopHat",
		Pose = "Counter",
	},
	Stall_Gear = {
		Title = "Trails",
		TitleTop = rgb(255, 225, 90),
		TitleBottom = rgb(255, 140, 20),
		Skin = rgb(250, 236, 214),
		Shirt = rgb(245, 180, 40),
		Sleeves = rgb(45, 115, 225),
		Pants = rgb(245, 180, 40),
		Shoes = rgb(70, 40, 25),
		Hat = "Explorer",
		Pose = "Crossed",
	},
	Stall_Eggs = {
		Title = "Eggs",
		TitleTop = rgb(255, 255, 255),
		TitleBottom = rgb(120, 210, 255),
		Skin = rgb(234, 184, 146),
		Shirt = rgb(205, 55, 55),
		Sleeves = rgb(205, 55, 55),
		Pants = rgb(55, 95, 175),
		Shoes = rgb(60, 40, 30),
		Hat = "Straw",
		Pose = "Wave",
	},
	Stall_Boosts = {
		Title = "Boosts",
		TitleTop = rgb(240, 170, 255),
		TitleBottom = rgb(160, 70, 255),
		Skin = rgb(255, 224, 189),
		Shirt = rgb(110, 60, 175),
		Sleeves = rgb(110, 60, 175),
		Pants = rgb(90, 45, 150),
		Shoes = rgb(40, 25, 60),
		Hat = "Wizard",
		Pose = "Counter",
	},
	Stall_Replant = {
		Title = "Replant",
		TitleTop = rgb(190, 255, 160),
		TitleBottom = rgb(60, 170, 60),
		Skin = rgb(160, 110, 80),
		Shirt = rgb(70, 170, 85),
		Sleeves = rgb(160, 110, 80),
		Pants = rgb(190, 170, 120),
		Shoes = rgb(70, 50, 30),
		Hat = "Cap",
		Pose = "Idle",
	},
}

local NPC_SCALE = 1.4 -- bigger than a player so they read well behind the counter

-- Hats (built from parts, LEGO style). h = head width. Returns parts to weld.
local function part(props): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		p[k] = v
	end
	return p
end

-- flat disc (Cylinder's axis is X, so turn it upright)
local function disc(top: CFrame, y: number, dia: number, thick: number, color: Color3, material: Enum.Material?): Part
	return part({
		Name = "HatPart",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thick, dia, dia),
		CFrame = top * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = material or Enum.Material.SmoothPlastic,
	})
end

-- flattened dome (a Ball can't be squashed, a Sphere SpecialMesh can)
local function dome(top: CFrame, y: number, dia: number, squash: number, color: Color3): Part
	local p = part({ Name = "HatPart", Size = Vector3.one * dia, CFrame = top * CFrame.new(0, y, 0), Color = color })
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, squash, 1)
	mesh.Parent = p
	return p
end

-- `top` = the very top of the head, `h` = head width. Brims sit ~0.2h below the top
-- (forehead), so the face/eyes stay visible.
local HATS = {}

function HATS.Safari(top: CFrame, h: number)
	local c, band = rgb(125, 135, 75), rgb(70, 45, 25)
	return {
		disc(top, -0.1 * h, 1.85 * h, 0.08 * h, c),
		disc(top, 0.12 * h, 1.12 * h, 0.42 * h, c),
		disc(top, 0.0, 1.15 * h, 0.12 * h, band),
		disc(top, 0.035 * h, 1.16 * h, 0.03 * h, rgb(230, 110, 40)),
	}
end

function HATS.TopHat(top: CFrame, h: number)
	return {
		disc(top, -0.08 * h, 1.5 * h, 0.08 * h, rgb(25, 25, 30)),
		disc(top, 0.42 * h, 0.85 * h, 0.95 * h, rgb(25, 25, 30)),
		disc(top, 0.05 * h, 0.87 * h, 0.16 * h, rgb(255, 200, 40), Enum.Material.Neon),
	}
end

function HATS.Straw(top: CFrame, h: number)
	local straw = rgb(235, 200, 110)
	return {
		disc(top, -0.1 * h, 2.1 * h, 0.08 * h, straw, Enum.Material.Fabric),
		disc(top, 0.12 * h, 1.05 * h, 0.4 * h, straw, Enum.Material.Fabric),
		disc(top, 0.0, 1.07 * h, 0.12 * h, rgb(200, 50, 50)),
	}
end

function HATS.Wizard(top: CFrame, h: number)
	local purple = rgb(95, 50, 160)
	local parts = { disc(top, -0.08 * h, 1.7 * h, 0.08 * h, purple) }
	local y = 0
	for i, d in { 1.0, 0.78, 0.56, 0.36, 0.2 } do
		table.insert(parts, disc(top, y + 0.16 * h, d * h, 0.32 * h, purple))
		y += 0.3 * h
		if i == 1 then
			table.insert(parts, disc(top, 0.05 * h, 1.02 * h, 0.1 * h, rgb(255, 210, 60), Enum.Material.Neon))
		end
	end
	table.insert(
		parts,
		part({
			Name = "HatPart",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.25 * h,
			CFrame = top * CFrame.new(0, y + 0.12 * h, 0),
			Color = rgb(255, 220, 70),
			Material = Enum.Material.Neon,
		})
	)
	return parts
end

function HATS.Cap(top: CFrame, h: number)
	local green = rgb(40, 130, 60)
	return {
		disc(top, -0.12 * h, 1.06 * h, 0.2 * h, green),
		dome(top, -0.02 * h, 1.06 * h, 0.62, green),
		part({
			Name = "HatPart",
			Size = Vector3.new(0.85 * h, 0.07 * h, 0.5 * h),
			CFrame = top * CFrame.new(0, -0.2 * h, -0.68 * h),
			Color = green,
		}),
		part({
			Name = "HatPart",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 0.16 * h,
			CFrame = top * CFrame.new(0, 0.32 * h, 0),
			Color = rgb(255, 255, 255),
		}),
	}
end

-- Explorer helmet with goggles (the "Trails" guy)
function HATS.Explorer(top: CFrame, h: number)
	local tan, band = rgb(205, 170, 110), rgb(95, 60, 35)
	local parts = {
		disc(top, -0.22 * h, 1.55 * h, 0.07 * h, tan), -- brim
		disc(top, 0.0, 1.08 * h, 0.42 * h, tan), -- crown
		dome(top, 0.2 * h, 1.08 * h, 0.55, tan), -- rounded top
		disc(top, -0.1 * h, 1.1 * h, 0.14 * h, band), -- band
	}
	-- goggles pushed up on the front of the helmet
	for _, side in { -1, 1 } do
		local at = top * CFrame.new(side * 0.25 * h, 0.02 * h, -0.56 * h) * CFrame.Angles(0, math.rad(90), 0)
		table.insert(
			parts,
			part({
				Name = "HatPart",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.16 * h, 0.42 * h, 0.42 * h),
				CFrame = at,
				Color = rgb(255, 195, 40),
			})
		)
		table.insert(
			parts,
			part({
				Name = "HatPart",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.18 * h, 0.3 * h, 0.3 * h),
				CFrame = at * CFrame.new(-0.01 * h, 0, 0),
				Color = rgb(60, 175, 255),
				Material = Enum.Material.Glass,
				Transparency = 0.1,
			})
		)
	end
	table.insert(
		parts,
		part({
			Name = "HatPart",
			Size = Vector3.new(0.12 * h, 0.08 * h, 0.08 * h),
			CFrame = top * CFrame.new(0, 0.02 * h, -0.57 * h),
			Color = rgb(40, 40, 40),
		})
	)
	return parts
end

-- Posing (all parts are anchored, so we just rotate limb parts around joints)
local function rotateAround(parts: { BasePart }, pivot: Vector3, rot: CFrame)
	for _, p in parts do
		local rel = p.CFrame - pivot
		p.CFrame = (rot * rel) + pivot
	end
end

local function jointPos(part: BasePart, attName: string): Vector3
	local a = part:FindFirstChild(attName)
	return a and a.WorldPosition or part.Position
end

-- rotations are given in the NPC's own space (-Z = facing, +X = its right)
local function poseArm(m: Model, side: string, shoulder: CFrame, elbowTotal: CFrame)
	local upper = m:FindFirstChild(side .. "UpperArm")
	local lower = m:FindFirstChild(side .. "LowerArm")
	local hand = m:FindFirstChild(side .. "Hand")
	if not (upper and lower and hand) then
		return
	end
	local base = m:GetPivot().Rotation
	local function world(r: CFrame): CFrame
		return base * r * base:Inverse()
	end
	local sPos = jointPos(upper, side .. "ShoulderRigAttachment")
	rotateAround({ upper, lower, hand }, sPos, world(shoulder))
	-- the forearm already turned with the shoulder; turn it the rest of the way
	local ePos = jointPos(lower, side .. "ElbowRigAttachment")
	rotateAround({ lower, hand }, ePos, world(elbowTotal * shoulder:Inverse()))
end

local POSES = {}
function POSES.Idle(m: Model)
	poseArm(m, "Right", CFrame.Angles(0.08, 0, 0.08), CFrame.Angles(0.25, 0, 0.08))
	poseArm(m, "Left", CFrame.Angles(0.08, 0, -0.08), CFrame.Angles(0.25, 0, -0.08))
end
function POSES.Counter(m: Model) -- hands resting on the counter
	poseArm(m, "Right", CFrame.Angles(0.55, 0, 0.1), CFrame.Angles(1.25, 0, 0))
	poseArm(m, "Left", CFrame.Angles(0.55, 0, -0.1), CFrame.Angles(1.25, 0, 0))
end
function POSES.Crossed(m: Model) -- arms crossed over the chest
	-- upper arms forward + in (elbows in front of the belly), forearms across the chest
	poseArm(
		m,
		"Right",
		CFrame.Angles(0, 0.6, 0) * CFrame.Angles(1.1, 0, 0),
		CFrame.Angles(0, 1.6, 0) * CFrame.Angles(math.rad(96), 0, 0)
	)
	poseArm(
		m,
		"Left",
		CFrame.Angles(0, -0.6, 0) * CFrame.Angles(1.1, 0, 0),
		CFrame.Angles(0, -1.6, 0) * CFrame.Angles(math.rad(84), 0, 0)
	)
end
function POSES.Wave(m: Model) -- right hand up, waving hello
	poseArm(m, "Right", CFrame.Angles(0, 0, 2.5), CFrame.Angles(0, 0, 2.95))
	poseArm(m, "Left", CFrame.Angles(0.08, 0, -0.08), CFrame.Angles(0.25, 0, -0.08))
end

-- NPC
-- NOTE: this rig uses SKINNED meshes: the UpperArm mesh draws the WHOLE arm (bent by
-- the lower-arm/hand bones), so one color per arm = "Sleeves" (use skin for short sleeves).
local SHIRT = { UpperTorso = true }
local SLEEVES = {
	LeftUpperArm = true,
	RightUpperArm = true,
	LeftLowerArm = true,
	RightLowerArm = true,
	LeftHand = true,
	RightHand = true,
}
local PANTS =
	{ LowerTorso = true, LeftUpperLeg = true, RightUpperLeg = true, LeftLowerLeg = true, RightLowerLeg = true }
local SHOES = { LeftFoot = true, RightFoot = true }

local function buildNpc(style, groundY: number, at: Vector3, faceToward: Vector3, counterTopY: number?): Model
	local desc = Instance.new("HumanoidDescription")
	local m = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	m.Name = "Shopkeeper"
	local animate = m:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	local colors = m:FindFirstChildOfClass("BodyColors")
	if colors then
		colors:Destroy()
	end -- we color the parts directly (shirt/sleeves/pants)
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false

	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			p.CanCollide = false
			p.CanTouch = false
			p.Color = SHIRT[p.Name] and style.Shirt
				or SLEEVES[p.Name] and style.Sleeves
				or PANTS[p.Name] and style.Pants
				or SHOES[p.Name] and style.Shoes
				or style.Skin
		end
	end
	m.HumanoidRootPart.Transparency = 1

	m:ScaleTo(NPC_SCALE)
	-- stand on the stall floor, facing the counter
	local flatTarget = Vector3.new(faceToward.X, at.Y, faceToward.Z)
	m:PivotTo(CFrame.lookAt(at, flatTarget))
	local bb, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, groundY - (bb.Position.Y - size.Y / 2), 0))
	-- stand on a hidden step so the whole chest shows above the counter (like a shop NPC)
	local ut = m:FindFirstChild("UpperTorso")
	if counterTopY and ut then
		local lift = (counterTopY - 0.3) - (ut.Position.Y - ut.Size.Y / 2)
		if lift > 0 then
			m:PivotTo(m:GetPivot() + Vector3.new(0, lift, 0))
			local step = part({
				Name = "Step",
				Size = Vector3.new(2.6 * NPC_SCALE, lift, 1.6 * NPC_SCALE),
				CFrame = CFrame.new(m:GetPivot().Position.X, groundY + lift / 2, m:GetPivot().Position.Z)
					* m:GetPivot().Rotation,
				Color = rgb(110, 75, 45),
				Material = Enum.Material.WoodPlanks,
			})
			step.Parent = m
		end
	end
	(POSES[style.Pose] or POSES.Idle)(m)

	-- CLASSIC Roblox head + smile (the default R15 head is a dynamic head with no smile)
	local dyn = m:FindFirstChild("Head")
	local head = dyn
	if dyn then
		dyn.Transparency = 1
		for _, d in dyn:GetChildren() do
			if d:IsA("FaceControls") or d:IsA("Decal") or d:IsA("SurfaceAppearance") then
				d:Destroy()
			end
		end
		head = part({
			Name = "ClassicHead",
			Size = Vector3.one * 1.2 * NPC_SCALE,
			CFrame = dyn.CFrame,
			Color = style.Skin,
		})
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Head
		mesh.Scale = Vector3.new(1.2, 1.2, 1.2) -- classic big Roblox head
		mesh.Parent = head
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Texture = "rbxasset://textures/face.png"
		face.Face = Enum.NormalId.Front
		face.Parent = head
		head.Parent = m
	end

	-- hat on top of the head
	local hatMaker = HATS[style.Hat]
	if head and hatMaker then
		local h = head.Size.X
		local top = head.CFrame * CFrame.new(0, h * 0.55, 0) -- top of the (1.2x) classic head
		local hat = Instance.new("Model")
		hat.Name = "Hat"
		for _, hp in hatMaker(top, h) do
			hp.Parent = hat
		end
		hat.Parent = m
	end
	return m
end

-- Title (same pixel size at any distance)
local function buildTitle(anchor: BasePart, style)
	local old = anchor:FindFirstChild("Label")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(300, 72) -- OFFSET = constant size on screen
	gui.LightInfluence = 0
	-- visible from your plot's entrance and closer; from across the whole map the six
	-- titles would pile on top of each other (they don't shrink), so they hide past this
	gui.MaxDistance = 250
	gui.AlwaysOnTop = false
	gui.ResetOnSpawn = false
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = style.Title
	t.Parent = gui
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(style.TitleTop, style.TitleBottom)
	g.Parent = t
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(20, 25, 35)
	s.Thickness = 4
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	gui.Parent = anchor
end

function Build.Run()
	local count = 0
	for _, stall in workspace.World:GetDescendants() do
		local style = stall:IsA("Model") and STYLES[stall.Name]
		if style then
			local old = stall:FindFirstChild("Shopkeeper")
			-- rebuilding: reuse where the first doll stood (saved on the first run)
			if old and old:GetAttribute("BuiltNpc") then
				local spot = old:GetAttribute("Spot")
				local ground = old:GetAttribute("GroundY")
				local counter = stall:FindFirstChild("Counter")
				local top = stall:FindFirstChild("CounterTop") or counter
				if spot and ground and counter then
					local npc = buildNpc(style, ground, spot, counter.Position, top.Position.Y + top.Size.Y / 2)
					npc:SetAttribute("BuiltNpc", true)
					npc:SetAttribute("Spot", spot)
					npc:SetAttribute("GroundY", ground)
					old:Destroy()
					npc.Parent = stall
					count += 1
				end
				old = nil
			end
			local counter = stall:FindFirstChild("Counter")
			local floor = stall:FindFirstChild("Floor")
			if old and counter then
				local bb, size = old:GetBoundingBox()
				local groundY = floor and (floor.Position.Y + floor.Size.Y / 2) or (bb.Position.Y - size.Y / 2)
				local top = stall:FindFirstChild("CounterTop") or counter
				local npc = buildNpc(style, groundY, bb.Position, counter.Position, top.Position.Y + top.Size.Y / 2)
				npc:SetAttribute("BuiltNpc", true)
				npc:SetAttribute("Spot", bb.Position)
				npc:SetAttribute("GroundY", groundY)
				old:Destroy()
				npc.Parent = stall
				count += 1
			end
			local anchor = stall:FindFirstChild("LabelAnchor")
			if anchor then
				buildTitle(anchor, style)
			end
			local prompt = stall:FindFirstChild("StallPrompt", true)
			if prompt and stall.Name == "Stall_Gear" then
				prompt.ObjectText = "✨ Trails · Climbing Gear"
				prompt.ActionText = "Browse trails"
			end
		end
	end
	return count
end

return Build
