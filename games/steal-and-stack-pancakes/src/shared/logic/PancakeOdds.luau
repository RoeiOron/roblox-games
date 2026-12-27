--!strict
-- Rolls random pancakes. Luck helps with mutations only; legendaries and secrets stay rare.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)
local PancakeSettings = require(Shared.settings.Pancakes)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local PancakeOdds = {}

function PancakeOdds.rollLegendary(rng: Random): string
	local total = 0
	for _, l in ipairs(PancakeSettings.Legendaries) do
		total += l.weight
	end
	local r = rng:NextNumber() * total
	for _, l in ipairs(PancakeSettings.Legendaries) do
		r -= l.weight
		if r <= 0 then
			return l.code
		end
	end
	return PancakeSettings.Legendaries[1].code
end

local function rollSecret(rng: Random): string?
	local total = 0
	for _, l in ipairs(PancakeSettings.Legendaries) do
		total += l.secretWeight or 0
	end
	local r = rng:NextNumber() * total
	for _, l in ipairs(PancakeSettings.Legendaries) do
		r -= l.secretWeight or 0
		if l.secret and r <= 0 then
			return "1" .. l.code
		end
	end
	return nil
end

local function rollTier(rng: Random): number
	local total = 0
	for _, w in ipairs(ConveyorSettings.TIER_WEIGHTS) do
		total += w
	end
	local r = rng:NextNumber() * total
	for i, w in ipairs(ConveyorSettings.TIER_WEIGHTS) do
		r -= w
		if r <= 0 then
			return i
		end
	end
	return 1
end

local RAREST_FIRST = { "X", "V", "R", "D", "G", "N", "F", "S" }
local function rollMutation(rng: Random, luck: number): string
	local roll = rng:NextNumber()
	local acc = 0
	for _, c in ipairs(RAREST_FIRST) do
		acc += ConveyorSettings.MUTATION_CHANCE[c] * luck
		if roll < acc then
			return c
		end
	end
	return ""
end

-- noRare is for bots: their plates can be robbed, so they must not bring legendaries into the game.
function PancakeOdds.rollForBelt(rng: Random, luck: number, noRare: boolean?): string
	if not noRare and rng:NextNumber() < ConveyorSettings.SECRET_CHANCE then
		local secret = rollSecret(rng)
		if secret then
			return secret
		end
	end
	if not noRare and rng:NextNumber() < ConveyorSettings.LEGENDARY_CHANCE then
		return "1" .. PancakeOdds.rollLegendary(rng)
	end
	local tier = rollTier(rng)
	return tostring(tier) .. rollMutation(rng, luck)
end

-- A random pancake with the given rarity, used for the timed mythic.
function PancakeOdds.rollOfRarity(rng: Random, rarity: string): string
	local pool = {}
	for _, kind in ipairs(PancakeKinds.all()) do
		local r = PancakePrices.rarity(kind)
		local _, code = PancakeKinds.parse(kind)
		local m = PancakeKinds.mutation(code)
		-- Void and Lava stay out: they only come from the belt's own odds
		if r == rarity and not (m and m.value) and code ~= "X" and code ~= "V" then
			table.insert(pool, kind)
		end
	end
	if #pool == 0 then
		return "7"
	end
	return pool[rng:NextInteger(1, #pool)]
end

return PancakeOdds
