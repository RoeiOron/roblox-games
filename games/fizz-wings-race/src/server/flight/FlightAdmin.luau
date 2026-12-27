--!strict
-- Admin commands for testing.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local AdminService = require(script.Parent.Parent.admin.AdminService)
local F = Config.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)
local Teleporters = require(script.Parent.Teleporters)

local FlightAdmin = {}

-- Admin
function FlightAdmin.setBottle(player: Player, index: number)
	DataService.Update(player, function(p)
		p.bottles[index] = true
		p.equippedBottle = index
		return "bottles"
	end)
end

-- Admin / Studio test hook: owns every tier up to `index` and equips it
function FlightAdmin.setWings(player: Player, index: number)
	DataService.Update(player, function(p)
		local owned = p.flight.wingsOwned
		if type(owned) ~= "table" then
			owned = {}
			p.flight.wingsOwned = owned
		end
		for i = 1, index do
			owned[tostring(i)] = true
		end
		p.flight.wings = index
		return "flight"
	end)
end

function FlightAdmin.registerAdmin()
	AdminService.RegisterCommand("bottle", function(player, args)
		local n = tonumber(args[1])
		if not n or n % 1 ~= 0 or n < 1 or n > #Config.Bottles then
			return `Usage: /bottle N (1-{#Config.Bottles})`
		end
		FlightAdmin.setBottle(player, n)
		local b = FlightHelpers.bottleStats(n)
		return `Bottle {n}: fuel {b.FuelSeconds}s, thrust {b.Thrust}, launch x{b.LaunchPower}`
	end)
	AdminService.RegisterCommand("wings", function(player, args)
		local n = tonumber(args[1])
		if not n or n % 1 ~= 0 or n < 1 or n > #F.Wings then
			return `Usage: /wings N (1-{#F.Wings})`
		end
		FlightAdmin.setWings(player, n)
		return `Wings: {F.Wings[n].Name}`
	end)
	AdminService.RegisterCommand("feathers", function(player, args)
		local n = AdminService.ParseNumber(args[1])
		if not n or n < 0 then
			return "Usage: /feathers N"
		end
		DataService.Update(player, function(p)
			p.feathers = n
		end)
		return `Feathers set to {n}`
	end)
	AdminService.RegisterCommand("flight", function(player)
		if not Teleporters.SendToStart(player, F.StartCourse) then
			return "Can't go now (finish your launch first)"
		end
		return "Flight test course"
	end)
end

return FlightAdmin
