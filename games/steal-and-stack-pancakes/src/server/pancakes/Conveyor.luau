--!strict
-- The belt: pancakes roll out of the oven, ride one lap and disappear back inside if nobody buys them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)
local InterfaceSettings = require(Shared.settings.Interface)
local PancakeSettings = require(Shared.settings.Pancakes)
local BeltPath = require(Shared.logic.BeltPath)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakeOdds = require(Shared.logic.PancakeOdds)
local PancakePrices = require(Shared.logic.PancakePrices)
local WorldSigns = require(Shared.logic.WorldSigns)

local Server = script.Parent.Parent
local Luck = require(Server.pancakes.Luck)
local Pickup = require(Server.pancakes.Pickup)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent

local Conveyor = {}
local rng = Random.new()

type Rider = { part: BasePart, t: number, beam: BasePart? } -- t: 0 = leaving the oven, 1 = back inside
local riders: { Rider } = {}
local events: { [string]: Rider } = {} -- the guaranteed "legendary" and "mythic"
local folder: Folder

local Y = ConveyorSettings.TOP + PancakeSettings.THICKNESS / 2
local LYING = CFrame.Angles(0, 0, math.rad(90))

local function tagRow(parent: BillboardGui, y: number, height: number, text: string, color: Color3)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, height)
	l.Position = UDim2.fromScale(0, y)
	l.BackgroundTransparency = 1
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeColor3 = Color3.fromRGB(40, 20, 10)
	l.TextStrokeTransparency = 0
	l.Parent = parent
end

local function priceTag(part: BasePart, kind: string, price: number)
	local rarity, color = PancakePrices.rarity(kind)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag"
	bb.Size = WorldSigns.size(260, 104)
	bb.StudsOffset = Vector3.new(0, 3.6, 0)
	bb.MaxDistance = 60
	bb.LightInfluence = 0
	tagRow(bb, 0, 0.34, PancakeKinds.name(kind), Color3.new(1, 1, 1))
	tagRow(bb, 0.34, 0.3, ("%s  +$%s/s"):format(rarity, Format.short(PancakePrices.income(kind))), color)
	tagRow(bb, 0.64, 0.36, "$" .. Format.short(price), Color3.fromRGB(255, 215, 80))
	bb.Parent = part
end

local function addRider(kind: string, t: number): Rider
	local part = Pickup.create(kind, BeltPath.position(t, Y))
	local price = PancakePrices.price(kind)
	part:SetAttribute("Price", price)
	part:SetAttribute("Carry", true)
	priceTag(part, kind, price)
	part.Parent = folder
	local rider: Rider = { part = part, t = t, beam = nil }
	table.insert(riders, rider)
	return rider
end

local function addRandomRider(t: number)
	addRider(PancakeOdds.rollForBelt(rng, Luck.multiplier()), t)
end

local function isEvent(rider: Rider): boolean
	for _, r in pairs(events) do
		if r == rider then
			return true
		end
	end
	return false
end

local function isTaken(rider: Rider): boolean
	return not rider.part.Parent or rider.part:GetAttribute("Taken") == true
end

local function forget(rider: Rider)
	if rider.beam then
		rider.beam:Destroy()
	end
	for name, r in pairs(events) do
		if r == rider then
			events[name] = nil
		end
	end
end

-- A guaranteed spawn has a tall beam, so the whole server can find it.
function Conveyor.spawnEvent(name: string, kind: string)
	Conveyor.clearEvent(name)
	local rider = addRider(kind, 0)
	local beam = Instance.new("Part")
	beam.Name = "EventBeam"
	beam.Shape = Enum.PartType.Cylinder
	beam.Size = Vector3.new(120, 2, 2)
	beam.Color = rider.part.Color
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.4
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Parent = folder
	rider.beam = beam
	events[name] = rider
end

function Conveyor.eventOnBelt(name: string): boolean
	local rider = events[name]
	return rider ~= nil and not isTaken(rider)
end

function Conveyor.clearEvent(name: string)
	local rider = events[name]
	if rider then
		if not isTaken(rider) then
			rider.part:Destroy()
		end
		forget(rider)
	end
end

local function fillBelt()
	local n = math.floor(ConveyorSettings.PANCAKES / 2)
	for i = 1, n do
		addRandomRider(0.08 + (i - 1) / n * 0.84) -- only the part outside the oven
	end
end

local function newBatch()
	for i = #riders, 1, -1 do
		if not isEvent(riders[i]) then
			riders[i].part:Destroy()
			table.remove(riders, i)
		end
	end
	fillBelt()
	Notify:FireAllClients("🥞 NEW BATCH on the belt! Fresh pancakes with new rarities", "event")
	Sfx:FireAllClients("restock")
end

local function moveRiders(dt: number)
	local step = ConveyorSettings.SPEED / BeltPath.LENGTH * dt
	for i = #riders, 1, -1 do
		local rider = riders[i]
		rider.t += step
		if isTaken(rider) or rider.t >= 1 then
			rider.part:Destroy()
			forget(rider)
			table.remove(riders, i)
			continue
		end
		local position = BeltPath.position(rider.t, Y)
		rider.part.CFrame = CFrame.new(position) * LYING
		if rider.beam then
			rider.beam.CFrame = CFrame.new(position + Vector3.new(0, 62, 0)) * LYING
		end
	end
end

local function hasRoom(): boolean
	local n = #riders
	for _ in pairs(events) do
		n -= 1
	end
	return n < ConveyorSettings.PANCAKES
end

function Conveyor.init()
	folder = Instance.new("Folder")
	folder.Name = "Belt"
	folder.Parent = workspace.Pancakes
	fillBelt()

	task.spawn(function()
		while true do
			workspace:SetAttribute("BeltResetAt", os.time() + ConveyorSettings.NEW_BATCH_EVERY)
			task.wait(ConveyorSettings.NEW_BATCH_EVERY)
			newBatch()
		end
	end)

	local refillAt = 0
	RunService.Heartbeat:Connect(function(dt)
		moveRiders(dt)
		if os.clock() >= refillAt then
			refillAt = os.clock() + ConveyorSettings.REFILL
			if hasRoom() then
				addRandomRider(0)
			end
		end
	end)
end

return Conveyor
