--!strict
-- What a pancake earns, costs and how rare it is.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local PancakeKinds = require(Shared.logic.PancakeKinds)

local PancakePrices = {}

-- Coins per second on a plate.
function PancakePrices.income(kind: string): number
	local tier, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	if m and m.value then
		return math.floor(m.value / 10)
	end
	return (EconomySettings.TIER_INCOME[tier] or 1) * (if m then m.mult else 1)
end

-- Rarity follows income, except for named pancakes.
function PancakePrices.rarity(kind: string): (string, Color3)
	local _, code = PancakeKinds.parse(kind)
	local m = PancakeKinds.mutation(code)
	if m and m.secret then
		return "SECRET", Color3.fromRGB(255, 255, 255)
	elseif m and m.value then
		return "LEGENDARY", Color3.fromRGB(255, 200, 60)
	end
	local inc = PancakePrices.income(kind)
	if inc >= 2000 then
		return "DIVINE", Color3.fromRGB(255, 80, 80)
	elseif inc >= 500 then
		return "MYTHIC", Color3.fromRGB(255, 120, 255)
	elseif inc >= 120 then
		return "EPIC", Color3.fromRGB(190, 110, 255)
	elseif inc >= 25 then
		return "RARE", Color3.fromRGB(80, 170, 255)
	elseif inc >= 5 then
		return "UNCOMMON", Color3.fromRGB(110, 230, 120)
	end
	return "COMMON", Color3.fromRGB(200, 200, 200)
end

function PancakePrices.price(kind: string): number
	local rarity = PancakePrices.rarity(kind)
	return math.floor(PancakePrices.income(kind) * (EconomySettings.PRICE_RATIO[rarity] or 100))
end

function PancakePrices.sellPrice(kind: string): number
	return math.floor(PancakePrices.price(kind) * EconomySettings.SELL_FRACTION)
end

return PancakePrices
