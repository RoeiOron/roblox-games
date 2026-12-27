--!strict
-- Bottles. The bottle is a Model (ServerStorage.BottleModels.<BottleId>, PrimaryPart "Handle") welded
-- to the character's RightHand. Not a Tool, so there is no backpack.
-- Walk onto a BottlePad (tag Config.Tags.BottlePad, Attribute BottleIndex): buy it if you have the FIZZ (Config.Bottles[i].Price),
-- equip it if you own it. Bottles are kept forever (also on Rebirth). Fizz is the one grind stat: a better bottle = more Fizz per
-- shake + more flight fuel; the price must fit under the Fizz cap of the rebirth it is meant for (see Config.Bottles).
-- Not enough Fizz -> toast + MonetizationService.OfferFizzFor (smart Fizz Pack prompt); price above the cap -> "rebirth first" toast.
--
-- Remotes (for the Bottles panel later): BuyBottle(index), EquipBottle(index)
-- API
--   BottleService.Buy(player, index) -> boolean      buys a bottle you don't own yet (equips it if it is better than the equipped one)
--   BottleService.Equip(player, index) -> boolean    equips a bottle you own
--   BottleService.Refresh(player)                    rebuilds the model in the hand (after respawn / equip)
--   BottleService.ApplySize(player, animate?, force?) the bottle's size level (Config.BottleSize) from the Fizz bar: model scale,
--                                                    hand / beside-you placement, player attributes BottleLevel / BottleLevels
-- Size levels: the bottle grows in visible steps as the Fizz bar fills (level = floor(Levels x Fizz /
-- FizzCap), a full bar = MAX) and deflates on a rebirth. Big bottles stand beside you (welded to the
-- root part). The weld attribute BaseC0 tells the clients where the bottle rests (ShakeController
-- jiggles around it, BottleFxController trembles it). While the bottle is hugged in flight (weld
-- attribute Hugged) FlightService owns its size and calls ApplySize again after the landing.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local BottleService = { Priority = 11 }

local HOLD = Config.BottleHold
local SIZE = Config.BottleSize

local lastTouch: { [Player]: { [BasePart]: number } } = {}
local refreshing: { [Player]: number } = {} -- latest refresh id per player, so an older refresh gives up
local connections: { [Instance]: RBXScriptConnection } = {}

-- Helpers
local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

local function validIndex(index: any): boolean
	return RemoteService.Is.Integer(index, 1, #Config.Bottles)
end

local function playerFromPart(part: BasePart): Player?
	local current: Instance? = part
	while current and current ~= workspace do
		local player = Players:GetPlayerFromCharacter(current :: Model)
		if player then
			return player
		end
		current = current.Parent
	end
	return nil
end

-- Size levels (Config.BottleSize)
type SizeState = { level: number, token: number }
type Box = { center: Vector3, size: Vector3 }
local sizeState: { [Player]: SizeState } = {}
local boxes: { [string]: Box } = {} -- the bottle's box at scale 1 in Handle space, per bottle Id

local function sizeSpec(bottleId: string): any
	return SIZE.Bottles[bottleId] or SIZE.Default
end

local function equippedBottle(profile: any): any
	return Config.Bottles[profile.equippedBottle] or Config.Bottles[1]
end

local function boxOf(bottleId: string): Box?
	local cached = boxes[bottleId]
	if cached then
		return cached
	end
	local models = ServerStorage:FindFirstChild("BottleModels")
	local template = models and models:FindFirstChild(bottleId)
	if not (template and template:IsA("Model") and template.PrimaryPart) then
		return nil
	end
	local cf, size = template:GetBoundingBox()
	local box = { center = (template.PrimaryPart :: BasePart).CFrame:PointToObjectSpace(cf.Position), size = size }
	boxes[bottleId] = box
	return box
end

-- where a bottle of this scale rests: in the hand (pushed forward as it grows) or, from CarryFromScale on, standing beside you
-- on the ground (welded to the root part: it never swings with the arm and never hides the view ahead)
local function holdAt(character: Model, box: Box, scale: number): (BasePart?, CFrame?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local r15 = humanoid ~= nil and humanoid.RigType == Enum.HumanoidRigType.R15
	local root = character:FindFirstChild("HumanoidRootPart")
	if scale >= SIZE.CarryFromScale and humanoid and root and root:IsA("BasePart") then
		local half = box.size / 2
		local ground = if r15 then -(humanoid.HipHeight + root.Size.Y / 2) else -(root.Size.Y / 2 + 2)
		local x = root.Size.X / 2 + SIZE.CarryGap - (box.center.X - half.X) * scale -- the bottle's left side at your right side
		local y = ground + SIZE.CarryLift - (box.center.Y - half.Y) * scale -- its bottom just above the ground
		local z = SIZE.CarryForward - box.center.Z * scale
		return root, CFrame.new(x, y, z)
	end
	local hand = character:FindFirstChild(if r15 then "RightHand" else "Right Arm")
	if not (hand and hand:IsA("BasePart")) then
		return nil, nil
	end
	local radius = math.max(box.size.X, box.size.Z) / 2
	return hand, HOLD.Grip * CFrame.new(0, 0, -radius * (scale - 1) * SIZE.HandPush)
end

function BottleService.ApplySize(player: Player, animate: boolean?, force: boolean?)
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local bottle = equippedBottle(profile)
	local spec = sizeSpec(bottle.Id)
	local level = Formulas.BottleLevel(profile.fizz, Formulas.FizzCap(profile.rebirths), spec.Levels)
	local state = sizeState[player]
	if not state then
		state = { level = -1, token = 0 }
		sizeState[player] = state
	end
	if level == state.level and not force then
		return
	end
	local previous = state.level
	state.level = level
	state.token += 1
	local token = state.token
	player:SetAttribute("BottleLevels", spec.Levels)
	player:SetAttribute("BottleLevel", level)

	local character = player.Character
	local model = character and character:FindFirstChild(HOLD.ModelName)
	if not (character and model and model:IsA("Model")) then
		return
	end
	local handle = model.PrimaryPart
	local weld = handle and handle:FindFirstChild(HOLD.WeldName)
	if not (handle and weld and weld:IsA("Weld")) or weld:GetAttribute("Hugged") then
		return -- hugged in flight: FlightService owns the size until the landing
	end
	local box = boxOf(bottle.Id)
	if not box then
		return
	end
	local scale = Formulas.BottleScale(level, spec.Levels, spec.MaxScale)
	local part0, c0 = holdAt(character, box, scale)
	if not (part0 and c0) then
		return
	end
	local function place(s: number)
		if math.abs(model:GetScale() - s) > 0.001 then
			model:ScaleTo(s)
		end
		-- ScaleTo also scales the hand weld's offsets: put the bottle back where this size rests
		weld.Part0 = part0
		weld.C0 = c0
		weld.C1 = CFrame.new()
		weld:SetAttribute("BaseC0", c0)
	end
	if animate ~= false and previous >= 0 and level > previous then
		-- a level-up overshoots, then settles (the "inflate" pop everybody sees)
		place(scale * SIZE.PopOvershoot)
		task.delay(SIZE.PopSeconds, function()
			if state.token == token and model.Parent and not weld:GetAttribute("Hugged") then
				place(scale)
			end
		end)
	else
		place(scale)
	end
end

-- Model in the hand
local function handOf(character: Model): BasePart?
	local humanoid = character:WaitForChild("Humanoid", HOLD.HandWaitSeconds) :: Humanoid?
	if not humanoid then
		return nil
	end
	local name = if humanoid.RigType == Enum.HumanoidRigType.R15 then "RightHand" else "Right Arm"
	return character:WaitForChild(name, HOLD.HandWaitSeconds) :: BasePart?
end

function BottleService.Refresh(player: Player)
	local profile = DataService.Get(player)
	local character = player.Character
	if not profile or not character then
		return
	end
	local id = (refreshing[player] or 0) + 1
	refreshing[player] = id

	local hand = handOf(character)
	if not hand or refreshing[player] ~= id or player.Character ~= character then
		return -- left, respawned again or a newer refresh took over
	end

	local old = character:FindFirstChild(HOLD.ModelName)
	if old then
		old:Destroy()
	end

	local bottle = Config.Bottles[profile.equippedBottle] or Config.Bottles[1]
	local models = ServerStorage:FindFirstChild("BottleModels")
	local template = models and models:FindFirstChild(bottle.Id)
	if not (template and template:IsA("Model")) then
		warn(`[BottleService] Missing ServerStorage.BottleModels.{bottle.Id}`)
		return
	end
	local model = template:Clone()
	local handle = model.PrimaryPart
	if not handle then
		warn(`[BottleService] BottleModels.{bottle.Id} has no PrimaryPart`)
		model:Destroy()
		return
	end
	model.Name = HOLD.ModelName
	model:SetAttribute("BottleId", bottle.Id) -- BottleFxController: the fizz colour of this bottle
	for _, descendant in ipairs(model:GetDescendants()) do
		if descendant:IsA("BasePart") then
			descendant.Anchored = false
			descendant.CanCollide = false
			descendant.CanTouch = false
			descendant.CanQuery = false
			descendant.Massless = true
		end
	end
	model:PivotTo(hand.CFrame * HOLD.Grip)

	local weld = Instance.new("Weld")
	weld.Name = HOLD.WeldName
	weld.Part0 = hand
	weld.Part1 = handle
	weld.C0 = HOLD.Grip
	weld.C1 = CFrame.new()
	weld.Parent = handle
	weld:SetAttribute("BaseC0", HOLD.Grip)
	model.Parent = character
	BottleService.ApplySize(player, false, true) -- grow it to the bar's size level at once
end

-- Buy / equip
function BottleService.Equip(player: Player, index: number): boolean
	local profile = DataService.Get(player)
	if not profile or not validIndex(index) or not profile.bottles[index] then
		return false
	end
	if profile.equippedBottle == index then
		return true
	end
	DataService.Update(player, function(p)
		p.equippedBottle = index
	end)
	notify(player, fill(Config.Toasts.BottleEquipped, { name = Config.Bottles[index].Name }), "Good")
	return true
end

function BottleService.Buy(player: Player, index: number): boolean
	local profile = DataService.Get(player)
	if not profile or not validIndex(index) or profile.bottles[index] then
		return false
	end
	local bottle = Config.Bottles[index]
	if bottle.Event then
		return false -- event bottles are bought with the event currency (EventService), never with Fizz
	end
	local bought, balance = false, 0
	DataService.Update(player, function(p)
		-- checked again inside the update so two quick requests can't both spend the same Wins
		if p.bottles[index] or p.wins < bottle.Price then
			return
		end
		p.wins -= bottle.Price
		p.bottles[index] = true
		if Formulas.BottleRank(index) > Formulas.BottleRank(p.equippedBottle) then
			p.equippedBottle = index -- a weaker bottle bought later must never downgrade the one in your hand (event bottles sit at the end)
		end
		bought, balance = true, p.wins
		return "bottles"
	end)
	if not bought then
		notify(player, Config.Toasts.NotEnoughWins, "Error")
		MonetizationService.OfferWinsFor(player, bottle.Price) -- smart prompt (rate-limited inside)
		return false
	end
	notify(player, fill(Config.Toasts.BottleBought, { name = bottle.Name }), "Good")
	TelemetryService.LogEconomy(player, "Sink", "Wins", bottle.Price, balance, "Bottle", "Bottle" .. tostring(index))
	TelemetryService.LogFunnel(player, "FirstBottle")
	return true
end

-- Pads
local function onPadTouched(pad: BasePart, hit: BasePart)
	local player = playerFromPart(hit)
	if not player or not DataService.Get(player) then
		return
	end
	local index = pad:GetAttribute("BottleIndex")
	if not validIndex(index) then
		return
	end
	local touches = lastTouch[player]
	if not touches then
		touches = {}
		lastTouch[player] = touches
	end
	local now = os.clock()
	if now - (touches[pad] or -math.huge) < HOLD.PadCooldown then
		return
	end
	touches[pad] = now

	local profile = DataService.Get(player)
	if profile.bottles[index] then
		BottleService.Equip(player, index)
	else
		BottleService.Buy(player, index)
	end
end

local function bindPad(instance: Instance)
	if not instance:IsA("BasePart") or connections[instance] then
		return
	end
	local pad = instance
	connections[pad] = pad.Touched:Connect(function(hit)
		onPadTouched(pad, hit)
	end)
end

local function unbindPad(instance: Instance)
	local connection = connections[instance]
	if connection then
		connection:Disconnect()
		connections[instance] = nil
	end
end

-- Lifecycle
function BottleService:Init() end

function BottleService:Start()
	local tag = Config.Tags.BottlePad
	for _, pad in ipairs(CollectionService:GetTagged(tag)) do
		bindPad(pad)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(bindPad)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(unbindPad)

	RemoteService.Connect("BuyBottle", function(player, index: any)
		if validIndex(index) then
			BottleService.Buy(player, index)
		end
	end)
	RemoteService.Connect("EquipBottle", function(player, index: any)
		if validIndex(index) then
			BottleService.Equip(player, index)
		end
	end)

	-- the model follows the profile: on load, on respawn and whenever the equipped bottle changes
	local characterWatch: { [Player]: RBXScriptConnection } = {} -- disconnected on PlayerRemoving
	local function watchCharacters(player: Player)
		if characterWatch[player] then
			return
		end
		characterWatch[player] = player.CharacterAdded:Connect(function()
			task.spawn(BottleService.Refresh, player)
		end)
	end
	Players.PlayerAdded:Connect(watchCharacters)
	for _, player in ipairs(Players:GetPlayers()) do
		watchCharacters(player)
	end
	DataService.OnLoaded(function(player)
		task.spawn(BottleService.Refresh, player)
	end)
	DataService.Changed:Connect(function(player, changed)
		if changed.equippedBottle then
			task.spawn(BottleService.Refresh, player)
		elseif changed.fizz or changed.rebirths then
			BottleService.ApplySize(player) -- returns at once unless the size level changed
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastTouch[player] = nil
		refreshing[player] = nil
		sizeState[player] = nil
		local watch = characterWatch[player]
		if watch then
			watch:Disconnect()
			characterWatch[player] = nil
		end
	end)
end

return BottleService
