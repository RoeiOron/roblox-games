--!strict
-- Compares each flight with what the player's gear can do.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)
local FlightEnd = require(script.Parent.FlightEnd)
local RetryLastRing = require(script.Parent.RetryLastRing)

local SpeedCheck = {}

-- Speed sanity (timer)
function SpeedCheck.sample()
	local now = os.clock()
	for player, session in pairs(FlightState.sessions) do
		if session.state ~= "flying" then
			continue
		end
		if now - session.startedAt > S.MaxFlightSeconds then
			RetryLastRing.endFlight(player, session, "Cancel")
			continue
		end
		local _, _, root = FlightHelpers.rootOf(player)
		if not root then
			continue
		end
		if now - session.airFizzAt >= F.AirFizz.IntervalSeconds then
			session.airFizzAt = now
			FlightEnd.grantAirFizz(player, session)
		end
		local position = root.Position
		local last = session.lastPos
		local dt = now - session.lastSampleAt
		session.lastPos = position
		session.lastSampleAt = now
		if not last or dt <= 0 or now < session.graceUntil then
			continue
		end
		local speed = (position - last).Magnitude / dt
		session.lastSpeed = speed
		if session.race then -- flew past the next ring without taking it = back to the last ring
			local nextIndex = 1
			while session.rings[nextIndex] do
				nextIndex += 1
			end
			local ring = session.course.Rings[nextIndex]
			if
				ring
				and FlightHelpers.forwardD(session.course, position)
					> ring[3] + (Config.RaceEvent.MissMargin or 14) + speed * S.LatencySeconds
			then
				RetryLastRing.raceRewind(player, session, "missed")
				continue
			end
		end
		local limit = session.maxSpeed * S.SpeedSlack + S.SpeedExtra
		if speed > limit then
			session.strikes += 1
			if session.strikes >= S.StrikesToEnd then
				warn(
					`[FlightService] {player.Name} moved {math.floor(speed)} studs/s (limit {math.floor(limit)}): flight cancelled`
				)
				RetryLastRing.endFlight(player, session, "Cancel")
			end
		else
			session.strikes = 0
		end
	end
end

return SpeedCheck
