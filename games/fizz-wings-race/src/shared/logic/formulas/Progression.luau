--!strict
-- Fizz levels, rebirths, pets, pads and multipliers.

local Config = require(script.Parent.Parent.Parent.settings)
local FizzPads = require(script.Parent.Parent.Parent.settings.features.FizzPadsConfig)

local Lookup = require(script.Parent.Lookup)

local Progression = {}

-- Level and power
function Progression.XpToNext(level: number): number
	return math.max(1, math.floor(Config.Level.XpBase * level ^ Config.Level.XpExponent))
end

-- Level = Fizz bar progress: floor(LevelCount x Fizz / FizzCap). Starts at 0 again after every
-- rebirth. level limit = LevelCount + LevelsPerRebirth x rebirths (grows with every rebirth)
function Progression.LevelCount(rebirths: number): number
	return FizzPads.LevelCount + FizzPads.LevelsPerRebirth * math.max(0, rebirths or 0)
end

-- FIXED LEVELS. Every level costs LevelGrowth (8%) more Fizz than the one before, the same for
-- everybody
--   Max level = LevelCount(r) = 20 + 10 r; the bar (FizzCap, the rebirth cost) = T(max level) = x g^10
--   (~2.16) per rebirth, and the rebirth multiplier is x MultBase (1.75) per rebirth
--   (Formulas.RebirthMult), so a bar takes ~1.23x the shakes of the one before (gear makes it less).
--   cost of level L (whole Fizz): c x g^(L-1), eased for the first levels (FizzPads.EaseDiscount /
--   EaseDecay)
local function levelCost(L: number): number
	-- GEOMETRIC again: cost(L) = FirstLevelCost x LevelGrowth ^ (L - 1); every x2 bought = ~13 levels at
	-- any level
	local base = FizzPads.FirstLevelCost * FizzPads.LevelGrowth ^ (L - 1)
	local ease = 1 - FizzPads.EaseDiscount * FizzPads.EaseDecay ^ (L - 1)
	return math.max(1, math.floor(base * ease + 0.5))
end

local startCache: { number } = { [0] = 0 } -- T(L): the Fizz where level L starts, built once and reused

function Progression.LevelStart(L: number): number
	L = math.clamp(math.floor(L), 0, 1500)
	local t = startCache[L]
	if t then
		return t
	end
	for i = #startCache + 1, L do
		startCache[i] = startCache[i - 1] + levelCost(i)
	end
	return startCache[L]
end

function Progression.LevelOf(fizz: number, rebirths: number): number
	fizz = math.max(0, fizz or 0)
	local lo, hi = 0, Progression.LevelCount(rebirths)
	while lo < hi do -- the highest level whose start is <= fizz
		local mid = (lo + hi + 1) // 2
		if Progression.LevelStart(mid) <= fizz then
			lo = mid
		else
			hi = mid - 1
		end
	end
	return lo
end

-- POWER LEVEL: the old in-bar level, LevelCount(r) x (Fizz / FizzCap(r)) ^ LevelCurve (min step
-- MinFizzPerLevel). Power = 1 + PowerPerLevel x this. It is 0 after every rebirth and LevelCount(r) on
-- a full bar, as before.
function Progression.BarLevel(fizz: number, rebirths: number): number
	local cap = Progression.FizzCap(rebirths or 0)
	local byCurve =
		math.floor(Progression.LevelCount(rebirths) * math.clamp((fizz or 0) / cap, 0, 1) ^ FizzPads.LevelCurve)
	local byMinStep = math.floor(math.max(0, fizz or 0) / FizzPads.MinFizzPerLevel)
	return math.min(byCurve, byMinStep)
end

-- Level progress: returns level, lo, hi = the Fizz amounts where this level starts and the next one
-- starts, so the HUD bar fills from level to next level.
function Progression.LevelBounds(fizz: number, rebirths: number): (number, number, number)
	local level = Progression.LevelOf(fizz, rebirths)
	local n = Progression.LevelCount(rebirths)
	local lo = Progression.LevelStart(level)
	local hi = if level >= n then Progression.FizzCap(rebirths or 0) else Progression.LevelStart(level + 1)
	return level, lo, hi
end

-- Power = 1 + PowerPerLevel x level (level 0 = x1)
function Progression.Power(level: number): number
	return 1 + Config.Level.PowerPerLevel * math.max(0, level)
end

-- the shake power is set by your rebirths only: Power(r) = 1 + PowerPerRebirth x r (Config.Level)
function Progression.RebirthPower(rebirths: number?): number
	return 1 + Config.Level.PowerPerRebirth * math.max(0, rebirths or 0)
end

-- Adds XP and returns newLevel, newXp, levelsGained.
function Progression.AddXp(level: number, xp: number, amount: number): (number, number, number)
	xp += amount
	local gained = 0
	local need = Progression.XpToNext(level)
	while xp >= need do
		xp -= need
		level += 1
		gained += 1
		need = Progression.XpToNext(level)
	end
	return level, xp, gained
end

-- Rebirth (costs Fizz)
-- x MultBase per rebirth (1.75^r: x1.75, x3.06, x5.36... like the late +1 Speed rebirths that
-- multiply), matched to the level curve (the bar grows x2.16 per rebirth). Replaces 1 + 0.5 r with the
-- r25 catch-up (that is why the old catch-up existed).
function Progression.RebirthMult(rebirths: number): number
	local r = math.max(0, rebirths or 0)
	return 1 + Config.Rebirth.MultPerRebirth * r -- x1, x1.5, x2, x2.5...
end

-- Fizz cap: only rebirths raise it. A rebirth costs exactly one full bar.
-- The multiplier per rebirth is 0.5 now, so the cap (and every Fizz price) is scaled by FizzScale to
-- keep the same pace (see Config.Rebirth).
function Progression.FizzCapBase(rebirths: number): number
	return Config.Rebirth.CapBase * Config.Rebirth.CapGrowth ^ math.max(0, rebirths)
end

-- the real bar over the bar the lane / zones / flight were designed for (CapBase x CapGrowth ^ r):
-- NormFizz = Fizz / FizzScale puts a full bar at the same launch distance as always, whatever the
-- level curve does.
function Progression.FizzScale(rebirths: number): number
	local r = math.max(0, rebirths or 0)
	return Progression.FizzCap(r) / Progression.FizzCapBase(r)
end

-- the bar = the Fizz of your max level: FizzCap(r) = T(LevelCount(r)) (Formulas.LevelStart).
function Progression.FizzCap(rebirths: number): number
	return Progression.LevelStart(Progression.LevelCount(math.max(0, math.floor(rebirths or 0))))
end

function Progression.NormFizz(fizz: number, rebirths: number): number
	return fizz / Progression.FizzScale(rebirths)
end

function Progression.RebirthCost(rebirths: number): number
	return Progression.FizzCap(rebirths)
end

-- Bottle size (Config.BottleSize): the bottle grows with the Fizz bar in `levels` visible steps; a full bar = the last level (MAX)
function Progression.BottleLevel(fizz: number, cap: number, levels: number): number
	if cap <= 0 or levels <= 0 then
		return 0
	end
	if fizz >= cap then
		return levels
	end
	return math.clamp(math.floor(levels * math.max(0, fizz) / cap), 0, levels - 1)
end

-- scale(level) = 1 + (maxScale - 1) x (level / levels) ^ Config.BottleSize.Curve
function Progression.BottleScale(level: number, levels: number, maxScale: number): number
	if levels <= 0 then
		return 1
	end
	return 1 + (maxScale - 1) * math.clamp(level / levels, 0, 1) ^ Config.BottleSize.Curve
end

-- Fizz after adding `amount` under the cap. A balance already above the cap (old saves, admin /fizz) is never lowered.
function Progression.ClampFizz(fizz: number, amount: number, rebirths: number): number
	local cap = Progression.FizzCap(rebirths)
	if fizz >= cap then
		return fizz
	end
	return math.min(fizz + math.max(0, amount), cap)
end

-- How many more rebirths until the cap reaches `fizzNeeded` (0 = the current cap already does).
function Progression.RebirthsToReach(fizzNeeded: number, rebirths: number): number
	local n = 0
	while Progression.FizzCap(rebirths + n) < fizzNeeded and n < 1000 do
		n += 1
	end
	return n
end

-- Same, for a threshold in the normalised scale (lane zone thresholds, Formulas.NormFizz).
function Progression.RebirthsToReachBase(needed: number, rebirths: number): number
	local n = 0
	while Progression.FizzCap(rebirths + n) / Progression.FizzScale(rebirths + n) < needed and n < 1000 do -- the real cap, normalised
		n += 1
	end
	return n
end

function Progression.RebirthProgress(fizz: number, rebirths: number): number
	return math.clamp(fizz / Progression.RebirthCost(rebirths), 0, 1)
end

-- Level a rebirth needs on top of a full bar (Config.Rebirth.LevelBase / LevelPerRebirth).
function Progression.RebirthLevel(rebirths: number): number
	return math.floor(Config.Rebirth.LevelBase + Config.Rebirth.LevelPerRebirth * math.max(0, rebirths))
end

-- Full bar AND enough level. The level gate is off by default (RebirthLevel = 1), so level = nil (counts as 1) passes.
function Progression.CanRebirth(fizz: number, rebirths: number, level: number?): boolean
	return fizz >= Progression.RebirthCost(rebirths) -- a full bar is enough; the old level gate is gone (level IS the bar now)
end

-- Pets
-- petIds: list of pet ids (e.g. {"FizzyCat", "LimeFox"})
function Progression.PetBonusSum(petIds: { string }): number
	local sum = 0
	for _, id in ipairs(petIds) do
		local pet = Config.Pets[id]
		if pet then
			sum += pet.Bonus
		end
	end
	return sum
end

function Progression.PetMult(petBonusSum: number): number
	return 1 + (petBonusSum or 0)
end

-- Rolls an egg with a Random object. Returns the pet id.
function Progression.RollEgg(eggId: string, rng: Random): string?
	local egg = Lookup.GetEgg(eggId)
	if not egg then
		return nil
	end
	local total = 0
	for _, entry in ipairs(egg.Odds) do
		total += entry.Chance
	end
	local roll = rng:NextNumber(0, total)
	local acc = 0
	for _, entry in ipairs(egg.Odds) do
		acc += entry.Chance
		if roll <= acc then
			return entry.Pet
		end
	end
	return egg.Odds[#egg.Odds].Pet
end

-- items: list of { uid = string, id = string, locked = boolean? }
-- Returns the uids of the best pets for the given slot count, best first.
function Progression.BestPetUids(items: { any }, slots: number): { string }
	local sorted = table.clone(items)
	table.sort(sorted, function(a, b)
		local ba = Config.Pets[a.id] and Config.Pets[a.id].Bonus or 0
		local bb = Config.Pets[b.id] and Config.Pets[b.id].Bonus or 0
		if ba == bb then
			return a.uid < b.uid
		end
		return ba > bb
	end)
	local result = {}
	for i = 1, math.min(slots, #sorted) do
		result[i] = sorted[i].uid
	end
	return result
end

-- Fizz
-- Everything except bottle, Power and the Shake Zone (shown as "Multiplier" on the HUD).
function Progression.Multiplier(ctx): number
	local mult = Progression.RebirthMult(ctx.rebirths or 0)
	mult *= Progression.PetMult(ctx.petBonusSum or 0)
	mult *= Lookup.PassFizzMult(ctx.passes)
	if ctx.fizzBoost then
		mult *= 2
	end
	if ctx.inGroup then
		mult *= Config.Group.FizzMult
	end
	return mult
end

-- Fizz pads: the pad sets the base Fizz per shake, bottles multiply it x1.5 per tier (FizzPadsConfig).
function Progression.GetPad(padIndex: number?)
	return FizzPads.Pads[math.clamp(math.floor(padIndex or 1), 1, #FizzPads.Pads)]
end

-- Lifetime Wins the player has earned (never spent) decide which pads are open.
function Progression.PadUnlocked(totalWinsEarned: number, padIndex: number, bought: any?): boolean
	local pad = FizzPads.Pads[padIndex]
	if pad ~= nil and type(bought) == "table" and bought["P" .. tostring(padIndex)] == true then
		return true -- bought with Robux
	end
	return pad ~= nil and totalWinsEarned >= pad.Wins
end

-- Highest unlocked pad for a lifetime-Wins total.
function Progression.BestPad(totalWinsEarned: number): number
	local best = 1
	for i, pad in ipairs(FizzPads.Pads) do
		if totalWinsEarned >= pad.Wins then
			best = i
		end
	end
	return best
end

-- tier of a bottle for the multiplier: its index, or FizzPadsConfig.EventBottleTier for event bottles
function Progression.BottleTier(bottleIndex: number?): number
	local bottle = Lookup.GetBottle(bottleIndex or 1)
	return FizzPads.EventBottleTier[bottle.Id] or FizzPads.BottleTierById[bottle.Id] or (bottleIndex or 1)
end

-- BottleMult ^ (tier - 1): x1, x1.5, x2.25, x3.375 ...
function Progression.BottleFizzMult(bottleIndex: number?): number
	-- one value per tier
	local ladder = FizzPads.BottleMults
	if ladder then
		return ladder[math.clamp(Progression.BottleTier(bottleIndex), 1, #ladder)]
	end
	return FizzPads.BottleMult ^ (Progression.BottleTier(bottleIndex) - 1)
end

function Progression.WingsTier(wingsIndex: number?): number
	local wing = Config.Flight.Wings[wingsIndex or 1] or Config.Flight.Wings[1]
	local index = wingsIndex or 1
	return FizzPads.EventWingsTier[wing.Id] or FizzPads.WingsTierById[wing.Id] or math.min(index, #Config.Flight.Wings)
end

-- WingsMult ^ (tier - 1) on every Wins payout.
function Progression.WingsWinsMult(wingsIndex: number?): number
	-- WingsWinsStep per tier, linear
	return 1 + (FizzPads.WingsWinsStep or 0.5) * (Progression.WingsTier(wingsIndex) - 1)
end

function Progression.FizzPerShake(ctx): number
	local pad = Progression.GetPad(ctx.padIndex)
	local value = pad.Step
		* Progression.BottleFizzMult(ctx.bottleIndex)
		* Progression.RebirthPower(ctx.rebirths)
		* Progression.Multiplier(ctx) -- power from rebirths only
	if ctx.inShakeZone then
		value *= Config.Shake.ShakeZoneFizzMult
	end
	return value
end

function Progression.XpPerShake(ctx): number
	if ctx.inShakeZone then
		return Config.Shake.ShakeZoneXpPerShake
	end
	return Config.Shake.XpPerShake
end

-- Fizz per shake ignoring the Shake Zone (used for packs, offline, rewards).
function Progression.BaseFizzPerShake(ctx): number
	local copy = table.clone(ctx)
	copy.inShakeZone = false
	return Progression.FizzPerShake(copy)
end

return Progression
