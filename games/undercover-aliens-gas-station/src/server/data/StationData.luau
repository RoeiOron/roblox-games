--!strict
-- StationData: loads/saves a station for its owner.
-- Wrapped in pcall with retry + backoff. If DataStores are unavailable (unpublished
-- place, Studio without API access) it runs session-only and warns loudly.
-- Session lock: the record carries `_lock = { job, t }`. Loading takes the lock (waiting up to ~30 s for another
-- server that still holds a fresh one, then taking it over); a save only writes while this server holds the lock,
-- so an old server can never overwrite a newer session. Leaving releases it. Locks older than LOCK_STALE expire.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Config = require(ReplicatedStorage.Shared.settings)

local DataService = {}

local store: GlobalDataStore? = nil
local available = false
local JOB = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)
local LOCK_STALE = 600 -- seconds without a save before a lock counts as abandoned
local LOCK_WAIT_TRIES = 6 -- x 5 s waiting for another server to let go

local function withRetry<T>(label: string, fn: () -> T): (boolean, T?)
	local delay = 1
	for attempt = 1, 4 do
		local ok, res = pcall(fn)
		if ok then
			return true, res
		end
		warn(string.format("[AlienStation] %s failed (attempt %d): %s", label, attempt, tostring(res)))
		if attempt < 4 then
			task.wait(delay)
			delay *= 2
		end
	end
	return false, nil
end

local function key(userId: number): string
	return "Station_" .. userId
end

local function heldByOther(old: any): boolean
	local l = type(old) == "table" and old._lock
	return type(l) == "table" and l.job ~= JOB and type(l.t) == "number" and os.time() - l.t < LOCK_STALE
end

function DataService.init(storeName: string)
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	if ok and res then
		store = res
		available = true
	else
		warn("[AlienStation] DataStore unavailable — running SESSION-ONLY, progress will not save:", res)
	end
end

function DataService.isAvailable(): boolean
	return available
end

-- returns (saved table or nil, loadedOk). loadedOk=false means don't overwrite later.
function DataService.load(userId: number): (any?, boolean)
	if not store then
		return nil, false
	end
	local s = store :: GlobalDataStore
	for attempt = 1, LOCK_WAIT_TRIES + 1 do
		local force = attempt > LOCK_WAIT_TRIES
		local blocked = false
		local ok, data = withRetry("load " .. userId, function()
			blocked = false
			return s:UpdateAsync(key(userId), function(old)
				if heldByOther(old) and not force then
					blocked = true
					return nil -- leave it alone; we'll ask again
				end
				local rec = if type(old) == "table" then old else {}
				local tag = Config.ResetSaves and Config.ResetSaves[userId]
				if tag and rec._reset ~= tag then
					rec = { _reset = tag } -- one-time wipe (Config.ResetSaves)
				end
				rec._lock = { job = JOB, t = os.time() }
				return rec
			end)
		end)
		if not ok then
			return nil, false
		end
		if not blocked then
			if force then
				warn("[AlienStation] took over a station lock that another server still held:", userId)
			end
			local rec = if type(data) == "table" then data else nil
			-- a brand-new player: the record is only the lock, so it's a fresh station
			if rec and rec.cash == nil and rec.upgrades == nil then
				return nil, true
			end
			return rec, true
		end
		task.wait(5)
	end
	return nil, false
end

-- returns (ok, lostLock). release = this server is done with the station
function DataService.save(userId: number, saved: any, release: boolean?): (boolean, boolean)
	if not store then
		return false, false
	end
	local s = store :: GlobalDataStore
	local lost = false
	local ok = withRetry("save " .. userId, function()
		lost = false
		return s:UpdateAsync(key(userId), function(old)
			if heldByOther(old) or (type(old) == "table" and type(old._lock) == "table" and old._lock.job ~= JOB) then
				lost = true -- another server opened this station after us: never overwrite it
				return nil
			end
			saved._lock = if release then nil else { job = JOB, t = os.time() }
			if type(old) == "table" and old._reset ~= nil then
				saved._reset = old._reset -- keep the wipe tag so it only happens once
			end
			return saved
		end)
	end)
	return ok and not lost, lost
end

-- let go of the lock without writing station data (e.g. the owner left while it was still loading)
function DataService.release(userId: number)
	if not store then
		return
	end
	local s = store :: GlobalDataStore
	withRetry("release " .. userId, function()
		return s:UpdateAsync(key(userId), function(old)
			if type(old) == "table" and type(old._lock) == "table" and old._lock.job == JOB then
				old._lock = nil
				return old
			end
			return nil
		end)
	end)
end

return DataService
