--!strict
-- Starts and stops a flight, and notices rings, checkpoints and the finish.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight
local UI = F.Ui
local RAD = math.rad
local RENDER_NAME = "FizzFlight"

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local FlightHud = require(script.Parent.FlightHud)
local WindEffects = require(script.Parent.WindEffects)
local CharacterControl = require(script.Parent.CharacterControl)

local FlightLoop: any = {}

-- Flight loop

function FlightLoop.report(kind: string, arg: any?)
	local f = FlightState.flight
	if f then
		FlightState.remotes.FlightEvent:FireServer(f.id, kind, arg)
	end
end

function FlightLoop.stopLoop()
	RunService:UnbindFromRenderStep(RENDER_NAME)
	WindEffects.stopWind()
	if FlightState.exhaust then
		FlightState.exhaust.Enabled = false
	end
	if FlightState.boostSound then
		FlightState.boostSound:Destroy()
		FlightState.boostSound = nil
	end
	if FlightState.flight then
		FlightState.flight.boosting = false
	end
	FlightHud.setBoostLook(false)
end

function FlightLoop.endFlight(kind: string)
	local f = FlightState.flight
	if not f or not f.active then
		return
	end
	f.active = false
	FlightLoop.stopLoop()
	CharacterControl.stopSounds()
	CharacterControl.freezeCharacter(false, f.vel * 0.55)
	CharacterControl.restoreCamera()
	SoundController.Play(if kind == "Land" then F.Sounds.Crash else F.Sounds.Smash)
	WindEffects.cameraBump(if kind == "Land" then 0.2 else 0.8)

	FlightLoop.report("End", kind)
end

function FlightLoop.startLoop(f: Flight)
	f.active = true
	CharacterControl.freezeCharacter(true)
	local camera = Workspace.CurrentCamera
	FlightState.savedFov = if camera.FieldOfView > 1 then math.min(camera.FieldOfView, 80) else 70
	camera.CameraType = Enum.CameraType.Scriptable
	f.camCF = nil
	CharacterControl.stopSounds()
	FlightState.windSound =
		SoundController.Play(F.Sounds.Wind, { parent = FlightState.gui, looped = true, volume = 0.2 })
	-- (the bottle spray is server-made now, so every player sees it; setupExhaust is kept for later local effects)
	f.fuelStep = -1
	-- spherecast params (course + map), rebuilt per start
	local include = {}
	for _, name in ipairs({ "FlightCourses", "Map" }) do
		local inst = Workspace:FindFirstChild(name)
		if inst then
			table.insert(include, inst)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = include
	FlightState.castParams = params
	RunService:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, FlightLoop.stepFlight)
end

-- World levels fly the honest model (no free engine); everything else keeps Config.Flight.Cruise
local function airOf(course: any): any?
	local A = F.LevelAir
	if not (A and A.Enabled and course.World) then
		return nil
	end
	local c = course.Air or {}
	return {
		Drag = c.Drag or A.Drag,
		Sink = c.Sink or A.Sink,
		StallFall = c.StallFall or A.StallFall,
		RefSpeed = A.RefSpeed or 80,
	}
end

function FlightLoop.newFlight(payload: any): Flight?
	local course = F.Courses[payload.course]
	if not course then
		return nil
	end
	local bottle = F.Bottles[1]
	for i = 1, tonumber(payload.bottle) or 1 do
		if F.Bottles[i] then
			bottle = F.Bottles[i]
		end
	end
	local wings = F.Wings[tonumber(payload.wings) or 1] or F.Wings[1]
	local cf: CFrame = payload.cframe
	local look = cf.LookVector
	return {
		id = payload.id,
		courseId = payload.course,
		course = course,
		path = FlightPath.For(course),
		pathD = 0,
		scrapeAt = 0,
		pos = cf.Position,
		vel = Vector3.zero,
		yaw = math.atan2(-look.X, -look.Z),
		pitch = RAD(tonumber(payload.pitch) or 0),
		roll = 0,
		speed = tonumber(payload.speed) or 60,
		fuel = tonumber(payload.fuel) or bottle.FuelSeconds,
		fuelMax = tonumber(payload.fuelMax) or bottle.FuelSeconds, -- from the Fizz level (server)
		bottle = bottle,
		wings = wings,
		startedAt = os.clock(),
		collected = {},
		ringCount = 0,
		streak = 0,
		nextCheckpoint = 1,
		boostUsed = {},
		refuelUsed = {},
		active = false,
		finished = false,
		ghost = {},
		ghostAt = 0,
		breakIgnore = {},
		boosting = false,
		camCF = nil,
		lastStatsAt = 0,
		fuelStep = -1,
		lastBoostReported = false,
		fuelReportAt = 0,
		awaitingResult = false,
		air = airOf(course),
		bottleIndex = math.max(1, math.floor(tonumber(payload.bottle) or 1)),
		wingIndex = math.max(1, math.floor(tonumber(payload.wings) or 1)),
		finishGate = nil,
	}
end

function FlightLoop.setRingVisible(
	courseId: string,
	folderName: string,
	prefix: string,
	index: number,
	visible: boolean
)
	local model = FlightHelpers.courseModel(courseId)
	local folder = model and model:FindFirstChild(folderName)
	local ring = folder and folder:FindFirstChild(prefix .. index)
	if ring then
		for _, p in ipairs(ring:GetChildren()) do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = if visible then 0 else 0.85
			end
		end
	end
end

function FlightLoop.resetRings(f: Flight)
	for i = 1, #f.course.Rings do
		FlightLoop.setRingVisible(f.courseId, "Rings", "Ring_", i, not f.collected[i])
	end
	for i = 1, #f.course.BoostRings do
		FlightLoop.setRingVisible(f.courseId, "BoostRings", "Boost_", i, true)
	end
	for i = 1, #(f.course.RefuelRings or {}) do
		FlightLoop.setRingVisible(f.courseId, "RefuelRings", "Refuel_", i, true)
	end
end

-- Did the segment a -> b pass through the square opening (half size `half`) of the plane at cf?
local function crossed(cf: CFrame, a: Vector3, b: Vector3, halfX: number, halfY: number, offsetY: number?): boolean
	local la = cf:PointToObjectSpace(a)
	local lb = cf:PointToObjectSpace(b)
	if (la.Z > 0) == (lb.Z > 0) then
		return false
	end
	local t = la.Z / (la.Z - lb.Z)
	local p = la:Lerp(lb, t)
	return math.abs(p.X) <= halfX and math.abs(p.Y - (offsetY or 0)) <= halfY
end

function FlightLoop.checkCourseObjects(f: Flight, a: Vector3, b: Vector3)
	local course = f.course
	local o = f
	for i, r in ipairs(course.Rings) do
		if
			not f.collected[i]
			and crossed(FlightHelpers.courseCF(o, r[1], r[2], r[3]), a, b, course.RingRadius, course.RingRadius)
		then
			f.collected[i] = true
			f.ringCount += 1
			f.streak += 1
			FlightLoop.setRingVisible(f.courseId, "Rings", "Ring_", i, false)
			SoundController.Play(F.Sounds.Ring, { pitch = 1.3 + math.min(f.streak, 10) * 0.05 })
			FlightLoop.report("Ring", i)
		end
	end
	for i, r in ipairs(course.BoostRings) do
		if
			not f.boostUsed[i]
			and crossed(
				FlightHelpers.courseCF(o, r[1], r[2], r[3]),
				a,
				b,
				course.BoostRingRadius,
				course.BoostRingRadius
			)
		then
			f.boostUsed[i] = true
			f.fuel = math.min(math.max(f.fuelMax, F.BoostRingFuel), f.fuel + F.BoostRingFuel)
			FlightLoop.setRingVisible(f.courseId, "BoostRings", "Boost_", i, false)
			SoundController.Play(F.Sounds.BoostRing)
			PopupController.Toast(UI.BoostToast, "Good")
			FlightLoop.report("Boost", i)
		end
	end
	-- refuel rings (harder levels): a full tank, once per flight. Fuel is client-side like the boost rings' fuel (nothing to report)
	local RR = F.RefuelRing
	for i, r in ipairs(course.RefuelRings or {}) do
		if not f.refuelUsed[i] and crossed(FlightHelpers.courseCF(o, r[1], r[2], r[3]), a, b, RR.Radius, RR.Radius) then
			f.refuelUsed[i] = true
			f.fuel = math.max(f.fuel, f.fuelMax)
			FlightLoop.setRingVisible(f.courseId, "RefuelRings", "Refuel_", i, false)
			SoundController.Play(F.Sounds.BoostRing)
			PopupController.Toast(UI.RefuelToast, "Good")
		end
	end
	local checkpoints = Formulas.Checkpoints(course) -- None (Config.Flight.UseCheckpoints)
	local c = checkpoints[f.nextCheckpoint]
	if c and crossed(FlightHelpers.courseCF(o, c.R, c.Y + c.Height / 2, c.D), a, b, c.Width / 2, c.Height / 2) then
		local index = f.nextCheckpoint
		f.nextCheckpoint += 1
		PopupController.Toast(UiKit.Fill(UI.CheckpointToast, { n = tostring(index) }), "Good")
		FlightLoop.report("Checkpoint", index)
	end
	local fin = course.Finish
	local left, right = Formulas.EndGates(course)
	local gate: string? = nil
	if left and right then
		-- Two end gates side by side: left = free trophies, right = 3x (R$84 prompt)
		if
			crossed(
				FlightHelpers.courseCF(o, left.R, left.Y + left.Height / 2, left.D),
				a,
				b,
				left.Width / 2,
				left.Height / 2
			)
		then
			gate = "x1"
		elseif
			crossed(
				FlightHelpers.courseCF(o, right.R, right.Y + right.Height / 2, right.D),
				a,
				b,
				right.Width / 2,
				right.Height / 2
			)
		then
			gate = "x3"
		end
	elseif
		crossed(FlightHelpers.courseCF(o, fin.R, fin.Y + fin.Height / 2, fin.D), a, b, fin.Width / 2, fin.Height / 2)
	then
		gate = "single"
	end
	if gate then
		if f.nextCheckpoint > #checkpoints then
			f.finished = true
			f.active = false
			FlightLoop.stopLoop()
			CharacterControl.stopSounds()
			local platform = Formulas.FinishPlatform(course)
			if platform then
				-- through the finish portal: drop onto the landing deck at once (the server puts you there too), wings folded, facing the two platforms
				CharacterControl.freezeCharacter(false, Vector3.zero)
				local c = FlightHelpers.character()
				if c then
					c:PivotTo(FlightHelpers.courseCF(o, platform.Land.R, platform.Land.Y, platform.Land.D))
				end
			else
				CharacterControl.freezeCharacter(false, f.vel * 0.3)
			end
			CharacterControl.restoreCamera()

			local finishArg: any = f.ghost
			if gate ~= "single" then
				f.finishGate = gate
				finishArg = { ghost = f.ghost, gate = gate }
			end
			f.awaitingResult = true
			FlightLoop.report("Finish", finishArg)
			-- a report can be dropped by the server's rate limit: send it again (only while this flight still waits)
			task.spawn(function()
				for _ = 1, F.FinishRetries or 0 do
					task.wait(F.FinishRetrySeconds or 0.4)
					if FlightState.flight ~= f or not f.awaitingResult then
						return
					end
					FlightLoop.report("Finish", finishArg)
				end
			end)
		else
			PopupController.Toast(UI.CheckpointMissedToast, "Error")
		end
	end
end

return FlightLoop
