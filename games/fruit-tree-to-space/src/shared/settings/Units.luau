--!strict
-- Metres or feet, kilograms or pounds, and short numbers.

local Trees = require(script.Parent.Trees)
local Economy = require(script.Parent.Economy)

local Units = {}

-- HEIGHT UNITS: every player sees metric (m / km) OR imperial (ft / mi).
-- The server sets the player attribute "Imperial" (true/false): their saved choice, or by
-- country the first time (US & co. = imperial). Tapping the m | ft switch changes it.
Units.FeetPerMeter = 3.28084
Units.ImperialCountries =
	{ US = true, LR = true, MM = true, PR = true, GU = true, VI = true, AS = true, MP = true, UM = true }

local function trimZeros(s: string): string
	if s:find(".", 1, true) then
		s = s:gsub("0+$", ""):gsub("%.$", "")
	end
	return s
end
local function commas(n: number): string -- 12345 -> "12,345"
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

-- studs -> "850 m" / "2.29 km"  or  "2,790 ft" / "1.42 mi"
function Units.FormatHeight(studs: number, imperial: boolean?): string
	local meters = studs * Trees.MetersPerStud
	if imperial then
		local feet = meters * Units.FeetPerMeter
		if feet >= 5280 then
			return trimZeros(string.format("%.2f", feet / 5280)) .. " mi"
		end
		return commas(feet + 0.5) .. " ft"
	end
	if meters >= 1000 then
		return trimZeros(string.format("%.2f", meters / 1000)) .. " km"
	end
	return tostring(math.floor(meters + 0.5)) .. " m"
end

-- fruit weight: "2.43 kg"  or  "5.36 lb" (same Imperial switch as heights)
Units.PoundsPerKg = 2.20462
function Units.FormatWeight(kg: number, imperial: boolean?): string
	if imperial then
		return string.format("%.2f lb", kg * Units.PoundsPerKg)
	end
	return string.format("%.2f kg", kg)
end
-- 1.5 -> "1.5", 2 -> "2" (for "x1.5" labels)
function Units.FormatMult(m: number): string
	if m >= 1000 then
		return Economy.Abbrev(m)
	elseif m >= 100 then
		return tostring(math.floor(m + 0.5))
	end
	return string.format("%g", math.floor(m * 10 + 0.5) / 10)
end

return Units
