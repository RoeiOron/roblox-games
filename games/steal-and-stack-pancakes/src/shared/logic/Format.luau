--!strict
-- Numbers as short text: 1234 -> "1.2K", 2500000 -> "2.50M".

local Format = {}

function Format.short(n: number): string
	if n >= 1e9 then
		return ("%.2fB"):format(n / 1e9)
	elseif n >= 1e6 then
		return ("%.2fM"):format(n / 1e6)
	elseif n >= 1e3 then
		return ("%.1fK"):format(n / 1e3)
	end
	return tostring(math.floor(n))
end

return Format
