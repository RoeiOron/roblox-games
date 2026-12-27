--!strict
-- Draws a plate: its slots, the pancakes on them, the sign and the lock dome.
-- It knows nothing about rules or saves, so players and bots share it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local PancakeSettings = require(Shared.settings.Pancakes)
local PlateSettings = require(Shared.settings.Plates)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)
local WorldSigns = require(Shared.logic.WorldSigns)
local PancakeLook = require(Shared.visuals.PancakeLook)

local PlateDisplay = {}
local rng = Random.new()

local SLOT_SPACING = 5.6
local LYING = CFrame.Angles(0, 0, math.rad(90))
local TEXT_OUTLINE = Color3.fromRGB(40, 20, 10)

-- Who may sell from this plate, and what happens when they do.
export type Seller = { player: Player, sell: (slot: number, all: boolean) -> () }

function PlateDisplay.signLabel(plate: BasePart): TextLabel?
	local bb = plate:FindFirstChild("Sign") :: BillboardGui?
	return bb and bb:FindFirstChildOfClass("TextLabel")
end

function PlateDisplay.setSign(plate: BasePart, text: string)
	local label = PlateDisplay.signLabel(plate)
	if label then
		label.Text = text
	end
end

function PlateDisplay.showDome(plate: BasePart, visible: boolean)
	local dome = plate:FindFirstChild("Dome") :: BasePart?
	if dome then
		dome.Transparency = if visible then 0 else 1
	end
end

function PlateDisplay.setRimColor(plate: BasePart, color: Color3)
	local rim = plate:FindFirstChild("Rim") :: BasePart?
	if rim then
		rim.Color = color
	end
end

-- Back to an empty plate that anyone can get.
function PlateDisplay.reset(plate: BasePart)
	plate:SetAttribute("Owner", 0)
	plate:SetAttribute("LockedUntil", 0)
	PlateDisplay.setRimColor(plate, Color3.fromRGB(200, 205, 215))
	PlateDisplay.setSign(plate, "FREE PLATE")
	PlateDisplay.showDome(plate, false)
	local folder = plate:FindFirstChild("Slots") :: Folder?
	if folder then
		folder:ClearAllChildren()
	end
end

-- Slot 1 is in the middle, then rings of 6, 12 and 18.
local function slotPosition(center: Vector3, i: number): Vector3
	if i == 1 then
		return center
	end
	local ring, first = 1, 2
	while i >= first + 6 * ring do
		first += 6 * ring
		ring += 1
	end
	local count = 6 * ring
	local a = (i - first) / count * math.pi * 2 + (ring % 2) * (math.pi / count)
	local r = SLOT_SPACING * ring
	return Vector3.new(center.X + math.cos(a) * r, center.Y, center.Z + math.sin(a) * r)
end

local function flatPart(
	name: string,
	thickness: number,
	diameter: number,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(thickness, diameter, diameter)
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function floatingLabel(
	parent: BasePart,
	width: number,
	height: number,
	offsetY: number,
	maxDistance: number
): BillboardGui
	local bb = Instance.new("BillboardGui")
	bb.Size = WorldSigns.size(width, height)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.MaxDistance = maxDistance
	bb.LightInfluence = 0
	bb.Parent = parent
	return bb
end

local function textRow(parent: BillboardGui, y: number, height: number, text: string, color: Color3, outline: number)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, height)
	l.Position = UDim2.fromScale(0, y)
	l.BackgroundTransparency = 1
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeColor3 = TEXT_OUTLINE
	l.TextStrokeTransparency = outline
	l.Parent = parent
end

local function drawPancake(folder: Folder, position: Vector3, kind: string)
	local color, material, scale = PancakeKinds.style(kind)
	local rarity, rarityColor = PancakePrices.rarity(kind)
	flatPart(
		"RarityRing",
		0.2,
		4.6,
		CFrame.new(position + Vector3.new(0, 0.55, 0)) * LYING,
		rarityColor,
		Enum.Material.Neon
	).Parent =
		folder

	-- One thick pancake per slot, so selling one visibly removes one.
	local diameter = PancakeSettings.RADIUS * 2 * scale * 2.2
	local thickness = PancakeSettings.THICKNESS * scale * 2.2 * PlateSettings.SLOT_PANCAKE_SCALE
	local offset = Vector3.new(rng:NextNumber(-0.15, 0.15), 0.7 + thickness / 2, rng:NextNumber(-0.15, 0.15))
	local cframe = CFrame.new(position + offset) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(90))
	local pancake = flatPart(kind, thickness, diameter, cframe, PancakeKinds.tone(color, 1), material)
	pancake.CastShadow = false
	PancakeLook.addPicture(pancake, kind)
	PancakeLook.addSparkles(pancake, kind)
	pancake.Parent = folder

	local bb = floatingLabel(pancake, 150, 44, 1.6, 35)
	textRow(bb, 0, 0.55, PancakeKinds.name(kind), Color3.new(1, 1, 1), 0.45)
	textRow(bb, 0.55, 0.45, ("%s  +$%s/s"):format(rarity, Format.short(PancakePrices.income(kind))), rarityColor, 0.45)
	if rarity == "MYTHIC" or rarity == "DIVINE" then
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 8
		light.Brightness = 1
		light.Parent = pancake
	end
end

local function sellPrompt(
	pedestal: BasePart,
	name: string,
	kind: string,
	action: string,
	key: Enum.KeyCode,
	hold: number,
	offsetY: number
): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = PancakeKinds.name(kind)
	prompt.KeyboardKeyCode = key
	prompt.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow -- both buttons at once, so phones can tap either
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = 7
	prompt.RequiresLineOfSight = false
	prompt.UIOffset = Vector2.new(0, offsetY)
	prompt.Parent = pedestal
	return prompt
end

local function addSellPrompts(pedestal: BasePart, kinds: { string }, slot: number, seller: Seller)
	local kind = kinds[slot]
	local same = 0
	for _, k in ipairs(kinds) do
		if k == kind then
			same += 1
		end
	end
	local price = PancakePrices.sellPrice(kind)
	local one =
		sellPrompt(pedestal, "SellOne", kind, ("Sell 1  $%s"):format(Format.short(price)), Enum.KeyCode.Q, 0.4, -40)
	one.Triggered:Connect(function(who: Player)
		if who == seller.player then
			seller.sell(slot, false)
		end
	end)
	if same > 1 then
		local all = sellPrompt(
			pedestal,
			"SellAll",
			kind,
			("Sell all %d  $%s"):format(same, Format.short(price * same)),
			Enum.KeyCode.R,
			0.6,
			40
		)
		all.Triggered:Connect(function(who: Player)
			if who == seller.player then
				seller.sell(slot, true)
			end
		end)
	end
end

-- Redraws every slot. seller = nil means nobody can sell here (bots).
function PlateDisplay.drawSlots(plate: BasePart, kinds: { string }, slotCount: number, seller: Seller?)
	local folder = plate:FindFirstChild("Slots") :: Folder
	folder:ClearAllChildren()
	for i = 1, math.max(slotCount, #kinds) do
		local position = slotPosition(plate.Position, i)
		local kind = kinds[i]
		local pedestal = flatPart(
			"Slot" .. i,
			0.5,
			5,
			CFrame.new(position + Vector3.new(0, 0.25, 0)) * LYING,
			Color3.fromRGB(232, 222, 205),
			Enum.Material.SmoothPlastic
		)
		pedestal:SetAttribute("Slot", i)
		pedestal:SetAttribute("Kind", kind)
		pedestal.Parent = folder
		if kind then
			drawPancake(folder, position, kind)
			if seller then
				addSellPrompts(pedestal, kinds, i, seller)
			end
		else
			textRow(floatingLabel(pedestal, 60, 22, 1, 30), 0, 1, "#" .. i, Color3.fromRGB(205, 195, 175), 0.5)
		end
	end
end

return PlateDisplay
