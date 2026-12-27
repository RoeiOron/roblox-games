--!strict
-- Text, sizes and colours of the flight screens.

local FlightScreens = {}

FlightScreens.flightUi = {
	DisplayOrder = 16,
	BoostSize = 130, -- px at factor 1 (same as the LAUNCH button)
	BoostMargin = Vector2.new(24, 170),
	BoostText = "BOOST",
	BoostIcon = "🔥",
	BoostColors = { Color3.fromRGB(255, 182, 105), Color3.fromRGB(255, 150, 40) },
	BoostOnColors = { Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) },
	FuelSize = Vector2.new(34, 220),
	FuelGap = 14,
	FuelColor = Color3.fromRGB(70, 210, 120), -- Fizz green = the HUD level bar: the fuel comes from your Fizz level
	FuelIcon = "🥤", -- over the bar
	FuelLevel = "Lv {level}", -- under the bar
	FuelLowColor = Color3.fromRGB(245, 72, 72),
	RetryText = "RESTART (R)",
	RetryPaidText = "Retry last ring for", -- + Robux hexagon and the price (FlightController.setCaptionPrice); -- crash card: pay, wait Config.Retry.TimerSeconds, fly on from the last ring you took
	RetryPaidFreeText = "Retry last ring (paid)", -- a paid retry that was bought too late: used up on the next crash
	RetryCountdown = "Flying on in {s}...",
	RetrySize = Vector2.new(170, 50),
	ResultTitles = {
		Finish = "COURSE CLEAR!",
		Land = "LANDED",
		Crash = "CRASHED! 💥",
		Bonk = "BONK! 🧱",
		Water = "SPLASH! 💦",
		Out = "OUT OF BOUNDS",
		Cancel = "FLIGHT CANCELLED",
		Missed = "MISSED A CHECKPOINT! ⛳", -- The server did not count a checkpoint / the gate (FlightService ends the flight)
	},
	ResultLine = "{distance} m · ⭐ {rings}/{total} rings · ⏱ {time}",
	MedalLine = "🥇 {gold}  🥈 {silver}  🥉 {bronze}",
	Medals = { Gold = "🥇 GOLD!", Silver = "🥈 SILVER!", Bronze = "🥉 BRONZE!" },
	NewBest = "NEW BEST!",
	ComboToast = "⭐ COMBO x{count}! +{fizz} Fizz",
	BoostToast = "⛽ +FUEL",
	RefuelToast = "⛽ FULL TANK!",
	CheckpointToast = "✅ CHECKPOINT {n}",
	CheckpointMissedToast = "⛳ Missed a checkpoint!", -- you crossed the finish without one, or the server did not see you pass it
	OutToast = "Out of bounds!",
	LockedToast = "🔒 Clear {level} first!",
	WalkBackToast = "🚫 No walking here! Launch or fly to get there.",
	GearToast = "🔒 {level} needs {gear}!", -- (old hard gear lock; NeedGear is only RECOMMENDED now)
	GearJoin = " + ",
	RecommendToast = "⚠️ Recommended for {level}: {gear}. You may not make it!", -- weaker gear than course.NeedGear: you may start anyway
	ReachedLine = "📍 {pct}% of the way · best {best}%", -- fail card (crash / out / landed)
	HintFuel = "⛽ Out of fuel! Shake to {bottle} for more fuel", -- {bottle} = "Fizz Lv N"
	HintWings = "✈️ You dropped! {wings} glide further",
	HintSkill = "💪 Your gear can do it - try again!",
	RecommendSign = "Recommended: 🥤 {bottle} · ✈️ {wings}", -- start platform billboard (TunnelLobbyController); {bottle} = FuelNeed
	FuelNeed = "Fizz Lv {level}", -- the recommended fuel is a Fizz level now
	RecommendOk = "✅ Your gear is ready",
	RecommendLow = "⚠️ Your gear is weaker - you may not make it",
	BestPct = "📍 Best: {pct}%",
	GateToast = "🏆 +{wins} TROPHIES!",
	PlatformToast = "🏆 Step on a trophy pad to take your Wins!", -- on the finish deck
	PlatformWarn = "⏳ FREE in {s}s…",
	PlatformFree = "+{wins} Wins", -- the floating titles over the pads, set locally with this clear's real Wins (3x = 3 x that)
	PlatformTriple = "+{wins} Wins",
	WinsFly = "🏆 +{wins}", -- back in the hub, the Wins you got fly into the wallet (FlightController.flyWinsToWallet)
	WinsFlyDelay = 0.6, -- s after arriving in the hub
	WinsFlyHoldMax = 60, -- s: the HUD Wins counter waits at most this long for the fly-in
	TripleButton = "💰 3x WINS! +{extra} 🏆", -- the price (Robux hexagon + number, Store.PriceText "R$84") is a separate tag, FlightController.setCaptionPrice
	TripleDone = "✅ 3x WINS!",
	TripleColors = { Color3.fromRGB(255, 226, 120), Color3.fromRGB(255, 190, 40) }, -- HUD gold
	TripleDoneColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
	CardSize = Vector2.new(560, 270), -- result card (crash / landed / ...)
	FinishCardHeight = 372, -- the clear card is taller: rewards line + the 3x button
	RewardsTop = 190, -- px from the card top (clear card only)
	TripleTop = 234,
	ResultWins = "+{wins} Wins 🏆",
	ResultFizz = "+{fizz} Fizz 🥤",
	StatsLine = "⭐ {rings}/{total}   ⏱ {time}   💨 {speed}",
	MinFactor = 0.85,
	MaxFactor = 1.25,
}

return FlightScreens
