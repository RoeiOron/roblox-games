--!strict
-- Fuel for flying around the lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local LaunchService = require(script.Parent.Parent.launch.LaunchService)

local FlightState = require(script.Parent.FlightState)
local FlightHelpers = require(script.Parent.FlightHelpers)
local StartAndCheckpoints = require(script.Parent.StartAndCheckpoints)
local BottleHug = require(script.Parent.BottleHug)

local HubFuel = {}

-- Hub tank mirror: refills on the ground, cuts a soda flight that outlasts the tank (the client owns the real tank)
function HubFuel.checkHubFuel(dt: number)
	local fuelCfg = Config.HubFly.Fuel
	local now = os.clock()
	for _, player in ipairs(Players:GetPlayers()) do
		if DataService.Get(player) then
			local tank = FlightHelpers.tankOf(player)
			if FlightState.sessions[player] or LaunchService.GetState(player) ~= "idle" then
				tank.left = tank.max -- on a pad / in a lane or level flight: full again when you come back
				tank.since = nil
			elseif FlightState.hubMode[player] == "fly" then
				if tank.since and now - tank.since > tank.left / fuelCfg.BurnPerSecond + fuelCfg.Grace then
					-- the client keeps flying on an empty tank: switch the soda flight off for everybody
					FlightHelpers.tankStop(player)
					tank.left = 0
					FlightState.hubMode[player] = nil
					player:SetAttribute("HubFlying", false)
					BottleHug.hug(player, false)
					StartAndCheckpoints.send(player, { kind = "HubFuel", fuel = 0 })
				end
			else
				local _, humanoid = FlightHelpers.rootOf(player)
				if humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
					tank.groundedAt = now
					if FlightState.hubMode[player] == nil then
						tank.left = math.min(tank.max, tank.left + dt * tank.max / fuelCfg.RefillSeconds)
					end
				end
			end
		end
	end
end

return HubFuel
