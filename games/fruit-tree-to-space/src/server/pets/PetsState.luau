--!strict
-- What the pet files share: owned and equipped pets, the restock time and the income.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local PetsState: any = {}

PetsState.last = {} :: { [Player]: number }
PetsState.restricted = {} :: { [Player]: boolean }
PetsState.rng = Random.new()

PetsState.TICK = 3 -- seconds between crate income ticks

function PetsState.say(player: Player, text: string)
	if PetsState.notify then
		PetsState.notify:FireClient(player, text)
	end
end

function PetsState.now(): number
	return workspace:GetServerTimeNow()
end

function PetsState.Cycle(): number
	return math.floor(PetsState.now() / Config.EggShop.RestockSeconds)
end

-- "Key:2,Key2:1" <-> table (unknown keys dropped)
function PetsState.parseCounts(s: string, valid: { [string]: any }): { [string]: number }
	local t = {}
	for key, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		if valid[key] then
			t[key] = tonumber(n)
		end
	end
	return t
end
function PetsState.encodeCounts(t: { [string]: number }, order: { string }): string
	local parts = {}
	for _, key in order do
		if (t[key] or 0) > 0 then
			table.insert(parts, key .. ":" .. t[key])
		end
	end
	return table.concat(parts, ",")
end
function PetsState.equippedList(player: Player): { string }
	local list = {}
	for key in string.gmatch(DataService.Get(player, "EquippedHelpers"), "[^,]+") do
		if Config.Helpers[key] then
			table.insert(list, key)
		end
	end
	return list
end
function PetsState.slots(player: Player): number
	return Config.HelperSlots
		+ (MonetizationService.HasPass(player, "HelperSlots") and 2 or 0)
		+ Config.PetSlotBonus(Config.PerkLevel(DataService.Get(player, "ReplantPerks"), "PetSlot")) -- Seed Shop
end

-- how much the crate can hold right now (minutes of your helpers' income)
function PetsState.CrateCap(player: Player): number
	return PetsState.IncomePerMinute(player) * Config.CrateCapMinutes
end

function PetsState.levels(player: Player): { [string]: number }
	return PetsState.parseCounts(DataService.Get(player, "HelperLevels"), Config.Helpers)
end

function PetsState.IncomePerMinute(player: Player): number
	local tier, level = DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel")
	local lv = PetsState.levels(player)
	local total = 0
	for _, key in PetsState.equippedList(player) do
		total += Config.HelperIncomePerMinute(key, tier, level, lv[key] or 1)
	end
	-- Index bonus (Pets + Golden Index): finding more kinds of helpers = a permanent boost
	-- Replant: +50% cash forever per Replant (helper income counts as cash too)
	return total
		* (1 + Config.IndexBonusTotal(DataService.Get(player, "PetsFound")))
		* Config.ReplantMultiplier(DataService.Get(player, "Replants"))
end

-- remember a helper in the Index ("found" forever, even after you use the copies)
function PetsState.markFound(player: Player, key: string)
	local found = DataService.Get(player, "PetsFound") or ""
	for k in string.gmatch(found, "[^,]+") do
		if k == key then
			return
		end
	end
	DataService.Set(player, "PetsFound", found == "" and key or (found .. "," .. key))
end

function PetsState.publish(player: Player)
	player:SetAttribute("HelperSlots", PetsState.slots(player))
	player:SetAttribute("HelperIncome", math.floor(PetsState.IncomePerMinute(player)))
	player:SetAttribute("CrateCap", math.floor(PetsState.CrateCap(player)))
end

-- Eggs
-- lucky = a lucky private server (Config.LuckyEggOdds, built into egg.LuckyOdds)
function PetsState.rollHelper(eggKey: string, lucky: boolean?): string
	local egg = Config.Eggs[eggKey]
	local odds = lucky and egg.LuckyOdds or egg.Odds
	local r = PetsState.rng:NextNumber() * 100
	local lastKey
	for _, key in Config.HelperOrder do
		local pct = odds[key]
		if pct then
			lastKey = key
			r -= pct
			if r < 0 then
				return key
			end
		end
	end
	return lastKey
end

return PetsState
