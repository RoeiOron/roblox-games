--!strict
--[[
	BackBasket — a basket on EVERY player's back that fills up with their fruit.

	CLIENT-ONLY cosmetics: each client builds the baskets itself, so there are no server parts and
	no network traffic per fruit. Everything it needs is already replicated as Player attributes
	(the server owns them): BagCapacity -> size: 2 / 4 / 8 small, 16 bigger, 32, 64 biggest
	BasketStyle -> the look. Built by ReplicatedStorage.SkyTree.BasketLook (the same builder the
	Shop / info card previews use). FruitCount -> how many fruit balls show (one per fruit, max 8
	balls; FruitTop = FULL) TreeTier -> fruit color (Config.Trees[tier].FruitColor)

	LIGHT FOR MOBILE: ~11 parts + 9 balls per player (striped styles a few more), all Massless,
	no collision, no queries (camera + raycasts ignore them), no shadows, welded ONCE. No
	per-frame code: a fruit change only flips Transparency on balls that already exist.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local BasketLook = require(ReplicatedStorage.SkyTree.Shared.visuals.BasketLook)

local BALLS = BasketLook.BALLS
local STRAP = Color3.fromRGB(105, 66, 34)

type Rig = { model: Model, balls: { BasePart }, extra: BasePart, color: Color3?, conn: RBXScriptConnection? }
local rigs: { [Player]: Rig } = {}
local rebuildSoon: { [Player]: () -> () } = {}

local function fruitColor(plr: Player): Color3
	local tier = math.clamp(plr:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
	return Config.Trees[tier].FruitColor
end

local function clear(plr: Player)
	local rig = rigs[plr]
	if rig then
		if rig.conn then
			rig.conn:Disconnect()
		end
		rig.model:Destroy()
		rigs[plr] = nil
	end
end

-- Show the right number of fruit (and the right color)
local function refresh(plr: Player)
	local rig = rigs[plr]
	if not rig then
		return
	end
	local cap = math.max(1, plr:GetAttribute("BagCapacity") or Config.Bag.StartCapacity)
	local count = math.max(0, plr:GetAttribute("FruitCount") or 0)
	-- One ball per fruit for the first 8, in EVERY basket size. The old "fill %" rule meant a
	-- 64 basket showed one ball for fruit 1..8 (ceil(count / 64 * 8) = 1), so picking looked broken.
	-- Past 8 fruit the pile is full; the heaped FruitTop still marks FULL below.
	local shown = math.min(count, BALLS)
	for i, b in rig.balls do
		b.Transparency = i <= shown and 0 or 1
	end
	rig.extra.Transparency = count >= cap and 0 or 1 -- FULL: heaped up over the rim
	local color = fruitColor(plr)
	if rig.color ~= color then
		rig.color = color
		for _, b in rig.balls do
			b.Color = color
		end
		rig.extra.Color = color
	end
end

local function build(plr: Player)
	clear(plr)
	local char = plr.Character
	local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
	if not (torso and torso:IsA("BasePart")) then
		return -- not loaded / streamed out yet: ChildAdded below builds it later
	end
	local cap = plr:GetAttribute("BagCapacity") or Config.Bag.StartCapacity
	local style = BasketLook.Valid(plr:GetAttribute("BasketStyle"))
	local s, _, H, D = BasketLook.Dims(cap)
	local ts = torso.Size
	-- torso space: +Z is the player's BACK. Rim sits just above the shoulders.
	local center = torso.CFrame * CFrame.new(0, ts.Y / 2 + 0.1 * s - H / 2, ts.Z / 2 + D / 2 + 0.02)

	local model = Instance.new("Model")
	model.Name = "BackBasket"
	local color = fruitColor(plr)
	local built = BasketLook.Build(model, center, cap, style, color, true)
	local parts = built.parts

	-- straps over the shoulders and down the chest (sized to the torso, not the basket)
	local sx = ts.X * 0.28
	for _, side in { -1, 1 } do
		local a = BasketLook.Part(model, "Strap", Vector3.new(0.22, 0.1, ts.Z + 0.12), STRAP, Enum.Material.Fabric)
		a.CFrame = torso.CFrame * CFrame.new(side * sx, ts.Y / 2 + 0.05, 0)
		local b = BasketLook.Part(model, "StrapFront", Vector3.new(0.22, ts.Y * 0.55, 0.1), STRAP, Enum.Material.Fabric)
		b.CFrame = torso.CFrame * CFrame.new(side * sx, ts.Y * 0.225, -(ts.Z / 2 + 0.05))
		table.insert(parts, a)
		table.insert(parts, b)
	end

	-- in the character -> the camera fades it in first person like the rest of the body
	model.Parent = char
	for _, p in parts do
		local w = Instance.new("WeldConstraint")
		w.Part0 = torso
		w.Part1 = p
		w.Parent = p
	end

	local rig: Rig = { model = model, balls = built.balls, extra = built.extra, color = color }
	-- avatar scaling changes the torso size after spawn -> fit again
	rig.conn = torso:GetPropertyChangedSignal("Size"):Connect(function()
		local again = rebuildSoon[plr]
		if again then
			again()
		end
	end)
	rigs[plr] = rig
	refresh(plr)
end

local function track(plr: Player)
	-- several changes in one frame (spawn, avatar load, scaling) = ONE rebuild
	local pending = false
	local function again()
		if pending then
			return
		end
		pending = true
		task.defer(function()
			pending = false
			if plr.Parent then
				build(plr)
			end
		end)
	end
	rebuildSoon[plr] = again

	local function onCharacter(char: Model)
		again()
		-- the avatar loader (or streaming) can add/replace the torso after spawn
		char.ChildAdded:Connect(function(child)
			if child.Name == "UpperTorso" or child.Name == "Torso" then
				again()
			end
		end)
	end
	plr.CharacterAdded:Connect(onCharacter)
	if plr.Character then
		onCharacter(plr.Character)
	end

	plr:GetAttributeChangedSignal("BagCapacity"):Connect(again) -- new size
	plr:GetAttributeChangedSignal("BasketStyle"):Connect(again) -- new style
	plr:GetAttributeChangedSignal("FruitCount"):Connect(function()
		refresh(plr)
	end)
	plr:GetAttributeChangedSignal("TreeTier"):Connect(function()
		refresh(plr)
	end)
end

Players.PlayerAdded:Connect(track)
for _, plr in Players:GetPlayers() do
	track(plr)
end
Players.PlayerRemoving:Connect(function(plr)
	clear(plr)
	rebuildSoon[plr] = nil
end)

return nil
