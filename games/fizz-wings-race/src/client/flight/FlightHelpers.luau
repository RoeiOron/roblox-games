--!strict
-- Small helpers for course positions and labels.

local Workspace = game:GetService("Workspace")
local SettingsController = require(script.Parent.Parent.ui.SettingsController)

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHelpers = {}

-- Small helpers
function FlightHelpers.character(): (Model?, Humanoid?, BasePart?)
	local c = FlightState.localPlayer.Character
	if not c then
		return nil, nil, nil
	end
	local h = c:FindFirstChildOfClass("Humanoid")
	local r = c:FindFirstChild("HumanoidRootPart")
	if not h or not (r and r:IsA("BasePart")) then
		return c, nil, nil
	end
	return c, h, r
end

function FlightHelpers.local3(f: Flight, p: Vector3): Vector3
	-- course-local (R, Y, D) of a world point (Shared.FlightPath)
	return f.path:Local(p, f.pathD)
end

function FlightHelpers.courseCF(f: Flight, r: number, y: number, d: number): CFrame
	return f.path:CF(r, y, d)
end

function FlightHelpers.formatTime(seconds: number): string
	local m = math.floor(seconds / 60)
	local s = seconds - m * 60
	return string.format("%d:%04.1f", m, s)
end

function FlightHelpers.lowFx(): boolean
	return SettingsController.Get("lowFx") == true
end

function FlightHelpers.courseModel(courseId: string): Instance?
	local root = Workspace:FindFirstChild("FlightCourses")
	return root and root:FindFirstChild(courseId)
end

return FlightHelpers
