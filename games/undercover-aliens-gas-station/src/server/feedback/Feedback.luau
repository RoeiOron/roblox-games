--!strict
-- Receives in-game feedback from FeedbackWindow on ReplicatedStorage.Remotes.Feedback:
--   { rating = 1..5, reason = <one of 6>, text = string?, day = number }
-- Validates every field, rate-limits (1 per 30 s, max 5 per player per server), logs Analytics
-- custom events, filters the optional text, and saves one record to DataStore "Feedback_v1".
-- Never errors: Analytics, text filtering and DataStore calls are all pcall'd.
--
-- ASSUMES: `reason` may arrive as the key ("TooHard") or the chip label ("Too hard"); both map to the key.
-- ASSUMES: per-player caps are kept by UserId for the server's lifetime, so rejoining doesn't reset them.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local AnalyticsService = game:GetService("AnalyticsService")
local TextService = game:GetService("TextService")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local COOLDOWN = 30 -- seconds between submissions, per player
local MAX_PER_SERVER = 5 -- submissions per player per server
local MAX_TEXT = 200 -- characters, after trimming
local MAX_RAW_BYTES = 1000 -- anything longer is rejected before any string work
local MAX_DAY = 1000
local MAX_DAY_EVENT = 10 -- "FeedbackRating_DayN" only for days 1..10 (keeps the number of event names small)
local STORE_NAME = "Feedback_v1"

-- Allowed reasons. Value = the key we log/save (no spaces).
local REASON_KEYS: { [string]: string } = {
	Confusing = "Confusing",
	Boring = "Boring",
	TooHard = "TooHard",
	["Too hard"] = "TooHard",
	Bugs = "Bugs",
	TooSlow = "TooSlow",
	["Too slow"] = "TooSlow",
	LoveIt = "LoveIt",
	["Love it"] = "LoveIt",
}

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local existing = remotes:FindFirstChild("Feedback") :: RemoteEvent?
if not existing then
	local r = Instance.new("RemoteEvent")
	r.Name = "Feedback"
	r.Parent = remotes
	existing = r
end
local remote = existing :: RemoteEvent

local isStudio = RunService:IsStudio()
local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Feedback] DataStore unavailable, feedback won't be saved (normal in Studio without API access):", result)
	end
end

type Feedback = { rating: number, reasonKey: string, text: string, day: number }

type Limit = { last: number, count: number }
local limits: { [number]: Limit } = {} -- by UserId

local function isInt(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi -- also rejects NaN / inf
end

-- Linear-time trim (no backtracking-heavy patterns on client-sent strings).
local function trim(s: string): string
	local first = string.find(s, "%S")
	if not first then
		return ""
	end
	local _, last = string.find(s, ".*%S")
	return string.sub(s, first, last or #s)
end

local function parse(payload: any): Feedback?
	if typeof(payload) ~= "table" then
		return nil
	end
	local rating, reason, day, text = payload.rating, payload.reason, payload.day, payload.text

	if not isInt(rating, 1, 5) or not isInt(day, 0, MAX_DAY) then
		return nil
	end

	if typeof(reason) ~= "string" then
		return nil
	end
	local reasonKey = REASON_KEYS[reason]
	if not reasonKey then
		return nil
	end

	local clean = ""
	if text ~= nil then
		if typeof(text) ~= "string" or #text > MAX_RAW_BYTES then
			return nil
		end
		clean = trim(text)
		local n = utf8.len(clean)
		if n == nil or n > MAX_TEXT then -- invalid UTF-8 or too long
			return nil
		end
	end

	return { rating = rating, reasonKey = reasonKey, text = clean, day = day }
end

local function logEvent(plr: Player, name: string, value: number)
	local ok, err = pcall(function()
		AnalyticsService:LogCustomEvent(plr, name, value)
	end)
	if not ok then
		warn("[Feedback] analytics failed:", name, err)
	end
end

local function filterText(plr: Player, text: string): string?
	local ok, result = pcall(function(): string
		local filtered = TextService:FilterStringAsync(text, plr.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if ok then
		return result
	end
	warn("[Feedback] text filter failed, text dropped:", result)
	return nil
end

local function save(plr: Player, fb: Feedback, text: string)
	if not store then
		return
	end
	local ds = store :: DataStore
	local now = os.time()
	local key = string.format("%d_%d", now, plr.UserId)
	local value = { u = plr.UserId, day = fb.day, r = fb.rating, why = fb.reasonKey, text = text, t = now }

	for attempt = 1, 2 do
		local ok, err = pcall(function()
			ds:SetAsync(key, value, { plr.UserId }) -- UserId tag lets Roblox erasure requests find it
		end)
		if ok then
			return
		end
		if attempt == 1 then
			task.wait(1)
		else
			warn("[Feedback] save failed:", key, err)
			if isStudio then
				store = nil -- Studio without API access: warn once, then stop trying
				warn("[Feedback] saving turned off for this Studio session")
			end
		end
	end
end

remote.OnServerEvent:Connect(function(plr: Player, payload: any)
	local fb = parse(payload)
	if not fb then
		return
	end

	local now = os.clock()
	local lim = limits[plr.UserId]
	if not lim then
		lim = { last = -math.huge, count = 0 }
		limits[plr.UserId] = lim
	end
	if lim.count >= MAX_PER_SERVER or now - lim.last < COOLDOWN then
		if isStudio then
			print("[Feedback] dropped (rate limit)", plr.Name)
		end
		return
	end
	lim.last = now -- reserve the slot before any yielding call
	lim.count += 1

	logEvent(plr, "FeedbackRating", fb.rating)
	logEvent(plr, "FeedbackReason_" .. fb.reasonKey, 1)
	if fb.day >= 1 and fb.day <= MAX_DAY_EVENT then
		logEvent(plr, "FeedbackRating_Day" .. fb.day, fb.rating)
	end

	local text = ""
	if fb.text ~= "" then
		text = filterText(plr, fb.text) or ""
	end

	local shown = if text ~= "" then ' "' .. string.gsub(text, "%s+", " ") .. '"' else ""
	print(
		"[Feedback]",
		string.format("%s (%d) day %d: %d★ %s%s", plr.Name, plr.UserId, fb.day, fb.rating, fb.reasonKey, shown)
	)

	save(plr, fb, text)
end)

return nil
