--!strict
-- Leaderboards.

local Leaderboards = {}

-- Leaderboards, badges, analytics
Leaderboards.Leaderboards = {
	RefreshSeconds = 60,
	Top = 10,
	Boards = {
		Fizz = { Store = "LB_FizzEarned_v1", Title = "TOP FIZZ", Stat = "totalFizzEarned" },
		Wins = { Store = "LB_WinsEarned_v1", Title = "MOST WINS", Stat = "totalWinsEarned" },
		Distance = { Store = "LB_BestLaunch_v1", Title = "BEST LAUNCH", Stat = "bestDistance" },
	},
	Order = { "Fizz", "Wins" }, -- board order at spawn (left to right)
	-- Step 9 (LeaderboardService)
	Scan = 100, -- entries fetched per board (the boards show the first Top); also decides "my rank"
	RankBoard = "Fizz", -- the board behind the HUD rank line
	RankLine = "🏅 Fizz rank #{rank}", -- {rank}
	RankLineNone = "🏅 Fizz rank: {scan}+", -- {scan} = Scan
	MaxValue = 9e18, -- OrderedDataStore values are integers below 2^63
	NameFallback = "Player",
}

return Leaderboards
