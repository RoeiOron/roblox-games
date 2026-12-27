--!strict
-- Analytics: every name, step list, bucket, whitelist and number that TelemetryService uses. Kept OUT
-- of Shared.Config. The old Config.Funnel list is unused now.
--
-- Custom fields: Roblox allows CustomField01..03, string values, at most 8,000 unique combinations per event. The fields of every
-- event are written next to it below as  [CF01 x CF02 x CF03 = combinations].
--   Default set (TelemetryService.Fields): CF01 = RebirthBucket (7), CF02 = Payer (2), CF03 = the event's own dimension.
--
-- Rule that shapes every funnel (Roblox docs): a step logged while earlier steps are missing marks the earlier steps done.
-- So a funnel only holds steps that really cannot happen out of order in this game; optional actions are milestones / counters.

local AnalyticsConfig = {}

AnalyticsConfig.Debug = {
	Print = true, -- Studio only: "[Analytics] ..." lines in the output (AnalyticsService does nothing in Studio)
}

-- Onboarding (LogOnboardingFunnelStepEvent, once per player forever; also remembered in profile.analytics.onboarding)
-- [RebirthBucket 7 x Payer 2 x Platform 4 = 56]
-- Checked against the code
--   * FirstShake was step 2 in the proposal. NOT forced: a new player can walk to portal 1 and fly L1 without ever shaking
--     (auto-shake is off by default, the SHAKE button is optional) -> milestone FirstShake.
--   * LeftSpawn IS forced before any level: portal 1 is ~95 studs from the spawn, the Teleport menu only goes to Spawn / Egg Shop
--     (80 studs away, so it counts as leaving too).
--   * FirstRing -> FirstLevelCleared: every level's path runs through rings before the finish portal.
--   * FirstFinishReward: every clear of L1-L9 drops you on the finish deck; leaving it (FREE pad, 3x pad or the timer) takes the
--     reward, so it always comes right after the first clear and before a second clear.
--   * FirstGearBought: NOT forced (bottle 2 costs Fizz that shaking gives before any level; lane launches pay Wins for wings)
--     -> milestone FirstGearBought.
--   * FirstRebirth: NOT forced after SecondLevelCleared (a rebirth needs a full bar only) -> milestone FirstRebirth.
AnalyticsConfig.Onboarding = {
	LeftSpawnStuds = 40, -- HumanoidRootPart this far from the lobby spawn = LeftSpawn
	CheckSeconds = 2,
	Steps = {
		{ Key = "Joined", Name = "Joined" }, -- profile loaded
		{ Key = "LeftSpawn", Name = "LeftSpawn" }, -- 40 studs from the spawn
		{ Key = "FirstLevelStarted", Name = "FirstLevelStarted" }, -- first launch from a level pad (L1-L9)
		{ Key = "FirstRing", Name = "FirstRing" }, -- first ring in a level
		{ Key = "FirstLevelCleared", Name = "FirstLevelCleared" }, -- first finish of any level
		{ Key = "FirstFinishReward", Name = "FirstFinishReward" }, -- left the finish deck (FREE / 3x / timer)
		{ Key = "SecondLevelCleared", Name = "SecondLevelCleared" }, -- cleared a level other than the first one
	},
}

-- Recurring funnels (LogFunnelStepEvent). 7 funnels (+ onboarding = 8 dashboard tabs, the limit is 10).
AnalyticsConfig.Funnels = {
	-- every level attempt. Session = GUID at PadEntered. [RebirthBucket 7 x Gear 5 x Level 11 = 385]
	LevelRun = { "PadEntered", "Launched", "Ring25", "Ring50", "Ring75", "Finished", "RewardTaken" },
	-- every buy flow. Session = GUID per opening. [Entry 18 x Sku ~70 x Payer 2 = ~2,520]
	ShopPurchase = { "Opened", "Prompted", "Purchased" },
	-- each rebirth cycle. Session = "<userId>-r<rebirths before>". [RebirthBucket 7 x Payer 2 x Method 4 = 56]
	Rebirth = { "BarHalf", "BarFull", "Rebirthed" },
	-- each hatch panel opening. Session = GUID. [RebirthBucket 7 x Payer 2 x Egg 4 = 56]
	Hatch = { "PanelOpened", "HatchPressed", "Hatched", "Equipped" },
	-- the scheduled race. Session = "<userId>-<slot start unix>". [RebirthBucket 7 x Gear 5 x Map 2 = 70]
	-- PopupShown stays: the race can ONLY be joined with the popup's JOIN button (RaceJoin is refused outside the Open state).
	RaceEvent = { "PopupShown", "Joined", "Started", "Finished", "WonWheel", "WheelClaimed" },
	-- big popups / HUD offer cards. Session = GUID per showing. [RebirthBucket 7 x Payer 2 x Offer 11 = 154]
	Offer = { "Shown", "Tapped", "Purchased" },
	-- the daily session. Session = "<userId>-<UTC day>". [DayStreak 7 x RebirthBucket 7 x Payer 2 = 98]
	-- Changed from the proposal: DailyClaimed / GiftClaimed / Gift5Claimed are optional and can come in any order (gifts open at
	-- 2..60 min, the daily any time), so as funnel steps they would falsely complete each other. The funnel keeps only the
	-- time-forced steps; the claims are counters (DailyClaimed, GiftClaimed with the gift number).
	DailyLoop = { "Joined", "Played5Min", "Played15Min", "Played30Min" },
}
AnalyticsConfig.DailyMinutes = { Played5Min = 5, Played15Min = 15, Played30Min = 30 }

-- Buckets
AnalyticsConfig.Buckets = {
	-- the tier gates are 8 / 20 / 30 / 40 rebirths
	Rebirth = {
		{ 0, "R0" },
		{ 1, "R1-2" },
		{ 3, "R3-7" },
		{ 8, "R8-19" },
		{ 20, "R20-29" },
		{ 30, "R30-39" },
		{ 40, "R40+" },
	},
	-- coarse gear bucket by the equipped bottle index (never the raw bottle x wings pair: too many combinations)
	Gear = { { 1, "G1" }, { 3, "G2" }, { 5, "G3" }, { 8, "G4" }, { 11, "G5" } },
	-- how full the bar was (RebirthSkippedEarly)
	Bar = { { 0, "0-25" }, { 0.25, "25-50" }, { 0.5, "50-75" }, { 0.75, "75-100" } },
	DayStreakMax = 7, -- D1..D6, D7+
}

-- Economy (LogEconomyEvent). [RebirthBucket 7 x Payer 2 x Level 13 = 182]
AnalyticsConfig.Economy = {
	FlushSeconds = 60, -- Gameplay sources (shakes, rings, training ticks, lane coins ...) are summed per player and flushed this often
	-- Robux: the economy-events guide only names Robux as what an IAP is paid with ("IAP (source) - In-app purchases exchanging
	-- Robux for resources"); it never lists "Robux" as a currencyType, and Roblox tracks Robux revenue itself. Unclear = not used:
	-- every real Robux grant is the custom event RobuxPurchase (value = Config price) instead. [Sku x Entry x RebirthBucket]
	RobuxEvent = "RobuxPurchase",
}

-- Milestones (LogCustomEvent "Milestone_<Name>", once per player ever: profile.analytics.milestones). [7 x 2 x 1 = 14]
-- Badge hooks later: FirstLevelCleared, Tier2Unlocked, FirstRaceWin, FirstRebirth each fire from ONE place (TelemetryService.Milestone).
AnalyticsConfig.Milestones = {
	"FirstShake",
	"FirstLeftSpawn",
	"FirstGearBought",
	"FirstLevelCleared",
	"FirstTrainingPad",
	"FirstPaidTrainingPad",
	"FirstLaneLaunch",
	"FirstWingsBought",
	"FirstEgg",
	"FirstPetEquipped",
	"FirstRebirth",
	"Rebirth5",
	"Tier2Unlocked",
	"Tier3Unlocked",
	"Tier4Unlocked",
	"Tier5Unlocked",
	"AllW1Cleared",
	"AllW2Cleared",
	"AllW3Cleared",
	"FirstGold",
	"FirstMeadowVisit",
	"FirstBombThrown",
	"FirstTowerToppled",
	"FirstRaceEventJoined",
	"FirstRaceWin",
	"FirstDailyClaim",
	"DailyDay7",
	"FirstGiftClaim",
	"FirstCodeRedeemed",
	"FirstRobuxPurchase",
	"AllPumpkinsFound",
	"MusicTurnedOff",
	"LaneZone5",
}
AnalyticsConfig.TierGates = { Tier2Unlocked = 8, Tier3Unlocked = 20, Tier4Unlocked = 30, Tier5Unlocked = 40 }
AnalyticsConfig.WorldLevels =
	{ AllW1Cleared = { "L1", "L2", "L3" }, AllW2Cleared = { "L4", "L5", "L6" }, AllW3Cleared = { "L7", "L8", "L9" } }

-- Counters (LogCustomEvent with a value). Throttled to once per player per ThrottleSeconds each, except the names in Unthrottled.
AnalyticsConfig.Counters = {
	ThrottleSeconds = 300,
	Unthrottled = { RebirthSkippedEarly = true, DailyClaimed = true, GiftClaimed = true },
	-- TeleportUsed [dest], SettingsOpened, RetryRingPrompted, RebirthWindowOpened, RebirthSkippedEarly [bar], DailyClaimed [streak],
	-- GiftClaimed [gift n], RobuxPurchase [Sku x Entry x RebirthBucket]
}

AnalyticsConfig.OfferShownSeconds = 600 -- a HUD card is always on screen: count "Shown" once per player per offer per 10 min

-- Client reports (RemoteEvent ReplicatedStorage.Remotes.AnalyticsReport): keys and whitelists. The client never sends step numbers.
AnalyticsConfig.Report = {
	PerSecond = 1, -- 10 per 10 s per player
	Burst = 10,
	Keys = {
		Platform = true,
		ShopOpened = true,
		OfferShown = true,
		OfferTapped = true,
		PromptedPurchase = true,
		RebirthWindowOpened = true,
		HatchPanelOpened = true,
		SettingsOpened = true,
	},
}
AnalyticsConfig.Platforms = { Touch = true, Gamepad = true, Keyboard = true }
AnalyticsConfig.AllowedEntries = {
	HudShop = true,
	HudOffer2xFizz = true,
	HudOffer2xWins = true,
	HudAutoOffer = true,
	TitanPodium = true,
	ExclusivePetPodium = true,
	TrainingPad = true,
	BackpackRobux = true,
	FinishTriple = true,
	RetryRing = true,
	RebirthSkip = true,
	OfflineClaim10x = true,
	HudPack = true,
	HatchPanel = true,
	EventShop = true,
	SmartWinsPrompt = true,
	SmartFizzPrompt = true,
	Unknown = true,
}
AnalyticsConfig.AllowedOffers = {
	Titan = true,
	ExclusivePet = true,
	Ultra = true,
	QuickBoost2xFizz = true,
	PassAd2xWins = true,
	AutoRebirth = true,
	AutoShake = true,
	OfflineClaim10x = true,
	FinishTriple = true,
	RetryRing = true,
}
AnalyticsConfig.AllowedEggs = { SodaEgg = true, GoldenEgg = true, HauntedEgg = true }

-- which offer a Sku belongs to (Offer funnel step 3) and the entry to assume when a purchase arrives with no open shop session
AnalyticsConfig.OfferBySku = {
	TitanBundle = "Titan",
	ColaCatPet = "ExclusivePet",
	UltraPack = "Ultra",
	DoubleFizz = "QuickBoost2xFizz",
	TwoXWins = "PassAd2xWins",
	AutoRebirth = "AutoRebirth",
	FastAuto = "AutoShake",
	OfflineBoost = "OfflineClaim10x",
	WinsTriple = "FinishTriple",
	FlightRetry = "RetryRing",
}
AnalyticsConfig.EntryByOffer = {
	Titan = "TitanPodium",
	ExclusivePet = "ExclusivePetPodium",
	QuickBoost2xFizz = "HudOffer2xFizz",
	PassAd2xWins = "HudOffer2xWins",
	AutoRebirth = "HudAutoOffer",
	AutoShake = "HudAutoOffer",
	OfflineClaim10x = "OfflineClaim10x",
	FinishTriple = "FinishTriple",
	RetryRing = "RetryRing",
	Ultra = "HudShop",
}

return AnalyticsConfig
