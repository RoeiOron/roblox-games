--!strict
-- Saved player profile: UpdateAsync only, retries with backoff, session lock, autosave, save on leave
-- + BindToClose, migration by version, kick on failed load. Data that failed to load is never
-- overwritten (the profile is simply never created).
--
-- API
--   DataService.Get(player) -> profile?           nil until loaded
--   DataService.WaitFor(player) -> profile?       yields; nil if the player left / load failed
--   DataService.Update(player, fn) -> boolean     fn(profile) mutates it. Changed numbers, strings
--       and booleans are detected automatically. If fn changes a TABLE field it must return the
--       field names, e.g. `return "pets", "equippedPets"`.
--   DataService.MarkChanged(player, ...keys)
--   DataService.Reset(player) -> boolean          wipe to defaults (keeps firstJoin + receipts)
--   DataService.SaveNow(player) -> boolean
--   DataService.OnLoaded(fn) -> connection        fn(player, profile) for loaded AND future players
--   DataService.IsSessionOnly() -> boolean        true when DataStores are unavailable (nothing saves)
--   Signals: Loaded(player, profile), Changed(player, changed: {[string]: true}, profile),
--            Removing(player, profile)  -- fires right before the final save

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.settings)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)

local SAVE = Config.Save
local JOB_ID = if game.JobId ~= "" then game.JobId else "studio"
local CLOSE_TIMEOUT = 25 -- seconds BindToClose waits for saves (Roblox allows 30)

local DataService = { Priority = 1 }
DataService.Loaded = Signal.new()
DataService.Changed = Signal.new()
DataService.Removing = Signal.new()

-- Fields kept with numeric keys in memory but string keys in the DataStore and on the wire
-- (sparse numeric tables don't survive DataStores or remotes).
DataService.NUMERIC_KEY_MAPS = { bottles = true }

-- Record fields whose missing sub-keys are filled from defaults on load.
local RECORD_FIELDS = {
	boosts = true,
	daily = true,
	settings = true,
	ultraOffer = true,
	flight = true,
	events = true,
	cosmetics = true,
	analytics = true,
}

-- MIGRATIONS[v] upgrades saved data from version v to v + 1.
-- Add one each time Config.DataVersion goes up.
local MIGRATIONS: { [number]: (any) -> any } = {}

type Meta = { saving: boolean, releasing: boolean, lockLost: boolean }

local store: DataStore? = nil
local profiles: { [Player]: any } = {}
local meta: { [Player]: Meta } = {}
local loading: { [Player]: boolean } = {}
local activeSaves = 0
local closing = false

-- Helpers
local function defaultProfile(): any
	return {
		version = Config.DataVersion,
		fizz = 0,
		wins = 0,
		totalFizzEarned = 0,
		totalWinsEarned = 0,
		shakes = 0,
		level = 1,
		xp = 0,
		rebirths = 0,
		bottles = { [1] = true },
		equippedBottle = 1,
		equippedPad = 1, -- Fizz pad (FizzPadsConfig.Pads index); FizzPadService lifts it to the best unlocked pad on first load
		trainUnlocked = {}, -- Fizz training stations bought with Robux: { T2 = true, ... } (TrainingService)
		padsBought = {}, -- number pads bought with Robux: { P2 = true... } (FizzPadService)
		pets = {}, -- [uid] = { id = "FizzyCat", locked = false }
		equippedPets = {}, -- list of uids
		bestDistance = 0,
		launches = 0,
		secretLaunches = 0,
		worldUnlocked = 1,
		currentWorld = 1,
		boosts = { fizz2x = 0, wins2x = 0 }, -- expiry unix time
		daily = { streak = 0, lastClaimDay = 0 },
		specialPets = {},
		codes = {},
		receipts = {},
		settings = table.clone(Config.DefaultSettings),
		tutorialDone = false,
		firstJoin = os.time(),
		lastOnline = 0,
		ultraOffer = { lastShown = 0 },
		funnel = {},
		-- F1 flight: feathers (retired by the economy step, kept at 0), equipped wings tier (Config.Flight.Wings index) + the tiers you own
		-- (wingsOwned["3"] = true, STRING keys: bought with Wins, WingService),
		-- best course times [courseId] = seconds, ghosts [courseId] = { t = seconds, p = "x,y,z;..." } (Config.Flight.Server.GhostHz),
		-- speedPct = Custom Speed (percent of MAX)
		feathers = 0,
		flight = {
			wings = 1,
			wingsOwned = { ["1"] = true },
			speedPct = Config.Flight.CustomSpeed.DefaultPercent,
			best = {},
			ghosts = {},
			bestPct = {},
		}, -- bestPct: Phase 1, % of each level reached
		-- events (EventService): events[<Events.X.Key>] = { pumpkins, earned, found = { day, ids }, cleared = { day, ids }, boostUntil, converted }
		events = {},
		-- cosmetics (EventService): owned = { [itemId] = true } (kept forever), trail / hat = the equipped item id ("" = none)
		cosmetics = { owned = {}, trail = "", hat = "" },
		-- analytics: onboarding steps + milestones already logged (once per player ever), payer = any real
		-- Robux purchase, firstCleared = the first level cleared (onboarding SecondLevelCleared). Additive
		-- field, same DataStore.
		analytics = { onboarding = {}, milestones = {}, payer = false, firstCleared = "" },
	}
end
DataService.DefaultProfile = defaultProfile

local function deepCopy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = deepCopy(v)
	end
	return copy
end

local function isFinite(n: number): boolean
	return n == n and n ~= math.huge and n ~= -math.huge
end

-- profile -> storable table
local function encode(profile: any): any
	local data = deepCopy(profile)
	for field in pairs(DataService.NUMERIC_KEY_MAPS) do
		local map = data[field]
		if type(map) == "table" then
			local out = {}
			for k, v in pairs(map) do
				out[tostring(k)] = v
			end
			data[field] = out
		end
	end
	for k, v in pairs(data) do
		if type(v) == "number" and not isFinite(v) then
			warn(`[DataService] {k} was {v}; saving a finite value instead`)
			data[k] = if v ~= v then 0 else math.sign(v) * 1e308
		end
	end
	return data
end

-- stored table -> profile
local function decode(data: any): any
	for field in pairs(DataService.NUMERIC_KEY_MAPS) do
		local map = data[field]
		if type(map) == "table" then
			local out = {}
			for k, v in pairs(map) do
				local n = tonumber(k)
				if n then
					out[n] = v
				end
			end
			data[field] = out
		end
	end
	return data
end

local function reconcile(data: any, template: any)
	for k, v in pairs(template) do
		if data[k] == nil then
			data[k] = deepCopy(v)
		elseif RECORD_FIELDS[k] and type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

local function migrate(data: any): any
	local version = tonumber(data.version) or 1
	if version > Config.DataVersion then
		warn(`[DataService] Data version {version} is newer than this server ({Config.DataVersion})`)
	end
	while version < Config.DataVersion do
		local step = MIGRATIONS[version]
		if step then
			data = step(data)
		end
		version += 1
	end
	data.version = version
	return data
end

-- pcall with Config.Save.Retries tries; delay starts at RetryBaseDelay and doubles.
local function withRetries(label: string, fn: () -> any): (boolean, any)
	local delay = SAVE.RetryBaseDelay
	local lastError: any = nil
	for attempt = 1, SAVE.Retries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		warn(`[DataService] {label} failed (try {attempt}/{SAVE.Retries}): {result}`)
		if attempt < SAVE.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
	return false, lastError
end

local function keyFor(userId: number): string
	return SAVE.KeyPrefix .. tostring(userId)
end

-- Load
-- Returns "ok", data | "locked" | "corrupt" | "error", err
local function loadOnce(userId: number, takeOver: boolean): (string, any)
	local status = "error"
	local ok, result = withRetries(`load {userId}`, function()
		local now = os.time()
		return (store :: DataStore):UpdateAsync(keyFor(userId), function(old: any)
			local data = old
			if data == nil then
				data = encode(defaultProfile()) -- first join
			elseif type(data) ~= "table" then
				status = "corrupt"
				return nil
			else
				local lock = data.session
				if
					not takeOver
					and type(lock) == "table"
					and lock.jobId ~= JOB_ID
					and now - (tonumber(lock.time) or 0) < SAVE.SessionLockSeconds
				then
					status = "locked"
					return nil
				end
			end
			status = "ok"
			data.session = { jobId = JOB_ID, time = now }
			return data
		end)
	end)
	if not ok then
		return "error", result
	end
	if status == "ok" then
		return "ok", result
	end
	return status, nil
end

local releaseProfile: (Player) -> ()

local function loadProfile(player: Player)
	if loading[player] or profiles[player] then
		return
	end
	loading[player] = true

	local data: any
	if store then
		local status, result = "locked", nil
		for attempt = 1, SAVE.Retries + 1 do
			status, result = loadOnce(player.UserId, attempt > SAVE.Retries)
			if status ~= "locked" then
				break
			end
			warn(`[DataService] {player.Name}'s data is open in another server (try {attempt}/{SAVE.Retries})`)
			task.wait(SAVE.SessionLockRetryDelay)
			if player.Parent == nil then
				loading[player] = nil
				return
			end
		end
		if status ~= "ok" then
			loading[player] = nil
			warn(`[DataService] Could not load {player.Name} ({status}): {result}`)
			if player.Parent then
				player:Kick(SAVE.KickMessage)
			end
			return
		end
		result.session = nil
		data = decode(result)
	else
		data = defaultProfile()
	end

	data = migrate(data)
	reconcile(data, defaultProfile())

	loading[player] = nil
	profiles[player] = data
	meta[player] = { saving = false, releasing = false, lockLost = false }

	if player.Parent == nil or closing then
		releaseProfile(player) -- left while loading: just release the lock
		return
	end
	DataService.Loaded:Fire(player, data)
end

-- Save
local function save(player: Player, release: boolean): boolean
	local profile = profiles[player]
	local m = meta[player]
	if not profile or not m then
		return false
	end
	if not store then
		return true -- session-only mode
	end
	while m.saving do
		task.wait()
	end
	if m.lockLost then
		return false
	end
	-- A save that waited behind the final (release) save must not run any more: it would write the
	-- session lock back after the player left, and their next server would wait ~15 s for it at join.
	if profiles[player] ~= profile or (m.releasing and not release) then
		return false
	end

	m.saving = true
	activeSaves += 1
	profile.lastOnline = os.time()
	local payload = encode(profile)
	local lockLost = false
	local ok, err = withRetries(`save {player.Name}`, function()
		return (store :: DataStore):UpdateAsync(keyFor(player.UserId), function(old: any)
			local lock = if type(old) == "table" then old.session else nil
			if type(lock) == "table" and lock.jobId ~= JOB_ID then
				lockLost = true -- another server took over: never overwrite its data
				return nil
			end
			lockLost = false
			local data = table.clone(payload)
			data.session = if release then nil else { jobId = JOB_ID, time = os.time() }
			return data
		end)
	end)
	activeSaves -= 1
	m.saving = false

	if lockLost then
		m.lockLost = true
		warn(`[DataService] {player.Name}'s data was taken over by another server; this server stops saving it`)
		return false
	end
	if not ok then
		warn(`[DataService] Save failed for {player.Name}: {err}`)
		return false
	end
	return true
end

releaseProfile = function(player: Player)
	local profile = profiles[player]
	local m = meta[player]
	if not profile or not m or m.releasing then
		return
	end
	m.releasing = true
	DataService.Removing:Fire(player, profile)
	if not save(player, true) and store and not m.lockLost then
		-- Every retry of the final save failed: one more try after a short pause before giving up
		task.wait(SAVE.RetryBaseDelay * 4)
		save(player, true)
	end
	profiles[player] = nil
	meta[player] = nil
end

-- Public API
function DataService.Get(player: Player): any?
	return profiles[player]
end

function DataService.WaitFor(player: Player): any?
	local deadline = os.clock() + 60
	while not profiles[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return profiles[player]
end

local function primitives(profile: any): { [string]: any }
	local snap = {}
	for k, v in pairs(profile) do
		if type(v) ~= "table" then
			snap[k] = v
		end
	end
	return snap
end

function DataService.Update(player: Player, fn: (any) -> ...any): boolean
	local profile = profiles[player]
	if not profile or meta[player].releasing then
		return false
	end
	local before = primitives(profile)
	local keys = table.pack(fn(profile))
	local changed = {}
	for k, v in pairs(profile) do
		if type(v) ~= "table" and before[k] ~= v then
			changed[k] = true
		end
	end
	for i = 1, keys.n do
		if type(keys[i]) == "string" then
			changed[keys[i]] = true
		end
	end
	if next(changed) then
		DataService.Changed:Fire(player, changed, profile)
	end
	return true
end

function DataService.MarkChanged(player: Player, ...: string)
	local profile = profiles[player]
	if not profile then
		return
	end
	local changed = {}
	for _, key in ipairs({ ... }) do
		changed[key] = true
	end
	if next(changed) then
		DataService.Changed:Fire(player, changed, profile)
	end
end

function DataService.Reset(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	local fresh = defaultProfile()
	fresh.firstJoin = profile.firstJoin
	fresh.receipts = profile.receipts -- keep purchases idempotent
	-- same table, so services holding a reference stay valid
	table.clear(profile)
	local changed = {}
	for k, v in pairs(fresh) do
		profile[k] = v
		changed[k] = true
	end
	DataService.Changed:Fire(player, changed, profile)
	task.spawn(save, player, false)
	return true
end

function DataService.SaveNow(player: Player): boolean
	return save(player, false)
end

function DataService.OnLoaded(fn: (Player, any) -> ()): any
	for player, profile in pairs(profiles) do
		task.spawn(fn, player, profile)
	end
	return DataService.Loaded:Connect(fn)
end

function DataService.IsSessionOnly(): boolean
	return store == nil
end

-- Lifecycle
local function sessionOnlyWarning(reason: any)
	warn(string.rep("!", 70))
	warn(`[DataService] DataStores unavailable ({reason}).`)
	warn("[DataService] SESSION-ONLY MODE: nothing will be saved this session.")
	warn("[DataService] Fix: publish the place + Game Settings > Security > Enable Studio Access to API Services.")
	warn(string.rep("!", 70))
end

function DataService:Init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(SAVE.DataStoreName)
	end)
	if not ok then
		sessionOnlyWarning(result)
		return
	end
	store = result
	if RunService:IsStudio() then
		-- Studio without API access fails on the first request; run session-only instead of kicking.
		local probeOk, probeErr = pcall(function()
			return result:GetAsync("probe")
		end)
		if not probeOk then
			store = nil
			sessionOnlyWarning(probeErr)
		end
	end
end

function DataService:Start()
	Players.PlayerAdded:Connect(loadProfile)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(loadProfile, player)
	end
	Players.PlayerRemoving:Connect(releaseProfile)

	-- Autosave everyone (also refreshes the session lock time).
	task.spawn(function()
		while true do
			task.wait(SAVE.AutosaveSeconds)
			if closing then
				break
			end
			for player in pairs(meta) do
				task.spawn(save, player, false)
			end
		end
	end)

	game:BindToClose(function()
		closing = true
		for player in pairs(profiles) do
			task.spawn(releaseProfile, player)
		end
		local deadline = os.clock() + CLOSE_TIMEOUT
		while (activeSaves > 0 or next(profiles) ~= nil or next(loading) ~= nil) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
