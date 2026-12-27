--!strict
-- How far a player's collection book is filled.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local IndexSettings = require(Shared.settings.Index)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local IndexProgress = {}

function IndexProgress.tierOf(kind: string): string
	local _, code = PancakeKinds.parse(kind)
	if code == "S" or code == "G" then
		return code :: string
	end
	return "N"
end

function IndexProgress.kindsIn(tierKey: string): { string }
	local out = {}
	for _, kind in ipairs(PancakeKinds.all()) do
		if IndexProgress.tierOf(kind) == tierKey then
			table.insert(out, kind)
		end
	end
	return out
end

function IndexProgress.progress(index: { [string]: boolean }, tierKey: string): (number, number)
	local n, total = 0, 0
	for _, kind in ipairs(IndexProgress.kindsIn(tierKey)) do
		total += 1
		if index[kind] then
			n += 1
		end
	end
	return n, total
end

-- One extra plate slot for every page that is full enough.
function IndexProgress.bonusSlots(index: { [string]: boolean }): number
	local bonus = 0
	for _, t in ipairs(IndexSettings.Tiers) do
		local n, total = IndexProgress.progress(index, t.key)
		if total > 0 and n / total >= IndexSettings.BONUS_AT then
			bonus += 1
		end
	end
	return bonus
end

return IndexProgress
