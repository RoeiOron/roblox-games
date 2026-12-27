--!strict
-- What a pet earns at each level.

local Fruit = require(script.Parent.Fruit)
local Pets = require(script.Parent.Pets)

local PetIncome = {}

-- helper income per minute = IncomeFactor x Power x fruit price of your tree
--   Power = rarity Power x floor Power (x2 golden) x (1 + LevelBonus x (level - 1))
PetIncome.HelperIncomeFactor = 0.8
PetIncome.HelperLevelBonus = 0.25 -- +25% per level
PetIncome.CrateCapMinutes = 10 -- the crate holds this many minutes of your helpers' income

function PetIncome.HelperMaxLevel(key: string): number
	local h = Pets.Helpers[key]
	return h and Pets.Rarities[h.Rarity].MaxLevel or 1
end

-- duplicate copies used to go from helperLevel to helperLevel + 1 (Lv1->2: 1, Lv2->3: 2 ...)
function PetIncome.HelperLevelCost(helperLevel: number): number
	return helperLevel
end

function PetIncome.HelperPower(key: string, helperLevel: number?): number
	local h = Pets.Helpers[key]
	if not h then
		return 0
	end
	if h.Source == "Robux" then
		return h.Power or 1 -- Robux pets: fixed strength, no levels
	end
	local floor = h.Floor and Pets.EggFloors[h.Floor]
	local sourcePower = (h.Source == "Mystery" and Fruit.MysteryFruit.PetPower) or (floor and floor.Power) or 1
	local lv = math.clamp(helperLevel or 1, 1, PetIncome.HelperMaxLevel(key))
	return Pets.Rarities[h.Rarity].Power
		* sourcePower
		* (h.Golden and Pets.GoldenPet.PowerMult or 1)
		* (1 + PetIncome.HelperLevelBonus * (lv - 1))
end

function PetIncome.HelperIncomePerMinute(key: string, tier: number, level: number, helperLevel: number?): number
	if not Pets.Helpers[key] or tier < 1 then
		return 0
	end
	return PetIncome.HelperIncomeFactor * PetIncome.HelperPower(key, helperLevel) * Fruit.FruitBaseValue(tier, level)
end

return PetIncome
