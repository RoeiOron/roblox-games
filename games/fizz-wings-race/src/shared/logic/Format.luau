--!strict
-- Number and time formatting shared by client and server.

local Format = {}

local SUFFIXES = {
	"",
	"K",
	"M",
	"B",
	"T",
	"Qa",
	"Qi",
	"Sx",
	"Sp",
	"Oc",
	"No",
	"Dc",
	"UDc",
	"DDc",
	"TDc",
	"QaDc",
	"QiDc",
	"SxDc",
	"SpDc",
	"OcDc",
	"NoDc",
	"Vg",
	"UVg",
	"DVg",
	"TVg",
	"QaVg",
	"QiVg",
	"SxVg",
	"SpVg",
	"OcVg",
	"NoVg",
	"Tg",
} -- up to 1e93: the x7.5 per rebirth multiplier

local function stripZeros(text: string): string
	if string.find(text, "%.") then
		text = string.gsub(text, "0+$", "")
		text = string.gsub(text, "%.$", "")
	end
	return text
end

local function isBad(n: number): boolean
	return n ~= n -- NaN
end

-- 999 -> "999", 1234 -> "1.23K", 12345 -> "12.3K", 123456 -> "123K", 1.5e15 -> "1.5Qa"
function Format.Number(n: number): string
	if typeof(n) ~= "number" or isBad(n) then
		return "0"
	end
	if n == math.huge then
		return "∞"
	end

	local negative = n < 0
	n = math.abs(n)

	local text
	if n < 1000 then
		text = tostring(math.floor(n))
	else
		local tier = 1
		local scaled = n / 1000
		while scaled >= 1000 and tier < #SUFFIXES - 1 do
			scaled /= 1000
			tier += 1
		end
		if scaled >= 1000 then
			-- beyond the last suffix: scientific notation
			text = string.format("%.2e", n)
		else
			local body
			if scaled >= 100 then
				body = tostring(math.floor(scaled))
			elseif scaled >= 10 then
				body = stripZeros(string.format("%.1f", math.floor(scaled * 10) / 10))
			else
				body = stripZeros(string.format("%.2f", math.floor(scaled * 100) / 100))
			end
			text = body .. SUFFIXES[tier + 1]
		end
	end

	return if negative then "-" .. text else text
end

-- a small rate that may have a half (bottle Fizz per shake: 3.5 -> "3.5", 17 -> "17"); 100+ = Format.Number
function Format.Rate(n: number): string
	if typeof(n) == "number" and not isBad(n) and n < 100 and n ~= math.floor(n) then
		return string.format("%.1f", n)
	end
	return Format.Number(n)
end

-- 1234567 -> "1,234,567" (falls back to Format.Number above 1e15)
function Format.Comma(n: number): string
	if typeof(n) ~= "number" or isBad(n) then
		return "0"
	end
	if math.abs(n) >= 1e15 then
		return Format.Number(n)
	end
	local negative = n < 0
	local digits = tostring(math.floor(math.abs(n)))
	local result = string.reverse((string.gsub(string.reverse(digits), "(%d%d%d)", "%1,")))
	if string.sub(result, 1, 1) == "," then
		result = string.sub(result, 2)
	end
	return if negative then "-" .. result else result
end

-- Distance for launch results: commas below 1M, suffixes above. "31,204 m" / "4.5M m"
function Format.Meters(n: number): string
	if typeof(n) ~= "number" or isBad(n) then
		return "0 m"
	end
	if math.abs(n) < 1_000_000 then
		return Format.Comma(n) .. " m"
	end
	return Format.Number(n) .. " m"
end

-- 17.8 -> "x17.8", 3 -> "x3", 1500 -> "x1.5K"
function Format.Mult(x: number): string
	if typeof(x) ~= "number" or isBad(x) then
		return "x1"
	end
	if x >= 1000 then
		return "x" .. Format.Number(x)
	end
	if x < 10 then
		return "x" .. stripZeros(string.format("%.2f", math.floor(x * 100 + 0.5) / 100)) -- x1.25 (rebirth steps of 0.25)
	end
	return "x" .. stripZeros(string.format("%.1f", math.floor(x * 10 + 0.5) / 10))
end

-- pet bonus as a multiplier: 1.5 -> "1.5x", 4.5 -> "4.5x"
function Format.Times(x: number): string
	return string.sub(Format.Mult(x), 2) .. "x"
end

-- 0.456 -> "45%", 1.3 -> "130%"
function Format.Percent(fraction: number): string
	if typeof(fraction) ~= "number" or isBad(fraction) then
		return "0%"
	end
	return tostring(math.floor(fraction * 100 + 0.5)) .. "%"
end

-- 75 -> "1:15", 3725 -> "1:02:05"
function Format.Time(seconds: number): string
	if typeof(seconds) ~= "number" or isBad(seconds) or seconds < 0 then
		seconds = 0
	end
	seconds = math.floor(seconds)
	local h = math.floor(seconds / 3600)
	local m = math.floor((seconds % 3600) / 60)
	local s = seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

-- Odds for display: 50 -> "50%", 4.5 -> "4.5%", 0.5 -> "0.5%"
function Format.Chance(percent: number): string
	if typeof(percent) ~= "number" or isBad(percent) then
		return "0%"
	end
	if percent >= 10 then
		return tostring(math.floor(percent + 0.5)) .. "%"
	end
	return stripZeros(string.format("%.2f", percent)) .. "%"
end

return Format
