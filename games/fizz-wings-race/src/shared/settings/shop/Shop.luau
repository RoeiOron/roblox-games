--!strict
-- Edit it here; Config.lua requires it.
return {
	Tabs = {
		{ Key = "Passes", Text = "🎟️ PASSES" },
		{ Key = "Boosts", Text = "⚡ BOOSTS" },
		{ Key = "Packs", Text = "📦 PACKS" },
	},
	Passes = {
		"TitanBundle",
		"TwoXFizz",
		"TwoXWins",
		"FastAuto",
		"PetSlots",
		"TripleHatch",
		"AutoRebirth", -- No VIP pass in the shop
		"GoldFountain",
		"RoseFountain",
		"DiamondFountain",
		"RubyFountain",
		"RainbowFountain",
	},
	Boosts = {
		"UltraPack",
		"ProPack",
		"ServerBoost",
		"FizzBoost10",
		"FizzBoost30",
		"FizzBoost60",
		"WinsBoost10",
		"WinsBoost30",
		"WinsBoost60",
	}, -- UltraPack row only shows while its offer runs
	Packs = { "FizzPackS", "FizzPackM", "FizzPackL", "WinsPackS", "WinsPackM", "WinsPackL" },
	Icons = {
		TitanBundle = "👑",
		TwoXFizz = "🥤",
		TwoXWins = "🏆",
		FastAuto = "⚡",
		PetSlots = "🐾",
		TripleHatch = "🥚",
		VIP = "⭐",
		AutoRebirth = "♻️",
		GoldFountain = "⛲",
		RoseFountain = "🌹",
		RubyFountain = "💎",
		RainbowFountain = "🌈",
		FoxPet = "🦊",
		CatPet = "🐱", -- Special pet cards
		UltraPack = "🎁",
		FizzBoost30 = "⏰",
		WinsBoost30 = "⏰",
		DiamondFountain = "💠",
		ProPack = "📦",
		ServerBoost = "🌐",
		FizzBoost10 = "⏰",
		FizzBoost60 = "⏰",
		WinsBoost10 = "⏰",
		WinsBoost60 = "⏰",
		FizzPackS = "🥤",
		FizzPackM = "🥤",
		FizzPackL = "🥤",
		WinsPackS = "🏆",
		WinsPackM = "🏆",
		WinsPackL = "🏆",
	},
	FizzLine = "+{amount} Fizz",
	WinsLine = "+{amount} Wins",
	BoostLine = "Double {what} for {time} · stacks",
	BoostActiveLine = "Active · {time} left · buy to extend",
	BoostWhat = { fizz2x = "Fizz", wins2x = "Wins" },
	UltraLine = "⏰ {time} · 2x Fizz + 2x Wins 1h + pet!",
	Owned = "Owned",
	TabHeight = 44,
	TabGap = 8,
	ListTop = 54, -- the scrolling list starts this far below the top of Content
	RowHeight = 72,
	RowGap = 8,
	Padding = 8,
	IconWidth = 48,
	NameFraction = 0.55, -- top part of the row for the name, the rest for the line under it
	SubTextSize = 18,
	IconTextSize = 44,
	ButtonSize = Vector2.new(124, 46),
	ScrollBar = 6,
	RefreshSeconds = 1, -- timers while the panel is open
	SubColor = Color3.fromRGB(255, 205, 50), -- HUD yellow
	-- Shop rows no longer use the yellow title-bar gradient (yellow text on yellow): dark violet, same as the HUD bars
	CardColors = { Color3.fromRGB(86, 78, 140), Color3.fromRGB(54, 48, 96) },
	TabColors = { Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }, -- HUD blue
	TabSelectedColors = { Color3.fromRGB(255, 182, 105), Color3.fromRGB(255, 150, 40) }, -- HUD orange
	BuyColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }, -- HUD green
	OwnedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
}
