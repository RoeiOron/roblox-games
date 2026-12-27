--!strict
-- Playtime gifts, daily rewards, offline earnings and codes.

local FreeRewards = {}

-- Free rewards
-- Reward kinds: Fizz (SecondsOfAuto), Wins (ZoneWinsTimes = x current zone Wins),
--               Boost (Boost + Seconds), Pet (Pet)
FreeRewards.PlaytimeGifts = {
	{ Minutes = 2, Reward = { Kind = "Fizz", SecondsOfAuto = 120 } },
	{ Minutes = 5, Reward = { Kind = "Wins", ZoneWinsTimes = 10 } },
	{ Minutes = 10, Reward = { Kind = "Boost", Boost = "fizz2x", Seconds = 600 } },
	{ Minutes = 15, Reward = { Kind = "Fizz", SecondsOfAuto = 300 } },
	{ Minutes = 20, Reward = { Kind = "Wins", ZoneWinsTimes = 25 } },
	{ Minutes = 30, Reward = { Kind = "Boost", Boost = "wins2x", Seconds = 600 } },
	{ Minutes = 45, Reward = { Kind = "Fizz", SecondsOfAuto = 900 } },
	{ Minutes = 60, Reward = { Kind = "Wins", ZoneWinsTimes = 60 } },
}

FreeRewards.Daily = {
	{ Kind = "Wins", ZoneWinsTimes = 10 },
	{ Kind = "Egg", Egg = "HauntedEgg", Fallback = { Kind = "Fizz", SecondsOfAuto = 300 } }, -- day 2: a free Haunted Egg hatch while the Halloween event is on
	{ Kind = "Boost", Boost = "fizz2x", Seconds = 900 },
	{ Kind = "Wins", ZoneWinsTimes = 30 },
	{ Kind = "Boost", Boost = "wins2x", Seconds = 900 },
	{ Kind = "Fizz", SecondsOfAuto = 900 },
	{ Kind = "Wins", ZoneWinsTimes = 200 }, -- day 7
}

FreeRewards.Offline = {
	Fraction = 0.10,
	MaxSeconds = 86_400,
	AssumedShakesPerSecond = 3,
	MinSecondsAway = 60, -- no popup for quick rejoins
	HudLine = "YOU EARN {fizz} FIZZ/DAY OFFLINE", -- HUD line under the counters; {fizz} = Format.Number of Formulas.OfflineFizzPerDay
	HudColor = Color3.fromRGB(150, 200, 255),
	HudLineHeight = 32, -- px at HUD scale 1: two short lines, so the text stays readable in the 170 px counters column
}

FreeRewards.Codes = {
	RELEASE = { Reward = { Kind = "Boost", Boost = "fizz2x", Seconds = 900 } },
	LAUNCH = { Reward = { Kind = "Wins", Amount = 100 } },
	SODA = { Reward = { Kind = "Boost", Boost = "wins2x", Seconds = 900 } },
	-- Halloween 2026: only while the event is on (Event); the reward kinds are added by EventService (RewardsService.RegisterKind)
	SPOOKY = { Reward = { Kind = "Pumpkins", Amount = 50 }, Event = "Halloween" },
	BOO = { Reward = { Kind = "PumpkinBoost" }, Event = "Halloween" },
}

return FreeRewards
