--!strict
-- Finding gear and working out how many pancakes a hit knocks off.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local GearSettings = require(Shared.settings.Gear)

local GearMath = {}

function GearMath.byKey(key: string): GearDef?
	for _, g in ipairs(GearSettings.List) do
		if g.key == key then
			return g
		end
	end
	return nil
end

-- The victim's Balance upgrade saves some pancakes, but a hit always drops at least one.
function GearMath.dropCount(panDrop: number, balanceLevel: number): number
	return math.max(1, math.floor(panDrop - EconomySettings.Upgrades.Balance.perLevel * balanceLevel + 0.001))
end

return GearMath
