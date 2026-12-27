--!strict
-- Start and release of the charge. The server measures the time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local L = Config.Launch

local LaunchState = require(script.Parent.LaunchState)
type Runtime = LaunchState.Runtime

local Pads = require(script.Parent.Pads)
local Explosion = require(script.Parent.Explosion)
local Flight = require(script.Parent.Flight)

local Charge = {}

-- Charge
function Charge.release(player: Player, rt: Runtime, clientHeld: number?)
	if rt.state ~= "charging" then
		return -- release without a start, or a second release
	end
	rt.chargeId += 1
	local held = os.clock() - rt.chargeStart
	if clientHeld then
		-- lag: the release arrived late; trust the client's shorter hold, but only within the tolerance
		held = math.clamp(clientHeld, math.max(0, held - L.LagToleranceSeconds), held)
	end
	local charge = Formulas.ChargeFromHeld(held)
	local blowUp: boolean
	if rt.forceExplode then
		rt.forceExplode = false
		charge = L.MaxCharge
		blowUp = true
	else
		blowUp = LaunchState.rng:NextNumber() < Formulas.ExplodeChance(charge)
	end
	if blowUp then
		Explosion.explode(player, rt, charge)
		return
	end
	local profile = DataService.Get(player)
	if not profile then
		Pads.reset(player, rt)
		return
	end
	local pad = rt.pad
	if pad and pad:GetAttribute("FlightCourse") then -- F1: a course flight (FlightService)
		if not LaunchState.flightHandler then
			Pads.reset(player, rt)
			return
		end
		Pads.freePad(rt, true)
		Pads.restoreWalkSpeed(rt)
		LaunchState.setState(player, rt, "flight")
		if not LaunchState.flightHandler.Begin(player, charge, pad) then
			Pads.reset(player, rt)
		end
		return
	end
	Flight.fly(
		player,
		rt,
		Formulas.LaunchPower(Formulas.NormFizz(profile.fizz, profile.rebirths), charge, rt.worldId),
		true
	)
end

function Charge.startCharge(player: Player, rt: Runtime)
	if rt.state ~= "pad" or os.clock() < rt.readyAt or not rt.pad then
		return
	end
	local _, humanoid = LaunchState.liveCharacter(player)
	if not humanoid then
		return
	end
	rt.chargeId += 1
	local id = rt.chargeId
	rt.chargeStart = os.clock()
	LaunchState.setState(player, rt, "charging")
	task.delay(L.ChargeSecondsToMax, function() -- auto-release at max pressure
		if rt.chargeId == id and rt.state == "charging" then
			Charge.release(player, rt, nil)
		end
	end)
end

-- Pad watcher (timer, not per frame)
function Charge.checkPads()
	local now = os.clock()
	for player, rt in pairs(LaunchState.runtime) do
		local _, humanoid, root = LaunchState.liveCharacter(player)
		if not humanoid or not root or not DataService.Get(player) then
			continue
		end
		if rt.blockedPad and not LaunchState.onPad(rt.blockedPad, root.Position, Config.Shake.PadTolerance) then
			rt.blockedPad = nil
		end
		if rt.state == "pad" or rt.state == "charging" then
			local pad = rt.pad
			if not pad or not pad.Parent or not LaunchState.onPad(pad, root.Position, L.PadLeaveTolerance) then
				Pads.reset(player, rt) -- moved off the pad (teleported, pushed)
			end
		elseif rt.state == "idle" then
			local pad = LaunchState.padAt(root.Position)
			if
				pad
				and pad ~= rt.blockedPad
				and not LaunchState.occupant[pad]
				and (LaunchState.cooldownUntil[pad] or 0) <= now
			then
				Pads.occupy(player, rt, pad, humanoid, root)
			end
		end
	end
end

return Charge
