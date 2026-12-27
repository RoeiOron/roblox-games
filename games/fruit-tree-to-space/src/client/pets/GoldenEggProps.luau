--!strict
-- Golden eggs shown in the stalls.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local PetCards = require(script.Parent.PetCards)
local GoldenEggEvent = require(script.Parent.GoldenEggEvent)
local HatchStage = require(script.Parent.HatchStage)

local GoldenEggProps = {}

-- THE GOLDEN EGG EVENT IN THE WORLD: while it's on, a big spinning golden egg floats over every
-- Egg stall (plots + the Sky / Space markets; only on this client) with the real countdown, and
-- ONE arrow points you to your plot's stall.
local goldenFolder = Instance.new("Folder")
goldenFolder.Name = "GoldenEggProps"
goldenFolder.Parent = workspace
local goldenProps: { [Instance]: { model: Model, label: TextLabel, base: Vector3 } } = {}
local guidedFor = 0 -- the Golden Egg event (its end time) we already pointed you to

local function addGoldenProp(stall: Model)
	-- the stall's floor's first egg, painted gold
	local key = Config.FloorEggs(stall:GetAttribute("Floor") or 1)[1]
	local src = HatchStage.eggModels and key and HatchStage.eggModels:FindFirstChild(key)
	local m: Model
	if src then
		m = src:Clone()
	else -- no model: a plain egg shape
		m = Instance.new("Model")
		local p = Instance.new("Part")
		p.Size = Vector3.new(2.6, 3.6, 2.6)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
		p.Parent = m
		m.PrimaryPart = p
	end
	PetCards.goldify(m)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = true, false, false, false, false
		elseif d:IsA("ParticleEmitter") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	pcall(function()
		m:ScaleTo(2.2)
	end)
	local _, size = m:GetBoundingBox()
	local core = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart", true)
	if not core then
		m:Destroy()
		return
	end
	local light = Instance.new("PointLight")
	light.Color = Config.GoldenEgg.Color
	light.Brightness = 2.5
	light.Range = 20
	light.Parent = core
	local sp = Instance.new("ParticleEmitter")
	sp.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sp.Color = ColorSequence.new(Config.GoldenEgg.Color, Color3.new(1, 1, 1))
	sp.LightEmission = 1
	sp.Rate = 14
	sp.Lifetime = NumberRange.new(0.8, 1.5)
	sp.Speed = NumberRange.new(1.5, 4)
	sp.SpreadAngle = Vector2.new(180, 180)
	sp.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	sp.Parent = core
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 60)
	bb.StudsOffsetWorldSpace = Vector3.new(0, size.Y / 2 + 3, 0)
	bb.MaxDistance = 400
	bb.LightInfluence = 0
	bb.Parent = core
	local l = PetCards.label(bb, "✨ GOLDEN EGGS", UDim2.fromScale(1, 1), UDim2.new(), 34, PetCards.rgb(255, 230, 110))
	m.Parent = goldenFolder
	local _, stallSize = stall:GetBoundingBox()
	goldenProps[stall] = {
		model = m,
		label = l,
		base = stall:GetPivot().Position + Vector3.new(0, math.max(8, stallSize.Y * 0.5 + 3) + size.Y / 2, 0),
	}
end

RunService.RenderStepped:Connect(function()
	if next(goldenProps) == nil then
		return
	end
	local t = os.clock()
	for _, p in goldenProps do
		p.model:PivotTo(CFrame.new(p.base + Vector3.new(0, math.sin(t * 2) * 0.8, 0)) * CFrame.Angles(0, t * 1.4, 0))
	end
end)

-- every Egg stall we can see right now: one on each plot + one in the Sky and Space markets
local function eggStalls(): { Model }
	local list = {}
	local world = workspace:FindFirstChild("World")
	local plots = world and world:FindFirstChild("Plots")
	if plots then
		for _, pl in plots:GetChildren() do
			local s = pl:FindFirstChild("EggStall")
			if s and s:IsA("Model") then
				table.insert(list, s)
			end
		end
	end
	local layers = world and world:FindFirstChild("Layers")
	if layers then
		for _, layer in layers:GetChildren() do
			local market = layer:FindFirstChild("Market")
			local s = market and market:FindFirstChild("EggStall")
			if s and s:IsA("Model") then
				table.insert(list, s)
			end
		end
	end
	return list
end

task.spawn(function()
	while true do
		local left = GoldenEggEvent.goldenLeft()
		if left > 0 then
			for _, stall in eggStalls() do -- stalls stream in and out
				if not goldenProps[stall] then
					addGoldenProp(stall)
				end
			end
			for stall, p in goldenProps do
				if not stall.Parent then
					p.model:Destroy()
					goldenProps[stall] = nil
				else
					p.label.Text = "✨ GOLDEN EGGS  " .. PetCards.clock(left)
				end
			end
			-- once per Golden Egg event: an arrow to the Egg stall of the floor you're on
			-- (Earth = your plot's stall)
			local id = math.floor(workspace:GetAttribute("GoldenEggUntil") or 0)
			if
				guidedFor ~= id
				and (PetCards.attr("TreeTier") or 0) >= 1
				and PetCards.attr("EggsRestricted") ~= true
			then
				guidedFor = id
				local world = workspace:FindFirstChild("World")
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local here = root and Config.FloorAtY(root.Position.Y) or 1
				local stall
				if here >= 2 then
					local layers = world and world:FindFirstChild("Layers")
					local layer = layers and layers:FindFirstChild(Config.EggFloors[here].Name)
					local market = layer and layer:FindFirstChild("Market")
					stall = market and market:FindFirstChild("EggStall")
				else
					local plots = world and world:FindFirstChild("Plots")
					local mine = plots and plots:FindFirstChild("Plot" .. tostring(PetCards.attr("PlotIndex")))
					stall = mine and mine:FindFirstChild("EggStall")
				end
				local guide = ClientEvents.find("GuideTo")
				if stall and guide and guide:IsA("BindableEvent") then
					guide:Fire(stall:GetPivot().Position, "✨ Golden Eggs!", 12)
				end
			end
		elseif next(goldenProps) ~= nil then
			for _, p in goldenProps do
				p.model:Destroy()
			end
			table.clear(goldenProps)
		end
		task.wait(1)
	end
end)

return GoldenEggProps
