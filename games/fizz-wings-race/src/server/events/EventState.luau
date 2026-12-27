--!strict
-- Whether the event is on, and small helpers for its files.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local RemoteService = require(script.Parent.Parent.net.RemoteService)

local EventState: any = {}

EventState.NAME = "Halloween"
EventState.H = Events.Halloween
EventState.UI = EventState.H.Ui
EventState.SRC = EventState.H.Sources
local STAT_NAME = EventState.H.Currency.Icon -- the leaderstat column ""

EventState.active = false
EventState.forced = nil :: boolean? -- /event on|off (or StudioForce in Studio) overrides the window
EventState.endedForTest = false -- /event end (Studio): run the end-of-event conversion now
EventState.savedLighting = nil :: { [string]: any }?
EventState.huntSpots = {} :: { [string]: Vector3 }
EventState.lastHunt = {} :: { [Player]: number }
EventState.lastAction = {} :: { [Player]: number }
EventState.cosmeticsWatch = {} :: { [Player]: RBXScriptConnection }

-- Helpers
function EventState.fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function EventState.notify(player: Player, text: string, kind: string?)
	RemoteService.Fire("Notify", player, text, kind or "Event")
end

function EventState.send(player: Player, payload: any)
	RemoteService.Fire("EventState", player, payload)
end

-- the wallet table inside a profile (created / completed when missing)
function EventState.wallet(p: any): any
	if type(p.events) ~= "table" then
		p.events = {}
	end
	local w: any = p.events[EventState.H.Key]
	if type(w) ~= "table" then
		w = {}
		p.events[EventState.H.Key] = w
	end
	w.pumpkins = tonumber(w.pumpkins) or 0
	w.earned = tonumber(w.earned) or 0
	if type(w.found) ~= "table" then
		w.found = { day = 0, ids = {} }
	end
	if type(w.cleared) ~= "table" then
		w.cleared = { day = 0, ids = {} }
	end
	w.boostUntil = tonumber(w.boostUntil) or 0
	w.converted = w.converted == true
	return w
end

function EventState.isOver(): boolean
	return EventState.endedForTest or os.time() >= EventState.H.EndsAt
end

function EventState.multiplier(w: any): number
	local m = 1
	if Events.IsDoubleDay(EventState.NAME) then
		m *= 2
	end
	if w.boostUntil > os.time() then
		m *= EventState.H.Boost.Mult
	end
	return m
end

function EventState.setLeaderstat(player: Player, value: number?)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		return
	end
	local found = folder:FindFirstChild(STAT_NAME)
	if value == nil then
		if found then
			found:Destroy()
		end
		return
	end
	local stat: IntValue
	if found and found:IsA("IntValue") then
		stat = found
	else
		stat = Instance.new("IntValue")
		stat.Name = STAT_NAME
		stat.Parent = folder
	end
	stat.Value = math.floor(value)
end

return EventState
