--!strict
-- The flight on the server, as the rest of the game sees it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local LaunchService = require(script.Parent.Parent.launch.LaunchService)
local F = Config.Flight
local S = F.Server

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)
local WingModels = require(script.Parent.WingModels)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)
local FlightEnd = require(script.Parent.FlightEnd)
local RetryLastRing = require(script.Parent.RetryLastRing)
local FinishPlatform = require(script.Parent.FinishPlatform)
local Rings = require(script.Parent.Rings)
local BeginFlight = require(script.Parent.BeginFlight)
local SpeedCheck = require(script.Parent.SpeedCheck)
local Teleporters = require(script.Parent.Teleporters)
local WalkingRule = require(script.Parent.WalkingRule)
local HubFuel = require(script.Parent.HubFuel)
local FlightAdmin = require(script.Parent.FlightAdmin)

local FlightService = { Priority = 13 }

-- Lifecycle
function FlightService:Init() end

function FlightService:Start()
	LaunchService.SetFlightHandler({ Begin = BeginFlight.begin, Abort = BeginFlight.abort })
	FlightAdmin.registerAdmin()
	local Monetization: any = require(script.Parent.Parent.shop.MonetizationService) -- A FlightRetry receipt resumes the flight at the last ring
	Monetization.FlightRetryPaid:Connect(function(player: Player)
		RetryLastRing.RetryPaid(player)
	end)

	RemoteService.Connect("SetFlightSpeed", function(player, percent: any)
		local cs = F.CustomSpeed
		if not RemoteService.Is.Integer(percent, cs.MinPercent, 100) then
			return
		end
		DataService.Update(player, function(p)
			p.flight.speedPct = percent
			return "flight"
		end)
	end)

	RemoteService.Connect("HubFly", function(player, mode: any)
		if mode == "hover" then
			mode = "fly" -- old name
		end
		if mode ~= "off" and mode ~= "fly" and mode ~= "glide" then
			return
		end
		if mode ~= "off" and (FlightState.sessions[player] or LaunchService.GetState(player) ~= "idle") then
			return -- "off" is always allowed (e.g. landing on a pad); a course flight clears hubMode itself
		end
		local current = FlightState.hubMode[player] or "off"
		if current == mode then
			return
		end
		-- tank mirror: a soda flight starts a burn (one that starts soon after standing on the ground starts with a full mirror: the
		-- client refilled meanwhile and the mirror ticks coarsely); anything else books what the flight burnt
		if mode == "fly" then
			local tank = FlightHelpers.tankOf(player)
			local now = os.clock()
			local _, humanoid = FlightHelpers.rootOf(player)
			if
				(humanoid and humanoid.FloorMaterial ~= Enum.Material.Air)
				or now - (tank.groundedAt or -math.huge) < Config.HubFly.Fuel.GroundLinger
			then
				tank.left = tank.max
			end
			tank.since = now
		else
			FlightHelpers.tankStop(player)
		end
		FlightState.hubMode[player] = if mode == "off" then nil else mode
		player:SetAttribute("HubFlying", mode ~= "off") -- MeadowService lets flyers go under the island
		if mode == "off" then
			BottleHug.hug(player, false)
		else
			BottleHug.hug(player, true, mode == "glide")
			local character = player.Character
			if character then
				BottleHug.setSpray(character, mode == "fly")
			end
		end
	end)

	RemoteService.Connect("FlightEvent", function(player, id: any, kind: any, arg: any)
		local session = FlightState.sessions[player]
		if not session or id ~= session.id or type(kind) ~= "string" then
			return
		end
		if kind == "Restart" then
			Rings.onRestart(player, session)
			return
		elseif kind == "Quit" then
			if session.state ~= "flying" then
				FlightEnd.returnToHub(player)
			end
			return
		elseif kind == "RetryAsk" then -- the player opened the purchase: keep the flight here until it is answered
			if RetryLastRing.canRetry(session) and not session.retryHold then
				session.retryHold = true
				RetryLastRing.holdReturn(player, session, 60)
			end
			return
		elseif kind == "RetryCancel" then -- the purchase was closed without buying
			if session.retryHold and session.state == "ended" then
				session.retryHold = nil
				FlightEnd.scheduleReturn(player, session)
			end
			return
		elseif kind == "RetryUse" then -- a saved credit (bought too late earlier)
			if RetryLastRing.canRetry(session) and (FlightState.retryCredits[player] or 0) > 0 then
				FlightState.retryCredits[player] -= 1
				RetryLastRing.startRetryCountdown(player, session)
			end
			return
		end
		if session.state ~= "flying" then
			return
		end
		if kind == "Ring" then
			Rings.onRing(player, session, arg)
		elseif kind == "Boost" then
			Rings.onBoost(player, session, arg)
		elseif kind == "Checkpoint" then
			Rings.onCheckpoint(player, session, arg)
		elseif kind == "Finish" then
			-- World levels end in two gates; arg = { ghost = samples, gate = "x1" | "x3" } (old clients: arg = samples)
			local ghost: any, gate: string? = arg, nil
			if type(arg) == "table" and (arg.gate ~= nil or arg.ghost ~= nil) then
				ghost = arg.ghost
				gate = if arg.gate == "x3" then "x3" else "x1"
			end
			local left, right = Formulas.EndGates(session.course)
			local opening = session.course.Finish
			if left and right then
				gate = gate or "x1"
				opening = if gate == "x3" then right else left
			else
				gate = nil
			end
			if session.race and session.ringCount < #session.course.Rings then -- the race winner must take every ring
				RetryLastRing.raceRewind(player, session, "finish")
			elseif not session.race and session.ringCount < Formulas.MinRings(session.course) then
				-- not enough rings: the finish does not count (no shortcut past the rings to the finish)
				StartAndCheckpoints.send(
					player,
					{
						kind = "FinishDenied",
						id = session.id,
						reason = "rings",
						need = Formulas.MinRings(session.course),
					}
				)
				RetryLastRing.endFlight(player, session, "FewRings")
			elseif
				session.nextCheckpoint > #Formulas.Checkpoints(session.course)
				and Rings.nearGate(player, session, opening)
			then
				FinishPlatform.finish(player, session, ghost, gate)
			else
				-- denied (a checkpoint the server did not see, or too far from the gate): the client already stopped flying when
				-- it crossed the gate, so end the flight here (a "Missed" card) instead of leaving it waiting forever
				StartAndCheckpoints.send(player, {
					kind = "FinishDenied",
					id = session.id,
					reason = if session.nextCheckpoint <= #Formulas.Checkpoints(session.course)
						then "checkpoint"
						else "gate",
				})
				RetryLastRing.endFlight(player, session, "Missed")
			end
		elseif kind == "Fuel" then
			if type(arg) == "table" and RemoteService.Is.Number(arg[1], 0, 1) and RemoteService.Is.Boolean(arg[2]) then
				local character = player.Character
				if character then
					BottleHug.setBottleSize(character, arg[1])
					BottleHug.setSpray(character, arg[2])
				end
			end
		elseif kind == "End" then
			local endKind = if arg == "Land"
					or arg == "Crash"
					or arg == "Bonk"
					or arg == "Water"
					or arg == "Out"
				then arg
				else "Crash"
			if session.race then -- a race never ends on a crash: back to the last ring
				RetryLastRing.raceRewind(player, session, "crash")
			else
				RetryLastRing.endFlight(player, session, endKind)
			end
		end
	end)

	local function onCharacter(player: Player, character: Model)
		FlightState.hubMode[player] = nil
		player:SetAttribute("HubFlying", false)
		FlightState.hubTank[player] = nil -- a new life starts with a full tank
		task.spawn(function()
			local humanoid = character:WaitForChild("Humanoid", 10)
			if not humanoid or player.Character ~= character then
				return
			end
			DataService.WaitFor(player)
			if player.Character == character then
				WingModels.buildWings(player)
			end
		end)
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
		if player.Character then
			onCharacter(player, player.Character)
		end
		if RunService:IsStudio() then
			player:GetAttributeChangedSignal("FlightTestGear"):Connect(function()
				local value = player:GetAttribute("FlightTestGear")
				if type(value) ~= "string" or value == "" then
					return
				end
				player:SetAttribute("FlightTestGear", nil)
				local b, w, fz, cid = string.match(value, "^(%d+)/(%d+)/?(%d*)/?(%w*)$")
				local bi, wi = tonumber(b), tonumber(w)
				if bi and wi and bi >= 1 and bi <= #Config.Bottles and wi >= 1 and wi <= #F.Wings then
					FlightAdmin.setBottle(player, bi)
					FlightAdmin.setWings(player, wi)
					if tonumber(fz) then -- optional "b/w/fizz": set Fizz for the test
						DataService.Update(player, function(p)
							p.fizz = tonumber(fz)
						end)
					end
					task.wait(0.5)
					local courseId: string = cid or ""
					local course = courseId ~= "" and F.Courses[courseId]
					local standAt = if course then FlightEnd.padCFrame(courseId, course) else nil -- the portal's pad (or the hub platform's)
					if standAt then
						BottleHug.placeAt(player, standAt)
					else
						Teleporters.SendToStart(player, if course then courseId else F.StartCourse)
					end
				end
			end)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		FlightState.sessions[player] = nil
		FlightState.hubMode[player] = nil
		player:SetAttribute("HubFlying", false)
		FlightState.hubTank[player] = nil
		FlightState.teleportCooldown[player] = nil
		FlightState.retryCredits[player] = nil
	end)
	DataService.Changed:Connect(function(player, changed)
		if changed.flight then
			local character = player.Character
			local current = character and character:FindFirstChild("FlightWings")
			local _, wing = FlightHelpers.GetGear(player)
			if not current or current:GetAttribute("WingsId") ~= wing.Id then
				WingModels.buildWings(player)
			end
		end
	end)
	DataService.OnLoaded(function(player)
		StateService.SetSession(player, "flightSession", 0)
	end)

	task.spawn(function()
		while true do
			task.wait(S.SampleSeconds)
			local ok, err = pcall(SpeedCheck.sample)
			if not ok then
				warn(`[FlightService] sample failed: {err}`)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.6)
			local ok, err = pcall(WalkingRule.checkWalkers)
			if not ok then
				warn(`[FlightService] walk check failed: {err}`)
			end
		end
	end)
	task.spawn(function()
		while true do
			local dt = task.wait(Config.HubFly.Fuel.TickSeconds)
			local ok, err = pcall(HubFuel.checkHubFuel, dt)
			if not ok then
				warn(`[FlightService] hub fuel check failed: {err}`)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(FinishPlatform.FP.CheckSeconds)
			local ok, err = pcall(FinishPlatform.checkPlatforms)
			if not ok then
				warn(`[FlightService] finish platform check failed: {err}`)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(S.TeleportCheckSeconds)
			local ok, err = pcall(Teleporters.checkTeleporters)
			if not ok then
				warn(`[FlightService] teleporter check failed: {err}`)
			end
		end
	end)
end

FlightService.RingCollected = FlightState.RingCollected
FlightService.RaceFinished = FlightState.RaceFinished
FlightService.LevelCleared = FlightState.LevelCleared
FlightService.GetGear = FlightHelpers.GetGear
FlightService.TakeoffSpeed = FlightHelpers.TakeoffSpeed
FlightService.RetryPaid = RetryLastRing.RetryPaid
FlightService.BeginCourse = BeginFlight.BeginCourse
FlightService.IsFlying = BeginFlight.IsFlying
FlightService.CancelFlight = BeginFlight.CancelFlight
FlightService.SendToStart = Teleporters.SendToStart

return FlightService
