--!strict
-- Coins, gems and when each menu tab opens.

local Economy = {}

-- We have 3 upgrades, so a win pays a bit less: about 0.5 level of each upgrade per campaign level,
-- everything maxed around level 100.
function Economy.WinCoins(level: number?): number
	return 50 + 90 * (level or 3)
end
Economy.CoinsLose = 25

-- Menu tabs unlock by campaign level
Economy.Unlocks = { Upgrades = 4, Shop = 5, Squad = 2, Battle = 1, Stats = 2, Wheel = 5 } -- Squad from level 2; Wheel = lucky wheel -- Battle (FFA / Teams) open from the start
Economy.FirstHeroLevel = 5 -- reaching this level gives a free squad pack with the first hero
Economy.GemsPerWin = 2
Economy.RegionClearGems = 5
-- free gems (wins, region clears, the daily shop claim) are capped per UTC day; bought gems are not
Economy.FreeGemsPerDay = 50
-- give up to n free gems, respecting the daily cap; returns how many were given (server only)
function Economy.GiveFreeGems(prof: any, n: number): number
	local day = os.time() // 86400
	if prof.GemsDay ~= day then
		prof.GemsDay, prof.GemsToday = day, 0
	end
	local give = math.clamp(Economy.FreeGemsPerDay - (prof.GemsToday or 0), 0, n)
	prof.GemsToday = (prof.GemsToday or 0) + give
	prof.Gems += give
	return give
end

return Economy
