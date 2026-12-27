--!strict
-- What a new station starts with, and help when it is broke.

local StartAndCare = {}

StartAndCare.StartCash = 10000 -- $100.00
-- Saucer repair story: your crashed ship needs these parts before you can call home. Part 1 (the Power
-- Cell) is the glowing piece next to the crash site in the very first quest; the rest come with later
-- updates.
StartAndCare.ShipParts = { "Power Cell", "Hull Plate", "Nav Computer", "Fuel Core", "Antenna" }
StartAndCare.ShipPartsMax = #StartAndCare.ShipParts
-- Dad's care package: at the start of a day, if the station is broke with nothing to sell (no stock anywhere,
-- empty tanks, cash below the cheapest box), these arrive free on the delivery truck
-- broke with nothing to sell at the start of a day: Dad sends ONE box, enough to get going again
StartAndCare.CarePackage = { { kind = "Box", product = "Cereal" } }
-- tiny tidy bonus per small chore (bin a box / trash bag, pick up litter, scrub goo or the toilet), capped per day
StartAndCare.TidyBonus = 100 -- cents ($1)
StartAndCare.TidyDailyCap = 30 -- chores paid per day (= $30 max)

return StartAndCare
