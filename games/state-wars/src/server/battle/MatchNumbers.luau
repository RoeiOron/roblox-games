--!strict
-- What upgrades, perks and difficulty add to a player, and the curve troops walk along.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local MatchNumbers = {}

MatchNumbers.BOT_NAMES = {
	"Napoleon",
	"Cleo",
	"Genghis",
	"Caesar",
	"Joan",
	"Alexander",
	"Hannibal",
	"Boudica",
	"Attila",
	"Ramses",
	"Victoria",
	"Shaka",
	"Tomyris",
	"Cyrus",
}

local function upgradeBonus(upgrades: { [string]: number }?, id: string): number
	local lvl = math.clamp(tonumber((upgrades or {})[id]) or 0, 0, 50)
	for _, u in Config.Upgrades do
		if u.id == id then
			return lvl * u.perLevel
		end
	end
	return 0
end

-- unit / base passives at their level (0 when not equipped)
local function perk(id: string?, want: string, lvl: number?): number
	if id ~= want then
		return 0
	end
	return Config.ItemValue(Config.Item(want), lvl)
end

-- a base's own special building (Config.SpecialBases): its effect value, 0 when it isn't that building
function MatchNumbers.special(r: any, want: string): number
	if r.special ~= want then
		return 0
	end
	return Config.ItemValue(Config.Item(want), Config.SpecialBases.lvl)
end

function MatchNumbers.buildMods(upgrades: { [string]: number }?, prodScale: number?, gear: any?)
	gear = gear or {}
	local char = Config.Character(gear.char)
	local bunker = math.floor(perk(gear.base, "Bunker", gear.baseLvl))
	return {
		prodMult = (1 + upgradeBonus(upgrades, "Production"))
			* (prodScale or 1)
			* (1 + perk(gear.base, "Outpost", gear.baseLvl))
			* (1 + (if char and char.passiveProd then char.passiveProd else 0)),
		capMult = 1 + upgradeBonus(upgrades, "Capacity"),
		speedMult = (1 + perk(gear.unit, "Dasher", gear.unitLvl))
			* (1 + (if char and char.passiveSpeed then char.passiveSpeed else 0)),
		defMult = 1 + perk(gear.base, "Citadel", gear.baseLvl), -- attackers needed per defender
		startUnits = Config.StartTroops + upgradeBonus(upgrades, "StartUnits") + bunker,
		bunker = bunker, -- extra troops on every captured base
		bumble = perk(gear.unit, "Bumble", gear.unitLvl), -- chance a troop survives a mid-air clash
		rock = perk(gear.unit, "Rock", gear.unitLvl), -- extra damage vs neutral bases
		ghost = perk(gear.unit, "Ghost", gear.unitLvl), -- share of troops that pass through enemies
		watch = if gear.base == "Watch" then perk(gear.base, "Watch", gear.baseLvl) else nil, -- seconds between cannon shots
	}
end

-- quadratic bezier between two bases; both directions of a route share one curve so streams meet
function MatchNumbers.routeControl(a: any, b: any): (number, number)
	local lo, hi = if a.id < b.id then a else b, if a.id < b.id then b else a
	local dx, dz = hi.x - lo.x, hi.z - lo.z
	local len = math.sqrt(dx * dx + dz * dz)
	if len < 0.01 then
		return a.x, a.z
	end
	local px, pz = -dz / len, dx / len
	local k = len * Config.PathCurve
	return (a.x + b.x) / 2 + px * k, (a.z + b.z) / 2 + pz * k
end
function MatchNumbers.bez(q: any, t: number): (number, number)
	local u = 1 - t
	return u * u * q.sx + 2 * u * t * q.cx + t * t * q.tx, u * u * q.sz + 2 * u * t * q.cz + t * t * q.tz
end
function MatchNumbers.bezLength(q: any): number
	local L, px, pz = 0, q.sx, q.sz
	for i = 1, 8 do
		local x, z = MatchNumbers.bez(q, i / 8)
		L += math.sqrt((x - px) ^ 2 + (z - pz) ^ 2)
		px, pz = x, z
	end
	return L
end

return MatchNumbers
