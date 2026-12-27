--!strict
-- Coins: what a plate earns, what pancakes cost and every coin bonus.

local EconomySettings = {}

EconomySettings.START_COINS = 100

-- Coins per second for one pancake on a plate, by stage (Plain .. Galaxy). Mutations multiply it.
EconomySettings.TIER_INCOME = { 1, 2, 5, 12, 30, 70, 180 }

-- Price = income x this ratio. Common pancakes pay back fast; rare ones are a long investment.
EconomySettings.PRICE_RATIO =
	{ COMMON = 25, UNCOMMON = 50, RARE = 100, EPIC = 150, MYTHIC = 200, DIVINE = 300, LEGENDARY = 1500, SECRET = 3000 }
EconomySettings.SELL_FRACTION = 0.5

EconomySettings.OFFLINE_CAP = 8 * 3600 -- a plate keeps earning for up to 8 hours away
EconomySettings.DAILY_REWARDS = { 50, 100, 150, 250, 400, 600, 1000 } -- by streak day, then it repeats

EconomySettings.FRIEND_BONUS_PER = 0.10
EconomySettings.FRIEND_BONUS_MAX = 0.50
EconomySettings.VIP_COIN_MULT = 1.1

EconomySettings.Upgrades = {
	Balance = {
		name = "Balance",
		desc = "Lose fewer pancakes when slapped",
		base = 100,
		growth = 2.0,
		maxLevel = 4,
		perLevel = 0.5,
	},
	Plate = { name = "Plate", desc = "+1 plate slot", base = 150, growth = 2.0, maxLevel = 10, perLevel = 0 },
}

return EconomySettings
