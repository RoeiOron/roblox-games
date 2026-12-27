--!strict
-- The exact chance of every fruit, for the odds window.

local Fruit = require(script.Parent.Fruit)
local Weather = require(script.Parent.Weather)

local FruitOdds = {}

-- EXACT odds of every outcome for one fruit (same order + maths as FruitService.rollMutation).
-- Used for the honest "Details" odds popup (Roblox policy: a paid luck boost must show the
-- new odds as numbers). Returns { {Name, Pct} ... , {Name = "None", Pct} } summing to 100.
function FruitOdds.MutationOdds(
	heightFraction: number,
	weatherName: string?,
	luckMult: number?
): { { Name: string, Pct: number } }
	local weather = weatherName and Weather.WeatherByName(weatherName)
	local left = 1 -- chance we're still rolling (no mutation picked yet)
	local out = {}
	for _, m in Fruit.Mutations do
		if not m.Weather or (weather and weather.Name == m.Weather) then
			local chance = (m.Chance + m.ChancePerHeight * heightFraction) * (luckMult or 1)
			if m.Luck and weather and weather.LuckMult then
				chance *= weather.LuckMult
			end
			chance = math.clamp(chance, 0, 1)
			table.insert(out, { Name = m.Name, Pct = left * chance * 100 })
			left *= 1 - chance
		end
	end
	table.insert(out, { Name = "None", Pct = left * 100 })
	return out
end

-- picking a fruit with a mutation at least this big is announced to the whole server
FruitOdds.AnnounceMultiplier = 10

return FruitOdds
