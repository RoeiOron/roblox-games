--!strict
-- Diving off a tree and what it pays.

local Trees = require(script.Parent.Trees)
local Fruit = require(script.Parent.Fruit)

local Dive = {}

-- DIVE: every tree has a DIVE TUNNEL of glowing rings standing right BEHIND it (on the side away from
-- the market), from its top down to the ground. Where it crosses the Sky / Space floors there's a
-- glowing DIVE PORTAL in the glass. Jump off the tree INTO the tunnel, or walk into a floor portal = a
-- dive all the way down through the floors (comet trail, chase camera), and money when you land, by
-- how far you fell (3D coin burst). Any other jump or fall is a normal fall: you land on the floor.
-- While you're up on a tree, "Jump to earn $X" shows under the top bar. (DiveService on the server,
-- Dive on the client.)
--   A dive from the TOP of your own tree pays FruitsPerFullDive average fruit of your tree right
--   now (Grow level included), times your cash boosts (Config.SellMultiplier). A taller friend's
--   tree pays more, up to MaxFraction full dives. Shorter than MinDrop studs = no dive.
Dive.Dive = {
	MinDrop = 35, -- studs
	FruitsPerFullDive = 0.5, -- a BONUS after picking, never instead of it: height + your tree only, not the basket
	AvgKg = 1.8, -- average tree fruit weight (Config.FruitWeight)
	MaxFraction = 1.5,
	Cooldown = 2, -- seconds between paid dives
	OwnerCut = 0.15, -- dive off SOMEONE ELSE'S tree: they get 15% of the pay, you keep 85%
	TreeReach = 60, -- studs from a trunk's axis that still count as "jumping off that tree"
	MinSeconds = 0.6, -- a dive can't be faster than this (server check)
	MaxSpeed = 1600, -- studs / second, server sanity check (a full Galaxy dive is ~1,050)
	LaunchUp = 150, -- standing on top when the tree Grows: launched up this fast (studs / s), into the tunnel
	-- the tunnel
	TunnelGap = 14, -- studs between the bark and the tunnel's axis
	TunnelSpacing = 24, -- studs between rings
	RingRadius = 7,
	EnterSeconds = 2.5, -- jumping into the tunnel counts only if you were ON a tree this recently
	ShowRange = 380, -- rings are drawn only this close to your camera (phones!)
	MaxRings = 40,
	PortalRadius = 6.5, -- the floor portal: step inside this = dive
	-- the dive (client)
	Duration = 3.6, -- seconds a full-height dive takes (short drops are quicker)
	MinSpeed = 120, -- studs / second (average)
	StartSpeed = 0.25, -- ACCELERATION: you start at this x the average speed and keep
	--   speeding up (same total time), ending at ~1.75x. The view widens to FovMax as you go.
	FovMax = 102,
	ChaseFov = 80, -- camera above you + out to the side
	ChaseUp = 20, --     looking down along the trunk so the bark rushes past on one side
	ChaseOut = 12,
	ChaseSide = 7,
	LandCoins = 28, -- 3D coins that burst out where you land
	EarnLabelMin = 50, -- "Jump to earn" shows from this many studs up
}

-- Where a tree's dive tunnel stands: straight BEHIND the trunk (away from the market at the
-- map's center), TunnelGap studs past the bark. Returns the axis point (Y = 0).
function Dive.DiveTunnelAxis(center: Vector3, trunkRadius: number): Vector3
	local out = Vector3.new(center.X, 0, center.Z)
	out = out.Magnitude > 1 and out.Unit or Vector3.xAxis
	return Vector3.new(center.X, 0, center.Z) + out * (trunkRadius + Dive.Dive.TunnelGap)
end

-- Coins for a dive of `drop` studs, before cash boosts
function Dive.DiveReward(tier: number, level: number, drop: number): number
	local D = Dive.Dive
	tier = math.max(tier, 1)
	local full = Trees.TreeHeight(tier, level)
	local frac = math.clamp(drop / full, 0, D.MaxFraction)
	return math.floor(Fruit.FruitBaseValue(tier, level) * D.AvgKg * D.FruitsPerFullDive * frac + 0.5)
end

return Dive
