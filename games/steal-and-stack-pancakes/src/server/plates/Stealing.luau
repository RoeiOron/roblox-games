--!strict
-- Stealing: stand on a pancake on an unlocked plate until it comes off, then run home with it.
-- Leaving it, getting hit or the owner locking in time cancels the robbery.
-- The client only says which slot it touches. Distance, timer and result are all checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CarryingSettings = require(Shared.settings.Carrying)
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)
local CarriedStack = require(Server.pancakes.CarriedStack)
local PlateDisplay = require(Server.plates.PlateDisplay)
local Plates = require(Server.plates.Plates)
local Quests = require(Server.quests.Quests)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent
local Sfx = Remotes.Sfx :: RemoteEvent
local GrabRemote = Remotes.Grab :: RemoteEvent

local Stealing = {}

local MAX_SLOT = 64
local HANDS_FULL = "Hands full - bank first, then rob"

-- Bots fill these in, so this module doesn't depend on them.
Stealing.botSlots = nil :: ((BasePart) -> { string }?)?
Stealing.botSteal = nil :: ((BasePart, number, string) -> string?)?

type Target = { plate: BasePart, slot: number, kind: string, position: Vector3 }

local robberyOf: { [Player]: number } = {} -- id of the robbery in progress
local lastId = 0

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- Turns what the client sent into a target, or nil if any of it is wrong.
local function readTarget(thief: Player, plate: any, slot: any): Target?
	if typeof(plate) ~= "Instance" or not plate:IsA("BasePart") or plate.Parent ~= workspace.Plates then
		return nil
	end
	if type(slot) ~= "number" or slot ~= math.floor(slot) or slot < 1 or slot > MAX_SLOT then
		return nil
	end
	local owner = plate:GetAttribute("Owner")
	if owner == thief.UserId or owner == 0 or owner == nil then
		return nil
	end
	local slots = plate:FindFirstChild("Slots")
	local pedestal = slots and slots:FindFirstChild("Slot" .. slot) :: BasePart?
	local kind = pedestal and pedestal:GetAttribute("Kind")
	local root = Characters.root(thief)
	if not pedestal or type(kind) ~= "string" or not root then
		return nil
	end
	-- A little more than the client's range, because its position arrives late.
	if
		flatDistance(root.Position, pedestal.Position) > PlateSettings.STEAL_TOUCH_RANGE + 1.5
		or math.abs(root.Position.Y - pedestal.Position.Y) > 8
	then
		return nil
	end
	return { plate = plate, slot = slot, kind = kind, position = pedestal.Position }
end

local function takeHome(thief: Player, kind: string, ownerName: string)
	CarriedStack.giveCarry(thief, kind, true)
	local profile = PlayerData.getProfile(thief)
	if profile then
		profile.Robbed += 1
	end
	Quests.progress(thief, "grab", 1)
	PlayerData.sync(thief)
	CarriedStack.refresh(thief)
	Notify:FireClient(
		thief,
		("Stole %s from %s - run to your plate!"):format(PancakeKinds.name(kind), ownerName),
		"good"
	)
	Notify:FireAllClients(
		("🚨 %s is running off with %s's %s!"):format(thief.DisplayName, ownerName, PancakeKinds.name(kind)),
		"event"
	)
	Sfx:FireClient(thief, "grab")
end

local function botName(plate: BasePart): string
	local label = PlateDisplay.signLabel(plate)
	return if label then label.Text else "a bot"
end

local function stealFromBot(thief: Player, target: Target)
	local kind = Stealing.botSteal and Stealing.botSteal(target.plate, target.slot, target.kind)
	if kind then
		takeHome(thief, kind, botName(target.plate))
	end
end

-- The slot that was touched, or the most valuable one if the plate changed in the meantime.
local function slotToTake(slots: { string }, target: Target): number?
	if slots[target.slot] == target.kind then
		return target.slot
	end
	local best, bestIncome = nil, -1
	for i, kind in ipairs(slots) do
		local income = PancakePrices.income(kind)
		if income > bestIncome then
			best, bestIncome = i, income
		end
	end
	return best
end

local function stealFromPlayer(thief: Player, target: Target)
	local victim = Plates.ownerOf(target.plate)
	local session = victim and PlayerData.getSession(victim)
	local profile = victim and PlayerData.getProfile(victim)
	if not victim or not session or not profile then
		return
	end
	if session.PlateLockedUntil > os.time() then
		Notify:FireClient(thief, ("%s locked the plate in time!"):format(victim.DisplayName), "bad")
		return
	end
	local slot = slotToTake(profile.Slots, target)
	if not slot then
		return
	end
	local kind = table.remove(profile.Slots, slot) :: string
	PlayerData.sync(victim)
	Plates.render(victim)
	Notify:FireClient(
		victim,
		("🚨 %s STOLE your %s (+%d/s)! Slap them before they bank it!"):format(
			thief.DisplayName,
			PancakeKinds.name(kind),
			PancakePrices.income(kind)
		),
		"bad"
	)
	Sfx:FireClient(victim, "robbed")
	takeHome(thief, kind, victim.DisplayName)
end

local function finish(thief: Player, target: Target)
	local session = PlayerData.getSession(thief)
	if not session then
		return
	end
	if #session.Carry >= CarryingSettings.MAX_ITEMS then
		Notify:FireClient(thief, HANDS_FULL, "bad")
	elseif target.plate:GetAttribute("Bot") then
		stealFromBot(thief, target)
	else
		stealFromPlayer(thief, target)
	end
end

local function stop(thief: Player, reason: string?)
	robberyOf[thief] = nil
	thief:SetAttribute("GrabbingUntil", 0)
	if reason then
		Notify:FireClient(thief, reason, "bad")
	end
end

-- Checks the thief a few times a second until the time is up.
local function watch(thief: Player, target: Target, id: number, endsAt: number)
	while true do
		task.wait(0.15)
		if robberyOf[thief] ~= id then
			return
		end
		local root = Characters.root(thief)
		if not root or flatDistance(root.Position, target.position) > PlateSettings.STEAL_TOUCH_RANGE + 2.5 then
			stop(thief, "Robbery cancelled - you let go of the pancake")
			return
		end
		if (thief:GetAttribute("StunnedUntil") or 0) > os.time() then
			stop(thief, "Robbery cancelled - you got slapped!")
			return
		end
		if os.clock() >= endsAt then
			stop(thief)
			finish(thief, target)
			return
		end
	end
end

local function begin(thief: Player, session: PlayerData.Session, target: Target)
	local now = os.clock()
	session.LastGrab = now
	lastId += 1
	robberyOf[thief] = lastId
	thief:SetAttribute("GrabbingUntil", os.time() + PlateSettings.STEAL_TIME)
	task.spawn(watch, thief, target, lastId, now + PlateSettings.STEAL_TIME)
end

-- Says why a robbery can't start, or nil if it can. The owner is returned for real players.
local function refusal(target: Target): (string?, Player?)
	if target.plate:GetAttribute("Bot") then
		local slots = Stealing.botSlots and Stealing.botSlots(target.plate)
		if not slots or #slots < PlateSettings.STEAL_MIN_PANCAKES then
			return "That plate is empty", nil
		end
		if (tonumber(target.plate:GetAttribute("LockedUntil")) or 0) > os.time() then
			return ("%s's plate is locked"):format(botName(target.plate)), nil
		end
		return nil, nil
	end
	local victim = Plates.ownerOf(target.plate)
	local session = victim and PlayerData.getSession(victim)
	local profile = victim and PlayerData.getProfile(victim)
	if not victim or not session or not profile then
		return "That plate is empty", nil
	end
	if session.PlateLockedUntil > os.time() then
		return ("%s's plate is locked"):format(victim.DisplayName), nil
	end
	if session.ImmuneUntil > os.clock() then
		return ("%s is a new player - protected"):format(victim.DisplayName), nil
	end
	if #profile.Slots < PlateSettings.STEAL_MIN_PANCAKES then
		return "That plate is too small to rob", nil
	end
	return nil, victim
end

local function tryGrab(thief: Player, plate: any, slot: any)
	local session = PlayerData.getSession(thief)
	if not session or robberyOf[thief] or os.clock() - session.LastGrab < PlateSettings.STEAL_COOLDOWN then
		return
	end
	local target = readTarget(thief, plate, slot)
	if not target then
		return
	end
	local reason, victim = refusal(target)
	if reason then
		Notify:FireClient(thief, reason, "bad")
		return
	end
	begin(thief, session, target)
	if victim then
		Notify:FireClient(victim, ("⚠ %s is robbing your plate! Lock it!"):format(thief.DisplayName), "bad")
		Sfx:FireClient(victim, "robbed")
	end
end

function Stealing.init()
	GrabRemote.OnServerEvent:Connect(tryGrab)
	Players.PlayerRemoving:Connect(function(player)
		robberyOf[player] = nil
	end)
end

return Stealing
