--!strict
-- How long players stay and on which day they come back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)
local Funnels = require(script.Parent.Funnels)
local Milestones = require(script.Parent.Milestones)

local Retention = {}

-- Timers: LeftSpawn, the Rebirth bar steps, DailyLoop play time, economy flush
-- where the player's character first stood this session (the lobby spawn for a new player); LeftSpawn = this far away
Retention.spawnAt = {} :: { [Player]: Vector3 }

function Retention.dayOf(): number
	return math.floor(os.time() / 86400)
end

function Retention.streakBucket(profile: any): string
	local streak = tonumber(profile.daily and profile.daily.streak) or 0
	if streak >= A.Buckets.DayStreakMax then
		return "D" .. A.Buckets.DayStreakMax .. "+"
	end
	return "D" .. math.max(1, streak)
end

function Retention.tickPlayer(player: Player)
	local profile = DataService.Get(player)
	local a = TelemetryState.analyticsOf(player)
	if not profile or not a then
		return
	end
	-- LeftSpawn (onboarding 2, only after Joined): 40 studs from where the character first stood this session
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") and not Retention.spawnAt[player] then
		Retention.spawnAt[player] = root.Position
	end
	local at = Retention.spawnAt[player]
	if a.onboarding.Joined and not a.onboarding.LeftSpawn and root and root:IsA("BasePart") and at then
		if (root.Position - at).Magnitude > A.Onboarding.LeftSpawnStuds then
			Funnels.Onboarding(player, "LeftSpawn")
			Milestones.Milestone(player, "FirstLeftSpawn")
		end
	end
	-- Rebirth funnel: BarHalf / BarFull of this rebirth cycle
	local cap = Formulas.FizzCap(profile.rebirths)
	if cap > 0 then
		local fraction = profile.fizz / cap
		if fraction >= 0.5 then
			local id = `{player.UserId}-r{profile.rebirths}`
			Funnels.FunnelStart(player, "Rebirth", id, PlayerGroups.Fields(player, "-"))
			Funnels.FunnelStep(player, "Rebirth", "BarHalf")
			if fraction >= 1 then
				Funnels.FunnelStep(player, "Rebirth", "BarFull")
			end
		end
	end
	-- DailyLoop: minutes played this session (the session id is the UTC day)
	local started = TelemetryState.loadedAt[player]
	if started then
		local minutes = (os.clock() - started) / 60
		local id = `{player.UserId}-{Retention.dayOf()}`
		if Funnels.FunnelSession(player, "DailyLoop") ~= id then
			Funnels.FunnelStart(player, "DailyLoop", id, PlayerGroups.Fields(player, Retention.streakBucket(profile)))
			Funnels.FunnelStep(player, "DailyLoop", "Joined") -- a new UTC day while playing
		end
		for _, key in ipairs(A.Funnels.DailyLoop) do
			local need = A.DailyMinutes[key]
			if need and minutes >= need then
				Funnels.FunnelStep(player, "DailyLoop", key)
			end
		end
	end
end

return Retention
