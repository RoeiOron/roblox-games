--!strict
-- A bot's plate: claiming it, filling it, locking it and being robbed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlateSettings = require(Shared.settings.Plates)
local PancakePrices = require(Shared.logic.PancakePrices)

local Server = script.Parent.Parent
local BotStack = require(Server.bots.BotStack)
local PlateDisplay = require(Server.plates.PlateDisplay)
local Stealing = require(Server.plates.Stealing)

local BotPlate = {}
local rng = Random.new()

type Bot = BotStack.Bot

local SLOTS = 5
local LOCK_CHANCE = 0.35
local BOT_OWNER = -1 -- never a real player, and never "free"

local botOf: { [BasePart]: Bot } = {}

local function refreshSign(bot: Bot, plate: BasePart)
	local income = 0
	for _, kind in ipairs(bot.slots) do
		income += PancakePrices.income(kind)
	end
	PlateDisplay.setSign(plate, ("%s\n%d/%d slots · +%d/s"):format(bot.model.Name, #bot.slots, SLOTS, income))
	PlateDisplay.showDome(plate, (tonumber(plate:GetAttribute("LockedUntil")) or 0) > os.time())
end

local function render(bot: Bot, plate: BasePart)
	PlateDisplay.drawSlots(plate, bot.slots, SLOTS)
	refreshSign(bot, plate)
end

local function lock(bot: Bot, plate: BasePart)
	plate:SetAttribute("LockedUntil", os.time() + PlateSettings.LOCK_TIME)
	refreshSign(bot, plate)
end

function BotPlate.claim(bot: Bot)
	for _, plate in ipairs(workspace.Plates:GetChildren()) do
		if plate:GetAttribute("Owner") == 0 then
			plate:SetAttribute("Bot", true)
			plate:SetAttribute("Owner", BOT_OWNER)
			PlateDisplay.setRimColor(plate, Color3.fromHSV(rng:NextNumber(), 0.6, 1))
			bot.plate = plate
			botOf[plate] = bot
			render(bot, plate)
			return
		end
	end
end

function BotPlate.release(bot: Bot)
	local plate = bot.plate
	if plate then
		botOf[plate] = nil
		plate:SetAttribute("Bot", nil)
		PlateDisplay.reset(plate)
	end
end

-- Adds a pancake, replacing the worst one if the plate is full and this one is better.
local function place(slots: { string }, kind: string)
	if #slots < SLOTS then
		table.insert(slots, kind)
		return
	end
	local worst, worstIncome = 1, math.huge
	for i, k in ipairs(slots) do
		local income = PancakePrices.income(k)
		if income < worstIncome then
			worst, worstIncome = i, income
		end
	end
	if PancakePrices.income(kind) > worstIncome then
		slots[worst] = kind
	end
end

function BotPlate.bank(bot: Bot, plate: BasePart)
	for _, kind in ipairs(bot.carry) do
		place(bot.slots, kind)
	end
	BotStack.clear(bot)
	render(bot, plate)
	if rng:NextNumber() < LOCK_CHANCE then
		lock(bot, plate)
	end
end

local function steal(plate: BasePart, slot: number, kind: string): string?
	local bot = botOf[plate]
	if not bot or #bot.slots == 0 then
		return nil
	end
	local taken = slot
	if bot.slots[slot] ~= kind then -- the plate changed: take the best one instead
		local bestIncome = -1
		for i, k in ipairs(bot.slots) do
			local income = PancakePrices.income(k)
			if income > bestIncome then
				taken, bestIncome = i, income
			end
		end
	end
	local stolen = table.remove(bot.slots, taken)
	render(bot, plate)
	lock(bot, plate)
	return stolen
end

function BotPlate.init()
	Stealing.botSlots = function(plate: BasePart): { string }?
		local bot = botOf[plate]
		return bot and bot.slots
	end
	Stealing.botSteal = steal
	task.spawn(function()
		while true do
			task.wait(1)
			for plate, bot in pairs(botOf) do
				refreshSign(bot, plate)
			end
		end
	end)
end

return BotPlate
