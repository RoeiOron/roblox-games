--!strict
-- Everything sold for Robux. An id of 0 hides an item.

export type DropItem = { kind: string, chance: number }
export type ProductDef = {
	key: string,
	id: number,
	price: number,
	name: string,
	desc: string,
	icon: string,
	coins: number?,
	drop: { DropItem }?, -- a lucky drop: one random pancake from this list
	color: Color3?,
	pack: { string }?, -- keys of the drops inside a pack
	hidden: boolean?,
	traps: number?,
}

local ShopSettings = {}

-- Permanent
ShopSettings.GamePasses = {
	{
		key = "DoubleCoins",
		id = 2023544397,
		price = 199,
		name = "2x Coins",
		desc = "Double coins from banking and your plate",
		icon = "🪙",
	},
	{
		key = "Luck",
		id = 2021282426,
		price = 149,
		name = "Lucky Griddle",
		desc = "2x chance of mutated pancakes (Golden, Rainbow...)",
		icon = "🍀",
	},
	{
		key = "Spatula",
		id = 2024900396,
		price = 149,
		name = "Golden Spatula",
		desc = "Any pan reaches further and knocks off 2 extra pancakes",
		icon = "🥄",
	},
	{
		key = "AutoLock",
		id = 2024786412,
		price = 999,
		name = "Remote Lock",
		desc = "Lock your plate from a distance: 🔒 button (or L)",
		icon = "🔒",
	},
	{
		key = "VIP",
		id = 2022674416,
		price = 375,
		name = "VIP",
		desc = "+30s lock time, +10% coins, VIP tag, double daily reward",
		icon = "👑",
	},
}

-- Can be bought again and again
ShopSettings.DevProducts = {
	{
		key = "CoinsS",
		id = 3717427796,
		price = 49,
		name = "Coin Stack",
		desc = "A pile of coins (scales with your rebirths)",
		icon = "🪙",
		coins = 1500,
	},
	{
		key = "CoinsM",
		id = 3717427891,
		price = 149,
		name = "Coin Tower",
		desc = "A tower of coins (scales with your rebirths)",
		icon = "💰",
		coins = 5500,
	},
	{
		key = "CoinsL",
		id = 3717427926,
		price = 399,
		name = "Coin Mountain",
		desc = "A mountain of coins (scales with your rebirths)",
		icon = "🏔",
		coins = 18000,
	},
	{
		key = "InstantRestock",
		id = 3717427928,
		price = 49,
		name = "Instant Restock",
		desc = "Refill every griddle now + 60s mutation luck for everyone",
		icon = "🔥",
	},
	{
		key = "ServerLuck",
		id = 3717427930,
		price = 99,
		name = "Server Luck 10 min",
		desc = "x3 mutation luck for the whole server for 10 minutes",
		icon = "✨",
	},
	{
		key = "LockNow",
		id = 3717427932,
		price = 49,
		name = "Lock Now",
		desc = "Lock your plate for 5 minutes, even on cooldown",
		icon = "🛡",
		hidden = true,
	}, -- no longer sold; kept so an old receipt can still be granted
	{
		key = "InstantRebirth",
		id = 3717427934,
		price = 199,
		name = "Instant Rebirth",
		desc = "Rebirth right now without paying coins",
		icon = "🌟",
	},
	{
		key = "UnlockPlate",
		id = 3717441450,
		price = 39,
		name = "Plate Breaker",
		desc = "Break the lock on the enemy plate you are standing at",
		icon = "🔓",
		hidden = true,
	}, -- sold at the locked base itself
	-- Lucky drops
	{
		key = "DropMythic",
		id = 3717615298,
		price = 175,
		name = "MYTHIC DROP",
		desc = "A random Mythic pancake",
		icon = "🎁",
		color = Color3.fromRGB(200, 50, 50),
		drop = {
			{ kind = "7N", chance = 40 },
			{ kind = "6D", chance = 30 },
			{ kind = "7G", chance = 20 },
			{ kind = "5X", chance = 10 },
		},
	},
	{
		key = "DropLegendary",
		id = 3717615300,
		price = 399,
		name = "LEGENDARY DROP",
		desc = "A random Legendary pancake",
		icon = "🎁",
		color = Color3.fromRGB(45, 85, 200),
		drop = {
			{ kind = "1L2", chance = 50 },
			{ kind = "1L3", chance = 30 },
			{ kind = "1L6", chance = 15 },
			{ kind = "1L8", chance = 5 },
		},
	},
	{
		key = "DropSecret",
		id = 3717615302,
		price = 1499,
		name = "SECRET DROP",
		desc = "A random Secret pancake",
		icon = "🎁",
		color = Color3.fromRGB(28, 28, 36),
		drop = { { kind = "1L4", chance = 79 }, { kind = "1L5", chance = 20 }, { kind = "1L9", chance = 1 } },
	},
	-- Syrup traps
	{
		key = "Trap1",
		id = 3717616141,
		price = 29,
		name = "Syrup Trap",
		desc = "1 trap · one use",
		icon = "🍯",
		traps = 1,
	},
	{
		key = "Trap5",
		id = 3717616145,
		price = 99,
		name = "Syrup Trap x5",
		desc = "5 traps · one use each",
		icon = "🍯",
		traps = 5,
	},
	-- Packs
	{
		key = "PackStarter",
		id = 3717615305,
		price = 149,
		name = "Starter Pack",
		desc = "Coin pile + 1 Mythic Drop",
		icon = "🎒",
		coins = 5000,
		pack = { "DropMythic" },
	},
	{
		key = "PackVIP",
		id = 3717615308,
		price = 799,
		name = "VIP Mega Pack",
		desc = "Coin mountain + 2 Legendary Drops",
		icon = "💎",
		coins = 25000,
		pack = { "DropLegendary", "DropLegendary" },
	},
} :: { ProductDef }

ShopSettings.LOCK_NOW_DURATION = 300

return ShopSettings
