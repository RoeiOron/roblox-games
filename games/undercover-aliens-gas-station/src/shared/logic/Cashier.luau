--!strict
-- Cashier: pure helpers for the register (cents everywhere).
-- Shared so the client's money tray and the server's validation agree.

local Cashier = {}

-- what the change tray offers, largest first
Cashier.Denominations = { 2000, 1000, 500, 100, 50, 25, 10, 5, 1 }

-- the bill a customer hands over for `total`: a whole dollar, $5, $10, $20 or $50 above it
function Cashier.tender(total: number, roll: number): number
	local options = {}
	for _, step in { 100, 500, 1000, 2000, 5000 } do
		local amt = math.ceil(total / step) * step
		if amt == total then
			amt += step
		end
		if not table.find(options, amt) then
			table.insert(options, amt)
		end
	end
	table.sort(options)
	-- prefer the smaller bills; roll in [0,1)
	local idx = math.clamp(1 + math.floor(roll * 3), 1, #options)
	return options[idx]
end

-- greedy breakdown (used to show a hint / for tests)
function Cashier.breakdown(cents: number): { [number]: number }
	local out = {}
	for _, d in Cashier.Denominations do
		local n = cents // d
		if n > 0 then
			out[d] = n
			cents -= n * d
		end
	end
	return out
end

return Cashier
