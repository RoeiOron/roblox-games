--!strict
-- What makes humans suspicious and how it calms down.

local Suspicion = {}

-- Suspicion (0..100) / reputation (0..100) -------------------------------------------- the meter has
-- two layers
--   base      permanent, from installed alien tech (Upgrade.baseSuspicion: W.E.E. +20, P.P.C. +20 ...);
--             the Brain Washer Barrier takes 30 off it, the Automatic Brain Washer 50 (it replaces the barrier)
--   incidents one-off spikes when a human witnesses something alien (goo +5 ...); they fade over time, drop
--             a little with every sale and are back to 0 every morning
-- meter = clamp(base + incidents, 0, SuspicionMax); full meter = raid (agents come in a later update)
Suspicion.SuspicionMax = 100
Suspicion.Incident = { gooSeen = 5, photoSeen = 10, wrongChange = 2, wrongFuel = 3 }
Suspicion.IncidentDecayPerSec = 0.1 -- a +5 sighting fades in 50 s, a full third of the meter in ~5.5 min
Suspicion.SaleSuspicionDrop = 1 -- every sale (shop or pump) calms the meter by 1
Suspicion.GooSightRadius = 28 -- studs a human can see goo from
Suspicion.GooSightHalfAngle = 70 -- degrees either side of where the human faces; walls and shelves block the view
Suspicion.RaidApLoss = 0.3 -- agents confiscate 30% of Alien Points
Suspicion.RaidCashLoss = 10000 -- and $100.00
Suspicion.StartReputation = 60
Suspicion.Rep = {
	served = 1,
	wrongChange = -4,
	lostCustomer = -4,
	outOfStock = -2,
	wrongFuel = -6,
	dirtyToiletPerMin = -2,
	lostCar = -4,
	alienSeen = -3, -- a human saw alien goo / the camera
	litterPerMin = -0.2, -- per piece of litter lying around while open
	dirtPerMin = -0.2, -- per dirt mark / oil stain
	messCapPerMin = -4, -- litter + dirt together never cost more than this
}

return Suspicion
