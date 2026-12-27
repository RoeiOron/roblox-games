--!strict
-- Where a flight starts and continues.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local F = Config.Flight

local FlightHelpers = require(script.Parent.FlightHelpers)

local StartAndCheckpoints = {}

-- Sessions
function StartAndCheckpoints.startCFrame(course: any): CFrame
	local st = course.Start
	if course.Path then
		return FlightHelpers.localCF(course, 0, st.Y or 0, st.D) -- tunnels: in the tube, looking down it
	end
	return FlightHelpers.localCF(course, 0, st.Tower + st.PadSize.Y + F.TakeoffLift, st.D)
end

-- takeoff pitch: tunnels follow the tube's slope (+ StartPitch), open courses use F.TakeoffPitch
function StartAndCheckpoints.startPitch(course: any, cframe: CFrame): number
	if course.Path then
		return FlightHelpers.slopeOf(cframe) + (course.StartPitch or 0)
	end
	return F.TakeoffPitch
end

function StartAndCheckpoints.checkpointCFrame(course: any, index: number): CFrame
	local c = course.Checkpoints[index]
	-- a little before the gate, mid-height of the opening, looking down the course
	return FlightHelpers.localCF(course, c.R, c.Y + c.Height * 0.45, c.D - 12)
end

function StartAndCheckpoints.send(player: Player, payload: any)
	RemoteService.Fire("FlightState", player, payload)
end

return StartAndCheckpoints
