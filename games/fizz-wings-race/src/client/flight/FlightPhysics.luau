--!strict
-- One step of flying: speed, lift, turning, stalling and walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Config: any = require(ReplicatedStorage.Shared.settings)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight
local UI = F.Ui
local CAM = F.Camera
local TN = F.Tunnel -- tunnel courses: wall scrape, camera, bounds
local RAD = math.rad

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local FlightHud = require(script.Parent.FlightHud)
local CustomSpeed = require(script.Parent.CustomSpeed)
local WindEffects = require(script.Parent.WindEffects)
local WingAnimation = require(script.Parent.WingAnimation)
local Breakables = require(script.Parent.Breakables)
local Ghost = require(script.Parent.Ghost)
local FlightLoop = require(script.Parent.FlightLoop)
local FlightInput = require(script.Parent.FlightInput)

local FlightPhysics = {}

-- The physics step
FlightLoop.stepFlight = function(dt: number)
	local f = FlightState.flight
	if not f or not f.active then
		return
	end
	dt = math.min(dt, 1 / 20)
	local _, humanoid, root = FlightHelpers.character()
	if not humanoid or not root or humanoid.Health <= 0 then
		return
	end
	local wings, bottle = f.wings, f.bottle
	local steerX, steerY, wantBoost = FlightInput.readInput(f)

	local stalled = f.speed < wings.StallSpeed
	local authority = if stalled then F.StallSteer else 1
	local turnRate = RAD(wings.TurnRate) * math.clamp(f.speed / wings.StallSpeed, F.TurnSpeedFloor, 1)
	f.yaw -= steerX * turnRate * authority * dt
	if math.abs(steerY) > 0.05 then
		f.pitch += steerY * RAD(F.PitchRate) * authority * dt
	else
		local target = RAD(F.AutoLevelPitch)
		local step = RAD(F.AutoLevelRate) * dt
		f.pitch += math.clamp(target - f.pitch, -step, step)
	end
	if stalled then
		f.pitch -= RAD(F.StallDropRate) * (1 - f.speed / wings.StallSpeed) * dt
	end
	f.pitch = math.clamp(f.pitch, RAD(F.PitchMin), RAD(F.PitchMax))

	local boosting = wantBoost and f.fuel > 0
	if boosting then
		f.fuel = math.max(0, f.fuel - dt)
	end
	if boosting ~= f.boosting then
		f.boosting = boosting
		FlightHud.setBoostLook(boosting)
		if FlightState.exhaust then
			FlightState.exhaust.Enabled = boosting
		end
		if boosting then
			FlightState.boostSound = SoundController.Play(F.Sounds.Boost, { parent = FlightState.gui, looped = true })
		elseif FlightState.boostSound then
			FlightState.boostSound:Destroy()
			FlightState.boostSound = nil
		end
	end

	-- fuel steps + boost -> server (bottle shrinks, spray)
	local step = math.floor(math.clamp(f.fuel / math.max(f.fuelMax, 0.01), 0, 1) * 10 + 0.5)
	if
		(step ~= f.fuelStep or boosting ~= f.lastBoostReported)
		and os.clock() - f.fuelReportAt >= (F.FuelReportSeconds or 0)
	then
		f.fuelStep = step
		f.lastBoostReported = boosting
		f.fuelReportAt = os.clock()
		FlightLoop.report("Fuel", { step / 10, boosting })
	end

	-- hybrid cruise (Config.Flight.Cruise)
	local C = F.Cruise
	local g = F.Gravity
	local cap = CustomSpeed.speedCap(wings) * (f.course.SpeedScale or 1) -- Custom Speed (x the course's SpeedScale: the tutorial map is 25% slower)
	local target = if boosting then cap * C.BoostCapMult else cap
	local engine = math.clamp(1 - math.max(0, math.deg(f.pitch)) / C.ClimbLimit, 0, 1)
	local accel = -g * math.sin(f.pitch) - F.TurnDrag * math.abs(steerX) * C.TurnBleed
	local air = f.air
	if air then
		-- honest level flight: no engine; the wings' drag bleeds speed in proportion to speed (weak wings bleed more), so every
		-- stud flown costs the same speed: a level's length is paid with height, takeoff speed and soda
		accel -= g * math.cos(f.pitch) * air.Drag * (f.speed / air.RefSpeed) / wings.GlideRatio
	elseif f.speed < target then
		accel += C.Gain * (target - f.speed) * engine
	end
	if boosting then
		accel += bottle.Thrust
	end
	f.speed += accel * dt
	if f.speed > target and not boosting then
		f.speed -= (f.speed - target) * math.min(1, C.OverCapDecay * dt)
	end
	local ceiling = CustomSpeed.flightMax(wings) * C.HardCapMult
	if f.speed > ceiling then
		f.speed -= (f.speed - ceiling) * math.min(1, F.OverMaxDrag * dt)
	end
	f.speed = math.max(F.MinSpeed, f.speed)

	local rot = CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(f.pitch, 0, 0)
	local dir = rot.LookVector
	local sink = if boosting then 0 else f.speed * (if air then air.Sink else C.SinkFactor) / wings.GlideRatio
	if air and f.speed < wings.StallSpeed then
		sink += air.StallFall * (1 - f.speed / wings.StallSpeed) -- too slow to glide: you drop
	end
	local vel = dir * f.speed - Vector3.yAxis * sink
	f.vel = vel
	local from = f.pos
	local move = vel * dt
	local to = from + move

	-- collisions
	local params = FlightState.castParams
	local hit = params and Workspace:Spherecast(from, F.HitRadius, move, params)
	if hit then
		local part = hit.Instance
		local breakable = Breakables.breakableOf(part)
		if breakable then
			local now = os.clock()
			if (f.breakIgnore[breakable] or 0) < now then
				f.speed *= 1 - (tonumber(breakable:GetAttribute("BreakSlow")) or F.BreakSlow)
			end
			f.breakIgnore[breakable] = now + F.BreakIgnoreSeconds
			Breakables.smash(breakable, hit.Position, vel)
		elseif part:GetAttribute("FlightWater") then
			f.pos = hit.Position + hit.Normal * F.HitRadius
			FlightLoop.endFlight("Water")
			return
		elseif
			f.course.Path
			and vel.Magnitude > 0
			and -vel.Unit:Dot(WindEffects.surfaceNormal(f, hit)) < TN.ScrapeMaxApproach
		then
			-- tunnel / cave wall at a shallow angle: slide along it and lose a little speed (head-on still bonks)
			local n = WindEffects.surfaceNormal(f, hit)
			local slide = dir - n * dir:Dot(n)
			if slide.Magnitude > 1e-3 then
				slide = slide.Unit
				f.yaw = math.atan2(-slide.X, -slide.Z)
				f.pitch = math.clamp(math.asin(math.clamp(slide.Y, -1, 1)), RAD(F.PitchMin), RAD(F.PitchMax))
			end
			local now = os.clock()
			if now >= f.scrapeAt then
				f.scrapeAt = now + TN.ScrapeCooldown
				f.speed *= 1 - TN.ScrapeSlow
				WindEffects.cameraBump(0.25)
				SoundController.Play(F.Sounds.Crash, { volume = 0.35, pitch = 1.4 })
			end
			to = hit.Position + n * (F.HitRadius + TN.ScrapePush)
		else
			f.pos = hit.Position + hit.Normal * F.HitRadius
			root.CFrame = CFrame.new(f.pos) * rot
			if hit.Normal.Y > F.GroundNormalY and not f.course.Path then
				local descent = -math.deg(f.pitch)
				FlightLoop.endFlight(
					if f.speed <= F.LandMaxSpeed and descent <= F.LandMaxDescent then "Land" else "Crash"
				)
			else
				FlightLoop.endFlight("Bonk")
			end
			return
		end
	end
	f.pos = to
	FlightLoop.checkCourseObjects(f, from, to)
	if not f.active then
		return -- finished
	end
	local l = FlightHelpers.local3(f, to)
	f.pathD = l.Z
	local tube = f.course.Tube
	local enclosed = tube or f.course.Cave or f.course.Room -- tunnels, caves, rooms: camera stays inside
	if to.Y < (f.course.KillY or F.KillY) then
		FlightLoop.endFlight("Water")
		return
	elseif
		(
			tube
			and (
				math.sqrt(l.X * l.X + l.Y * l.Y) > tube.Radius + TN.OutMargin
				or l.Z > f.path.Length + TN.OutMargin * 10
			)
		)
		or ((f.course.Cave or f.course.Room) and CaveShape.Out(
			f.course,
			l,
			to,
			TN.CaveOut,
			TN.RoomMargin,
			f.path.Length
		))
		or (not enclosed and math.abs(l.X) > (f.course.BoundsHalfWidth or F.BoundsHalfWidth))
	then
		PopupController.Toast(UI.OutToast, "Error")
		FlightLoop.endFlight("Out")
		return
	end

	-- body: superman pose, banked into the turn
	local bankTarget = -steerX * RAD(F.BankAngle)
	f.roll += (bankTarget - f.roll) * math.min(1, 8 * dt)
	root.CFrame = CFrame.new(to) * rot * CFrame.Angles(0, 0, f.roll) * CFrame.Angles(-math.pi / 2, 0, 0)
	root.AssemblyLinearVelocity = vel
	root.AssemblyAngularVelocity = Vector3.zero

	-- camera
	local camera = Workspace.CurrentCamera
	local camRot = CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(f.pitch * 0.5, 0, 0)
	local camDir = camRot.LookVector
	local camSpec = f.course.Camera or CAM -- tunnels: closer camera
	local camPos = to - camDir * camSpec.Distance + Vector3.yAxis * camSpec.Height
	local target = CFrame.lookAt(camPos, to + dir * CAM.LookAhead) * CFrame.Angles(0, 0, f.roll * CAM.RollFollow)
	local alpha = 1 - math.exp(-CAM.FollowSharpness * dt)
	f.camCF = if f.camCF then (f.camCF :: CFrame):Lerp(target, alpha) else target
	local shake = if f.boosting
		then CFrame.new((math.random() - 0.5) * CAM.ShakeBoost * 2, (math.random() - 0.5) * CAM.ShakeBoost * 2, 0)
		else CFrame.new()
	local view = f.camCF :: CFrame
	if enclosed and FlightState.castParams then
		-- keep the camera inside the tube: pull it in front of any wall between it and the player
		local back = view.Position - to
		local wall = Workspace:Raycast(to, back, FlightState.castParams)
		if wall then
			view = view.Rotation + (wall.Position - back.Unit * TN.CameraPad)
		end
	end
	camera.CFrame = view * shake
	local k = math.clamp(f.speed / CustomSpeed.flightMax(wings), 0, 1)
	camera.FieldOfView = camera.FieldOfView
		+ (CAM.FovMin + (CAM.FovMax - CAM.FovMin) * k - camera.FieldOfView) * math.min(1, 4 * dt)

	-- feel
	local now = os.clock()
	WindEffects.updateSpeedLines(f, dt)
	WingAnimation.wingTilt(f, steerX, now)
	local wind = FlightState.windSound
	if wind then
		wind.Volume = (Config.Audio.KeyVolumes.Wind or 1) * (0.12 + 0.88 * k)
		wind.PlaybackSpeed = 0.75 + 0.6 * k
	end
	Breakables.restoreBroken(false)
	local t = now - f.startedAt
	Ghost.updateGhost(t)
	if t - f.ghostAt >= 1 / F.Server.GhostHz then
		f.ghostAt = t
		if #f.ghost < F.Server.GhostMaxSamples * 3 then
			table.insert(f.ghost, math.round(to.X))
			table.insert(f.ghost, math.round(to.Y))
			table.insert(f.ghost, math.round(to.Z))
		end
	end
	FlightState.fuelFill.Size =
		UDim2.fromScale(1, if f.fuelMax > 0 then math.clamp(f.fuel / math.max(f.fuelMax, F.BoostRingFuel), 0, 1) else 0)
	FlightState.fuelFill.BackgroundColor3 = if f.fuel < 0.6 then UI.FuelLowColor else UI.FuelColor
	if now - f.lastStatsAt > 0.1 then
		f.lastStatsAt = now
		FlightState.statsLabel.Text = UiKit.Fill(UI.StatsLine, {
			rings = tostring(f.ringCount),
			total = tostring(#f.course.Rings),
			time = FlightHelpers.formatTime(t),
			speed = tostring(math.floor(f.speed)),
		})
	end
end

return FlightPhysics
