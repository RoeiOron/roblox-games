--!strict
-- Started, finished and failed levels.

local AnalyticsService = game:GetService("AnalyticsService")

local TelemetryState = require(script.Parent.TelemetryState)
local PlayerGroups = require(script.Parent.PlayerGroups)

local Progress = {}

-- Progression
local function progress(
	kind: string,
	player: Player,
	path: string,
	level: number,
	levelName: string?,
	fields: { [string]: string }?
)
	local f = fields or PlayerGroups.Fields(player)
	TelemetryState.call(
		"LogProgression" .. kind .. "Event",
		`Progress{kind} {path} {level} {levelName or ""} {TelemetryState.describe(f)}`,
		function()
			if kind == "Start" then
				AnalyticsService:LogProgressionStartEvent(player, path, level, levelName, f)
			elseif kind == "Complete" then
				AnalyticsService:LogProgressionCompleteEvent(player, path, level, levelName, f)
			else
				AnalyticsService:LogProgressionFailEvent(player, path, level, levelName, f)
			end
		end
	)
end

function Progress.ProgressStart(
	player: Player,
	path: string,
	level: number,
	levelName: string?,
	fields: { [string]: string }?
)
	progress("Start", player, path, level, levelName, fields)
end

function Progress.ProgressComplete(
	player: Player,
	path: string,
	level: number,
	levelName: string?,
	fields: { [string]: string }?
)
	progress("Complete", player, path, level, levelName, fields)
end

function Progress.ProgressFail(
	player: Player,
	path: string,
	level: number,
	levelName: string?,
	fields: { [string]: string }?
)
	progress("Fail", player, path, level, levelName, fields)
end

return Progress
