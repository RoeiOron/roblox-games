--!strict
-- Robux passes and boosts.

local Passes = {}

-- Hired Cashier: an alien co-worker behind the counter who works the register whenever nobody else
-- does, from day CashierFromDay on. If ANY crew member owns the pass, the whole crew gets him.
-- To switch on: create a Game Pass in Creator Hub (Monetization → Passes), put its id here. 0 = off (no prompt).
Passes.CashierPassId = 2040494431
Passes.CashierFromDay = 3
Passes.CashierStudioTest = true -- in Studio only: Config.DevUserIds count as owning the pass, for testing
Passes.AutoCashierWait = 3 -- seconds nobody touches a sale before the cashier takes it
Passes.AutoCashierStep = 0.8 -- seconds per register step (scan one item, take the cash, pay)
-- Vacuum: a hotbar vacuum that sucks up all the trash around you at once, no bag limit, same Alien
-- Points per piece (empty it by clicking at the analyzer). 0 = off.
Passes.VacuumPassId = 2036222903
Passes.VacuumStudioTest = true -- in Studio only: Config.DevUserIds count as owning it
Passes.VacuumRange = 14 -- studs
Passes.VacuumCooldown = 1.5

-- Robux boosts, offered on the Alien Screen's right side (Client.AlienScreen "boost" column)
--   2x Money pass      — every sale / fill-up pays double; if ANYONE in the station owns it, the whole crew earns double
--   2x Alien Points    — same for Alien Points
--   Saucer Repair Kit  — developer product: PackCash cents + PackAP Alien Points into the station you're in
Passes.DoubleCashPassId = 2040182937 -- 199 R$
Passes.DoubleApPassId = 2037495280 -- 149 R$
Passes.PackProductId = 3719265035 -- 79 R$
Passes.PackCash = 40000 -- $400
Passes.PackAP = 150
Passes.BoostPrices = { cash = 199, ap = 149, pack = 79 } -- shown on the buttons only (the real prices live on Roblox)

return Passes
