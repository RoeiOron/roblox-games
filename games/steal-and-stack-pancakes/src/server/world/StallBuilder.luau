--!strict
-- The two market stalls: one sells for coins, one for Robux. Pressing the prompt opens the shop window.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local WorldSettings = require(Shared.settings.World)
local WorldSigns = require(Shared.logic.WorldSigns)

local Server = script.Parent.Parent
local Parts = require(Server.world.Parts)

local StallBuilder = {}
local rgb = Color3.fromRGB
local part = Parts.part

local WIDTH, DEPTH = 12, 8
type Stall = {
	name: string,
	title: string,
	shop: string,
	position: Vector3,
	awning: Color3,
	titleColor: Color3,
	shirt: Color3,
}
type Placer = (number, number, number) -> CFrame -- local X = right, Y = up, -Z = front

local STALLS: { Stall } = {
	{
		name = "CoinShop",
		title = "Shop",
		shop = "coins",
		position = Vector3.new(-27, 0, 8),
		awning = rgb(70, 150, 230),
		titleColor = rgb(110, 220, 90),
		shirt = rgb(90, 160, 230),
	},
	{
		name = "RobuxShop",
		title = "Robux Shop",
		shop = "robux",
		position = Vector3.new(27, 0, 8),
		awning = rgb(255, 190, 40),
		titleColor = rgb(255, 215, 60),
		shirt = rgb(255, 190, 40),
	},
}

local function buildFloor(model: Model, at: Placer)
	local W, D = WIDTH, DEPTH
	local stone = rgb(205, 208, 214)
	local floor = part({
		Name = "Floor",
		Size = Vector3.new(W + 4, 0.6, D + 4),
		CFrame = at(0, 0.3, 0),
		Color = stone,
		Material = Enum.Material.SmoothPlastic,
		Parent = model,
	})
	local studs = Instance.new("Texture")
	studs.Texture = "rbxassetid://" .. WorldSettings.STUD_TEXTURE
	studs.Face = Enum.NormalId.Top
	studs.StudsPerTileU = WorldSettings.STUD_TILE / 2
	studs.StudsPerTileV = WorldSettings.STUD_TILE / 2
	studs.Transparency = 0.3
	studs.Parent = floor
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part({
				Name = "Corner",
				Size = Vector3.new(1.6, 0.9, 1.6),
				CFrame = at(sx * (W / 2 + 1.2), 0.75, sz * (D / 2 + 1.2)),
				Color = rgb(140, 142, 150),
				Material = Enum.Material.SmoothPlastic,
				Parent = model,
			})
		end
	end
end

local function buildPosts(model: Model, at: Placer, wood: Color3)
	local W, D = WIDTH, DEPTH
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part({
				Name = "Post",
				Size = Vector3.new(0.8, 8.6, 0.8),
				CFrame = at(sx * (W / 2 - 0.4), 4.9, sz * (D / 2 - 0.4)),
				Color = wood,
				Material = Enum.Material.Wood,
				Parent = model,
			})
		end
	end
end

-- U-shaped counter. Returns the front piece, where the prompt goes.
local function buildCounter(model: Model, at: Placer, wood: Color3): BasePart
	local W = WIDTH
	local front: Part? = nil
	for _, seg in ipairs({ { 0, -1.2, W - 1, 1.6 }, { -(W / 2 - 1.2), 0.6, 1.6, 3.6 }, { W / 2 - 1.2, 0.6, 1.6, 3.6 } }) do
		local cx, cz, sx, sz = seg[1], seg[2], seg[3], seg[4]
		local top = part({
			Name = "CounterTop",
			Size = Vector3.new(sx, 0.5, sz),
			CFrame = at(cx, 3.45, cz),
			Color = rgb(165, 170, 180),
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		part({
			Name = "CounterBody",
			Size = Vector3.new(sx - 0.3, 2.6, sz - 0.3),
			CFrame = at(cx, 1.9, cz),
			Color = wood,
			Material = Enum.Material.Wood,
			Parent = model,
		})
		part({
			Name = "Rail",
			Size = Vector3.new(sx - 0.2, 0.3, sz + 0.05),
			CFrame = at(cx, 1.5, cz),
			Color = rgb(120, 75, 40),
			Material = Enum.Material.Wood,
			Parent = model,
		})
		if not front then
			front = top
		end
	end
	return front :: Part
end

local function buildAwning(model: Model, at: Placer, awning: Color3)
	local W, D = WIDTH, DEPTH
	local facing = at(0, 0, 0).Rotation
	local N = 9
	local stripW = (W + 1.4) / N
	local slope = math.rad(14)
	for i = 1, N do
		local x = -(W + 1.4) / 2 + (i - 0.5) * stripW
		local c = if i % 2 == 1 then rgb(250, 250, 252) else awning
		part({
			Name = "Awning",
			Size = Vector3.new(stripW + 0.02, 0.4, D + 2.4),
			CFrame = at(x, 9.6, 0) * CFrame.Angles(-slope, 0, 0),
			Color = c,
			Material = Enum.Material.SmoothPlastic,
			Parent = model,
		})
		local edge = at(x, 9.6, 0) * CFrame.Angles(-slope, 0, 0) * CFrame.new(0, -0.1, -(D + 2.4) / 2)
		part({
			Name = "Scallop",
			Size = Vector3.new(stripW - 0.15, 1.0, 0.3),
			CFrame = CFrame.new(edge.Position + Vector3.new(0, -0.55, 0)) * facing,
			Color = c,
			Material = Enum.Material.SmoothPlastic,
			CanCollide = false,
			Parent = model,
		})
	end
end

local function buildTitle(model: Model, at: Placer, title: string, titleColor: Color3)
	local anchor = part({
		Name = "TitleAnchor",
		Size = Vector3.new(1, 1, 1),
		CFrame = at(0, 13, 0),
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Parent = model,
	})
	local bb = Instance.new("BillboardGui")
	bb.Name = "Title"
	bb.Size = WorldSigns.size(300, 70)
	bb.MaxDistance = 70
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = InterfaceSettings.FONT_WORLD
	t.TextScaled = true
	t.Text = title
	t.TextColor3 = titleColor
	t.TextStrokeColor3 = rgb(25, 45, 20)
	t.TextStrokeTransparency = 0.5
	t.Parent = bb
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 1.5
	stroke.Color = rgb(25, 45, 20)
	stroke.Parent = t
	bb.Parent = anchor
end

local function buildPrompt(counter: BasePart, title: string, shopKey: string)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenShop"
	prompt.ActionText = "Open Shop"
	prompt.ObjectText = title
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Shop", shopKey)
	prompt.Parent = counter
end

local function wearChefHat(npc: Model, head: BasePart)
	local white = rgb(250, 250, 250)
	local hat = part({
		Name = "ChefHat",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.3, 1.5, 1.5),
		CFrame = head.CFrame * CFrame.new(0, 1.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = white,
		Anchored = false,
		CanCollide = false,
		Parent = npc,
	})
	local puff = part({
		Name = "ChefPuff",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1.9, 1.9, 1.9),
		CFrame = head.CFrame * CFrame.new(0, 1.9, 0),
		Color = white,
		Anchored = false,
		CanCollide = false,
		Parent = npc,
	})
	for _, piece in ipairs({ hat, puff }) do
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = piece
		weld.Parent = piece
	end
end

local function addShopkeeper(model: Model, at: Placer, shirt: Color3)
	local ok, npc = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		desc.HeadColor = rgb(255, 220, 180)
		desc.LeftArmColor = rgb(255, 220, 180)
		desc.RightArmColor = rgb(255, 220, 180)
		desc.TorsoColor = shirt
		desc.LeftLegColor = rgb(60, 70, 110)
		desc.RightLegColor = rgb(60, 70, 110)
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	local root = ok and npc and npc:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return -- the stall works without him
	end
	npc.Name = "Shopkeeper"
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	root.Anchored = true
	npc:PivotTo(at(0, 3.6, 1.6))
	local head = npc:FindFirstChild("Head") :: BasePart?
	if head then
		wearChefHat(npc, head)
	end
	for _, d in ipairs(npc:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
	npc.Parent = model
end

local function buildStall(root: Folder, stall: Stall)
	local pos = stall.position
	local base = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0)) -- faces the spawn
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	local wood = rgb(150, 95, 55)
	local model = Instance.new("Model")
	model.Name = stall.name
	buildFloor(model, at)
	buildPosts(model, at, wood)
	local counter = buildCounter(model, at, wood)
	buildAwning(model, at, stall.awning)
	buildTitle(model, at, stall.title, stall.titleColor)
	buildPrompt(counter, stall.title, stall.shop)
	model.Parent = root
	task.spawn(addShopkeeper, model, at, stall.shirt) -- avatar parts load over the network
end

function StallBuilder.build(root: Folder)
	for _, stall in ipairs(STALLS) do
		buildStall(root, stall)
	end
end

return StallBuilder
