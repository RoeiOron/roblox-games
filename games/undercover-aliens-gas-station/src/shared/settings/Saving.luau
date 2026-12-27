--!strict
-- Names of the saved data. Changing them would lose player progress.

local Saving = {}

Saving.DataStoreName = "AlienStation_v2"
Saving.TopEarnersStore = "AlienTopEarners_v1" -- OrderedDataStore: userId -> lifetime dollars a player personally earned (lobby board)
Saving.CrewStore = "AlienCrew_v1" -- DataStore: userId -> { earned = cents } (CrewProgress: each player's own progress)
-- crew ranks from the money a player personally brought in (dollars, lifetime, any crew)
Saving.CrewRanks = {
	{ from = 0, name = "Rookie" },
	{ from = 250, name = "Clerk" },
	{ from = 1000, name = "Shift Lead" },
	{ from = 5000, name = "Manager" },
	{ from = 20000, name = "Regional Overlord" },
}
Saving.AutosaveInterval = 90

-- One-time save wipe: userId -> tag. A player whose saves don't carry this tag starts fresh ONCE
-- (station: day 1 + tutorial + no upgrades; crew rank: Rookie). Looks are kept. Change the tag to wipe again.
Saving.ResetSaves = {} :: { [number]: string }

return Saving
