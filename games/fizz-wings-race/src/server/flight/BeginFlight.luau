--!strict
-- Starts a flight from the launch pad, and cancels it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local Gates: any = require(ReplicatedStorage.Shared.settings.features.GateConfig)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
type Session = FlightState.Session

local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)

local BeginFlight = {}

-- Begin (called by LaunchService on a flight pad release)
function BeginFlight.begin(player: Player, charge: number, pad: BasePart): boolean
	local courseId = pad:GetAttribute("FlightCourse")
	local course = type(courseId) == "string" and F.Courses[courseId]
	local character, humanoid, root = FlightHelpers.rootOf(player)
	if not course or not character or not humanoid or not root then
		return false
	end
	local required = course.Requires -- tunnel levels unlock in order (best time on the previous level)
	if type(required) == "string" and player:GetAttribute("RaceGear") == nil then
		local profile = DataService.Get(player)
		if not (profile and profile.flight and profile.flight.best[required]) then
			StartAndCheckpoints.send(player, { kind = "Locked", course = courseId, requires = required })
			return false
		end
	end
	do -- Rebirth gates every GateConfig.EveryLevels levels on the portal line (race event flights ignore them)
		local number = FlightEnd.portalOf(courseId :: string)
		local need = if number and player:GetAttribute("RaceGear") == nil then Gates.RequiredFor(number) else 0
		local profile = DataService.Get(player)
		if need > 0 and profile and profile.rebirths < need then
			RemoteService.Fire("Notify", player, (string.gsub(Gates.Ui.Toast, "{n}", tostring(need))), "Good")
			return false
		end
	end
	local bottle, wing, bottleIndex, wingIndex = FlightHelpers.GetGear(player)
	-- NeedGear is RECOMMENDED, not a lock (the order lock above stays). Weaker gear may start and will physically come
	-- up short (Config.Flight.LevelAir); the client is told which bottle / wings would be enough (0 = that part is fine).
	local need = course.NeedGear
	if need and (bottle.FuelSeconds < (need.Fuel or 0) or wing.GlideRatio < (need.Glide or 0)) then
		local recLevel, recWings = Formulas.RecommendedGear(course)
		StartAndCheckpoints.send(player, {
			kind = "Recommend",
			course = courseId,
			needLevel = if bottle.FuelSeconds < (need.Fuel or 0) then recLevel else 0, -- the Fizz level that gives enough fuel
			needWings = if wing.GlideRatio < (need.Glide or 0) then recWings else 0,
		})
	end
	local takeoff = FlightHelpers.TakeoffSpeed(player, charge) * (course.SpeedScale or 1) -- the tutorial map is 25% slower
	FlightState.nextId += 1
	local session: Session = {
		id = FlightState.nextId,
		courseId = courseId :: string,
		course = course,
		startedAt = os.clock(),
		state = "flying",
		bottle = bottle,
		wings = wing,
		takeoff = takeoff,
		rings = {},
		ringCount = 0,
		lastRing = -1,
		streak = 0,
		nextCheckpoint = 1,
		feathers = 0,
		ringFizz = 0,
		strikes = 0,
		graceUntil = os.clock() + S.RestartGraceSeconds,
		lastPos = nil,
		lastSampleAt = os.clock(),
		lastSpeed = takeoff,
		returnToken = 0,
		paidRetries = 0,
		result = nil,
		airFizz = 0,
		airFizzAt = os.clock(),
		maxSpeed = Formulas.FlightMaxSpeed(wing.MaxSpeed, FlightHelpers.fizzOf(player)) * F.Cruise.HardCapMult,
		gate = nil,
		race = player:GetAttribute("RaceGear") ~= nil,
	}
	FlightState.sessions[player] = session
	FlightState.hubMode[player] = nil
	player:SetAttribute("HubFlying", false)
	FlightState.hubTank[player] = nil -- a full hub tank when the level is over
	StateService.SetSession(player, "flightSession", session.id)
	local cframe = StartAndCheckpoints.startCFrame(course)
	BottleHug.placeAt(player, cframe)
	BottleHug.hug(player, true)
	StartAndCheckpoints.send(player, {
		kind = "Start",
		id = session.id,
		course = courseId,
		cframe = cframe,
		speed = takeoff,
		pitch = StartAndCheckpoints.startPitch(course, cframe),
		fuel = bottle.FuelSeconds * Formulas.TankFraction(charge), -- a weak release leaves with a part of the tank (rings and the restart refill it)
		fuelMax = bottle.FuelSeconds, -- the tank = Formulas.FuelFor(Fizz level)
		bottle = bottleIndex,
		wings = wingIndex,
		charge = charge,
	})
	TelemetryService.LogCustom(player, "FlightStart", wingIndex * 10 + bottleIndex)
	TelemetryService.LevelLaunched(player, courseId :: string, course, session.race) -- analytics: onboarding 3, LevelRun 2, progression start
	return true
end

-- Race event: start a flight on `courseId` right now (no pad, no unlock check), with the gear the caller put in the RaceGear attribute
function BeginFlight.BeginCourse(player: Player, courseId: string, charge: number): boolean
	local holder = Instance.new("Folder")
	holder:SetAttribute("FlightCourse", courseId)
	local ok = BeginFlight.begin(player, charge, holder :: any)
	holder:Destroy()
	return ok
end

function BeginFlight.abort(player: Player)
	local session = FlightState.sessions[player]
	if session then
		FlightEnd.finishSession(player, session)
		BottleHug.hug(player, false)
		StartAndCheckpoints.send(player, { kind = "Abort", id = session.id })
	end
end

-- Race event: is this player in the air right now?
function BeginFlight.IsFlying(player: Player): boolean
	local session = FlightState.sessions[player]
	return session ~= nil and session.state == "flying"
end

-- Race event: end whatever flight the player has (no result card needed beyond the Abort message)
function BeginFlight.CancelFlight(player: Player)
	BeginFlight.abort(player)
end

return BeginFlight
