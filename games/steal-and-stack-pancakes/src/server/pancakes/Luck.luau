--!strict
-- The server-wide luck window. While it is open, mutations appear more often.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EventSettings = require(Shared.settings.Events)
local PancakeSettings = require(Shared.settings.Pancakes)

local Luck = {}
Luck.endsAt = 0 -- os.clock

local rng = Random.new()

function Luck.multiplier(): number
	return if os.clock() < Luck.endsAt then EventSettings.LUCK_MULT else 1
end

-- Rolls the mutation of one griddle pancake, or nil for a plain one.
function Luck.rollMutation(): string?
	local luck = Luck.multiplier()
	for _, m in ipairs(PancakeSettings.Mutations) do
		if rng:NextNumber() < m.chance * luck then
			return m.code
		end
	end
	return nil
end

return Luck
