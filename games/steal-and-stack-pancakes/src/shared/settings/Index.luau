--!strict
-- The collection book. Each page is filled separately and rewards a permanent plate slot.

local IndexSettings = {}

IndexSettings.Tiers = {
	{ key = "N", name = "Normal", color = Color3.fromRGB(235, 235, 235), icon = "⬜" },
	{ key = "S", name = "Silver", color = Color3.fromRGB(205, 210, 222), icon = "🥈" },
	{ key = "G", name = "Gold", color = Color3.fromRGB(255, 205, 40), icon = "🥇" },
}

IndexSettings.BONUS_AT = 0.75 -- part of a page you need for the slot
IndexSettings.REWARD_PER_TIER = 25 -- coins for a first discovery, times the stage number

return IndexSettings
