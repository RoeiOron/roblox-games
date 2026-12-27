--!strict
-- Goo, litter and the trash analyzer.

local Cleaning = {}

Cleaning.GooDistance = 1800
-- "linked to the distance you cover" (~one every 3-5 min of normal work); standing still never leaks
Cleaning.GooMaxStep = 6 -- studs per frame; bigger jumps are teleports / respawns and don't count as walking
Cleaning.MaxGoo = 10
Cleaning.TrashPerCustomer = 12 -- trash can fill % per customer
Cleaning.TrashCanEnabled = false -- the trash can by the entrance (removed for now: litter is picked up by hand into the bag)
Cleaning.TrashBagSize = 6 -- pieces of litter one trash bag holds (a bag from the full can counts as full)
Cleaning.TrashPieceAP = 20 -- Alien Points per piece analysed in the Recycler
Cleaning.TrashBagAP = 120 -- a full bag = TrashBagSize * TrashPieceAP

-- Mess
Cleaning.LitterChance = 0.3 -- a walk-in drops a piece of litter in the shop
Cleaning.LitterOutsideChance = 0.25 -- ... and one on the lot on the way out
Cleaning.LitterFullCanMult = 2 -- both x2 while the trash can is full
Cleaning.CarLitterChance = 0.3 -- a driver tosses something out by the pump
Cleaning.LitterPumpClear = 9 -- studs around each pump where litter never lands (its prompt would steal the nozzle prompt)
Cleaning.OilStainChance = 0.2 -- a car leaves an oil stain where it stood
Cleaning.DirtChance = 0.3 -- a walk-in's shoes leave mud inside the front door
Cleaning.OvernightLitter = 0
Cleaning.OvernightDirt = 0
Cleaning.MaxLitter = 30
Cleaning.MaxDirt = 16

return Cleaning
