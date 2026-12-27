--!strict
-- Layout of the reward windows.

local RewardWindows = {}

-- Free rewards (RewardsService, SettingsService) and their panels (RewardsController)
RewardWindows.Rewards = {
	Retries = 3, -- IsInGroup / badge calls (delay doubles from RetryBaseDelay)
	RetryBaseDelay = 1,
	GiftToleranceSeconds = 1.5, -- a gift may be claimed this much before its timer ends (clock rounding)
	DailyDaySeconds = 86_400, -- one Daily day (UTC). FastTimers scales it.
	DailyCheckSeconds = 10, -- how often the server checks whether a new Daily day has started
	GroupToastDelaySeconds = 20, -- the first "Join the group" toast comes this long after joining
	AdminDays = 1, -- /dailyskip pretends this many days passed
	BoostNames = { fizz2x = "2x Fizz Boost", wins2x = "2x Wins Boost" },
}

-- How a reward is described (gift cells, Daily cards, toasts). Reward = Config.PlaytimeGifts / Daily / Codes entry.
RewardWindows.RewardUi = {
	Icons = { Fizz = "🥤", Wins = "🏆", Boost = "⚡", Pet = "🐾", Egg = "🥚" },
	Lines = {
		Fizz = "+{amount} Fizz",
		Wins = "+{amount} Wins",
		Boost = "2x {what} {minutes}m",
		Pet = "{name}",
		Egg = "{name}",
	},
	Short = { Fizz = "+{amount}", Wins = "+{amount}", Boost = "2x {what} {minutes}m", Pet = "{name}", Egg = "{name}" },
	BarFull = "BAR FULL ♻️", -- a Fizz reward that can be claimed now but would add nothing (the server refuses it, see RewardBarFull)
	CardColors = { Color3.fromRGB(86, 78, 140), Color3.fromRGB(54, 48, 96) }, -- gift / Daily cards: dark violet (the yellow sub text reads on it)
}

-- FREE gifts panel (Window_Gifts, Content 572 x 390)
RewardWindows.GiftsUi = {
	Header = "Stay and play! Gifts reset every visit.",
	HeaderHeight = 30,
	HeaderGap = 8,
	CellSize = Vector2.new(272, 76),
	CellGap = 8,
	ScrollBar = 6,
	Padding = 8,
	IconWidth = 40,
	NameFraction = 0.5, -- top part of a cell for the name, the rest for the reward line
	SubTextSize = 18,
	IconTextSize = 36,
	NameFormat = "🎁 {minutes} min",
	Ready = "Claim!",
	Claimed = "✔ Claimed",
	ButtonSize = Vector2.new(100, 44),
	RefreshSeconds = 1,
	SubColor = Color3.fromRGB(255, 205, 50), -- HUD yellow
	ReadyStroke = Color3.fromRGB(255, 205, 50),
	ReadyColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }, -- HUD green
	WaitColors = { Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }, -- HUD blue (timer)
	ClaimedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
	ClaimedTransparency = 0.35,
	ClickCooldown = 0.5,
}

-- Daily panel (Window_Daily, Content 542 x 300): header, 7 day cards, claim button
RewardWindows.DailyUi = {
	Header = "Come back every day for bigger rewards!",
	StreakLine = "🔥 Streak: {streak}", -- shown right of the header; {streak} = days in a row
	HeaderHeight = 28,
	Gap = 8,
	CardHeight = 180,
	ButtonHeight = 54,
	ButtonTextSize = 26,
	DayName = "DAY {day}",
	DayNameFraction = 0.2,
	IconFraction = 0.46,
	DoneMark = "✔",
	PetIcon = "🦊", -- day-7 pet card
	TodayStroke = Color3.fromRGB(255, 205, 50), -- HUD yellow
	DoneColor = Color3.fromRGB(150, 255, 150),
	DoneTransparency = 0.45,
	Claim = "Claim Day {day}",
	Wait = "NEXT REWARD IN {time}",
	ClaimColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) },
	WaitColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
	RefreshSeconds = 1,
	ClickCooldown = 0.5,
}

-- Welcome-back popup (Window_Offline, Content 412 x 170)
RewardWindows.OfflineUi = {
	Title = "WELCOME BACK!",
	Away = "You were away for {time}", -- {time} = Format.Time
	Amount = "+{fizz} Fizz",
	Button = "AWESOME!",
	TitleHeight = 36, -- 36 + 24 + 48 + 44 + 3 x 4 = 164 (Content is 170 high)
	LineHeight = 24,
	AmountHeight = 48,
	ButtonHeight = 44,
	Gap = 4,
	AmountColor = Color3.fromRGB(255, 205, 50), -- HUD yellow
	ButtonColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) },
	OpenDelaySeconds = 1, -- after the state arrives (lets the world card slide in first)
}

return RewardWindows
