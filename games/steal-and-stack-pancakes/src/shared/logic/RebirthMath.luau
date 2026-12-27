--!strict
-- Price and requirements of the next rebirth.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local RebirthSettings = require(Shared.settings.Rebirth)

local RebirthMath = {}

function RebirthMath.cost(rebirths: number): number
	return math.floor(RebirthSettings.BASE_COST * (RebirthSettings.COST_GROWTH ^ rebirths))
end

-- After the last row of the table, every rebirth asks for the same pancakes.
function RebirthMath.requirements(nextRebirth: number): { string }
	return RebirthSettings.Requirements[math.clamp(nextRebirth, 1, #RebirthSettings.Requirements)]
end

function RebirthMath.incomeMultiplier(rebirths: number): number
	return 1 + RebirthSettings.INCOME_PER * rebirths
end

return RebirthMath
