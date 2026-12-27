--!strict
-- A launch from the pads: connects the pads, the charge, the flight and the payout.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local DataService = require(script.Parent.Parent.data.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local StateService = require(script.Parent.Parent.data.StateService)
local MapService = require(script.Parent.Parent.world.MapService)
local AdminService = require(script.Parent.Parent.admin.AdminService)
local L = Config.Launch

local LaunchState = require(script.Parent.LaunchState)
export type LaunchResult = LaunchState.LaunchResult

type Runtime = LaunchState.Runtime

type FlightHandler = { Begin: (Player, number, BasePart) -> boolean, Abort: (Player) -> () }

local Pads = require(script.Parent.Pads)
local Explosion = require(script.Parent.Explosion)
local Flight = require(script.Parent.Flight)
local Charge = require(script.Parent.Charge)

require(script.Parent.Payout)
require(script.Parent.LaneCoins)

local LaunchService = { Priority = 12 }

-- Admin
-- launchPower that lands Config.Launch.AdminZoneFraction into zone N (same log scale as Formulas.LandingZ)
local function powerForZone(worldId: number, zone: number): number
	return Formulas.PowerAtZ(worldId, (zone - 1 + L.AdminZoneFraction) * L.ZoneLength)
end

local function registerAdmin()
	AdminService.RegisterCommand("clipmode", function(player)
		local rt = LaunchState.runtime[player]
		if not rt then
			return nil
		end
		rt.clipMode = not rt.clipMode
		rt.forceExplode = rt.clipMode
		StateService.SetSession(player, "clipMode", rt.clipMode)
		return if rt.clipMode
			then "Clip mode ON: HUD hidden, slow-mo flights, next launch explodes"
			else "Clip mode OFF"
	end)

	AdminService.RegisterCommand("launch", function(player, args)
		local rt = LaunchState.runtime[player]
		local profile = DataService.Get(player)
		local zone = tonumber(args[2])
		local worldId = if rt and rt.pad then rt.worldId else (profile and profile.currentWorld or 1)
		local count = #Formulas.GetWorld(worldId).Zones
		if string.lower(args[1] or "") ~= "zone" or not zone or zone % 1 ~= 0 or zone < 1 or zone > count then
			return `Usage: /launch zone N (1-{count})`
		end
		if not rt then
			return nil
		end
		if rt.state ~= "idle" and rt.state ~= "pad" and rt.state ~= "charging" then
			return "Already launching"
		end
		local _, humanoid, root = LaunchState.liveCharacter(player)
		if not humanoid or not root then
			return "No character"
		end
		if rt.state == "idle" then
			local pad = MapService.GetLaunchPad(worldId, 1)
			if not pad or LaunchState.occupant[pad] then
				return "Pad 1 is busy: stand on a pad first"
			end
			Pads.occupy(player, rt, pad, humanoid, root)
		end
		rt.chargeId += 1
		Flight.fly(player, rt, powerForZone(rt.worldId, zone :: number), false, true)
		return `Launching to zone {zone}`
	end)
end

-- Players and characters
local function newRuntime(): Runtime
	return {
		state = "idle",
		token = 0,
		chargeId = 0,
		chargeStart = 0,
		readyAt = 0,
		pad = nil,
		lastPad = nil,
		blockedPad = nil,
		worldId = 1,
		humanoid = nil,
		root = nil,
		standCFrame = nil,
		walkSpeed = nil,
		flight = nil,
		trail = {},
		pending = nil,
		clipMode = false,
		forceExplode = false,
		air = nil,
		characterConnections = {},
		playerConnections = {},
	}
end

local function disconnectCharacter(rt: Runtime)
	for _, connection in ipairs(rt.characterConnections) do
		connection:Disconnect()
	end
	table.clear(rt.characterConnections)
end

local function watchCharacter(player: Player, rt: Runtime, character: Model)
	disconnectCharacter(rt)
	if rt.state ~= "idle" then
		Pads.reset(player, rt) -- respawned while on a pad / in flight
	end
	rt.humanoid, rt.root, rt.walkSpeed = nil, nil, nil
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not (humanoid and humanoid:IsA("Humanoid")) or player.Character ~= character then
		return
	end
	table.insert(
		rt.characterConnections,
		humanoid.Died:Connect(function()
			if rt.state ~= "idle" then
				Pads.reset(player, rt)
			end
		end)
	)
end

local function addPlayer(player: Player)
	local rt = newRuntime()
	LaunchState.runtime[player] = rt
	table.insert(
		rt.playerConnections,
		player.CharacterAdded:Connect(function(character)
			watchCharacter(player, rt, character)
		end)
	)
	table.insert(
		rt.playerConnections,
		player.CharacterRemoving:Connect(function()
			if rt.state ~= "idle" then
				Pads.reset(player, rt)
			end
		end)
	)
	if player.Character then
		task.spawn(watchCharacter, player, rt, player.Character)
	end
end

function LaunchService.Release(player: Player)
	local rt = LaunchState.runtime[player]
	if rt and rt.state ~= "idle" then
		Pads.reset(player, rt)
	end
end

function LaunchService.GetState(player: Player): string
	local rt = LaunchState.runtime[player]
	return if rt then rt.state else "idle"
end

function LaunchService.IsBusy(player: Player): boolean
	local state = LaunchService.GetState(player)
	return state ~= "idle" and state ~= "pad"
end

function LaunchService.SetFlightHandler(handler: FlightHandler)
	LaunchState.flightHandler = handler
end

function LaunchService.EndFlight(player: Player)
	local rt = LaunchState.runtime[player]
	if rt and rt.state == "flight" then
		rt.state = "ending" -- a normal end: reset() must not call Abort
		Pads.reset(player, rt)
	end
end

-- Lifecycle
function LaunchService:Init() end

function LaunchService:Start()
	local function addPad(instance: Instance)
		if
			instance:IsA("BasePart")
			and instance:IsDescendantOf(workspace)
			and not table.find(LaunchState.pads, instance)
		then
			table.insert(LaunchState.pads, instance)
		end
	end
	for _, tag in ipairs({ Config.Tags.LaunchPad, Config.Tags.FlightPad }) do -- F1: flight course pads too
		for _, instance in ipairs(CollectionService:GetTagged(tag)) do
			addPad(instance)
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(addPad)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
			local index = table.find(LaunchState.pads, instance :: any)
			if index then
				table.remove(LaunchState.pads, index)
			end
			LaunchState.occupant[instance :: BasePart] = nil
			LaunchState.cooldownUntil[instance :: BasePart] = nil
		end)
	end

	Players.PlayerAdded:Connect(addPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		addPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		local rt = LaunchState.runtime[player]
		if not rt then
			return
		end
		Pads.reset(player, rt)
		disconnectCharacter(rt)
		for _, connection in ipairs(rt.playerConnections) do
			connection:Disconnect()
		end
		table.clear(rt.playerConnections)
		LaunchState.runtime[player] = nil
	end)

	DataService.OnLoaded(function(player)
		StateService.SetSession(player, "launchState", "idle")
		StateService.SetSession(player, "launchPad", 0)
		StateService.SetSession(player, "clipMode", false)
		StateService.SetSession(player, "shakeBlocked", false)
	end)

	RemoteService.Connect("StartCharge", function(player)
		local rt = LaunchState.runtime[player]
		if rt then
			Charge.startCharge(player, rt)
		end
	end)
	RemoteService.Connect("ReleaseCharge", function(player, clientHeld: any)
		local rt = LaunchState.runtime[player]
		if not rt then
			return
		end
		local held = if RemoteService.Is.Number(clientHeld, 0, L.ChargeSecondsToMax * 2) then clientHeld else nil
		Charge.release(player, rt, held)
	end)
	RemoteService.Connect("LaunchAgain", function(player)
		local rt = LaunchState.runtime[player]
		if rt and rt.state == "landed" then
			Explosion.returnPlayer(player, rt, true)
		end
	end)
	RemoteService.Connect("LeavePad", function(player)
		local rt = LaunchState.runtime[player]
		if rt and rt.state == "pad" then
			rt.blockedPad = rt.pad
			Pads.reset(player, rt)
		end
	end)

	RemoteService.Connect("LaneSteer", function(player, axis: any)
		local rt = LaunchState.runtime[player]
		if rt and rt.air and RemoteService.Is.Number(axis, -1, 1) then
			rt.air.steer = axis
		end
	end)

	registerAdmin()

	task.spawn(function()
		while true do
			task.wait(L.PadCheckSeconds)
			local ok, err = pcall(Charge.checkPads)
			if not ok then
				warn(`[LaunchService] Pad check failed: {err}`)
			end
		end
	end)
end

return LaunchService
