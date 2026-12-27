--!strict
-- Position on a course, gear and fuel.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local DataService = require(script.Parent.Parent.data.DataService)
local F = Config.Flight
-- Hub tank MIRROR (seconds of soda flight): `left` at the moment `since` started (nil = not flying), `max` = the equipped bottle's tank,
-- `groundedAt` = last time the tick saw the player standing on the ground
type Tank = { left: number, max: number, since: number?, groundedAt: number? }

local FlightState = require(script.Parent.FlightState)

local FlightHelpers = {}

-- Helpers
function FlightHelpers.rootOf(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not (root and root:IsA("BasePart")) then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- course-local (R, Y, D) -> world, straight or path courses (Shared.FlightPath)
function FlightHelpers.localCF(course: any, r: number, y: number, d: number): CFrame
	return FlightPath.For(course):CF(r, y, d)
end

function FlightHelpers.forwardD(course: any, position: Vector3): number
	return FlightPath.For(course):Local(position).Z
end

-- nose pitch (degrees) of a frame's look direction
function FlightHelpers.slopeOf(cframe: CFrame): number
	return math.deg(math.asin(math.clamp(cframe.LookVector.Y, -1, 1)))
end

function FlightHelpers.bottleStats(index: number): any
	local best = F.Bottles[1]
	for i = 1, index do
		if F.Bottles[i] then
			best = F.Bottles[i]
		end
	end
	return best
end

function FlightHelpers.GetGear(player: Player): (any, any, number, number)
	local profile = DataService.Get(player)
	local bottleIndex = if profile then profile.equippedBottle else 1
	local wingIndex = if profile and profile.flight then profile.flight.wings else 1
	wingIndex = math.clamp(tonumber(wingIndex) or 1, 1, #F.Wings)
	local raceGear = player:GetAttribute("RaceGear") -- "bottle/wings": the race event gives everyone the same gear
	if type(raceGear) == "string" then
		local rb, rw = string.match(raceGear, "^(%d+)/(%d+)$")
		bottleIndex = math.clamp(tonumber(rb) or bottleIndex, 1, #F.Bottles)
		wingIndex = math.clamp(tonumber(rw) or wingIndex, 1, #F.Wings)
	end
	local stats = FlightHelpers.bottleStats(bottleIndex)
	if type(raceGear) ~= "string" and profile then
		-- FIZZ FUEL: the fuel comes from your Fizz level (Formulas.FuelFor); races keep their fixed gear
		-- (everyone the same)
		stats = {
			FuelSeconds = Formulas.FuelFor(profile.fizz, profile.rebirths),
			Thrust = stats.Thrust,
			LaunchPower = stats.LaunchPower,
		}
	end
	return stats, F.Wings[wingIndex], bottleIndex, wingIndex
end

-- The player's hub tank mirror (full on first use / after a respawn), kept in step with the equipped bottle
function FlightHelpers.tankOf(player: Player): Tank
	local profile = DataService.Get(player)
	local max = Formulas.HubFlyTank(if profile then Formulas.FuelFor(profile.fizz, profile.rebirths) else 0) -- from the Fizz level
	local tank = FlightState.hubTank[player]
	if not tank then
		tank = { left = max, max = max }
		FlightState.hubTank[player] = tank
	elseif tank.max ~= max then
		if max > tank.max then
			tank.left += max - tank.max -- a better bottle: the extra capacity comes full
		end
		tank.max = max
		tank.left = math.min(tank.left, max)
	end
	return tank :: Tank
end

-- The soda flight ends (glide / off / cut): book the seconds it burnt
function FlightHelpers.tankStop(player: Player)
	local tank = FlightState.hubTank[player]
	if tank and tank.since then
		tank.left = math.max(0, tank.left - (os.clock() - tank.since) * Config.HubFly.Fuel.BurnPerSecond)
		tank.since = nil
	end
end

function FlightHelpers.fizzOf(
	player: Player
): number -- the race event gives everyone the same Fizz (takeoff pressure, top speed)
	local raceFizz = player:GetAttribute("RaceFizz")
	if type(raceFizz) == "number" then
		return raceFizz
	end
	local profile = DataService.Get(player)
	return if profile then Formulas.NormFizz(profile.fizz, profile.rebirths) else 0 -- normalised Fizz
end

function FlightHelpers.TakeoffSpeed(player: Player, charge: number): number
	local fizz = math.max(0, FlightHelpers.fizzOf(player))
	local bottle = FlightHelpers.GetGear(player)
	local pressure = math.min(F.PressureMax, 1 + F.PressurePerLog10 * math.log10(1 + fizz))
	return F.BaseTakeoff * bottle.LaunchPower * Formulas.TakeoffMult(charge) * pressure
end

return FlightHelpers
