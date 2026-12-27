--!strict
-- One flight, from the pad to the reward, and rebirths.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local A = require(ReplicatedStorage.Shared.settings.features.AnalyticsConfig)
local DataService = require(script.Parent.Parent.data.DataService)

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)
local Funnels = require(script.Parent.Funnels)
local Progress = require(script.Parent.Progress)
local Milestones = require(script.Parent.Milestones)

local LevelEvents = {}

-- Levels (FlightService / LaunchService one-liners): onboarding 3-7, LevelRun, Levels / Race progression
local function levelFields(player: Player, courseId: string, cf03: string?): { [string]: string }
	-- [Level x Gear x (RebirthBucket | Medal | Reason)]
	return PlayerGroups.Fields(
		player,
		cf03 or PlayerGroups.RebirthBucket((DataService.Get(player) or { rebirths = 0 }).rebirths),
		courseId,
		PlayerGroups.GearOf(player)
	)
end

local function levelNumber(course: any): number
	return tonumber(course and course.Index) or 1
end

local function levelName(courseId: string, course: any): string
	return `{courseId} · {(course and course.Name) or courseId}`
end

function LevelEvents.LevelPad(player: Player, courseId: string)
	local course = Config.Flight.Courses[courseId]
	if course and course.RaceOnly then
		return -- the race event's start pad is not a level attempt (RaceEvent funnel)
	end
	local fields = levelFields(player, courseId)
	Funnels.FunnelStart(player, "LevelRun", nil, fields)
	Funnels.FunnelStep(player, "LevelRun", "PadEntered", fields)
end

function LevelEvents.LevelLaunched(player: Player, courseId: string, course: any, race: boolean)
	PlayerGroups.SetLevel(player, courseId)
	if race then
		Progress.ProgressStart(player, "Race", 1, levelName(courseId, course), levelFields(player, courseId, "-"))
		return
	end
	Funnels.Onboarding(player, "FirstLevelStarted")
	Funnels.FunnelStep(player, "LevelRun", "Launched")
	Progress.ProgressStart(
		player,
		"Levels",
		levelNumber(course),
		levelName(courseId, course),
		levelFields(player, courseId, "-")
	)
end

function LevelEvents.LevelRing(player: Player, count: number, total: number, race: boolean)
	if race or total <= 0 then
		return
	end
	Funnels.Onboarding(player, "FirstRing")
	local f = count / total
	for _, row in ipairs({ { 0.25, "Ring25" }, { 0.5, "Ring50" }, { 0.75, "Ring75" } }) do
		if f >= row[1] then
			Funnels.FunnelStep(player, "LevelRun", row[2] :: string)
		end
	end
end

function LevelEvents.LevelFinished(player: Player, courseId: string, course: any, medal: string?, race: boolean)
	PlayerGroups.SetLevel(player, nil)
	local fields = levelFields(player, courseId, medal or "None")
	if race then
		Progress.ProgressComplete(player, "Race", 1, levelName(courseId, course), fields)
		return
	end
	Progress.ProgressComplete(player, "Levels", levelNumber(course), levelName(courseId, course), fields)
	Funnels.FunnelStep(player, "LevelRun", "Finished")
	local a = TelemetryState.analyticsOf(player)
	if a then
		if not a.onboarding.FirstLevelCleared then
			DataService.Update(player, function(p)
				p.analytics.firstCleared = courseId
			end)
		elseif type(a.firstCleared) ~= "string" then
			DataService.Update(
				player,
				function(p) -- a tester whose first clear came before analytics: this level counts as the first
					p.analytics.firstCleared = courseId
				end
			)
		elseif a.firstCleared ~= courseId then
			Funnels.Onboarding(player, "SecondLevelCleared")
		end
	end
	Funnels.Onboarding(player, "FirstLevelCleared")
	Milestones.Milestone(player, "FirstLevelCleared")
	if medal == "Gold" then
		Milestones.Milestone(player, "FirstGold")
	end
	local profile = DataService.Get(player)
	local best = profile and profile.flight and profile.flight.best
	if type(best) == "table" then
		for name, list in pairs(A.WorldLevels) do
			local all = true
			for _, id in ipairs(list) do
				if not best[id] then
					all = false
					break
				end
			end
			if all then
				Milestones.Milestone(player, name)
			end
		end
	end
end

function LevelEvents.LevelReward(player: Player)
	Funnels.Onboarding(player, "FirstFinishReward")
	Funnels.FunnelStep(player, "LevelRun", "RewardTaken")
end

-- reason: Land | Crash | Bonk | Water | Out | Missed | Cancel | Restart | Timeout
function LevelEvents.LevelFailed(player: Player, courseId: string, course: any, reason: string, race: boolean)
	PlayerGroups.SetLevel(player, nil)
	Progress.ProgressFail(
		player,
		if race then "Race" else "Levels",
		if race then 1 else levelNumber(course),
		levelName(courseId, course),
		levelFields(player, courseId, reason)
	)
end

-- Rebirth funnel step 3 + milestones. method = "Normal" | "Auto" | "Skip"; barFraction = how full the bar was (Skip only).
-- A SKIP before the bar was full would falsely complete BarHalf / BarFull (funnel rule): counter RebirthSkippedEarly instead.
function LevelEvents.Rebirthed(player: Player, count: number, method: string, barFraction: number?)
	local before = count - 1
	local id = `{player.UserId}-r{before}`
	local rb = PlayerGroups.RebirthBucket(before)
	if
		method == "Skip"
		and (Funnels.FunnelSession(player, "Rebirth") ~= id or Funnels.FunnelLast(player, "Rebirth") < 2)
	then
		Milestones.Count(
			player,
			"RebirthSkippedEarly",
			1,
			PlayerGroups.Fields(player, PlayerGroups.BarBucket(barFraction or 0), rb)
		)
		Funnels.FunnelClose(player, "Rebirth")
	else
		local fields = PlayerGroups.Fields(player, method, rb)
		Funnels.FunnelStart(player, "Rebirth", id, fields)
		if method ~= "Skip" then -- a normal / auto rebirth needs a full bar: both steps really happened (the 2 s timer may not have seen them yet)
			Funnels.FunnelStep(player, "Rebirth", "BarHalf", fields)
			Funnels.FunnelStep(player, "Rebirth", "BarFull", fields)
		end
		Funnels.FunnelStep(player, "Rebirth", "Rebirthed", fields)
		Funnels.FunnelClose(player, "Rebirth")
	end
	Milestones.Milestone(player, "FirstRebirth")
	if count >= 5 then
		Milestones.Milestone(player, "Rebirth5")
	end
	for name, need in pairs(A.TierGates) do
		if count >= need then
			Milestones.Milestone(player, name)
		end
	end
end

return LevelEvents
