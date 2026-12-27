--!strict
-- Climbing gear and climbing speed.

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local Replant = require(script.Parent.Replant)

local Gear = {}

-- Climbing + CLIMBING BOOTS. Sold at the Boots stall on your own plot (and the Boots button).
-- Coin boots are a ladder: buy them in order (ClimbLevel = how many you own).
-- Your climb speed = the BEST boots you own; which boots you WEAR is your choice.
-- Every pair has its own boots on your feet + a trail behind you.
-- Robux boots (GamePass) sit outside the ladder.
--   Colors = boot + trail colors (1-3 colors, first = boot color)
--   Spark  = optional particles around your feet
Gear.BaseWalkSpeed = 24 -- 50% (Roblox default 16); StarterPlayer.CharacterWalkSpeed = this
Gear.BaseClimbSpeed = 20 -- studs / second with bare hands

Gear.Gear = {
	{
		Name = "Leaf Boots",
		Price = 2500,
		Climb = 1.4,
		Colors = { rgb(120, 230, 90), rgb(40, 150, 60) },
		Spark = "Leaf",
	},
	{
		Name = "Bubble Boots",
		Price = 60000,
		Climb = 1.8,
		Colors = { rgb(170, 235, 255), rgb(80, 170, 255) },
		Spark = "Bubble",
	},
	{
		Name = "Flame Boots",
		Price = 1.5e6,
		Climb = 2.3,
		Colors = { rgb(255, 230, 90), rgb(255, 120, 30), rgb(200, 30, 20) },
		Spark = "Fire",
	},
	{
		Name = "Frost Boots",
		Price = 4e7,
		Climb = 2.9,
		Colors = { rgb(255, 255, 255), rgb(140, 220, 255) },
		Spark = "Snow",
	},
	{
		Name = "Lightning Boots",
		Price = 1.2e9,
		Climb = 3.6,
		Colors = { rgb(255, 255, 160), rgb(255, 220, 40) },
		Spark = "Bolt",
	},
	{
		Name = "Cloud Boots",
		Price = 4e10,
		Climb = 4.4,
		Colors = { rgb(255, 255, 255), rgb(200, 225, 255) },
		Spark = "Cloud",
	},
	{
		Name = "Candy Boots",
		Price = 1.5e12,
		Climb = 5.3,
		Colors = { rgb(255, 140, 200), rgb(255, 255, 255), rgb(120, 220, 255) },
		Spark = "Star",
	},
	{
		Name = "Star Boots",
		Price = 6e13,
		Climb = 6.4,
		Colors = { rgb(255, 240, 150), rgb(255, 200, 60) },
		Spark = "Star",
	},
	{
		Name = "Space Boots",
		Price = 3e15,
		Climb = 7.7,
		Colors = { rgb(120, 200, 255), rgb(160, 90, 255), rgb(60, 20, 120) },
		Spark = "Star",
	},
	-- Robux boots (not in the ladder): rainbow boots + rainbow trail with lightning sparks
	{ Name = "Rainbow Boots", GamePass = "RainbowTrail", Climb = 4, Rainbow = true, Spark = "Bolt" },
	-- EXCLUSIVE boots (not in the ladder, not for sale): the 2-hour Playtime Reward
	{
		Name = "Golden Boots",
		Exclusive = "Playtime",
		Climb = 3,
		Colors = { rgb(255, 215, 60), rgb(255, 160, 20) },
		Spark = "Star",
	},
}

-- Coin boots = the buyable ladder (not Robux, not exclusive)
function Gear.IsLadderGear(g): boolean
	return not g.GamePass and not g.Exclusive
end

Gear.MaxClimbLevel = 0 -- number of COIN boots (computed below)
for _, g in Gear.Gear do
	if Gear.IsLadderGear(g) then
		Gear.MaxClimbLevel += 1
	end
end

-- old saves still say "Leaf Trail" etc. (before trails became boots)
local OLD_NAMES = { ["Galaxy Trail"] = "Space Boots" }
function Gear.MigrateGearName(name: string): string
	if OLD_NAMES[name] then
		return OLD_NAMES[name]
	end
	local base = name:match("^(.+) Trail$")
	return base and (base .. " Boots") or name
end

function Gear.GearByName(name: string)
	for i, g in Gear.Gear do
		if g.Name == name then
			return g, i
		end
	end
	return nil, nil
end

-- Climb speed multiplier from boots: best coin pair owned, the Robux pair, or an exclusive
-- pair (exclusives = comma list like the "Exclusives" player attribute)
function Gear.GearClimbMult(climbLevel: number, ownsRainbow: boolean?, exclusives: string?): number
	local best = 1
	local coinIndex = 0
	for _, g in Gear.Gear do
		if g.GamePass then
			if ownsRainbow then
				best = math.max(best, g.Climb)
			end
		elseif g.Exclusive then
			if exclusives and ("," .. exclusives .. ","):find("," .. g.Name .. ",", 1, true) then
				best = math.max(best, g.Climb)
			end
		else
			coinIndex += 1
			if coinIndex <= climbLevel then
				best = math.max(best, g.Climb)
			end
		end
	end
	return best
end

-- Studs/second. fastPass = the "x2 Climb Speed" gamepass, boost = a timed x2 climb boost,
-- replants = every Replant makes your BASE climb speed +15% (Config.ReplantClimbMult)
function Gear.ClimbSpeed(
	climbLevel: number,
	ownsRainbow: boolean?,
	fastPass: boolean?,
	exclusives: string?,
	boost: boolean?,
	replants: number?
): number
	return Gear.BaseClimbSpeed
		* Replant.ReplantClimbMult(replants)
		* Gear.GearClimbMult(climbLevel, ownsRainbow, exclusives)
		* (fastPass and 2 or 1)
		* (boost and 2 or 1)
end

return Gear
