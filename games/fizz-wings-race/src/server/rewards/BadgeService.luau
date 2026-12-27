--!strict
-- Roblox badges. Ids live in Config.BadgeIds (0 = skip silently), rules in Config.BadgeRules.
--   Welcome        when the data loads
--   everything in Config.BadgeRules (Stat / Flag / Course / Wings / Pets / PetRarity / Event rules, see Config)
--   GrandPrixWin (RaceEventService) and Halloween2026 (EventService) call Award themselves.
-- Rules are checked on join (old players get badges that did not exist yet) and whenever a Config.BadgeWatch field changes.
-- Each badge is looked up / awarded at most once per player per session (UserHasBadgeAsync first, AwardBadge after).
--   BadgeService.Award(player, key) -> boolean        true = an award was attempted (false: no id, or already handled)
--   BadgeService.Triggered  Signal(player, key, badgeId)   fires when a rule hits (also when the id is 0)

local BadgeServiceRoblox = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)
local DataService = require(script.Parent.Parent.data.DataService)

local BadgeService = { Priority = 12 }
BadgeService.Triggered = Signal.new()

local R = Config.Rewards
local handled: { [Player]: { [string]: boolean } } = {}

local function withRetries(label: string, fn: () -> any): (boolean, any)
	local delay = R.RetryBaseDelay
	local lastError: any = nil
	for attempt = 1, R.Retries do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastError = result
		if attempt < R.Retries then
			task.wait(delay)
			delay *= 2
		end
	end
	warn(`[BadgeService] {label} failed: {lastError}`)
	return false, lastError
end

function BadgeService.Award(player: Player, key: string): boolean
	local set = handled[player]
	if not set or set[key] then
		return false
	end
	set[key] = true
	local id = Config.BadgeIds[key]
	BadgeService.Triggered:Fire(player, key, id)
	if type(id) ~= "number" or id <= 0 then
		return false -- no id yet: skipped silently
	end
	task.spawn(function()
		local ok, has = withRetries(`UserHasBadgeAsync {key}`, function()
			return BadgeServiceRoblox:UserHasBadgeAsync(player.UserId, id)
		end)
		if not ok or has == true or player.Parent ~= Players then
			return
		end
		withRetries(`AwardBadge {key}`, function()
			return BadgeServiceRoblox:AwardBadge(player.UserId, id)
		end)
	end)
	return true
end

local function path(profile: any, dotted: string): any
	local value = profile
	for _, part in ipairs(string.split(dotted, ".")) do
		if type(value) ~= "table" then
			return nil
		end
		value = value[part]
	end
	return value
end

local function countPets(profile: any): number
	local n = 0
	for _ in pairs(if type(profile.pets) == "table" then profile.pets else {}) do
		n += 1
	end
	return n
end

local function hasRarity(profile: any, rarity: string): boolean
	for _, pet in pairs(if type(profile.pets) == "table" then profile.pets else {}) do
		local def = type(pet) == "table" and Config.Pets[pet.id]
		if def and def.Rarity == rarity then
			return true
		end
	end
	return false
end

-- does this profile meet this Config.BadgeRules entry?
local function met(profile: any, rule: any): boolean
	if rule.Stat then
		return (tonumber(path(profile, rule.Stat)) or 0) >= rule.Min
	elseif rule.Flag then
		return profile[rule.Flag] == true
	elseif rule.Course then
		return path(profile, "flight.best") ~= nil and profile.flight.best[rule.Course] ~= nil
	elseif rule.Wings then
		local owned = path(profile, "flight.wingsOwned")
		return type(owned) == "table" and owned[tostring(rule.Wings)] == true
	elseif rule.Pets then
		return countPets(profile) >= rule.Pets
	elseif rule.PetRarity then
		return hasRarity(profile, rule.PetRarity)
	elseif rule.Event then
		local event = Events[rule.Event]
		local wallet = event and type(profile.events) == "table" and profile.events[event.Key]
		return type(wallet) == "table" and (tonumber(wallet.earned) or 0) >= rule.Earned
	end
	warn(`[BadgeService] a Config.BadgeRules entry has no known kind`)
	return false
end

local function check(player: Player, profile: any)
	local set = handled[player]
	for key, rule in pairs(Config.BadgeRules) do
		if set and not set[key] and met(profile, rule) then
			BadgeService.Award(player, key)
		end
	end
end

local watched: { [string]: boolean } = {}
for _, field in ipairs(Config.BadgeWatch) do
	watched[field] = true
end

function BadgeService:Init() end

function BadgeService:Start()
	DataService.OnLoaded(function(player, profile)
		if handled[player] then
			return
		end
		handled[player] = {}
		BadgeService.Award(player, "Welcome")
		check(player, profile)
	end)
	DataService.Changed:Connect(function(player, changed, profile)
		for field in pairs(changed) do
			if watched[field] then
				check(player, profile)
				return
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		handled[player] = nil
	end)
end

return BadgeService
