--!strict
--[[
	ToyService — the Bat, Bug Spray + fruit throw. Numbers: Config.Toys / Config.Bugs.Spray.
	Client: Toys. (Slot 4 = the spray at your tree, the bat near the dummies at the World
	Tree.)
	  • Everyone gets two Tools in the Backpack: "Bat" and "Fruit": it looks like your CURRENT tree's
	  fruit, so every Evolve gives you a new throwable. The slots sit next to the 1-2-3 coil bar (keys
	  4 / 5).
	  • The bat: the client swings and says what it hit: dummies -> RagdollService ("Bat"), bugs ->
	    BugService ("Swat"). Both check distance + cooldown.
	  • The throw: remote "Toys" ("Throw", direction), only with the Fruit in hand, Cooldown apart. The
	    SERVER flies the fruit (gravity + raycasts): a dummy = knocked flying with dizzy stars, one of YOUR
	    bugs = swatted, anything else = a juicy splat. Players are never hit. It costs no fruit.
	  • remote "ToysFx" (server -> all): ("Splat", pos, color)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local BugPath = require(ReplicatedStorage.SkyTree.Shared.logic.BugPath)
local FruitModels = require(script.Parent.Parent.fruit.FruitModels)
local RagdollService = require(script.Parent.Parent.ragdoll.RagdollService)
local BugService = require(script.Parent.Parent.bugs.BugService)

local T = Config.Toys
local ToyService = {}

local remote: RemoteEvent
local fx: RemoteEvent
local flying: Folder
local lastThrow: { [Player]: number } = {}

-- the bat in your hand: grip end in the fist, barrel up and a bit forward
local BAT_GRIP = CFrame.new(0, 0, -1.25) * CFrame.Angles(math.rad(90), 0, 0)

local function quiet(p: BasePart)
	p.Anchored = false
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
end

local function makeBat(): Tool?
	local weapons = ServerStorage:FindFirstChild("RagdollWeapons")
	local src = weapons and weapons:FindFirstChild("Bat")
	local mesh = src and (src:IsA("BasePart") and src or src:FindFirstChildWhichIsA("BasePart", true))
	if not mesh then
		return nil
	end
	local tool = Instance.new("Tool")
	tool.Name = "Bat"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "🏏 Bat"
	tool:SetAttribute("Toy", "Bat")
	local h = mesh:Clone()
	h.Name = "Handle"
	quiet(h)
	h.Parent = tool
	tool.Grip = BAT_GRIP
	return tool
end

-- the bug spray can
local function can(name: string, size: Vector3, color: Color3, cf: CFrame, mesh: Enum.MeshType?, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	quiet(p)
	if mesh then
		local m = Instance.new("SpecialMesh")
		m.MeshType = mesh
		m.Parent = p
	end
	p.Parent = parent
	return p
end
local function makeSpray(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "BugSpray"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "Bug Spray (hold to spray)"
	tool:SetAttribute("Toy", "Spray")
	local body = can(
		"Handle",
		Vector3.new(0.75, 1.7, 0.75),
		Color3.fromRGB(70, 200, 90),
		CFrame.new(),
		Enum.MeshType.Cylinder,
		tool
	)
	local function deco(name, size, color, offset, mesh)
		local p = can(name, size, color, body.CFrame * offset, mesh, body)
		local w = Instance.new("WeldConstraint")
		w.Part0 = body
		w.Part1 = p
		w.Parent = p
		return p
	end
	deco(
		"Label",
		Vector3.new(0.78, 0.55, 0.78),
		Color3.fromRGB(255, 255, 255),
		CFrame.new(0, 0.05, 0),
		Enum.MeshType.Cylinder
	)
	deco(
		"Bug",
		Vector3.new(0.3, 0.3, 0.06),
		Color3.fromRGB(225, 45, 45),
		CFrame.new(0, 0.05, -0.38),
		Enum.MeshType.Sphere
	)
	deco("Cap", Vector3.new(0.62, 0.4, 0.62), Color3.fromRGB(230, 60, 60), CFrame.new(0, 0.95, 0), Enum.MeshType.Sphere)
	local nozzle =
		deco("Nozzle", Vector3.new(0.18, 0.16, 0.26), Color3.fromRGB(25, 25, 30), CFrame.new(0, 1.08, -0.2), nil)
	local tip = Instance.new("Attachment")
	tip.Name = "Tip"
	tip.Position = Vector3.new(0, 0, -0.14)
	tip.Parent = nozzle
	tool.Grip = CFrame.new(0, -0.15, 0)
	return tool
end

local function fruitLook(tier: number, size: number): BasePart
	tier = math.clamp(tier, 1, #Config.Trees)
	return FruitModels.Make(tier, Config.Trees[tier], nil, size)
end

local function makeFruit(tier: number): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Fruit"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.ToolTip = "Throw your " .. (Config.Trees[math.clamp(tier, 1, #Config.Trees)].Fruit or "fruit")
	tool:SetAttribute("Toy", "Fruit")
	tool:SetAttribute("Tier", tier)
	local body = fruitLook(tier, T.Throw.Size)
	quiet(body)
	for _, d in body:GetDescendants() do
		if d:IsA("BasePart") then
			quiet(d)
		end
	end
	body.Name = "Handle"
	body.Parent = tool
	tool.Grip = CFrame.new(0, 0, 0)
	return tool
end

local function give(player: Player)
	local bp = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 10)
	local char = player.Character
	if not bp then
		return
	end
	local function has(name: string): Tool?
		local t = bp:FindFirstChild(name) or (char and char:FindFirstChild(name))
		return t and t:IsA("Tool") and t or nil
	end
	if not has("Bat") then
		local bat = makeBat()
		if bat then
			bat.Parent = bp
		end
	end
	if not has("BugSpray") then
		makeSpray().Parent = bp
	end
	local tier = math.max(1, player:GetAttribute("TreeTier") or 1)
	local old = has("Fruit")
	if old and old:GetAttribute("Tier") == tier then
		return
	end
	local held = old ~= nil and old.Parent == char
	if old then
		old:Destroy()
	end
	local fruit = makeFruit(tier)
	fruit.Parent = bp
	if held and char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:EquipTool(fruit) -- a new skin the moment you Evolve
		end
	end
end

-- the throw (flown by the server)
local function finite(v: Vector3): boolean
	return v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e6
end

-- shortest distance from point p to the segment a-b
local function segDist(p: Vector3, a: Vector3, b: Vector3): number
	local ab = b - a
	local len2 = ab:Dot(ab)
	if len2 < 1e-6 then
		return (p - a).Magnitude
	end
	local t = math.clamp((p - a):Dot(ab) / len2, 0, 1)
	return (p - (a + ab * t)).Magnitude
end

-- `aim` = the point you clicked / tapped: the fruit flies a low arc that lands right there
local function throw(player: Player, aim: any)
	if typeof(aim) ~= "Vector3" or not finite(aim) then
		return
	end
	local t = os.clock()
	if t - (lastThrow[player] or 0) < T.Throw.Cooldown * 0.85 then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tool = char and char:FindFirstChild("Fruit")
	if not (root and tool) then
		return
	end
	lastThrow[player] = t
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local from = hand and (hand :: BasePart).Position or root.Position + Vector3.new(0, 1.5, 0)
	local d = aim - from
	if d.Magnitude < 1 then
		d = root.CFrame.LookVector * 20
	end
	if d.Magnitude > T.Throw.Range then
		d = d.Unit * T.Throw.Range
	end
	from += d.Unit * 1.2
	local tier = math.max(1, tool:GetAttribute("Tier") or 1)
	local proj = fruitLook(tier, T.Throw.Size)
	proj.Anchored = true
	for _, d in proj:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false -- (welded to the anchored body: they follow it, like a tree fruit)
			d.Massless = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		end
	end
	proj.CanCollide = false
	proj.CanQuery = false
	proj.CanTouch = false
	FruitModels.MoveTo(proj, CFrame.new(from))
	proj.Parent = flying
	local color = Config.Trees[math.clamp(tier, 1, #Config.Trees)].FruitColor or Color3.fromRGB(220, 60, 50)

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local ignore: { Instance } = { flying }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(ignore, p.Character) -- never hits a player
		end
	end
	local bugs = workspace:FindFirstChild("SkyTreeBugs")
	if bugs then
		table.insert(ignore, bugs)
	end
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = false

	local pos = from
	-- the arc that reaches the aim point: time = distance / Speed, plus the lift gravity takes back
	local tau = math.clamp(d.Magnitude / T.Throw.Speed, 0.12, 1.2)
	local vel = d / tau + Vector3.new(0, 0.5 * T.Throw.Gravity * tau, 0)
	local born = os.clock()
	local spin = 0
	local conn
	local function finish(at: Vector3)
		if conn then
			conn:Disconnect()
			conn = nil
		end
		proj:Destroy()
		fx:FireAllClients("Splat", at, color)
	end
	conn = RunService.Heartbeat:Connect(function(dt)
		if not proj.Parent then
			if conn then
				conn:Disconnect()
			end
			return
		end
		local nextPos = pos + vel * dt
		vel += Vector3.new(0, -T.Throw.Gravity * dt, 0)
		-- one of YOUR bugs on the way? (bugs are animated on the clients: check their real path)
		local now = workspace:GetServerTimeNow()
		if player.Parent then
			for _, bug in BugService.BugsOf(player) do
				local bp = BugPath.Position(bug, now)
				if bp and segDist(bp, pos, nextPos) <= T.Throw.HitRadius then
					if BugService.Swat(player, bug, "Fruit") then
						finish(bp)
						return
					end
				end
			end
		end
		local hit = workspace:Raycast(pos, nextPos - pos, params)
		if hit then
			local dummies = RagdollService.DummyFolder()
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			while model and model.Parent and model.Parent ~= dummies and model.Parent:IsA("Model") do
				model = model.Parent :: Model
			end
			if dummies and model and model.Parent == dummies and player.Parent then
				local flat = Vector3.new(vel.X, 0, vel.Z)
				flat = flat.Magnitude > 0.1 and flat.Unit or Vector3.xAxis
				local part = hit.Instance:IsA("BasePart") and hit.Instance.Parent == model and hit.Instance
					or model:FindFirstChild("UpperTorso")
					or model:FindFirstChild("HumanoidRootPart")
				if part then
					RagdollService.ToyHit(player, model, part :: BasePart, flat, T.Throw.Push, T.Throw.Up)
				end
			end
			finish(hit.Position)
			return
		end
		pos = nextPos
		spin += dt * 12
		proj.CFrame = CFrame.new(pos) * CFrame.Angles(spin, spin * 0.6, 0)
		if os.clock() - born > T.Throw.Life then
			finish(pos)
		end
	end)
end

function ToyService.Start(remotes: Folder)
	remote = Instance.new("RemoteEvent")
	remote.Name = "Toys"
	remote.Parent = remotes
	fx = Instance.new("RemoteEvent")
	fx.Name = "ToysFx"
	fx.Parent = remotes
	flying = Instance.new("Folder")
	flying.Name = "SkyTreeThrown"
	flying.Parent = workspace

	remote.OnServerEvent:Connect(function(player, action, a)
		if action == "Throw" then
			throw(player, a)
		end
	end)

	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			task.defer(give, player)
		end)
		if player.Character then
			task.defer(give, player)
		end
		player:GetAttributeChangedSignal("TreeTier"):Connect(function()
			give(player) -- a new fruit skin every Evolve
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		lastThrow[p] = nil
	end)
end

return ToyService
