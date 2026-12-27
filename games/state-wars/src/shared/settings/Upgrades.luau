--!strict
-- Permanent upgrades bought with coins.

local Upgrades = {}

-- Upgrades (coins, saved) - the three
Upgrades.Upgrades = {
	{ id = "StartUnits", name = "GARRISON", desc = "Units at start", perLevel = 1, maxLevel = 50 },
	{ id = "Production", name = "PRODUCTION", desc = "Units per second", perLevel = 0.03, maxLevel = 50 }, -- max 2.5x
	{ id = "Capacity", name = "CAPACITY", desc = "Max units per base", perLevel = 0.03, maxLevel = 50 }, -- max 2.5x
}
-- FFA / 3v3 are fair: every player and bot uses these levels, whatever they own (battle uses at most level 50 anyway)
Upgrades.MPLevels = { upgrades = 10, items = 5 } -- upgrades: Garrison/Production/Capacity level; items: general/unit/base level
--   cost(L) = 50 + 25 * L^1.45  ->  L10 755, L20 1975, L30 3515, L49 7109
function Upgrades.UpgradeCost(level: number): number
	return math.floor(50 + 25 * level ^ 1.45 + 0.5)
end
Upgrades.OfflineMaxHours = 8

return Upgrades
