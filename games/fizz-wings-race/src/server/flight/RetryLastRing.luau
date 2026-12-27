--!strict
-- Going on from the last ring after a crash.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local Ragdoll = require(script.Parent.Parent.launch.Ragdoll)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
type Session = FlightState.Session

local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)

local RetryLastRing = {}

-- RETRY LAST RING. After a crash with at least one ring taken the card offers it: the player pays
-- (FlightRetry<price>, price = min(MaxRobux, FirstTierRobux + retries already bought in this flight)),
-- waits Config.Retry.TimerSeconds and flies on from the last ring (rings taken stay taken). A purchase
-- that arrives after the flight is over is kept as a credit for the next crash.
function RetryLastRing.canRetry(session: Session): boolean
	return not session.race and session.state == "ended" and session.course.Rings[session.lastRing] ~= nil
end

-- price on offer for this crash: 0 = a saved credit, nil = no retry (no ring taken, race event, cancelled)
local function retryOffer(player: Player, session: Session): number?
	if not RetryLastRing.canRetry(session) then
		return nil
	end
	if (FlightState.retryCredits[player] or 0) > 0 then
		return 0
	end
	local R = Config.Retry
	return math.min(R.MaxRobux, R.FirstTierRobux + session.paidRetries)
end

function RetryLastRing.holdReturn(player: Player, session: Session, seconds: number)
	session.returnToken += 1
	local token = session.returnToken
	task.delay(seconds, function()
		if FlightState.sessions[player] == session and session.returnToken == token and session.state ~= "flying" then
			FlightEnd.returnToHub(player)
		end
	end)
end

local function resumeAtRing(player: Player, session: Session): boolean
	local course = session.course
	local ring = course.Rings[session.lastRing]
	local _, humanoid = FlightHelpers.rootOf(player)
	if session.state ~= "ended" or not ring or not humanoid then
		return false
	end
	local cframe = FlightHelpers.localCF(course, ring[1], ring[2], ring[3])
	session.state = "flying"
	session.retryHold = nil
	session.paidRetries += 1
	session.returnToken += 1 -- cancels the pending return to the hub
	session.streak = 0
	session.strikes = 0
	session.graceUntil = os.clock() + S.RestartGraceSeconds
	session.lastPos = nil
	session.result = nil
	BottleHug.placeAt(player, cframe)
	BottleHug.hug(player, true)
	local speed = course.RestartSpeed * session.bottle.LaunchPower
	session.lastSpeed = speed
	local collected = {}
	for index in pairs(session.rings) do
		table.insert(collected, index)
	end
	StartAndCheckpoints.send(player, {
		kind = "Restart",
		id = session.id,
		cframe = cframe,
		speed = speed,
		pitch = if course.Path then FlightHelpers.slopeOf(cframe) else 0,
		checkpoint = session.nextCheckpoint - 1,
		fuel = session.bottle.FuelSeconds,
		rings = collected,
	})
	return true
end

-- RACE: every ring is a must. A missed ring, a crash or a finish without every ring = back to the last
-- ring taken (or the start of the ring line), flying again at once with full fuel. The client takes it
-- like any "Restart".
function RetryLastRing.raceRewind(player: Player, session: Session, reason: string)
	local course = session.course
	local last = 0
	while session.rings[last + 1] do
		last += 1
	end
	local r = course.Rings[last]
	local first = course.Rings[1]
	local cframe = if r
		then FlightHelpers.localCF(course, r[1], r[2], r[3])
		elseif first then FlightHelpers.localCF(course, first[1], first[2], first[3] - 40)
		else FlightHelpers.localCF(course, 0, course.Start.Tower + 3, course.Start.D)
	local _, humanoid = FlightHelpers.rootOf(player)
	if not humanoid then
		return
	end
	-- rings after the gap do not count: you have to fly them again, in order
	for index in pairs(session.rings) do
		if index > last then
			session.rings[index] = nil
			session.ringCount -= 1
		end
	end
	session.lastRing = last
	session.state = "flying"
	session.returnToken += 1
	session.streak = 0
	session.strikes = 0
	-- you wait on the last ring for a 3-2-1 countdown, then launch at the normal restart speed
	local hold = Config.RaceEvent.RewindHoldSeconds or 3
	session.graceUntil = os.clock() + hold + S.RestartGraceSeconds
	session.lastPos = nil
	session.result = nil
	BottleHug.placeAt(player, cframe)
	BottleHug.hug(player, true)
	local speed = course.RestartSpeed * session.bottle.LaunchPower
	session.lastSpeed = speed
	local collected = {}
	for index in pairs(session.rings) do
		table.insert(collected, index)
	end
	StartAndCheckpoints.send(player, {
		kind = "Restart",
		id = session.id,
		cframe = cframe,
		speed = speed,
		pitch = if course.Path then FlightHelpers.slopeOf(cframe) else 0,
		checkpoint = session.nextCheckpoint - 1,
		fuel = session.bottle.FuelSeconds,
		rings = collected,
		hold = hold,
	})
	local ui = Config.RaceEvent.Ui
	local text = if reason == "missed" then ui.MissedRing elseif reason == "finish" then ui.NeedAllRings else ui.Rewind
	if text then
		RemoteService.Fire("Notify", player, text, "Error")
	end
end

-- paid (or a credit used): the card counts down Config.Retry.TimerSeconds, then the flight goes on
function RetryLastRing.startRetryCountdown(player: Player, session: Session)
	session.retryHold = true
	session.returnToken += 1
	local token = session.returnToken
	local seconds = Config.Retry.TimerSeconds
	StartAndCheckpoints.send(player, { kind = "RetryCountdown", id = session.id, seconds = seconds })
	task.delay(seconds, function()
		if FlightState.sessions[player] ~= session or session.returnToken ~= token or session.state ~= "ended" then
			return
		end
		if not resumeAtRing(player, session) then
			FlightEnd.returnToHub(player)
		end
	end)
end

-- MonetizationService: a FlightRetry receipt was granted
function RetryLastRing.RetryPaid(player: Player): boolean
	local session = FlightState.sessions[player]
	if session and RetryLastRing.canRetry(session) then
		RetryLastRing.startRetryCountdown(player, session)
		return true
	end
	FlightState.retryCredits[player] = (FlightState.retryCredits[player] or 0) + 1 -- bought too late: the next crash can use it
	RemoteService.Fire("Notify", player, "Retry saved: your next crash can fly on from the last ring.", "Good")
	return false
end

function RetryLastRing.endFlight(player: Player, session: Session, kind: string)
	if session.state ~= "flying" then
		return
	end
	session.state = "ended"
	BottleHug.hug(player, false) -- arms back before the ragdoll uses the shoulder joints
	local character = player.Character
	if character and kind ~= "Cancel" then
		Ragdoll.Apply(character, S.RagdollSeconds)
	end
	local distance = FlightEnd.distanceOf(session, player)
	-- How far you got (% of the finish distance, 0 .. 99) and your best % on this level (saved, shown on the platform)
	local pct = math.clamp(math.floor(distance / math.max(1, session.course.Finish.D) * 100), 0, 99)
	local bestPct = pct
	if session.course.World and kind ~= "Cancel" then
		DataService.Update(player, function(p)
			p.flight.bestPct = p.flight.bestPct or {}
			bestPct = math.max(pct, tonumber(p.flight.bestPct[session.courseId]) or 0)
			p.flight.bestPct[session.courseId] = bestPct
			return "flight"
		end)
	end
	local result = {
		kind = "Result",
		id = session.id,
		result = kind,
		distance = distance,
		rings = session.ringCount,
		total = #session.course.Rings,
		time = os.clock() - session.startedAt,
		fizz = session.ringFizz + session.airFizz,
		medals = session.course.Medals,
		pct = pct,
		bestPct = bestPct,
		retryPrice = if kind ~= "Cancel" then retryOffer(player, session) else nil, -- R$ (0 = a saved credit), nil = no retry offered
	}
	session.result = result
	StartAndCheckpoints.send(player, result)
	TelemetryService.LogCustom(player, "FlightEnd_" .. kind, result.distance)
	TelemetryService.LevelFailed(player, session.courseId, session.course, kind, session.race == true)
	if result.retryPrice then -- the paid "retry last ring" offer is on the card
		TelemetryService.OfferShown(player, "RetryRing")
		TelemetryService.Count(player, "RetryRingPrompted")
	end
	FlightEnd.scheduleReturn(player, session)
end

function RetryLastRing.decodeGhost(samples: any): string?
	if type(samples) ~= "table" or #samples % 3 ~= 0 or #samples > S.GhostMaxSamples * 3 or #samples < 6 then
		return nil
	end
	local parts = table.create(#samples // 3)
	for i = 1, #samples, 3 do
		local x, y, z = samples[i], samples[i + 1], samples[i + 2]
		if
			not (
				RemoteService.Is.Number(x, -1e5, 1e5)
				and RemoteService.Is.Number(y, -1e4, 1e4)
				and RemoteService.Is.Number(z, -1e5, 1e5)
			)
		then
			return nil
		end
		table.insert(parts, string.format("%d,%d,%d", math.round(x), math.round(y), math.round(z)))
	end
	return table.concat(parts, ";")
end

return RetryLastRing
