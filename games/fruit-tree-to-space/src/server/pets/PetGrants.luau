--!strict
-- Pets that were not bought from a stall: rewards and trades.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local ServerState = require(script.Parent.Parent.data.ServerState) -- lucky private server

local PetsState = require(script.Parent.PetsState)
local EggShop = require(script.Parent.EggShop)
local EquipPets = require(script.Parent.EquipPets)

local PetGrants = {}

-- STUDIO TEST HOOKS: buy an egg / equip exactly like the remote would, give a helper
function PetGrants.DevAction(player: Player, action: string, key: string, amount: number?)
	if action == "Buy" then
		EggShop.buyEgg(player, key)
	elseif action == "BuyMany" then
		EggShop.buyEggs(player, key, amount)
	elseif action == "Equip" then
		EquipPets.equip(player, key)
	elseif action == "Unequip" then
		EquipPets.unequip(player, key)
	elseif action == "LevelUp" then
		EquipPets.levelUp(player, key)
	end
end
-- GIVE a helper from somewhere other than an egg (Mystery Fruit). Auto-equips into a free
-- slot, like a hatch, and shouts out Epic+ finds. Returns true if it was given.
function PetGrants.Grant(player: Player, key: string, source: string?): boolean
	local h = Config.Helpers[key]
	if not h then
		return false
	end
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	owned[key] = (owned[key] or 0) + 1
	DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	PetsState.markFound(player, key)
	local eq = PetsState.equippedList(player)
	if #eq < PetsState.slots(player) then
		table.insert(eq, key)
		DataService.Set(player, "EquippedHelpers", table.concat(eq, ","))
	end
	PetsState.publish(player)
	if h.Source == "Robux" then -- a Robux pet
		AnnounceService.All(
			string.format("%s %s got the %s!", h.Icon, player.DisplayName, h.Name:upper()),
			Config.Rarities[h.Rarity].Color,
			player
		)
	elseif Config.Rarities[h.Rarity].Order >= Config.Rarities.Epic.Order then
		task.delay(3, function() -- after the reveal animation
			AnnounceService.All(
				string.format(
					"%s %s found a %s %s%s!",
					h.Icon,
					player.DisplayName,
					h.Rarity:upper(),
					h.Name,
					source and (" in a " .. source) or ""
				),
				Config.Rarities[h.Rarity].Color,
				player
			)
		end)
	end
	return true
end

-- roll a helper from an egg's odds WITHOUT buying (free hatches); player = lucky odds for them
function PetGrants.RollEgg(eggKey: string, player: Player?): string?
	return Config.Eggs[eggKey] and PetsState.rollHelper(eggKey, ServerState.LuckyFor(player)) or nil
end

-- GIFT one copy of a pet to another player. Robux pets can't be given: owning the pass = owning the
-- pet, it would come back on the giver's next join. Giving away a working copy takes it off the team.
-- The friend gets it like a hatch: into a free slot, and into their Index. Returns ok, reason ("bad" /
-- "robux" / "none").
function PetGrants.TransferPet(from: Player, to: Player, key: string): (boolean, string?)
	local h = Config.Helpers[key]
	if not h then
		return false, "bad"
	end
	if h.Source == "Robux" then
		return false, "robux"
	end
	local owned = PetsState.parseCounts(DataService.Get(from, "Helpers"), Config.Helpers)
	if (owned[key] or 0) < 1 then
		return false, "none"
	end
	owned[key] -= 1
	DataService.Set(from, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	local eq, kept, n = PetsState.equippedList(from), {}, 0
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
	DataService.Set(from, "EquippedHelpers", table.concat(kept, ","))
	PetsState.publish(from)
	local theirs = PetsState.parseCounts(DataService.Get(to, "Helpers"), Config.Helpers)
	theirs[key] = (theirs[key] or 0) + 1
	DataService.Set(to, "Helpers", PetsState.encodeCounts(theirs, Config.HelperOrder))
	PetsState.markFound(to, key)
	local teq = PetsState.equippedList(to)
	if #teq < PetsState.slots(to) then
		table.insert(teq, key)
		DataService.Set(to, "EquippedHelpers", table.concat(teq, ","))
	end
	PetsState.publish(to)
	return true, nil
end

function PetGrants.DevGive(player: Player, key: string)
	if not Config.Helpers[key] then
		return
	end
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	owned[key] = (owned[key] or 0) + 1
	DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	PetsState.markFound(player, key)
	PetsState.publish(player)
end

return PetGrants
