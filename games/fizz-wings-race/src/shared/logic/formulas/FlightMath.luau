--!strict
-- Unlocking levels, rings, checkpoints and recommended gear.

local Config = require(script.Parent.Parent.Parent.settings)

local Progression = require(script.Parent.Progression)
local LaunchMath = require(script.Parent.LaunchMath)

local FlightMath = {}

-- Worlds
function FlightMath.CanUnlockWorld(worldId: number, fizz: number, rebirths: number?): boolean
	local world = Config.Worlds[worldId]
	return world ~= nil and Progression.NormFizz(fizz, rebirths or 0) >= world.UnlockFizz
end

-- Timers (respects Config.Debug.FastTimers)
-- End gates + gear advice of world levels
-- The two end gates of a world level: course.Finish split into a LEFT (free) and a RIGHT (3x) half, each { R, Y, D, Width, Height }
-- in course-local coordinates (R = right). The halves touch (no dead zone): the divider pillar between them is decoration only.
-- nil, nil when the level has no end gates.
function FlightMath.EndGates(course: any): (any?, any?)
	local EG = Config.Flight.EndGates
	local fin = course and course.Finish
	if not (EG and EG.Enabled and course.World and fin) then
		return nil, nil
	end
	local w = fin.Width / 2
	local off = fin.Width / 4
	local left = { R = fin.R - off, Y = fin.Y, D = fin.D, Width = w, Height = fin.Height }
	local right = { R = fin.R + off, Y = fin.Y, D = fin.D, Width = w, Height = fin.Height }
	return left, right
end

-- The checkpoints a flight must pass: course.Checkpoints, or none while Config.Flight.UseCheckpoints
-- is false
local NO_CHECKPOINTS = table.freeze({})
-- the rings a run needs before the finish counts: course.MinRings, else ceil(#Rings x
-- Config.Flight.MinRingsShare). Races still need every ring (FlightService).
function FlightMath.MinRings(course: any): number
	if not course or not course.Rings then
		return 0
	end
	return course.MinRings or math.ceil(#course.Rings * (Config.Flight.MinRingsShare or 0))
end

function FlightMath.Checkpoints(course: any): { any }
	if Config.Flight.UseCheckpoints == false then
		return NO_CHECKPOINTS :: any
	end
	return (course and course.Checkpoints) or NO_CHECKPOINTS
end

-- Finish platform of a world level (Config.Flight.FinishPlatform), in course-local (R, Y, D) from course.Finish:
--   deck   R ± Width/2, top at Y, from D0 (entrance, the invisible wall) to D1
--   Land   where you drop in after the portal (facing down the course)
--   Free / Triple   the two platforms to step on (centre R, deck Y, D; Size x Size, Height): left FREE, right 3x
-- nil = no platform (not a world level, or switched off).
function FlightMath.FinishPlatform(course: any): any?
	local FP = Config.Flight.FinishPlatform
	local fin = course and course.Finish
	if not (FP and FP.Enabled and course.World and fin) then
		return nil
	end
	local width = math.min(FP.MaxWidth, fin.Width - 2 * FP.Margin) -- deck width
	local y = fin.Y + FP.Lift -- deck top
	local d0 = fin.D + FP.Ahead
	local padD = d0 + FP.PadAt
	local size = math.min(FP.PadSize, width / 2 - 4) -- two platforms side by side with a walkway between
	return {
		R = fin.R,
		Y = y,
		D0 = d0,
		D1 = d0 + FP.Depth,
		Width = width,
		Land = { R = fin.R, Y = y + 3 + FP.LandDrop, D = d0 + FP.LandAt },
		Free = { R = fin.R - width / 4, Y = y, D = padD, Size = size, Height = FP.PadHeight },
		Triple = { R = fin.R + width / 4, Y = y, D = padD, Size = size, Height = FP.PadHeight },
	}
end

-- The Fizz level and the weakest wings tier that meet a course's recommended gear (course.NeedGear {
-- Fuel, Glide }); 0 / 1 when none is asked. Event wings (Config.Flight.Wings[i].Event) are never
-- recommended: not for sale outside their event.
function FlightMath.RecommendedGear(course: any): (number, number)
	local need = course and course.NeedGear
	local level, wings = 0, 1
	if need then
		level = LaunchMath.LevelForFuel(need.Fuel or 0)
		local tiers = Config.Flight.Wings
		for i = 1, #tiers do
			if not tiers[i].Event then
				wings = i
				if tiers[i].GlideRatio >= (need.Glide or 0) then
					break
				end
			end
		end
	end
	return level, wings
end

-- Is the gear (fuel seconds, wings index) at least as good as the course's recommendation? Compared by
-- STATS (fuel seconds, glide ratio), not by index: event gear sits at the end of the lists with
-- mid-tier stats. The fuel comes from the Fizz level.
function FlightMath.GearMeets(course: any, fuelSeconds: number, wingIndex: number): (boolean, boolean)
	local need = course and course.NeedGear
	local _, recWings = FlightMath.RecommendedGear(course)
	local tiers = Config.Flight.Wings
	local myWings = tiers[wingIndex] or tiers[1]
	return (fuelSeconds or 0) >= ((need and need.Fuel) or 0),
		myWings.GlideRatio >= (tiers[recWings] or tiers[1]).GlideRatio
end

function FlightMath.Seconds(seconds: number): number
	if Config.Debug.FastTimers then
		return seconds * Config.Debug.TimerScale
	end
	return seconds
end

return FlightMath
