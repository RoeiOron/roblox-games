--!strict
-- What every part of the station shares: the saved state, the owner, the messages to players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local DataService = require(script.Parent.Parent.data.StationData)
local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)
local CrewProgress = require(script.Parent.Parent.crew.CrewProgress)

local StationContext: any = {}

StationContext.StateRemote = Util.remote("State")
local NotifyRemote = Util.remote("Notify")
StationContext.ComputerRemote = Util.remote("Computer") -- c->s: {op="order"|"upgrade"}; s->c: open
StationContext.StartDayRemote = Util.remote("StartDay")
StationContext.ReportRemote = Util.remote("Report")
StationContext.LobbyRemote = Util.remote("BackToLobby")
Util.remote("Register")
Util.remote("Photo") -- made here (not in Photo.init) so the client's WaitForChild never waits on the DataStore load
Util.remote("Fuel")
Util.remote("Price") -- same: Store.init waits on the DataStore load
StationContext.DropRemote = Util.remote("Drop") -- c->s: put down what you're holding (G / the Drop button)
StationContext.limitedDrop = Util.limiter(0.4)

DataService.init(Config.DataStoreName)
Carry.init(Config)

StationContext.state = nil :: any
StationContext.owner = nil :: Player?
StationContext.ownerId = nil :: number? -- whose station this is (kept after they leave, for the final save)
StationContext.ownerGone = false -- the owner left: one last save that releases the station lock, then no more saves
StationContext.ownerLoadedOk = false
StationContext.endVotes = {} :: { [Player]: boolean } -- crew votes to close the store early
StationContext.endVoteUntil = 0
StationContext.booted = false
StationContext.bootPending = false
StationContext.pushAcc = 0
StationContext.pushNow = false

StationContext.limited = Util.limiter(0.3) -- computer orders / upgrades
StationContext.limitedDay = Util.limiter(0.5) -- open station / lobby (separate so they never collide)

function StationContext.now(): number
	return Workspace:GetServerTimeNow()
end

function StationContext.notify(plr: Player?, text: string, kind: string?)
	Objectives.fromNotify(text, kind or "info")
	-- money a player personally brought in ("+$4.99 sale", "+$12.00 fuel", tidy bonus) counts for their own crew rank
	if plr and kind == "cash" and text:sub(1, 2) == "+$" then
		local digits = (text:match("^%+%$([%d,%.]+)") or ""):gsub("[^%d]", "")
		local cents = tonumber(digits)
		if cents then
			CrewProgress.credit(plr, cents)
		end
	end
	if plr then
		NotifyRemote:FireClient(plr, text, kind or "info")
	else
		NotifyRemote:FireAllClients(text, kind or "info")
	end
end

return StationContext
