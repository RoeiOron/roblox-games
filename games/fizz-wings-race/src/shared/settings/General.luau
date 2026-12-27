--!strict
-- Names, saving, admins and debug switches.

local General = {}

-- General
General.GameName = "+1 Fizz Launch"
General.Tagline = "Every shake = +1 meter!"
General.DataVersion = 1

General.AdminIds = {}

General.GroupId = 0 -- your Roblox group id (0 = group bonus off)

General.Debug = {
	FastTimers = false, -- MUST be false when publishing
	TimerScale = 0.05, -- when FastTimers is on, every timer is multiplied by this
	PrintStateUpdates = false,
}

-- Saving
General.Save = {
	DataStoreName = "PlayerData_v1",
	KeyPrefix = "u_",
	AutosaveSeconds = 120,
	SessionLockSeconds = 300,
	Retries = 3,
	RetryBaseDelay = 1, -- seconds, doubles each retry
	MaxReceiptsStored = 50,
	SessionLockRetryDelay = 5, -- seconds between tries while another server holds the lock (Retries tries, then take over)
	KickMessage = "We couldn't load your data, so we stopped to keep it safe. Please rejoin in a minute!",
}

General.StateUpdatesPerSecond = 10

-- Player list stats: Name = shown label, Field = profile field
General.Leaderstats = {
	{ Name = "Fizz", Field = "fizz" },
	{ Name = "Wins", Field = "wins" },
	{ Name = "Rebirths", Field = "rebirths" },
}

-- Group bonus
General.Group = {
	FizzMult = 1.1,
	RecheckSeconds = 300,
}

return General
