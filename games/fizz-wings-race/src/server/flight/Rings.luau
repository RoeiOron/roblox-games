--!strict
-- Rings, checkpoints and gates. The client reports one; the server checks the player was really
-- there.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local ShakeService = require(script.Parent.Parent.shaking.ShakeService)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
type Session = FlightState.Session

local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)

local Rings = {}

-- Distance from the HumanoidRootPart to a point, with the latency allowance
local function near(player: Player, session: Session, point: Vector3, radius: number): boolean
	local _, _, root = FlightHelpers.rootOf(player)
	if not root then
		return false
	end
	local allowance = radius + S.RingTolerance + session.lastSpeed * S.LatencySeconds
	return (root.Position - point).Magnitude <= allowance
end

function Rings.onRing(player: Player, session: Session, index: any)
	local course = session.course
	if not RemoteService.Is.Integer(index, 1, #course.Rings) or session.rings[index] then
		return
	end
	local r = course.Rings[index]
	if not near(player, session, FlightHelpers.localCF(course, r[1], r[2], r[3]).Position, course.RingRadius) then
		StartAndCheckpoints.send(player, { kind = "RingDenied", id = session.id, index = index })
		return
	end
	session.rings[index] = true
	session.ringCount += 1
	session.streak = if session.lastRing == index - 1 then session.streak + 1 else 1
	session.lastRing = index
	-- rings pay FIZZ: RingShakes (+ ComboShakes on a combo) x your Fizz per shake (bottle x Power x Multiplier), under the cap
	local combo = session.streak > 0 and session.streak % F.Rewards.ComboEvery == 0
	local shakes = F.Rewards.RingShakes + (if combo then F.Rewards.ComboShakes else 0)
	local profile = DataService.Get(player)
	local gained = 0
	if profile and not session.race then -- no Fizz from race rings
		local perShake = Formulas.BaseFizzPerShake(ShakeService.BuildContext(player, profile, false))
		DataService.Update(player, function(p)
			local before = p.fizz
			p.fizz = Formulas.ClampFizz(p.fizz, perShake * shakes, p.rebirths)
			gained = p.fizz - before
			p.totalFizzEarned += gained
		end)
	end
	session.ringFizz += gained
	TelemetryService.LevelRing(player, session.ringCount, #course.Rings, session.race) -- analytics: onboarding 4, LevelRun Ring25/50/75
	StartAndCheckpoints.send(
		player,
		{
			kind = "Ring",
			id = session.id,
			index = index,
			gain = gained,
			full = gained <= 0 and not session.race,
			combo = if combo then session.streak else 0,
		}
	)
	FlightState.RingCollected:Fire(player, session.courseId, index, course)
end

function Rings.onBoost(player: Player, session: Session, index: any)
	local course = session.course
	if not RemoteService.Is.Integer(index, 1, #course.BoostRings) then
		return
	end
	local r = course.BoostRings[index]
	local ok = near(player, session, FlightHelpers.localCF(course, r[1], r[2], r[3]).Position, course.BoostRingRadius)
	StartAndCheckpoints.send(player, { kind = if ok then "Boost" else "BoostDenied", id = session.id, index = index })
end

function Rings.nearGate(player: Player, session: Session, gate: any): boolean
	local _, _, root = FlightHelpers.rootOf(player)
	if not root then
		return false
	end
	local course = session.course
	local p = FlightPath.For(course):Local(root.Position) -- (R, Y, D)
	local d = p.Z
	local slack = S.GateTolerance + session.lastSpeed * S.LatencySeconds
	return math.abs(d - gate.D) <= slack
		and math.abs(p.X - gate.R) <= gate.Width / 2 + slack
		and p.Y >= gate.Y - slack
		and p.Y <= gate.Y + gate.Height + slack
end

function Rings.onCheckpoint(player: Player, session: Session, index: any)
	local course = session.course
	local checkpoints = Formulas.Checkpoints(course)
	if index ~= session.nextCheckpoint or not RemoteService.Is.Integer(index, 1, #checkpoints) then
		return
	end
	if not Rings.nearGate(player, session, checkpoints[index]) then
		StartAndCheckpoints.send(player, { kind = "CheckpointDenied", id = session.id, index = index })
		return
	end
	session.nextCheckpoint += 1
	StartAndCheckpoints.send(player, { kind = "Checkpoint", id = session.id, index = index })
end

function Rings.onRestart(player: Player, session: Session)
	if session.state == "finished" or session.state == "platform" then
		return
	end
	if session.state == "flying" then -- a restart mid-flight ends this attempt (after a crash the fail is already logged)
		TelemetryService.LevelFailed(player, session.courseId, session.course, "Restart", session.race == true)
	end
	-- A retry starts again from the launch pad (no checkpoints): the flight ends, you stand on the pad and
	-- launch again
	if F.RetryFromPad then
		local pad = FlightEnd.padCFrame(session.courseId, session.course)
		if pad then
			FlightEnd.returnToHub(player, pad)
			return
		end
	end
	local _, humanoid = FlightHelpers.rootOf(player)
	if not humanoid then
		return
	end
	local course = session.course
	local cp = session.nextCheckpoint - 1
	local cframe = if cp >= 1
		then StartAndCheckpoints.checkpointCFrame(course, cp)
		else StartAndCheckpoints.startCFrame(course)
	session.state = "flying"
	session.returnToken += 1 -- cancels a pending return to the hub
	session.streak = 0
	session.lastRing = -1
	session.strikes = 0
	session.graceUntil = os.clock() + S.RestartGraceSeconds
	session.lastPos = nil
	session.result = nil
	BottleHug.placeAt(player, cframe)
	BottleHug.hug(player, true)
	local speed = if cp >= 1 then course.RestartSpeed * session.bottle.LaunchPower else session.takeoff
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
		pitch = if cp >= 1
			then (if course.Path then FlightHelpers.slopeOf(cframe) else 0)
			else StartAndCheckpoints.startPitch(course, cframe),
		checkpoint = cp,
		fuel = session.bottle.FuelSeconds,
		rings = collected, -- already collected this session (stay hidden)
	})
end

return Rings
