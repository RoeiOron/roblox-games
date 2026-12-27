--!strict
-- Equip the best pets, and level all of them with one button.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local PetsState = require(script.Parent.PetsState)

local BestPets = {}

-- a ROBUX PET you just got starts working at once: a free slot, or the weakest pet's slot
function BestPets.equipRobuxPet(player: Player, key: string)
	local eq = PetsState.equippedList(player)
	if table.find(eq, key) then
		return
	end
	if #eq >= PetsState.slots(player) then
		local lv = PetsState.levels(player)
		local weakest, weakestPower = nil, math.huge
		for i, k in eq do
			local pw = Config.HelperPower(k, lv[k] or 1)
			if pw < weakestPower then
				weakest, weakestPower = i, pw
			end
		end
		if not weakest or weakestPower >= Config.HelperPower(key, 1) then
			return
		end
		table.remove(eq, weakest)
	end
	table.insert(eq, key)
	DataService.Set(player, "EquippedHelpers", table.concat(eq, ","))
	PetsState.publish(player)
end

-- EQUIP BEST + UPGRADE ALL your strongest copies, best first (at most n of each kind; skip = copies
-- already taken)
local function bestCopies(
	owned: { [string]: number },
	lv: { [string]: number },
	n: number,
	skip: { [string]: number }?
): { string }
	local copies = {}
	for key, count in owned do
		for _ = 1, math.min(count - (skip and skip[key] or 0), n) do
			table.insert(copies, key)
		end
	end
	table.sort(copies, function(a, b)
		local pa, pb = Config.HelperPower(a, lv[a] or 1), Config.HelperPower(b, lv[b] or 1)
		if pa ~= pb then
			return pa > pb
		end
		return a < b
	end)
	return copies
end

function BestPets.equipBest(player: Player)
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	local lv = PetsState.levels(player)
	local n = PetsState.slots(player)
	local copies = bestCopies(owned, lv, n)
	local team = {}
	for i = 1, math.min(#copies, n) do
		team[i] = copies[i]
	end
	local function power(list: { string }): number
		local s = 0
		for _, k in list do
			s += Config.HelperPower(k, lv[k] or 1)
		end
		return s
	end
	local current = PetsState.equippedList(player)
	if #current >= #team and power(current) >= power(team) - 1e-6 then
		PetsState.say(player, "⚡ Your best pets are already working!")
		return
	end
	DataService.Set(player, "EquippedHelpers", table.concat(team, ","))
	PetsState.publish(player)
	PetsState.say(player, "⚡ Your best pets are working now!")
end

-- every pet as many levels up as its copies pay for (like pressing Level Up again and again)
function BestPets.levelUpAll(player: Player)
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	local lv = PetsState.levels(player)
	local ups = 0
	for key, count in owned do
		local cur, max, n = lv[key] or 1, Config.HelperMaxLevel(key), count
		while cur < max and n >= 1 + Config.HelperLevelCost(cur) do
			n -= Config.HelperLevelCost(cur)
			cur += 1
			ups += 1
		end
		if cur > (lv[key] or 1) then
			owned[key], lv[key] = n, cur
		end
	end
	if ups == 0 then
		PetsState.say(player, "⭐ Nothing to upgrade yet: hatch more copies of your pets!")
		return
	end
	DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	DataService.Set(player, "HelperLevels", PetsState.encodeCounts(lv, Config.HelperOrder))
	-- fewer copies now: drop the ones that are gone, then fill the free slots with your best copies left
	local kept, used = {}, {}
	for _, k in PetsState.equippedList(player) do
		if (used[k] or 0) < (owned[k] or 0) then
			used[k] = (used[k] or 0) + 1
			table.insert(kept, k)
		end
	end
	local n = PetsState.slots(player)
	if #kept < n then
		for _, k in bestCopies(owned, lv, n, used) do
			if #kept >= n then
				break
			end
			table.insert(kept, k)
		end
	end
	DataService.Set(player, "EquippedHelpers", table.concat(kept, ","))
	PetsState.publish(player)
	PetsState.say(player, string.format("⭐ %d level-up%s done!", ups, ups == 1 and "" or "s"))
end

return BestPets
