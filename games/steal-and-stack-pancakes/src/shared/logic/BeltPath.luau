--!strict
-- Where a point on the conveyor belt is in the world.
-- t = 0 is inside the oven, t = 1 is one lap later, back inside it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ConveyorSettings = require(Shared.settings.Conveyor)

local BeltPath = {}

BeltPath.LENGTH = 2 * math.pi * ConveyorSettings.RADIUS

function BeltPath.position(t: number, y: number): Vector3
	local a = ConveyorSettings.OVEN_ANGLE + t * math.pi * 2
	return Vector3.new(math.cos(a) * ConveyorSettings.RADIUS, y, math.sin(a) * ConveyorSettings.RADIUS)
end

return BeltPath
