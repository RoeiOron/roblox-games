--!strict
-- The friend boost and the leaderboard.

local Social = {}

-- TOP GROWERS (TopGrowersService): an ALL-SERVERS board on the World Tree (OrderedDataStore).
-- Score = Replants x 50 + (TreeTier - 1) x 5 + TreeLevel: it always goes up as you progress.
Social.TopGrowers = { Store = "TopGrowers_v1", Size = 10, SaveEvery = 60, RefreshEvery = 120 }
function Social.GrowerScore(tier: number, level: number, replants: number): number
	if (tier or 0) < 1 then
		return 0
	end
	return (replants or 0) * 50 + (tier - 1) * 5 + (level or 1)
end
-- score -> replants, tier, level (the inverse, for the board)
function Social.GrowerFromScore(score: number): (number, number, number)
	local replants = math.floor((score - 1) / 50)
	local rest = score - replants * 50 -- 1..50
	local tier = math.floor((rest - 1) / 5) + 1
	return replants, tier, rest - (tier - 1) * 5
end

-- FRIEND BOOST: +10% sell value per friend playing in the same server (max +50%)
Social.FriendBoost = { PerFriend = 0.10, Max = 0.50 }

return Social
