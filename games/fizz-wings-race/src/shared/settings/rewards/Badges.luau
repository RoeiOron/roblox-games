--!strict
-- Badges and what earns them.

local Badges = {}

-- Paste each badge id from the Creator Dashboard. 0 = not created yet: the rule still fires
-- BadgeService.Triggered but awards nothing.
Badges.BadgeIds = {
	Welcome = 0,
	FirstLaunch = 0,
	SecretLaunch = 0,
	FirstRebirth = 0,
	Rebirth10 = 0,
	FirstFlight = 0,
	Level3 = 0,
	Level6 = 0,
	Level9 = 0,
	GrandPrixWin = 0, -- awarded by RaceEventService (1st place)
	FirstPet = 0,
	LegendaryPet = 0,
	DragonWings = 0,
	GalaxyWings = 0,
	DailyStreak7 = 0,
	Halloween2026 = 0, -- joined while the Halloween 2026 event was on (EventService)
	PumpkinHunter = 0,
}

Badges.Funnel = { "Joined", "FirstShake", "FirstLaunch", "FirstBottle", "FirstEgg", "Zone5", "FirstRebirth" } -- UNUSED see Shared.AnalyticsConfig

-- Badge awarding rules (BadgeService), checked on join and whenever a watched profile field changes. One kind per rule:
--   Stat = "a.b", Min = n      the profile number at that dot path is >= n
--   Flag = "field"              the profile boolean is true
--   Course = "L3"               that flight level has a best time (cleared once)
--   Wings = n                   owns wing tier n (Config.Flight.Wings index)
--   Pets = n                    owns at least n pets
--   PetRarity = "Legendary"     owns a pet of that rarity (Config.Pets[id].Rarity)
--   Event = "Halloween", Earned = n   earned n event currency in total (profile.events[Events.X.Key].earned)
-- Not here: Welcome (on join), GrandPrixWin (RaceEventService), Halloween2026 (EventService). Move a Course rule when new levels ship.
Badges.BadgeRules = {
	FirstLaunch = { Stat = "launches", Min = 1 },
	SecretLaunch = { Stat = "secretLaunches", Min = 1 },
	FirstRebirth = { Stat = "rebirths", Min = 1 },
	Rebirth10 = { Stat = "rebirths", Min = 10 },
	DailyStreak7 = { Stat = "daily.streak", Min = 7 }, -- Config.Daily is a 7-day streak
	FirstFlight = { Flag = "tutorialDone" }, -- the First Flight tutorial race (TutorialRaceService)
	Level3 = { Course = "L3" }, -- last level of STONE CAVES
	Level6 = { Course = "L6" }, -- last level of SANDSTONE CANYONS
	Level9 = { Course = "L9" }, -- last level of THE GIANT TOY ROOM (the last live level today)
	DragonWings = { Wings = 7 },
	GalaxyWings = { Wings = 13 },
	FirstPet = { Pets = 1 },
	LegendaryPet = { PetRarity = "Legendary" },
	PumpkinHunter = { Event = "Halloween", Earned = 300 }, -- ~ half the 600-Pumpkin shop item
}
-- profile fields whose change re-checks the rules (Update must report table fields, see DataService)
Badges.BadgeWatch = { "launches", "secretLaunches", "rebirths", "daily", "tutorialDone", "flight", "pets", "events" }

return Badges
