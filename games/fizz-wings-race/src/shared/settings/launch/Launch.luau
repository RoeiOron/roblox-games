--!strict
-- Edit it here; Config.lua requires it.
return {
	PadCount = 8,
	PadSpacing = 12, -- studs between pad centers
	PadCooldownSeconds = 1,

	ChargeSecondsToMax = 2.0, -- time to go from 0 to MaxCharge
	ChargeKeys = { Enum.KeyCode.W, Enum.KeyCode.Up, Enum.KeyCode.E, Enum.KeyCode.ButtonA }, -- hold on a pad = charge, release = launch
	MaxCharge = 1.3, -- 1.0 = 100%, above = OVERPRESSURE
	MinChargeMult = 0.5, -- chargeMult at 0%
	OverpressureMaxBonus = 0.5, -- extra chargeMult at MaxCharge (1.0 -> 1.5)
	OverpressureMaxExplode = 0.6, -- explode chance at MaxCharge
	OverpressureExponent = 1.5,
	-- Charge is a skill bar. MinChargeMult / OverpressureMaxBonus (above) now only feed Formulas.ChargeMult (kept for old tests);
	-- the real distance comes from these (see Formulas.LaneReach / TakeoffMult / TankFraction):
	MinReach = 0.04, -- farm lane: share of the full-charge distance at 0% charge (z = z_full x (MinReach + (1 - MinReach) x c^ReachCurve))
	ReachCurve = 1,
	OverpressureReachBonus = 0.2, -- ... and at MaxCharge (1.0 -> 1.2 x the full distance)
	MinTakeoffMult = 0.2, -- course flights: takeoff speed factor at 0% charge (1.0 at 100%; below ~35% the wings stall)
	OverpressureTakeoffBonus = 0.2, -- ... at MaxCharge (1.0 -> 1.2)
	MinTank = 0.2, -- course flights: part of the tank you leave with at 0% charge (1.0 at 100%; the red gives speed, not fuel)

	SecretChance = 1 / 100,
	SecretWinsMult = 5,

	ExplodeConsolationFraction = 0.1, -- of zone 1 Wins (min 1)
	ExplodeRagdollSeconds = 2,
	LandRagdollSeconds = 1.5,
	ReturnDelaySeconds = 2.5,

	ZoneLength = 120, -- studs per zone
	LaneWidth = 120,
	LastZoneSpan = 5, -- power x5 above the last threshold reaches the far end
	-- Gear cap: your gear limits how far a launch can go. The cap grows a little with EVERY bottle / wings upgrade (non-event gear,
	-- ranked by stats) until the best bottle + best wings reach the far end of the lane.
	--   gearProgress = (bottleStep + wingsStep) / (bottleSteps + wingsSteps)              0 = starter gear, 1 = best gear
	--   capZ = ZoneLength * (GearCapBaseZones + (zones - GearCapBaseZones) * gearProgress)  studs from the lane start
	GearCapEnabled = true,
	GearCapBaseZones = 3, -- starter gear reaches the end of this zone (of 9)
	GearCapText = "Your gear limits the distance! Upgrade your bottle and wings to fly farther.",

	DurationBase = 1.2, -- flight seconds = clamp(DurationBase + DurationPerZone * zone, DurationBase, DurationMax)
	DurationPerZone = 0.25,
	DurationMax = 4,
	ApexFactor = 0.35, -- apex height = clamp(ApexFactor * horizontal distance, ApexMin, ApexMax)
	ApexMin = 20,
	ApexMax = 250,

	-- LaunchService
	FlightPitch = -90, -- degrees: body rotation relative to the travel direction (-90 = head first)
	PadCheckSeconds = 0.1, -- how often the server checks who stands on a pad (a timer, not a per-frame loop)
	PadLeaveTolerance = 2, -- studs past a pad's edge before a frozen player counts as "left the pad"
	LagToleranceSeconds = 0.25, -- the client may report a hold up to this much SHORTER than the server measured, never longer
	ReturnSpread = 8, -- auto-return: random X offset (± studs) around the LaunchPads spawn point
	ClipSlowMo = 2.5, -- /clipmode: flight duration multiplier
	AdminZoneFraction = 0.5, -- /launch zone N lands this far (0..1, log scale) into zone N
	FunnelZone = 5, -- landing in this zone (or farther) logs the "Zone5" funnel step
}
