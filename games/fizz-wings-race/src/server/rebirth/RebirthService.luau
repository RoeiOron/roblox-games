--!strict
-- Rebirth. The server decides: Formulas.CanRebirth(fizz, rebirths, level) must hold (full bar AND
-- Level >= Formulas.RebirthLevel(rebirths)).
-- Resets ONLY Fizz (back to 0). Keeps Wins, bottles, level, pets, passes, best distance, stats. rebirths +1.
-- Blocked while charging / flying / landed / exploded (session value "launchState" from StateService, so this module
-- never requires LaunchService: LaunchService -> AdminService -> RebirthService would be a require cycle).
--
-- API
--   RebirthService.Rebirth(player, force?) -> (ok: boolean, info: any)
--       ok = true  -> info = new rebirth count
--       ok = false -> info = "nodata" | "busy" | "notready" | "level" (3rd value = the level needed)
--       force = true skips the Fizz requirement and the busy check (used by the /rebirth admin command)
--   RebirthService.IsBusy(player) -> boolean

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local RebirthService = { Priority = 15 }

local function fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

local function notify(player: Player, text: string, kind: string)
	RemoteService.Fire("Notify", player, text, kind)
end

function RebirthService.IsBusy(player: Player): boolean
	local state = StateService.GetSession(player, "launchState")
	return type(state) == "string" and state ~= "idle" and state ~= "pad"
end

function RebirthService.Rebirth(
	player: Player,
	force: boolean?,
	method: string?
): (boolean, any, number?) -- method: "Normal" | "Auto" (analytics)
	if not DataService.Get(player) then
		return false, "nodata"
	end
	if not force and RebirthService.IsBusy(player) then
		return false, "busy"
	end
	local done, spent, count = false, 0, 0
	local needLevel: number? = nil
	DataService.Update(player, function(p)
		if not force and not Formulas.CanRebirth(p.fizz, p.rebirths, p.level) then
			if Formulas.CanRebirth(p.fizz, p.rebirths, math.huge) then
				needLevel = Formulas.RebirthLevel(p.rebirths) -- the bar is full, only the level is missing
			end
			return
		end
		spent = p.fizz
		p.rebirths += 1
		p.fizz = 0
		count = p.rebirths
		done = true
	end)
	if not done then
		if needLevel then
			return false, "level", needLevel
		end
		return false, "notready"
	end
	TelemetryService.LogEconomy(player, "Sink", "Fizz", spent, 0, "Rebirth")
	TelemetryService.Rebirthed(player, count, method or "Normal") -- analytics: Rebirth funnel 3 + milestones
	TelemetryService.LogCustom(player, "Rebirth", count)
	task.spawn(DataService.SaveNow, player)
	notify(player, fill(Config.Toasts.RebirthDone, { mult = Format.Mult(Formulas.RebirthMult(count)) }), "Good")
	return true, count
end

function RebirthService:Init() end

function RebirthService:Start()
	RemoteService.Connect("Rebirth", function(player)
		local ok, info, needLevel = RebirthService.Rebirth(player, false)
		if ok then
			return
		end
		if info == "busy" then
			notify(player, Config.Toasts.RebirthBusy, "Error")
		elseif info == "level" then
			notify(player, fill(Config.Toasts.RebirthNeedsLevel, { level = tostring(needLevel) }), "Error")
		elseif info == "notready" then
			notify(player, Config.Toasts.RebirthNotReady, "Error")
		end
	end)
end

return RebirthService
