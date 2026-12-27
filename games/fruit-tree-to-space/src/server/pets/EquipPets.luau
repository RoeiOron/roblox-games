--!strict
-- Equip, take off and level up a pet.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local PetsState = require(script.Parent.PetsState)

local EquipPets = {}

function EquipPets.equip(player: Player, key: any)
	if typeof(key) ~= "string" or not Config.Helpers[key] then
		return
	end
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	local eq = PetsState.equippedList(player)
	local inUse = 0
	for _, k in eq do
		if k == key then
			inUse += 1
		end
	end
	if (owned[key] or 0) <= inUse then
		return -- all your copies are already working
	end
	if #eq >= PetsState.slots(player) then
		PetsState.say(player, "🐾 All helper slots are full! Unequip one first.")
		return
	end
	table.insert(eq, key)
	DataService.Set(player, "EquippedHelpers", table.concat(eq, ","))
	PetsState.publish(player)
end

-- Level up a helper type by using duplicate copies (you always keep one)
function EquipPets.levelUp(player: Player, key: any)
	if typeof(key) ~= "string" or not Config.Helpers[key] then
		return
	end
	local lv = PetsState.levels(player)
	local current = lv[key] or 1
	if current >= Config.HelperMaxLevel(key) then
		PetsState.say(player, "⭐ " .. Config.Helpers[key].Name .. " is already at max level!")
		return
	end
	local cost = Config.HelperLevelCost(current)
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	if (owned[key] or 0) < 1 + cost then
		PetsState.say(
			player,
			string.format("⭐ Need %d more %s to level up!", 1 + cost - (owned[key] or 0), Config.Helpers[key].Name)
		)
		return
	end
	owned[key] -= cost
	lv[key] = current + 1
	DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	DataService.Set(player, "HelperLevels", PetsState.encodeCounts(lv, Config.HelperOrder))
	-- fewer copies now: unequip extras that no longer exist
	local eq, kept, n = PetsState.equippedList(player), {}, 0
	for _, k in eq do
		if k == key then
			n += 1
			if n <= owned[key] then
				table.insert(kept, k)
			end
		else
			table.insert(kept, k)
		end
	end
	DataService.Set(player, "EquippedHelpers", table.concat(kept, ","))
	PetsState.publish(player)
	PetsState.say(
		player,
		string.format("⭐ %s %s is now level %d!", Config.Helpers[key].Icon, Config.Helpers[key].Name, current + 1)
	)
end

function EquipPets.unequip(player: Player, key: any)
	if typeof(key) ~= "string" then
		return
	end
	local eq = PetsState.equippedList(player)
	local i = table.find(eq, key)
	if i then
		table.remove(eq, i)
		DataService.Set(player, "EquippedHelpers", table.concat(eq, ","))
		PetsState.publish(player)
	end
end

return EquipPets
