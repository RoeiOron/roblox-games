--!strict
-- Ends a flight and brings the player back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local DataService = require(script.Parent.Parent.data.DataService)
local StateService = require(script.Parent.Parent.data.StateService)
local LaunchService = require(script.Parent.Parent.launch.LaunchService)
local Ragdoll = require(script.Parent.Parent.launch.Ragdoll)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local ShakeService = require(script.Parent.Parent.shaking.ShakeService)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
type Session = FlightState.Session

local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)

local FlightEnd = {}

function FlightEnd.finishSession(player: Player, session: Session)
	FlightState.sessions[player] = nil
	StateService.SetSession(player, "flightSession", 0)
	local profile = DataService.Get(player)
	if session.airFizz > 0 then
		TelemetryService.LogEconomy(player, "Source", "Fizz", session.airFizz, profile and profile.fizz or 0, "Flight")
		session.airFizz = 0
	end
	if session.ringFizz > 0 then
		TelemetryService.LogEconomy(
			player,
			"Source",
			"Fizz",
			session.ringFizz,
			profile and profile.fizz or 0,
			"FlightRings"
		)
		session.ringFizz = 0
	end
end

-- Fizz while flying: the shake formula with a +1 bottle, under the cap
function FlightEnd.grantAirFizz(player: Player, session: Session)
	if session.race or (F.AirFizz.PerSecond or 0) <= 0 then
		return -- the race pays no Fizz in the air; PerSecond 0 = no air Fizz
	end
	local profile = DataService.Get(player)
	if not profile then
		return
	end
	local ctx = ShakeService.BuildContext(player, profile, false)
	local amount = F.AirFizz.PerSecond * Formulas.RebirthPower(ctx.rebirths) * Formulas.Multiplier(ctx) -- power from rebirths
	local gained = 0
	DataService.Update(player, function(p)
		local before = p.fizz
		p.fizz = Formulas.ClampFizz(p.fizz, amount, p.rebirths)
		gained = p.fizz - before
		p.totalFizzEarned += gained
	end)
	session.airFizz += gained
	StartAndCheckpoints.send(player, { kind = "Fizz", id = session.id, amount = gained, full = gained <= 0 })
end

-- PORTAL LINE: the portal of a course on the lobby's line (nil = not on it, or the line is off)
function FlightEnd.portalOf(courseId: string?): number?
	return if courseId and PortalLayout.Enabled() then PortalLayout.NumberOf(courseId) else nil
end

-- Back to the hub (after the result card) and launchState back to "idle". at = somewhere else (a retry: the level's launch pad).
-- Portal Line levels come back beside their portal's pad in the lobby instead of the tier hub.
function FlightEnd.returnToHub(player: Player, at: CFrame?)
	local session = FlightState.sessions[player]
	local id = if session then session.id else nil
	local portal = FlightEnd.portalOf(if session then session.courseId else nil)
	local back: CFrame = at
		or (
			if portal
				then PortalLayout.ReturnCFrame(portal)
				elseif session and session.course.ReturnTo then session.course.ReturnTo
				else F.HubReturn
		)
	if session then
		FlightEnd.finishSession(player, session)
	end
	local character = player.Character
	if character then
		Ragdoll.Restore(character)
	end
	BottleHug.hug(player, false)
	LaunchService.EndFlight(player)
	BottleHug.placeAt(player, back)
	StartAndCheckpoints.send(player, { kind = "Hub", id = id }) -- the client only accepts events with its session id
	if session and session.course.World and not at and not portal then
		StartAndCheckpoints.send(player, { kind = "Arrive", world = session.course.World })
	end
end

-- standing on a world level's launch pad, facing its tunnel (Config.Flight.Worlds.<W>.Platforms), nil = not a world level
function FlightEnd.padCFrame(courseId: string, course: any): CFrame?
	local portal = FlightEnd.portalOf(courseId)
	if portal then
		return PortalLayout.StandCFrame(portal) -- Portal Line: on the portal's pad in the lobby
	end
	local world = course.World and F.Worlds[course.World]
	if not world then
		return nil
	end
	for _, pl in ipairs(world.Platforms) do
		if pl.Level == courseId then
			local at = pl.Pad + Vector3.new(0, 4, 0)
			return CFrame.lookAt(at, at + pl.Face)
		end
	end
	return nil
end

function FlightEnd.scheduleReturn(player: Player, session: Session)
	session.returnToken += 1
	local token = session.returnToken
	local delay = if session.state ~= "finished"
		then S.ReturnDelaySeconds + (if session.result and session.result.retryPrice
			then Config.Retry.TimerSeconds
			else 0) -- a retry is on offer: a few seconds more to press it
		elseif session.gate then F.EndGates.ReturnSeconds -- through an end gate: straight back to the tier hub
		else (S.FinishReturnSeconds or S.ReturnDelaySeconds)
	task.delay(delay, function()
		if FlightState.sessions[player] == session and session.returnToken == token and session.state ~= "flying" then
			FlightEnd.returnToHub(player)
		end
	end)
end

function FlightEnd.medalFor(course: any, seconds: number): string?
	local m = course.Medals
	if seconds <= m.Gold then
		return "Gold"
	elseif seconds <= m.Silver then
		return "Silver"
	elseif seconds <= m.Bronze then
		return "Bronze"
	end
	return nil
end

function FlightEnd.distanceOf(session: Session, player: Player): number
	local _, _, root = FlightHelpers.rootOf(player)
	if not root then
		return 0
	end
	return math.max(0, math.floor(FlightHelpers.forwardD(session.course, root.Position)))
end

return FlightEnd
