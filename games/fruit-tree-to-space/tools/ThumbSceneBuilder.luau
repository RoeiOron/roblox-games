--!strict
-- Sets up the scene for the game's thumbnail.

local B = {}
local SCENE = workspace.ThumbScene
local Y, Z = 140, 3012
local WOOD = Color3.new(0.282353, 0.176471, 0.105882)
local BLACK = Color3.fromRGB(20, 20, 20)
local SKIN = Color3.fromRGB(245, 205, 48)

function B.Avatar(p)
	local old = SCENE:FindFirstChild("ThumbAvatar")
	if old then
		old:Destroy()
	end
	local hd = Instance.new("HumanoidDescription")
	hd.HeadColor = SKIN
	hd.LeftArmColor = SKIN
	hd.RightArmColor = SKIN
	hd.TorsoColor = Color3.fromRGB(13, 105, 172)
	hd.LeftLegColor = Color3.fromRGB(75, 151, 75)
	hd.RightLegColor = Color3.fromRGB(75, 151, 75)
	local rig = game.Players:CreateHumanoidModelFromDescription(hd, Enum.HumanoidRigType.R15)
	rig.Name = "ThumbAvatar"
	local a = rig:FindFirstChild("Animate")
	if a then
		a:Destroy()
	end
	for _, x in rig:GetDescendants() do
		if x:IsA("BasePart") then
			x.Anchored = true
		end
	end
	rig.PrimaryPart = rig.HumanoidRootPart
	rig.Parent = SCENE
	rig:ScaleTo(p.scale)
	local hrp = rig.HumanoidRootPart
	local hrpY = Y + 2.3 + rig.Humanoid.HipHeight + hrp.Size.Y / 2
	rig:PivotTo(CFrame.new(p.x, hrpY, Z) * CFrame.Angles(0, math.rad(p.yaw), 0))
	local order = {
		{ "UpperTorso", "Waist" },
		{ "Head", "Neck" },
		{ "LeftUpperArm", "LeftShoulder" },
		{ "LeftLowerArm", "LeftElbow" },
		{ "LeftHand", "LeftWrist" },
		{ "RightUpperArm", "RightShoulder" },
		{ "RightLowerArm", "RightElbow" },
		{ "RightHand", "RightWrist" },
	}
	for _, o in order do
		local c = rig[o[1]]
		local j = c:FindFirstChild(o[2])
		c.CFrame = j.Attachment0.Parent.CFrame
			* j.Attachment0.CFrame
			* (p.rot[o[1]] or CFrame.identity)
			* j.Attachment1.CFrame:Inverse()
	end
	-- face
	local head = rig.Head
	for _, d in head:GetDescendants() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	local sg = Instance.new("SurfaceGui")
	sg.Name = "SusFace"
	sg.Face = Enum.NormalId.Front
	sg.CanvasSize = Vector2.new(200, 200)
	sg.LightInfluence = 0
	sg.Parent = head
	local function f(props, parent)
		local fr = Instance.new("Frame")
		fr.BorderSizePixel = 0
		for k, v in props do
			if k ~= "corner" then
				fr[k] = v
			end
		end
		if props.corner then
			local c = Instance.new("UICorner")
			c.CornerRadius = props.corner
			c.Parent = fr
		end
		fr.Parent = parent or sg
		return fr
	end
	local look = p.look or 13
	for i, x in { 58, 142 } do
		local eye = f({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, 92),
			Size = UDim2.fromOffset(52, 34),
			BackgroundColor3 = Color3.new(1, 1, 1),
			corner = UDim.new(0.5, 0),
			ClipsDescendants = true,
		})
		f(
			{
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, look, 0.6, 0),
				Size = UDim2.fromOffset(20, 20),
				BackgroundColor3 = BLACK,
				corner = UDim.new(1, 0),
			},
			eye
		)
		f(
			{
				Position = UDim2.fromOffset(-5, -6),
				Size = UDim2.new(1, 10, 0, 19),
				BackgroundColor3 = SKIN,
				Rotation = (i == 1) and 6 or -4,
			},
			eye
		)
		f({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, 82),
			Size = UDim2.fromOffset(56, 6),
			BackgroundColor3 = BLACK,
			Rotation = (i == 1) and 6 or -4,
			corner = UDim.new(1, 0),
		})
	end
	f({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(58, 62),
		Size = UDim2.fromOffset(58, 10),
		BackgroundColor3 = BLACK,
		Rotation = 10,
		corner = UDim.new(1, 0),
	})
	f({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(144, 44),
		Size = UDim2.fromOffset(58, 10),
		BackgroundColor3 = BLACK,
		Rotation = -14,
		corner = UDim.new(1, 0),
	})
	f({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(110, 150),
		Size = UDim2.fromOffset(54, 8),
		BackgroundColor3 = BLACK,
		Rotation = -14,
		corner = UDim.new(1, 0),
	})
	f({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(84, 154),
		Size = UDim2.fromOffset(14, 7),
		BackgroundColor3 = BLACK,
		Rotation = 10,
		corner = UDim.new(1, 0),
	})
	return rig
end

function B.Set(p)
	local old = SCENE:FindFirstChild("Set")
	if old then
		old:Destroy()
	end
	local set = Instance.new("Model")
	set.Name = "Set"
	set.Parent = SCENE
	local function part(props)
		local q = Instance.new("Part")
		q.Anchored = true
		q.CanCollide = false
		q.TopSurface = 0
		q.BottomSurface = 0
		for k, v in props do
			q[k] = v
		end
		q.Parent = set
		return q
	end
	part({
		Name = "Branch",
		Size = Vector3.new(34, 4.6, 4.6),
		CFrame = CFrame.new(3028, Y, Z) * CFrame.Angles(0, 0, math.rad(3)),
		Color = WOOD,
		Material = Enum.Material.Wood,
	})
	part({
		Name = "Branch2",
		Size = Vector3.new(20, 3.4, 3.4),
		CFrame = CFrame.new(3053, Y + 1.4, Z) * CFrame.Angles(0, 0, math.rad(9)),
		Color = WOOD,
		Material = Enum.Material.Wood,
	})
	local tw = p.fruit + Vector3.new(0, 2.2 + p.fruitSize / 2, 0)
	part({
		Name = "Twig",
		Size = Vector3.new(0.9, 7, 0.9),
		CFrame = CFrame.new(tw + Vector3.new(1.2, 3, 0)) * CFrame.Angles(0, 0, math.rad(-22)),
		Color = WOOD,
		Material = Enum.Material.Wood,
	})
	local leafT = SCENE.AppleTree.Ornaments:FindFirstChild("Branch"):FindFirstChild("Leaf")
	local rng = Random.new(p.seed or 7)
	local function leaves(center, n, spread, k)
		for i = 1, n do
			local l = leafT:Clone()
			l.Anchored = true
			l.CanCollide = false
			l.Size = leafT.Size * k * rng:NextNumber(0.8, 1.3)
			l.CFrame = CFrame.new(
				center
					+ Vector3.new(
						rng:NextNumber(-spread, spread),
						rng:NextNumber(-spread * 0.5, spread * 0.6),
						rng:NextNumber(-spread * 0.8, spread * 0.5)
					)
			) * CFrame.Angles(rng:NextNumber(-0.8, 0.8), rng:NextNumber(0, 6.28), rng:NextNumber(-0.8, 0.8))
			l.Parent = set
		end
	end
	for _, L in p.leaves do
		leaves(L[1], L[2], L[3], L[4])
	end
	part({
		Name = "Stem",
		Size = Vector3.new(0.35, 1.6, 0.35),
		CFrame = CFrame.new(p.fruit + Vector3.new(0, p.fruitSize / 2 + 0.6, 0)),
		Color = Color3.fromRGB(90, 60, 30),
		Material = Enum.Material.Wood,
	})
	local fruit = part({
		Name = "GoldenApple",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * p.fruitSize,
		Position = p.fruit,
		Color = Color3.fromRGB(255, 190, 25),
		Material = Enum.Material.SmoothPlastic,
		Reflectance = 0.15,
	})
	part({
		Name = "Shine",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * p.fruitSize * 0.28,
		Position = p.fruit + Vector3.new(-p.fruitSize * 0.2, p.fruitSize * 0.22, p.fruitSize * 0.38),
		Color = Color3.new(1, 1, 0.9),
		Material = Enum.Material.Neon,
		CastShadow = false,
	})
	part({
		Name = "Halo",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * p.fruitSize * 1.35,
		Position = p.fruit,
		Color = Color3.fromRGB(255, 225, 90),
		Material = Enum.Material.Neon,
		Transparency = 0.82,
		CastShadow = false,
	})
	part({
		Name = "Halo2",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * p.fruitSize * 2,
		Position = p.fruit,
		Color = Color3.fromRGB(255, 235, 140),
		Material = Enum.Material.Neon,
		Transparency = 0.93,
		CastShadow = false,
	})
	local leafTop = leafT:Clone()
	leafTop.Anchored = true
	leafTop.Size = Vector3.new(p.fruitSize * 0.9, 0.4, p.fruitSize * 0.5)
	leafTop.CFrame = CFrame.new(p.fruit + Vector3.new(p.fruitSize * 0.35, p.fruitSize * 0.62, 0))
		* CFrame.Angles(0, 0, math.rad(-25))
	leafTop.Parent = set
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 100)
	light.Brightness = 5
	light.Range = 20
	light.Parent = fruit
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 240, 150))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	pe.Rate = 30
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Speed = NumberRange.new(1.5, 3.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = fruit
	return set
end
return B
