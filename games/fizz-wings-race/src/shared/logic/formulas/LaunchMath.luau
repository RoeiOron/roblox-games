--!strict
-- From holding the launch button to landing, and what it pays.

local Config = require(script.Parent.Parent.Parent.settings)

local Lookup = require(script.Parent.Lookup)
local Progression = require(script.Parent.Progression)

local LaunchMath = {}

-- Launch
function LaunchMath.ChargeFromHeld(heldSeconds: number): number
	local charge = heldSeconds / Lookup.Launch.ChargeSecondsToMax * Lookup.Launch.MaxCharge
	return math.clamp(charge, 0, Lookup.Launch.MaxCharge)
end

function LaunchMath.ChargeMult(charge: number): number
	charge = math.clamp(charge, 0, Lookup.Launch.MaxCharge)
	if charge <= 1 then
		return Lookup.Launch.MinChargeMult + (1 - Lookup.Launch.MinChargeMult) * charge
	end
	local over = (charge - 1) / (Lookup.Launch.MaxCharge - 1)
	return 1 + over * Lookup.Launch.OverpressureMaxBonus
end

function LaunchMath.ExplodeChance(charge: number): number
	if charge <= 1 then
		return 0
	end
	local over = math.clamp((charge - 1) / (Lookup.Launch.MaxCharge - 1), 0, 1)
	return Lookup.Launch.OverpressureMaxExplode * over ^ Lookup.Launch.OverpressureExponent
end

-- The charge bar is a SKILL bar, so an almost empty bar must fly far less than a perfect release.
-- (The old power x ChargeMult(0.5 .. 1.5) was squashed by the log-scale zones: 0% landed ~30 studs short of 100%.)
--   LaneReach(c)    farm lane: share of the full-charge distance (studs down the lane): MinReach at 0%, 1 at 100%, up to 1.2 in the red
--   TakeoffMult(c)  course flights: takeoff speed factor, MinTakeoffMult at 0%, 1 at 100%, up to 1.2 in the red
--   TankFraction(c) course flights: part of the tank you leave with, MinTank at 0%, 1 at 100% (the red gives speed, not fuel)
function LaunchMath.LaneReach(charge: number): number
	charge = math.clamp(charge, 0, Lookup.Launch.MaxCharge)
	if charge <= 1 then
		return Lookup.Launch.MinReach + (1 - Lookup.Launch.MinReach) * charge ^ Lookup.Launch.ReachCurve
	end
	local over = (charge - 1) / (Lookup.Launch.MaxCharge - 1)
	return 1 + over * Lookup.Launch.OverpressureReachBonus
end

function LaunchMath.TakeoffMult(charge: number): number
	charge = math.clamp(charge, 0, Lookup.Launch.MaxCharge)
	if charge <= 1 then
		return Lookup.Launch.MinTakeoffMult + (1 - Lookup.Launch.MinTakeoffMult) * charge
	end
	local over = (charge - 1) / (Lookup.Launch.MaxCharge - 1)
	return 1 + over * Lookup.Launch.OverpressureTakeoffBonus
end

function LaunchMath.TankFraction(charge: number): number
	local c = math.clamp(charge, 0, 1)
	return Lookup.Launch.MinTank + (1 - Lookup.Launch.MinTank) * c
end

-- F1 flight: pressure from Fizz, min(Max, 1 + PerLog10 * log10(1 + Fizz))
function LaunchMath.FlightPressure(fizz: number, spec: { PerLog10: number, Max: number }): number
	return math.min(spec.Max, 1 + spec.PerLog10 * math.log10(1 + math.max(0, fizz)))
end

-- F1 flight MAX speed ("Custom Speed 52 · MAX 52") = the wings' MaxSpeed x Fizz pressure (Config.Flight.MaxPressure)
function LaunchMath.FlightMaxSpeed(wingMaxSpeed: number, fizz: number): number
	return wingMaxSpeed * LaunchMath.FlightPressure(fizz, Config.Flight.MaxPressure)
end

-- FIZZ FUEL: seconds of flight fuel at Fizz level L. Fuel(L) = min(Max, Base x Growth ^ L)
-- (Config.FizzFuel)
function LaunchMath.FuelSeconds(level: number): number
	local ff = Config.FizzFuel
	return math.min(ff.Max, ff.Base * ff.Growth ^ math.max(0, level or 0))
end

-- The fuel of a player with this much Fizz (their Fizz level, Formulas.LevelOf)
function LaunchMath.FuelFor(fizz: number, rebirths: number): number
	return LaunchMath.FuelSeconds(Progression.LevelOf(fizz or 0, rebirths or 0))
end

-- The lowest Fizz level that gives at least this much fuel: L = ceil(ln(seconds / Base) / ln(Growth))
function LaunchMath.LevelForFuel(seconds: number): number
	local ff = Config.FizzFuel
	if seconds <= ff.Base then
		return 0
	end
	return math.ceil(math.log(math.min(seconds, ff.Max) / ff.Base) / math.log(ff.Growth))
end

-- Free-fly fuel tank (seconds of FLY) for this much flight fuel (Config.HubFly.Fuel). The fuel comes
-- from the Fizz level (Formulas.FuelFor), no longer from the bottle; nothing buys a height.
function LaunchMath.HubFlyTank(fuelSeconds: number): number
	local f = Config.HubFly.Fuel
	return math.max(f.MinSeconds, (fuelSeconds or 0) * f.TankMult)
end

-- Highest zone whose threshold <= power.
function LaunchMath.ZoneFor(worldId: number, power: number): number
	local zones = Lookup.GetWorld(worldId).Zones
	local index = 1
	for i, zone in ipairs(zones) do
		if power >= zone.Threshold then
			index = i
		end
	end
	return index
end

-- Returns z (studs from the lane start, inside the lane) and the zone index.
function LaunchMath.LandingZ(worldId: number, power: number): (number, number)
	local zones = Lookup.GetWorld(worldId).Zones
	local count = #zones
	local zoneIndex = LaunchMath.ZoneFor(worldId, power)
	local frac

	if zoneIndex < count then
		local low = zones[zoneIndex].Threshold
		local high = zones[zoneIndex + 1].Threshold
		if zoneIndex == 1 or low <= 0 then
			frac = if high > 0 then power / high else 0
		else
			frac = (math.log(power) - math.log(low)) / (math.log(high) - math.log(low))
		end
	else
		local last = zones[count].Threshold
		if last <= 0 then
			frac = 0
		else
			frac = (math.log(math.max(power, last)) - math.log(last)) / math.log(Lookup.Launch.LastZoneSpan)
		end
	end

	frac = math.clamp(frac, 0, 1)
	local laneLength = count * Lookup.Launch.ZoneLength
	local z = ((zoneIndex - 1) + frac) * Lookup.Launch.ZoneLength
	return math.clamp(z, 2, laneLength - 2), zoneIndex
end

-- Inverse of LandingZ: the launch power that lands z studs down the lane (z is kept inside the lane like LandingZ does).
function LaunchMath.PowerAtZ(worldId: number, z: number): number
	local zones = Lookup.GetWorld(worldId).Zones
	local count = #zones
	z = math.clamp(z, 2, count * Lookup.Launch.ZoneLength - 2)
	local zoneIndex = math.min(count, math.floor(z / Lookup.Launch.ZoneLength) + 1)
	local frac = (z - (zoneIndex - 1) * Lookup.Launch.ZoneLength) / Lookup.Launch.ZoneLength
	if zoneIndex < count then
		local low, high = zones[zoneIndex].Threshold, zones[zoneIndex + 1].Threshold
		if zoneIndex == 1 or low <= 0 then
			return frac * high
		end
		return math.exp(math.log(low) + frac * (math.log(high) - math.log(low)))
	end
	return zones[count].Threshold * Lookup.Launch.LastZoneSpan ^ frac
end

-- Launch power of a release on the farm lane (the number LandingZ turns into a landing spot, meters and zone):
-- the spot is the one `fizz` reaches at 100%, scaled by LaneReach(charge), so 0% really is a short hop.
function LaunchMath.LaunchPower(fizz: number, charge: number, worldId: number?): number
	local power = math.max(0, fizz)
	if power <= 0 then
		return 0
	end
	local world = worldId or 1
	local zFull = LaunchMath.LandingZ(world, power)
	return LaunchMath.PowerAtZ(world, zFull * LaunchMath.LaneReach(charge))
end

-- How good your gear is, 0 (starter bottle + starter wings) .. 1 (best bottle + best wings). Event gear counts by its stats
-- (Fizz per shake for bottles, glide ratio for wings), but the best is always the best NON-event item.
function LaunchMath.LaneGearProgress(bottleIndex: number?, wingsIndex: number?): number
	local bottles, wings = Config.Bottles, Config.Flight.Wings
	local myRank = Lookup.BottleRank(bottleIndex or 1)
	local bottleSteps, bottleStep = -1, -1
	for i, bottle in ipairs(bottles) do
		if not bottle.Event then
			bottleSteps += 1
			if Lookup.BottleRank(i) <= myRank + 1e-9 then
				bottleStep += 1
			end
		end
	end
	local myWings = wings[wingsIndex or 1] or wings[1]
	local wingSteps, wingStep = -1, -1
	for _, tier in ipairs(wings) do
		if not tier.Event then
			wingSteps += 1
			if tier.GlideRatio <= myWings.GlideRatio + 1e-9 then
				wingStep += 1
			end
		end
	end
	local total = math.max(1, bottleSteps + wingSteps)
	return math.clamp((math.max(0, bottleStep) + math.max(0, wingStep)) / total, 0, 1)
end

-- The farthest landing (studs from the lane start) this gear allows.
function LaunchMath.LaneGearCapZ(worldId: number, bottleIndex: number?, wingsIndex: number?): number
	local zones = #Lookup.GetWorld(worldId).Zones
	local progress = LaunchMath.LaneGearProgress(bottleIndex, wingsIndex)
	return Lookup.Launch.ZoneLength
		* (Lookup.Launch.GearCapBaseZones + (zones - Lookup.Launch.GearCapBaseZones) * progress)
end

-- The launch power that may be used: a landing beyond the gear cap is pulled back to the cap. Returns (power, wasCapped).
function LaunchMath.LaneGatedPower(
	worldId: number,
	power: number,
	bottleIndex: number?,
	wingsIndex: number?
): (number, boolean)
	if not Lookup.Launch.GearCapEnabled then
		return power, false
	end
	local landingZ = LaunchMath.LandingZ(worldId, power)
	local capZ = LaunchMath.LaneGearCapZ(worldId, bottleIndex, wingsIndex)
	if landingZ > capZ + 1e-6 then
		return LaunchMath.PowerAtZ(worldId, capZ), true
	end
	return power, false
end

function LaunchMath.FlightDuration(zoneIndex: number): number
	return math.clamp(
		Lookup.Launch.DurationBase + Lookup.Launch.DurationPerZone * zoneIndex,
		Lookup.Launch.DurationBase,
		Lookup.Launch.DurationMax
	)
end

function LaunchMath.ApexHeight(horizontalDistance: number): number
	return math.clamp(Lookup.Launch.ApexFactor * horizontalDistance, Lookup.Launch.ApexMin, Lookup.Launch.ApexMax)
end

-- Position along the flight arc. alpha goes 0 -> 1.
function LaunchMath.ParabolaPoint(startPos: Vector3, endPos: Vector3, apexHeight: number, alpha: number): Vector3
	alpha = math.clamp(alpha, 0, 1)
	local flat = startPos:Lerp(endPos, alpha)
	return flat + Vector3.new(0, 4 * apexHeight * alpha * (1 - alpha), 0)
end

-- Wins
-- Base Wins of a zone in a world (no passes or boosts).
function LaunchMath.ZoneWins(worldId: number, zoneIndex: number): number
	local world = Lookup.GetWorld(worldId)
	local zone = world.Zones[math.clamp(zoneIndex, 1, #world.Zones)]
	return zone.Wins * world.WinsMult
end

-- Zone the player's current Fizz reaches at 100% charge (used for scaled rewards).
function LaunchMath.CurrentZone(worldId: number, fizz: number): number
	return LaunchMath.ZoneFor(worldId, fizz)
end

function LaunchMath.WinsMult(ctx): number
	local mult = Lookup.PassWinsMult(ctx.passes) * Progression.WingsWinsMult(ctx.wingsIndex)
	if ctx.winsBoost then
		mult *= 2
	end
	return mult
end

function LaunchMath.WinsForLaunch(ctx, zoneIndex: number, isSecret: boolean): number
	local wins = LaunchMath.ZoneWins(ctx.worldId or 1, zoneIndex) * LaunchMath.WinsMult(ctx)
	if isSecret then
		wins *= Lookup.Launch.SecretWinsMult
	end
	return math.floor(wins)
end

function LaunchMath.ExplodeWins(ctx): number
	local base = LaunchMath.ZoneWins(ctx.worldId or 1, 1) * Lookup.Launch.ExplodeConsolationFraction
	return math.max(1, math.floor(base))
end

-- Packs, rewards, offline
-- a Fizz Pack = share x the Fizz of YOUR next level (Config.Products.*.LevelShare 0.275 / 1.1 / 5.5),
-- rounded to a 1-2-5 number. Old packs without a LevelShare still fill capFraction of the bar.
local function nice125(x: number): number
	if x <= 1 then
		return 1
	end
	local p = 10 ^ math.floor(math.log10(x))
	local m = x / p
	local n = if m < 1.5 then 1 elseif m < 3.5 then 2 elseif m < 7.5 then 5 else 10
	return n * p
end
function LaunchMath.FizzPackAmount(ctx, capFraction: number, levelShare: number?): number
	if levelShare then
		local L = ctx.level or 0
		local need = Progression.LevelStart(L + 1) - Progression.LevelStart(L)
		return nice125(levelShare * math.max(1, need))
	end
	return math.floor(math.clamp(capFraction, 0, 1) * Progression.FizzCap(ctx.rebirths or 0))
end

-- a pack = Size launches' worth of YOUR Wins: ZoneWins(zone) x your permanent Wins multiplier (wings
-- tier x passes; not the timed 2x boost) x Size. A new player's L pack is unchanged (mult 1); endgame
-- wings (x25-x86) make it millions. + cover: the pack also pays for your NEXT wings. Your level = the
-- most expensive Wins-bought wings at or below your equipped tier (event / Robux wings count by their
-- tier); cover 0.4 = 40% of the next wings, 1 = the next wings, 2 = the next TWO wings. Amount =
-- max(cover, Size launches).
function LaunchMath.NextWingsCost(wingsIndex: number?, count: number): (number, { string })
	local myTier = Progression.WingsTier(wingsIndex)
	local list = {}
	for i, w in ipairs(Config.Flight.Wings) do
		if (w.Price or 0) > 0 and not w.Event and not w.RobuxOnly then
			table.insert(list, { price = w.Price, tier = Progression.WingsTier(i), name = w.Name })
		end
	end
	table.sort(list, function(a, b)
		return a.price < b.price
	end)
	local total, names = 0, {}
	for _, w in ipairs(list) do
		if w.tier > myTier and #names < count then
			total += w.price
			table.insert(names, w.name)
		end
	end
	return total, names
end

-- S = your next wings, M = the next 3 wings, L = 3 x M: cover = how many next wings, times = x that.
function LaunchMath.WinsPackAmount(ctx, fizz: number, size: number, cover: number?, times: number?): number
	local zone = LaunchMath.CurrentZone(ctx.worldId or 1, Progression.NormFizz(fizz, ctx.rebirths or 0))
	local mult = Lookup.PassWinsMult(ctx.passes) * Progression.WingsWinsMult(ctx.wingsIndex)
	local amount = LaunchMath.ZoneWins(ctx.worldId or 1, zone) * mult * size
	if cover and cover > 0 then
		local next1 = LaunchMath.NextWingsCost(ctx.wingsIndex, 1)
		local wingsPart = (
			if cover <= 1 then next1 * cover else LaunchMath.NextWingsCost(ctx.wingsIndex, math.floor(cover))
		) * (times or 1)
		amount = math.max(amount, wingsPart)
	end
	return math.floor(amount)
end

-- reward = { Kind = "Fizz" | "Wins", SecondsOfAuto? , ZoneWinsTimes?, Amount? }
-- Returns the number to grant for Fizz/Wins rewards (0 for other kinds).
function LaunchMath.RewardAmount(reward, ctx, fizz: number): number
	if reward.Amount then
		return reward.Amount
	end
	if reward.Kind == "Fizz" then
		local perShake = Progression.BaseFizzPerShake(ctx)
		return math.floor(perShake * Config.Shake.AutoPerSecond * (reward.SecondsOfAuto or 0))
	elseif reward.Kind == "Wins" then
		local zone = LaunchMath.CurrentZone(ctx.worldId or 1, Progression.NormFizz(fizz, ctx.rebirths or 0))
		return math.floor(LaunchMath.ZoneWins(ctx.worldId or 1, zone) * (reward.ZoneWinsTimes or 0))
	end
	return 0
end

function LaunchMath.OfflineFizz(ctx, secondsAway: number): number
	local seconds = math.clamp(secondsAway, 0, Config.Offline.MaxSeconds)
	-- Fizz per shake uses Formulas.RebirthPower: rebirths + gear only
	local perShake = Progression.BaseFizzPerShake(ctx)
	return math.floor(perShake * Config.Offline.AssumedShakesPerSecond * seconds * Config.Offline.Fraction)
end

function LaunchMath.OfflineFizzPerDay(ctx): number
	return math.min(LaunchMath.OfflineFizz(ctx, 86_400), Progression.FizzCap(ctx.rebirths or 0)) -- offline Fizz stops at the cap
end

return LaunchMath
