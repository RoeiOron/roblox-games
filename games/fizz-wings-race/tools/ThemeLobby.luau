--!strict
-- WORLD 2 (beach) + WORLD 3 (kid's room) LOBBIES. Same idea as GardenLobby: the hub cave keeps its
-- shape, pads and colours; ThemeLobby adds a themed prop layer on top (floor / ledge props, things
-- hanging from the ceiling, a few props on every start island, floating bubbles). Safe to re-run: the
-- old "<Theme>Lobby" model is rebuilt.
--   ThemeLobby.Build("W2")  beach: palms, umbrellas, sandcastles, crabs, hanging beach balls + life rings, sea bubbles
--   ThemeLobby.Build("W3")  toys: teddies, block stacks, cars, ducks, a train, balloons bunched on the ceiling, soap bubbles
-- Run in Edit: require(script.Parent.ThemeLobby).Build("W2")
local Workspace = game:GetService("Workspace")
local GP = require(script.Parent.GardenProps)
require(script.Parent.BeachProps)
require(script.Parent.ToyProps)
local TL = {}

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local BEACH, TOY = GP.Colors.Beach, GP.Colors.Toy

local THEMES = {
	W2 = {
		model = "BeachLobby",
		centre = Vector3.new(6000, 130, -500),
		seed = 21,
		-- caps for the beach: far fewer than the other lobbies
		hangMax = 6,
		propsMax = 12,
		bubbleMax = 8,
		-- { prop, weight, scaleMin, scaleMax, palette }
		floor = {
			{ "palm", 3, 2.4, 3.6 },
			{ "umbrella", 3, 2, 3, "Beach" },
			{ "beachBall", 2, 2, 3 },
			{ "bucket", 2, 2, 3, "Beach" },
			{ "starfish", 2, 2, 3, "Beach" },
			{ "shell", 2, 2, 3 },
			{ "crab", 2, 2, 3 },
			{ "surfboard", 2, 2, 3, "Beach" },
			{ "sandcastle", 3, 2, 3 },
			{ "flagPole", 1, 2, 3, "Beach" },
			{ "iceCream", 1, 2, 3 },
			{ "lifeRing", 1, 2, 3 },
			{ "cabana", 1, 2, 3, "Beach" },
		},
		hang = function(root, top, rng)
			local len = rng:NextNumber(24, 70)
			local pos = top - Vector3.new(0, len, 0)
			GP.beam(root, "String", top, pos + Vector3.new(0, 7, 0), 0.5, C(240, 240, 240))
			if rng:NextNumber() < 0.6 then
				GP.beachBall(root, CFrame.new(pos - Vector3.new(0, 4, 0)), 1.2)
			else
				GP.lifeRing(root, CFrame.new(pos - Vector3.new(0, 3, 0)) * CFrame.Angles(math.rad(90), 0, 0), 1.5)
			end
		end,
		island = function(root, at)
			GP.umbrella(root, at(-4, 12), 0.7, BEACH[1])
			GP.crab(root, at(9, 12), 0.5)
			GP.starfish(root, at(-3, -12.5), 0.5, BEACH[5])
		end,
		bubble = C(210, 245, 255),
	},
	W3 = {
		model = "ToyLobby",
		centre = Vector3.new(10000, 130, -500),
		seed = 31,
		floor = {
			{ "teddy", 3, 2, 3 },
			{ "blockStack", 3, 2, 3 },
			{ "toyCar", 2, 2, 3, "Toy" },
			{ "duck", 2, 2, 3 },
			{ "dice", 2, 2, 3 },
			{ "bookStack", 2, 2, 3 },
			{ "ballCluster", 2, 2, 3 },
			{ "brick", 2, 2, 3, "Toy" },
			{ "toyBunny", 2, 2, 3 },
			{ "pinwheel", 2, 2, 3 },
			{ "toyTrain", 1, 2, 3 },
			{ "crayon", 2, 2, 3, "Toy" },
		},
		-- balloons float up: bunch them against the ceiling
		hang = function(root, top, rng)
			local n = rng:NextInteger(2, 4)
			for i = 1, n do
				local o = Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(-6, 6))
				GP.balloon(
					root,
					CFrame.new(top + o - Vector3.new(0, 27 * 1.5 + rng:NextNumber(0, 6), 0)),
					1.5,
					TOY[rng:NextInteger(1, #TOY)]
				)
			end
		end,
		island = function(root, at)
			GP.teddy(root, at(9, -12), 0.5)
			GP.alphaBlock(root, at(9, 12), 0.45, 2)
			GP.duck(root, at(-3, 12.5), 0.45)
			GP.ballCluster(root, at(-2, -12.5), 0.4)
			GP.alphaBlock(root, at(-9, 0), 0.35, 5)
		end,
		bubble = C(255, 255, 255),
	},
}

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

local function pick(list, rng, total)
	local roll, pick = rng:NextNumber() * total, list[1]
	for _, e in ipairs(list) do
		roll -= e[2]
		if roll <= 0 then
			pick = e
			break
		end
	end
	return pick
end

function TL.Build(worldId: string)
	local T = THEMES[worldId]
	assert(T, "ThemeLobby: no theme for " .. tostring(worldId))
	local hub = Workspace.FlightCourses[worldId]
	local old = hub:FindFirstChild(T.model)
	if old then
		old:Destroy()
	end
	local root = GP.model(hub, T.model)
	local rng = Random.new(T.seed)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { hub.Rock }
	local centre = T.centre
	local counts = { hang = 0, props = 0, bubbles = 0 }
	for _ = 1, 150 do
		if counts.hang >= (T.hangMax or 18) then
			break
		end
		local o = centre + Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-125, 125))
		local hit = Workspace:Raycast(Vector3.new(o.X, 120, o.Z), Vector3.new(0, 140, 0), rp)
		if hit and hit.Position.Y > 175 and not nearLevels(hub, hit.Position) then
			T.hang(root, hit.Position + Vector3.new(0, 1, 0), rng)
			counts.hang += 1
		end
	end
	local total = 0
	for _, e in ipairs(T.floor) do
		total += e[2]
	end
	for _ = 1, 300 do
		if counts.props >= (T.propsMax or 40) then
			break
		end
		local o = centre + Vector3.new(rng:NextNumber(-150, 150), 0, rng:NextNumber(-125, 125))
		local hit = Workspace:Raycast(Vector3.new(o.X, 205, o.Z), Vector3.new(0, -200, 0), rp)
		if hit and hit.Normal.Y > 0.8 and hit.Position.Y < 150 and not nearLevels(hub, hit.Position) then
			local face = (centre - hit.Position) * Vector3.new(1, 0, 1)
			local cf =
				CFrame.lookAt(hit.Position, hit.Position + (if face.Magnitude > 1 then face.Unit else Vector3.zAxis))
			local e = pick(T.floor, rng, total)
			local col = if e[5] then GP.Colors[e[5]][rng:NextInteger(1, #GP.Colors[e[5]])] else nil
			GP[e[1]](root, cf, rng:NextNumber(e[3], e[4]), col)
			counts.props += 1
		end
	end
	-- the start islands
	for _, pf in ipairs(hub:GetChildren()) do
		if pf.Name:sub(1, 9) == "Platform_" then
			local pad
			for _, d in ipairs(pf:GetDescendants()) do
				if d:IsA("BasePart") and d.Name:sub(1, 4) == "Pad_" then
					pad = d
					break
				end
			end
			if pad then
				local face = (pad.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
				local side = face:Cross(Vector3.yAxis)
				local top = pad.Position + Vector3.new(0, pad.Size.Y / 2 + 0.2, 0)
				T.island(root, function(f, s)
					return CFrame.lookAt(top + face * f + side * s, top + face * (f + 5) + side * s * 0.5)
				end)
			end
		end
	end
	-- floating bubbles
	for _ = 1, (T.bubbleMax or 40) do
		local p = centre + Vector3.new(rng:NextNumber(-140, 140), rng:NextNumber(-30, 80), rng:NextNumber(-115, 115))
		local b = GP.ball(root, "Bubble", rng:NextNumber(1.6, 3.4), CFrame.new(p), T.bubble, Enum.Material.Glass)
		b.Transparency = 0.45
		counts.bubbles += 1
	end
	print(`[ThemeLobby] {worldId}: {counts.hang} hanging, {counts.props} props, {counts.bubbles} bubbles`)
	return root
end

return TL
