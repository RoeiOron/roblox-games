--!strict
-- Prices that grow with progress.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)

local ShopMath = {}

function ShopMath.upgradeCost(key: string, currentLevel: number): number
	local u = EconomySettings.Upgrades[key]
	return math.floor(u.base * (u.growth ^ currentLevel))
end

-- Coin packs scale with rebirths, so they stay worth buying later in the game.
function ShopMath.coinPackAmount(base: number, rebirths: number): number
	return math.floor(base * (1 + rebirths))
end

return ShopMath
