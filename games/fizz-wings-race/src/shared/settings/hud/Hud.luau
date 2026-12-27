--!strict
-- Layout of the main screen.

local Hud = {}

-- UI texts
Hud.Hints = {
	"Press SHAKE to shake your soda! Every shake = +1 meter!",
	-- "Release in the red for a bigger launch... if you dare! "
	"Buy bigger bottles for more Fizz per shake!",
	"Hatch eggs - pets multiply your Fizz!",
	"Rebirth for a permanent Fizz multiplier!",
}

Hud.Toasts = require(script.Parent.Toasts)

-- HUD (HudController, FrameManager, BottlesController). The look lives in the MainHUD instances.
Hud.Hud = {
	-- MainHUD UIScale = clamp(height / HeightRef, MinScale, MaxScale), never above height / FitHeight (left column + settings
	-- button must fit) or width / FitWidth (left column + bottom bar + right column). Height/width = safe area of the screen.
	HeightRef = 692,
	MinScale = 0.62,
	MaxScale = 1.25,
	FitHeight = 579,
	FitWidth = 800,

	HoverScale = 1.06, -- button UIScale multipliers
	PressScale = 0.92,
	ButtonTweenSeconds = 0.1,

	PanelFromScale = 0.85, -- panels open/close by scaling from this
	PanelOpenSeconds = 0.18,
	PanelCloseSeconds = 0.12,

	BarTweenSeconds = 0.15, -- level bar fill
	-- LEVEL UP fx: the bar swells and shrinks back, a rising ding plays (Config.Sounds.LevelUp pitched up
	-- in steps)
	LevelUpFx = {
		PopScale = 1.14,
		DipScale = 0.95,
		PopSeconds = 0.12,
		DipSeconds = 0.09,
		SettleSeconds = 0.16,
		Pitches = { 1, 1.26, 1.5, 2 },
		PitchGap = 0.07,
		Volume = 0.7,
	},
	RefreshSeconds = 1, -- timers: Multiplier (boosts expire), pack amounts, ULTRA PACK countdown

	HintSeconds = 6, -- rotating hint line (Config.Hints)
	HintFadeSeconds = 0.35,

	WorldCardSeconds = 4, -- world banner card (StageCard) stays this long on join / world change
	WorldCardSlideSeconds = 0.4,
	WorldCardHiddenY = -0.25, -- StageCard.Position.Y.Scale while hidden

	-- The Wins counter waits for the result popup after a launch (LaunchController -> HudController.HoldWins).
	-- If the popup never comes, the counter catches up this many seconds after the flight should have ended.
	WinsHoldExtraSeconds = 3,

	-- "Next: SCHOOL — 3,200 m to go": a copy of HintLine (same style) placed under it
	NextGoal = {
		Gap = 4, -- px between HintLine and the NextGoal line
		Color = Color3.fromRGB(255, 205, 50), -- HUD yellow
		Text = "Next: {place} — {meters} to go", -- {place} in capitals, {meters} = Format.Meters
		MaxText = "TOP ZONE! Next: {world}", -- {world} in capitals (the next world's name)
		FinalText = "TOP ZONE REACHED!",
		RebirthText = "Rebirth {n} more times to reach {place}!", -- the next zone is above the Fizz cap
		RebirthTextOne = "Rebirth 1 more time to reach {place}!",
	},

	FizzFormat = "🥤 {fizz} / {cap} Fizz", -- {fizz}, {cap} = Formulas.FizzCap(rebirths)
	FizzFullFormat = "MAX! REBIRTH ♻️", -- the Fizz label while the bar is full
	FizzFullLevelFormat = "MAX! LEVEL {level} NEEDED ⬆️", -- bar full but the level is too low
	RebirthPulse = { Degrees = 8, Seconds = 0.18, Pause = 0.6 }, -- the Rebirth button wiggles while the bar is full
	PackBar = { FizzPackS = "+25% BAR", FizzPackM = "+60% BAR", FizzPackL = "FILL BAR" }, -- HUD pack buttons + Shop rows
	PackFull = "BAR FULL ♻️", -- HUD pack buttons while the Fizz bar is full (a pack would add nothing; the click says rebirth first)
	PackFullTransparency = 0.5, -- button background while the bar is full
	PackFullTextTransparency = 0.35,
	AutoRebirthOn = "♻️ AUTO REBIRTH: ON",
	AutoRebirthOff = "♻️ AUTO REBIRTH: OFF",
	PowerFormat = "⚡ {power} Power", -- {power} = "x17.8"
	MultFormat = "{mult} Multiplier", -- {mult} = "x3.5"
	LevelFormat = "Level {level}",
	XpFormat = "{xp} / {next}",
	WinsFormat = "🏆 {wins}",
	RebirthsFormat = "♻️ {rebirths}",
	PackFormat = "+{amount} Fizz",
	AutoOn = "🥤 AUTO: ON",
	AutoOff = "🥤 AUTO: OFF",
	AutoOnColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }, -- HUD green (top, bottom)
	AutoOffColors = { Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) }, -- HUD red
	QuickBoostName = "2X FIZZ",
	QuickBoostPrice = "ONLY {price}", -- {price} = Config.MapLabels.Price
	WinsPassName = "2x Wins",
	-- Settings window (rows exist in Window_Settings.Content): Row = instance name, Key = profile.settings key
	ToggleOn = "ON",
	ToggleOff = "OFF",
	SettingRows = {
		{ Row = "Row_Music", Key = "music" },
		{ Row = "Row_Sfx", Key = "sfx" },
		{ Row = "Row_HidePets", Key = "hidePets" },
		{ Row = "Row_LowFx", Key = "lowFx" },
	},
	CodeMaxLength = 24,
	KeepClearPadding = 8, -- px of air around the LAUNCH area before HUD blocks hide
	-- Shake button = Teleport remote with this destination key (server handler: TravelService)
	ShakeZoneKey = "ShakeZone",
	UltraTitle = "ULTRA PACK",
	UltraTimer = "⏰ {time}", -- {time} = Format.Time
	-- Active timed boosts under the Rebirths counter (one line each, hidden while not active)
	BoostLines = {
		{ Key = "fizz2x", Text = "⚡ 2x Fizz {time}" },
		{ Key = "wins2x", Text = "🏆 2x Wins {time}" },
		{ Key = "server", Text = "🚀 Server 2x Fizz {time}" }, -- the SERVER BOOST someone bought (session serverBoostEnds)
	},
	BoostLineHeight = 20,
	BoostLineColor = Color3.fromRGB(255, 205, 50), -- HUD yellow
	Banner = "World {id} · {name}", -- name in capitals
	WorldCardBig = "World {id}",
	WorldCardRec = "BEST: {best}", -- {best} = Format.Meters; hidden while 0

	Bottles = { -- Gear window (BottlesController): tab Bottles = Fizz prices, tab Wings = Wins prices. Other panels borrow the button colors below.
		Title = "🎒  Gear", -- Window_Bottles title bar
		Tabs = { { Key = "Bottles", Text = "🍾 Bottles" }, { Key = "Wings", Text = "🦅 Wings" } },
		TabHeight = 38,
		TabGap = 8,
		TabColors = { Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }, -- HUD blue
		TabSelectedColors = { Color3.fromRGB(255, 182, 105), Color3.fromRGB(255, 150, 40) }, -- HUD orange
		BottleInfo = "+{perShake} Fizz/shake", -- no fuel: the fuel comes from the Fizz level
		WingName = "🦅 %s",
		WingInfo = "Glide {glide} · Turn {turn}",
		HeaderWings = "🏆 Your Wins: {wins}",
		BuyWings = "{price} 🏆",
		NeedRebirth = "♻️ Rebirth x{n}", -- the Fizz bar can't hold this price yet: {n} = rebirths still needed
		LockedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
		RowHeight = 56,
		RowGap = 8,
		ButtonSize = Vector2.new(124, 40),
		HeaderHeight = 32,
		Header = "🏆 Your Wins: {wins}", -- bottles cost Wins
		Buy = "{price} 🏆",
		Equip = "Equip",
		Equipped = "Equipped",
		BuyColors = { Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }, -- can afford
		CantAffordColors = { Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) },
		EquipColors = { Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) },
		EquippedColors = { Color3.fromRGB(200, 200, 215), Color3.fromRGB(150, 150, 170) },
		EquippedStroke = Color3.fromRGB(255, 205, 50), -- row outline of the bottle in your hand
		InfoColor = Color3.fromRGB(255, 205, 50),
		CardColors = { Color3.fromRGB(86, 78, 140), Color3.fromRGB(54, 48, 96) }, -- row background (top, bottom): dark violet instead of the yellow title bar
		ClickCooldown = 0.25, -- seconds between clicks on the same row
	},
}

-- UI style (from MainHUD: FredokaOne, white text, dark stroke). Use for every new label.
Hud.UiStyle = {
	Font = "rbxasset://fonts/families/GothamSSm.json",
	TextColor = Color3.fromRGB(255, 255, 255),
	StrokeColor = Color3.fromRGB(28, 22, 40),
	StrokeThickness = 3,
	CornerRadius = 12,
}

return Hud
