--!strict
-- How many slots a plate has and how much its level multiplies income.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local PlateSettings = require(Shared.settings.Plates)
local IndexProgress = require(Shared.logic.IndexProgress)

local PlateMath = {}

local function slots(plateLevel: number, rebirths: number): number
	return PlateSettings.BASE_SLOTS + plateLevel + PlateSettings.SLOTS_PER_REBIRTH * rebirths
end

-- Every slot a profile has earned: upgrades, rebirths and finished index pages.
function PlateMath.slotsFor(p: any): number
	return slots(p.Upgrades.Plate, p.Rebirths) + IndexProgress.bonusSlots(p.Index or {})
end

function PlateMath.incomeMultiplier(plateLevel: number): number
	return 1 + EconomySettings.Upgrades.Plate.perLevel * plateLevel
end

return PlateMath
