--!strict
-- Rebirth: pay coins and the required pancakes, get a permanent slot and new pans and griddles.

local RebirthSettings = {}

RebirthSettings.BASE_COST = 15000
RebirthSettings.COST_GROWTH = 2.5
RebirthSettings.INCOME_PER = 0 -- no income bonus: better pancakes are the only way to earn more

-- Pancakes that must be on your plate. Rebirth uses them up.
RebirthSettings.Requirements = {
	{ "3", "2S" }, -- 1: Syrup + Silver Butter
	{ "4", "3G" }, -- 2: Honey + Golden Syrup
	{ "5", "4G" }, -- 3: Cloud + Golden Honey
	{ "6", "5D" }, -- 4: Choco + Diamond Cloud
	{ "7", "6G" }, -- 5: Galaxy + Golden Choco
	{ "7G", "6D" }, -- 6
	{ "7D", "6R" }, -- 7
	{ "7R", "7D" }, -- 8+
}

return RebirthSettings
