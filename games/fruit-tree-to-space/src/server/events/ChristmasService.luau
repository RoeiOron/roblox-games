--!strict
--[[
	ChristmasService — the Christmas look, server side. Numbers: Config.Christmas. Everything
	happens when the server starts, nothing is saved into the place (On = false = the normal game)
	  • snow: green ground / hills / cliffs / plot lawns become Snow, leaves get frosty
	  • a whiter, hazier winter sky (Atmosphere reads these as the Earth sky)
	  • a spiral of bulbs up the World Tree trunk + a big on top (Christmas makes them blink)
	  • the gray dummies wear a Santa hat, a red sweater with green sleeves and a scarf
	Plot-tree lights + the snowfall are client-side (Christmas).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local X = Config.Christmas

local ChristmasService = {}

local SNOW_FOLDERS = { Ground = true, Plots = true, Cliffs = true, Scenery = true }
local FROST_FOLDERS = { Nature = true, Decor = true, WorldTree = true }

local function greenish(c: Color3): boolean
	return c.G > 0.25 and c.G > c.R * 1.08 and c.G > c.B * 1.05
end

-- the world turns white
local function snowify()
	local world = workspace:FindFirstChild("World")
	if not world then
		return 0
	end
	local n = 0
	local white = Color3.new(1, 1, 1)
	for _, folder in world:GetChildren() do
		local snow, frost = SNOW_FOLDERS[folder.Name], FROST_FOLDERS[folder.Name]
		if snow or frost then
			for _, p in folder:GetDescendants() do
				if
					p:IsA("BasePart")
					and p.Material ~= Enum.Material.Neon
					and p.Material ~= Enum.Material.Glass
					and (
						p.Material == Enum.Material.Grass
						or p.Material == Enum.Material.LeafyGrass
						or greenish(p.Color)
					)
				then
					if snow then
						p.Material = Enum.Material.Snow
						p.Color = X.Snow
					else
						p.Color = p.Color:Lerp(white, X.Leaves)
					end
					n += 1
				end
			end
		end
	end
	return n
end

-- winter air
local function winterSky()
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local S = X.Sky
	if atm and S then
		atm.Color = S.Color
		atm.Decay = S.Decay
		atm.Haze = S.Haze
		atm.Density = S.Density
	end
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(Color3.fromRGB(170, 185, 215), 0.4)
end

-- a bulb (everyone sees it; Christmas makes the "XmasBulb" parts blink)
local function bulb(parent: Instance, pos: Vector3, size: number, i: number): Part
	local p = Instance.new("Part")
	p.Name = "XmasBulb"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(size, size, size)
	p.Material = Enum.Material.Neon
	p.Color = X.BulbColors[(i - 1) % #X.BulbColors + 1]
	p:SetAttribute("Group", (i - 1) % 3)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Position = pos
	p.Parent = parent
	return p
end

-- a spiral of bulbs up the World Tree's trunk (found by raycasting in toward its middle) + on top
local function worldTreeLights()
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local trunk = wt and wt:FindFirstChild("Trunk")
	if not trunk then
		return 0
	end
	local L = X.WorldTreeLights
	local folder = Instance.new("Folder")
	folder.Name = "XmasLights"
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { trunk }
	local cf = wt:GetBoundingBox()
	local axis = Vector3.new(cf.X, 0, cf.Z)
	local n, i = 0, 0
	local y = L.From
	local a = 0
	local rise = (L.To - L.From) / (L.Turns * math.pi * 2) -- studs up per radian
	while y <= L.To and n < 400 do
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local from = axis + dir * 80 + Vector3.new(0, y, 0)
		local hit = workspace:Raycast(from, -dir * 80, rp)
		local r = hit and (Vector3.new(hit.Position.X, 0, hit.Position.Z) - axis).Magnitude or 16
		i += 1
		bulb(folder, axis + dir * (r + L.Size * 0.4) + Vector3.new(0, y, 0), L.Size, i)
		n += 1
		-- next bulb: Spacing studs along the spiral
		local step = L.Spacing / math.max(r, 4)
		a += step
		y += step * rise
	end
	-- a big star on top of the tree
	local _, size = wt:GetBoundingBox()
	local star = Instance.new("Part")
	star.Name = "XmasStar"
	star.Anchored = true
	star.CanCollide = false
	star.CanQuery = false
	star.CanTouch = false
	star.Transparency = 1
	star.Size = Vector3.new(1, 1, 1)
	star.Position = Vector3.new(cf.X, cf.Y + size.Y / 2 + 6, cf.Z)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(46, 46)
	g.LightInfluence = 0
	g.MaxDistance = 3000
	g.Parent = star
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = "⭐"
	t.Parent = g
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 220, 120)
	light.Range = 40
	light.Brightness = 2
	light.Parent = star
	star.Parent = folder
	folder.Parent = wt
	return n
end

-- a gray dummy's Christmas clothes
local function part(
	m: Model,
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	color: Color3,
	to: BasePart,
	cf: CFrame
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Fabric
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
local SWEATER = Color3.fromRGB(185, 35, 45)
local SLEEVES = Color3.fromRGB(35, 130, 60)
local function dressDummy(d: Instance)
	if not d:IsA("Model") or d:GetAttribute("Boss") or d:FindFirstChild("XmasHat") then
		return
	end
	local head = d:FindFirstChild("Head") :: BasePart?
	local torso = d:FindFirstChild("UpperTorso") :: BasePart?
	if not (head and torso) then
		return
	end
	for _, p in d:GetChildren() do
		if p:IsA("BasePart") then
			local n = p.Name
			local c = nil
			if n == "UpperTorso" or n == "LowerTorso" then
				c = SWEATER
			elseif n:find("UpperArm") or n:find("LowerArm") then
				c = SLEEVES
			end
			if c then
				p.Color = c
				p:SetAttribute("BaseColor", c) -- (bruises fade back to the sweater)
			end
		end
	end
	local hs = head.Size
	local w = hs.X * 1.12
	local hat = part(
		d,
		"XmasHat",
		Enum.PartType.Cylinder,
		Vector3.new(hs.Y * 0.22, w, w),
		Color3.fromRGB(245, 245, 245),
		head,
		CFrame.new(0, hs.Y * 0.34, 0) * CFrame.Angles(0, 0, math.pi / 2)
	)
	local _ = hat
	local y, z, dd = hs.Y * 0.55, 0, w * 0.92
	for i = 1, 3 do
		part(
			d,
			"XmasHat" .. i,
			Enum.PartType.Cylinder,
			Vector3.new(hs.Y * 0.3, dd, dd),
			Color3.fromRGB(210, 30, 40),
			head,
			CFrame.new(0, y, z) * CFrame.Angles(-0.35 * i, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
		)
		y += hs.Y * 0.2
		z += hs.Z * 0.12 * i
		dd *= 0.68
	end
	part(
		d,
		"XmasPom",
		Enum.PartType.Ball,
		Vector3.new(hs.X * 0.32, hs.X * 0.32, hs.X * 0.32),
		Color3.fromRGB(255, 255, 255),
		head,
		CFrame.new(0, y - hs.Y * 0.05, z + hs.Z * 0.15)
	)
	-- a green scarf with a red end hanging down the front
	local ts = torso.Size
	part(
		d,
		"XmasScarf",
		Enum.PartType.Cylinder,
		Vector3.new(ts.Y * 0.16, ts.X * 0.62, ts.X * 0.62),
		Color3.fromRGB(40, 150, 70),
		torso,
		CFrame.new(0, ts.Y * 0.47, 0) * CFrame.Angles(0, 0, math.pi / 2)
	)
	part(
		d,
		"XmasScarfEnd",
		Enum.PartType.Block,
		Vector3.new(ts.X * 0.16, ts.Y * 0.45, 0.12),
		Color3.fromRGB(200, 40, 45),
		torso,
		CFrame.new(ts.X * 0.18, ts.Y * 0.22, -ts.Z * 0.52)
	)
end

function ChristmasService.Start()
	if not (X and X.On) then
		return
	end
	local n = snowify()
	winterSky()
	local b = worldTreeLights()
	workspace:SetAttribute("Christmas", true)
	task.spawn(function()
		local f = workspace:WaitForChild("RagdollDummies", 60)
		if not f then
			return
		end
		for _, d in f:GetChildren() do
			dressDummy(d)
		end
		f.ChildAdded:Connect(function(d)
			task.defer(dressDummy, d)
		end)
	end)
	if game:GetService("RunService"):IsStudio() then
		print(string.format("[Christmas] %d parts snowy, %d bulbs on the World Tree", n, b))
	end
end

return ChristmasService
