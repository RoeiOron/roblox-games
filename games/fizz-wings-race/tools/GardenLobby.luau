--!strict
-- WORLD 1 LOBBY = THE GARDEN. The hub cave stays (same shape, same pads) but wears the garden: the
-- brick rock turns soil / moss / stone, the crystals become glowing buds, the mushrooms red and
-- orange, the floating start islands grass over wood and soil, and GardenProps fill it (hanging vines
-- with blooms, fireflies, a gnome + pots + watering can on every start island, props on the cave
-- floor).
--   GardenLobby.Build(worldId)  safe to re-run (the old "GardenLobby" model is rebuilt; the recolour is idempotent)
-- Run in Edit: require(script.Parent.GardenLobby).Build("W1")
local Workspace = game:GetService("Workspace")
local GP = require(script.Parent.GardenProps)
local GL = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local SOIL = { C(116, 82, 56), C(104, 72, 50), C(128, 92, 62), C(92, 64, 44), C(140, 100, 66), C(110, 78, 54) }
local MOSS = { C(84, 120, 58), C(96, 134, 62), C(72, 106, 52) }
local STONE = { C(150, 146, 138), C(134, 130, 122) }
local WOOD = C(172, 122, 80)

local function h(p)
	local v = p.Position
	return math.abs(math.floor(v.X * 7.3 + v.Y * 3.1 + v.Z * 5.7))
end
local function key(c)
	return string.format("%d,%d,%d", c.R * 255, c.G * 255, c.B * 255)
end

function GL.Recolor(hub)
	for _, p in ipairs(hub.Rock:GetChildren()) do
		if p:IsA("BasePart") then
			local k = h(p) % 100
			p.Color = if k < 76
				then SOIL[(k % #SOIL) + 1]
				elseif k < 92 then MOSS[(k % #MOSS) + 1]
				else STONE[(k % #STONE) + 1]
		end
	end
	local crystal =
		{ ["104,52,150"] = C(255, 190, 60), ["140,50,110"] = C(255, 110, 150), ["30,120,140"] = C(200, 240, 90) }
	for _, p in ipairs(hub.Deco:GetDescendants()) do
		if p:IsA("BasePart") and p.Name:find("Crystal") and crystal[key(p.Color)] then
			p.Color = crystal[key(p.Color)]
		end
	end
	local caps = {
		["170,90,230"] = C(214, 56, 52),
		["60,170,220"] = C(255, 150, 50),
		["230,90,170"] = C(240, 100, 120),
		["140,240,255"] = C(255, 226, 140),
	}
	for _, p in ipairs(hub.HubDecor:GetDescendants()) do
		if p:IsA("BasePart") and caps[key(p.Color)] then
			p.Color = caps[key(p.Color)]
		end
	end
	for _, pf in ipairs(hub:GetChildren()) do
		if pf.Name:sub(1, 9) == "Platform_" then
			for _, p in ipairs(pf:GetDescendants()) do
				if p:IsA("BasePart") then
					local n = p.Name
					if n == "Slab" then
						p.Color = WOOD
					elseif n == "Under" then
						p.Color = SOIL[(h(p) % #SOIL) + 1]
					elseif n == "IslandDrip" then
						p.Color = MOSS[(h(p) % #MOSS) + 1]
					elseif n == "Tile" then
						p.Color = if h(p) % 2 == 0 then C(98, 176, 66) else C(112, 190, 78)
					elseif n == "HangCrystal" or n == "IslandCrystal" then
						p.Color = C(255, 196, 80)
					elseif n == "LanternCap" or n == "LanternFoot" or n == "LanternPost" then
						p.Color = C(66, 52, 44)
					elseif n == "LanternGlow" then
						p.Color = C(255, 214, 120)
					end
				elseif p:IsA("PointLight") and p.Parent.Name == "HangCrystal" then
					p.Color = C(255, 196, 80)
				end
			end
		end
	end
	local tower = hub:FindFirstChild("ArrivalTower")
	if tower then
		for _, p in ipairs(tower:GetDescendants()) do
			if p:IsA("BasePart") then
				if p.Name == "Deck" then
					p.Color = WOOD
				elseif p.Name == "Column" or p.Name == "DeckUnder" or p.Name == "BoardStrut" then
					p.Color = STONE[(h(p) % 2) + 1]
				end
			end
		end
	end
end

local function vine(parent, top, len, rng)
	local m = GP.model(parent, "Vine")
	GP.part(
		m,
		"Stem",
		Vector3.new(len, 1.3, 1.3),
		CFrame.new(top - Vector3.new(0, len / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		C(70, 150, 52),
		Enum.Material.Grass,
		Enum.PartType.Cylinder
	)
	local y = 6
	while y < len - 3 do
		local side = if rng:NextNumber() < 0.5 then -1 else 1
		GP.ball(
			m,
			"Leaf",
			Vector3.new(5, 2.4, 3.4),
			CFrame.new(top - Vector3.new(-side * 2.4, y, 0))
				* CFrame.Angles(0, rng:NextNumber() * 3, math.rad(side * 25)),
			C(80 + rng:NextInteger(0, 30), 160 + rng:NextInteger(0, 30), 56),
			Enum.Material.Grass
		)
		y += rng:NextNumber(5, 9)
	end
	local pos = top - Vector3.new(0, len, 0)
	local col = GP.Colors.Petals[rng:NextInteger(2, #GP.Colors.Petals)]
	GP.ball(m, "Bell", Vector3.new(6, 7, 6), CFrame.new(pos), col)
	GP.ball(m, "BellCore", 3, CFrame.new(pos - Vector3.new(0, 3.2, 0)), C(255, 214, 90))
	return m
end

-- true when (x, z) is within 80 studs of a start platform or inside the 220 stud wide corridor in
-- front of it (the way to the level)
local function nearLevels(hub: Instance, p: Vector3): boolean
	for _, pf in ipairs(hub:GetChildren()) do
		if pf.Name:sub(1, 9) == "Platform_" then
			for _, d in ipairs(pf:GetDescendants()) do
				if d:IsA("BasePart") and d.Name:sub(1, 4) == "Pad_" then
					local q = d.CFrame:PointToObjectSpace(p)
					local flat = Vector2.new(q.X, q.Z).Magnitude
					if flat < 80 or (math.abs(q.X) < 60 and q.Z < 40 and q.Z > -240) then
						return true
					end
					break
				end
			end
		end
	end
	return false
end

function GL.Build(worldId: string)
	local hub = Workspace.FlightCourses[worldId]
	local old = hub:FindFirstChild("GardenLobby")
	if old then
		old:Destroy()
	end
	GL.Recolor(hub)
	local root = GP.model(hub, "GardenLobby")
	local rng = Random.new(77)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { hub.Rock }
	local centre = Vector3.new(2000, 130, -500)
	local counts = { vines = 0, props = 0, flies = 0 }
	-- hanging vines under the ceiling
	for _ = 1, 150 do
		if counts.vines >= 24 then
			break
		end
		local o = centre + Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-125, 125))
		local hit = Workspace:Raycast(Vector3.new(o.X, 120, o.Z), Vector3.new(0, 140, 0), rp)
		if hit and hit.Position.Y > 175 and not nearLevels(hub, hit.Position) then
			vine(root, hit.Position + Vector3.new(0, 1, 0), rng:NextNumber(26, 80), rng)
			counts.vines += 1
		end
	end
	-- floor / ledge props (looking at the hub centre)
	local list = {
		"mushroomCluster",
		"flowerPot",
		"gnome",
		"sunflower",
		"tuft",
		"wateringCan",
		"ladybug",
		"snail",
		"beeHive",
		"birdBath",
	}
	for _ = 1, 260 do
		if counts.props >= 36 then
			break
		end
		local o = centre + Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-125, 125))
		local hit = Workspace:Raycast(Vector3.new(o.X, 205, o.Z), Vector3.new(0, -200, 0), rp)
		if hit and hit.Normal.Y > 0.8 and hit.Position.Y < 150 then
			local face = (centre - hit.Position) * Vector3.new(1, 0, 1)
			local cf =
				CFrame.lookAt(hit.Position, hit.Position + (if face.Magnitude > 1 then face.Unit else Vector3.zAxis))
			local name = list[rng:NextInteger(1, #list)]
			local scale = if name == "sunflower" or name == "gnome"
				then rng:NextNumber(2.2, 3.4)
				else rng:NextNumber(1.6, 3)
			GP[name](root, cf, scale)
			counts.props += 1
		end
	end
	-- the start islands: a gnome, pots, a watering can and mushrooms on the front corners of each
	for i = 1, 3 do
		local pf = hub:FindFirstChild("Platform_" .. i)
		local pad = pf and pf:FindFirstChild("Pad_" .. i)
		if pad then
			local face = pad.CFrame.LookVector * Vector3.new(1, 0, 1)
			face = face.Unit
			local side = face:Cross(Vector3.yAxis)
			local top = pad.Position + Vector3.new(0, pad.Size.Y / 2 + 0.2, 0)
			local function at(f, s)
				return CFrame.lookAt(top + face * f + side * s, top + face * (f + 5) + side * s * 0.5)
			end
			GP.gnome(root, at(9, -12), 0.5)
			GP.flowerPot(root, at(9, 12), 0.45)
			GP.mushroomCluster(root, at(-3, 12.5), 0.4)
			GP.wateringCan(root, at(-2, -12.5), 0.4)
			GP.flowerPot(root, at(-9, 0), 0.35)
		end
	end
	-- fireflies
	for _ = 1, 48 do
		local p = centre + Vector3.new(rng:NextNumber(-140, 140), rng:NextNumber(-30, 80), rng:NextNumber(-115, 115))
		local f = GP.ball(root, "Firefly", rng:NextNumber(0.9, 1.5), CFrame.new(p), C(255, 232, 120), nil, true)
		if counts.flies % 4 == 0 then
			GP.light(f, C(255, 226, 120), 1.2, 16)
		end
		counts.flies += 1
	end
	print(`[GardenLobby] {worldId}: {counts.vines} vines, {counts.props} props, {counts.flies} fireflies`)
	return root
end

return GL
