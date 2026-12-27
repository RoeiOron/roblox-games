--!strict
-- Fuel types, pumps and the cars on the road.

local Fuel = {}

-- Fuel
Fuel.FuelTypes = { "87", "89", "93", "D" }
Fuel.FuelInfo = {
	["87"] = { name = "87 Regular", price = 349, canCost = 2664, color = Color3.fromRGB(80, 200, 90), weight = 45 }, -- price per L in cents
	["89"] = { name = "89 Plus", price = 379, canCost = 2484, color = Color3.fromRGB(240, 200, 50), weight = 25 },
	["93"] = { name = "93 Premium", price = 419, canCost = 2952, color = Color3.fromRGB(230, 80, 60), weight = 15 },
	["D"] = { name = "Diesel", price = 369, canCost = 2844, color = Color3.fromRGB(60, 60, 60), weight = 15 },
}
Fuel.TankCapacity = 40 -- litres per fuel type per pump
Fuel.CanLitres = 20 -- one jerry can fills half a tank
Fuel.FuelRate = 3 -- litres per second while holding the trigger
Fuel.CarRequest = { 8, 22 } -- litres requested
Fuel.StartPumps = 1
Fuel.HoseLength = 14 -- studs from the pump the nozzle reaches; walk further and it snaps back to the holster
Fuel.CarLaneRun = 18 -- studs a car drives along its pump lane before / after the stop
Fuel.CarLength = 9 -- every car model is scaled to this length (studs) so it fits a pump lane
Fuel.CarRootSize = Vector3.new(4.6, 2.4, 9) -- the invisible part a car is welded to (prompts / bubble hang on it)
Fuel.CarGroundDrop = 2.2 -- wheels touch the ground this far below the root's centre
-- passing traffic on the road (just scenery: they never stop)
Fuel.TrafficInterval = { 5, 12 } -- seconds between cars, random in range
Fuel.TrafficSpeed = 42 -- studs/s
Fuel.TrafficMax = 4 -- cars on the road at once
Fuel.TrafficLaneGap = 7 -- the far lane is this many studs further from the station than the near one
Fuel.TrafficOverrun = 40 -- cars start / end this far beyond the road markers (out of sight)
Fuel.MaxPumps = 4
Fuel.WreckSeconds = 10 -- a wrong-fuel wreck burns on the road this long, then disappears

return Fuel
