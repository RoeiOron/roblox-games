--!strict
-- Rebirth gates on the Portal Line: after every EveryLevels levels a red see-through wall blocks the
-- walkway until the player has the rebirths below, then it turns light gray and can be walked through.
-- The server also refuses to start a level behind a closed gate (FlightService.begin). Race event
-- flights ignore the gates.
local GateConfig = {}

GateConfig.Tag = "LevelGate" -- every wall carries this tag + attributes GateIndex, Required
GateConfig.EveryLevels = 10 -- a gate stands between level 10 and 11, 20 and 21, ...
GateConfig.RequiredRebirths = { 2, 5, 10, 18, 28 } -- gate 1, 2, 3, 4, 5: tune with the rebirth pace (the level should be hardly possible without them)
GateConfig.Wall = { Width = 92, Height = 30, Thickness = 3 } -- spans the whole walkway up to the backdrop, no way around
GateConfig.Closed = { Color = Color3.fromRGB(255, 60, 60), Transparency = 0.5 }
GateConfig.Open = { Color = Color3.fromRGB(205, 205, 210), Transparency = 0.75 }
GateConfig.Ui = {
	Closed = "NEEDS {n} REBIRTHS",
	Open = "OPEN",
	Toast = "This level needs {n} rebirths",
}

-- rebirths needed to play portal level `number` (0 = free)
function GateConfig.RequiredFor(number: number): number
	local gate = math.floor((number - 1) / GateConfig.EveryLevels)
	return GateConfig.RequiredRebirths[gate] or 0
end

return GateConfig
