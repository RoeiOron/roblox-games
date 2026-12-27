--!strict
-- How often people and cars come, and how patient they are.

local Customers = {}

-- Customers
Customers.CustomerInterval = 16 -- base seconds between walk-ins (scaled by reputation + day)
Customers.CarInterval = 22
-- Difficulty ramp: the first real days start calm and build up.
--   spawn  = walk-ins / cars come this many times slower (1 = normal)
--   mess   = litter, mud, oil stains and goo leaks happen this much (1 = normal)
--   toilet = how often a walk-in uses the toilet (1 = normal)
-- Day 5 on: everything normal (then the usual +6%/day customer growth keeps it climbing).
Customers.DayRamp = {
	[2] = { spawn = 1.7, mess = 0.25, toilet = 0 },
	[3] = { spawn = 1.4, mess = 0.5, toilet = 0.4 },
	[4] = { spawn = 1.2, mess = 0.75, toilet = 0.75 },
}
Customers.MaxCustomers = 6
Customers.CustomerPatience = 70 -- seconds waiting in the register queue
Customers.CarPatience = 75
Customers.ItemsPerCustomer = { 1, 3 }
Customers.CashChance = 0.55 -- otherwise card
Customers.ToiletChance = 0.2 -- a walk-in uses the toilet first
Customers.ToiletDirtyPerUse = 25 -- toilet dirtiness 0..100

return Customers
