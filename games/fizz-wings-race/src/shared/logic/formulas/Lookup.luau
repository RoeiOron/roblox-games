--!strict
-- Finding a world, bottle or egg, and what passes add.

local Config = require(script.Parent.Parent.Parent.settings)

local Lookup = {}

Lookup.Launch = Config.Launch

-- Lookups
function Lookup.GetWorld(worldId: number)
	return Config.Worlds[worldId] or Config.Worlds[1]
end

function Lookup.GetBottle(index: number)
	return Config.Bottles[index] or Config.Bottles[1]
end

function Lookup.GetEgg(eggId: string)
	for _, egg in ipairs(Config.Eggs) do
		if egg.Id == eggId then
			return egg
		end
	end
	return nil
end

-- Passes
-- Returns a new set with bundle contents added (e.g. TitanBundle -> TwoXFizz, TwoXWins, ...).
function Lookup.ExpandPasses(passes: { [string]: boolean }?): { [string]: boolean }
	local result = {}
	if not passes then
		return result
	end
	for key, owned in pairs(passes) do
		if owned then
			result[key] = true
			local pass = Config.Passes[key]
			if pass and pass.Includes then
				for _, included in ipairs(pass.Includes) do
					result[included] = true
				end
			end
		end
	end
	return result
end

-- Highest owned fountain only (no stacking).
function Lookup.FountainMult(passes: { [string]: boolean }?): number
	local owned = Lookup.ExpandPasses(passes)
	local best = 1
	for _, key in ipairs(Config.FountainOrder) do
		if owned[key] then
			best = math.max(best, Config.Passes[key].FountainMult)
		end
	end
	return best
end

function Lookup.PassFizzMult(passes: { [string]: boolean }?): number
	local owned = Lookup.ExpandPasses(passes)
	local mult = Lookup.FountainMult(owned)
	if owned.TwoXFizz then
		mult *= Config.Passes.TwoXFizz.FizzMult
	end
	if owned.VIP then
		mult *= Config.Passes.VIP.FizzMult
	end
	return mult
end

function Lookup.PassWinsMult(passes: { [string]: boolean }?): number
	local owned = Lookup.ExpandPasses(passes)
	if owned.TwoXWins then
		return Config.Passes.TwoXWins.WinsMult
	end
	return 1
end

function Lookup.HasPass(passes: { [string]: boolean }?, key: string): boolean
	return Lookup.ExpandPasses(passes)[key] == true
end

function Lookup.PetSlots(passes: { [string]: boolean }?): number
	local slots = Config.PetSlots.Base
	if Lookup.HasPass(passes, "PetSlots") then
		slots += Config.PetSlots.PassExtra
	end
	return slots
end

function Lookup.AutoShakesPerSecond(passes: { [string]: boolean }?): number
	if Lookup.HasPass(passes, "FastAuto") then
		return Config.Shake.FastAutoPerSecond
	end
	return Config.Shake.AutoPerSecond
end

-- Strength of a bottle for "is this an upgrade?" checks (Fizz per shake; the index order breaks ties)
function Lookup.BottleRank(index: number): number
	local bottle = Config.Bottles[index]
	return if bottle then bottle.PerShake + index * 1e-6 else 0
end

return Lookup
