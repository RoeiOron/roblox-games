--!strict
-- How strong each campaign level is, and the help after losing.

local Campaign = require(script.Parent.Parent.Campaign)

local Difficulty = {}

-- Difficulty curve measured: neutral garrison 10 (L1-9), 15 (L10-19), 20 (L20-29), 25 (L30-39), 30
-- (L40-49), then +10 per 10 levels (80 at L90-100)
function Difficulty.NeutralFor(n: number): number
	local tier = n // 10
	if tier <= 4 then
		return 10 + 5 * tier
	end
	return 30 + 10 * (tier - 4)
end
-- enemy capital at level start (observed a few seconds in: 17 @L1, 45 @L10, 66 @L20, 74 @L30, 95 @L40,
-- 120 @L50-70, 131 @L80, 158 @L100)
local ENEMY_CURVE = {
	{ 1, 8 },
	{ 5, 13 },
	{ 10, 20 },
	{ 20, 35 },
	{ 30, 55 },
	{ 40, 82 },
	{ 50, 112 },
	{ 70, 115 },
	{ 80, 125 },
	{ 90, 140 },
	{ 100, 152 },
}
function Difficulty.EnemyStartFor(n: number): number
	for i = 2, #ENEMY_CURVE do
		local a, b = ENEMY_CURVE[i - 1], ENEMY_CURVE[i]
		if n <= b[1] then
			return math.floor(a[2] + (b[2] - a[2]) * (n - a[1]) / (b[1] - a[1]) + 0.5)
		end
	end
	return 152 + math.floor((n - 100) * 0.6)
end

-- Enemies by level, not by map: 1 in L1-6, 2 in L7-20, 3 from L21, +1 from the third lap; never more
-- than states - 3, so at least 2 neutral states are left to take.
function Difficulty.EnemiesFor(n: number): number
	local chunk, lap = Campaign.chunkForLevel(n)
	local e = if n <= 6 then 1 elseif n <= 20 then 2 else 3
	if lap > 2 then
		e += 1
	end
	return math.clamp(e, 1, math.max(1, (chunk.states or 5) - 3))
end

-- Campaign level n (1-based): one chunk of the world per level; laps around the world get harder.
-- Difficulty numbers use the region's level on the old 26-per-lap route (Campaign.effectiveLevel), so splitting
-- regions into 32 levels did not make any region harder. Total enemy troops at the start move smoothly:
--   total(n) = clamp(enemies * EnemyStartFor(level), 0.75 * total(n-1), 1.4 * total(n-1)), each enemy gets total / enemies
-- (a level that adds an enemy gives each one less; a small map with fewer enemies makes each one stronger).
local enemyTotal: { number } = {}
function Difficulty.EnemyTotalFor(n: number): number
	if enemyTotal[n] then
		return enemyTotal[n]
	end
	local start = #enemyTotal + 1
	for k = start, n do
		local raw = Difficulty.EnemiesFor(k) * Difficulty.EnemyStartFor(math.floor(Campaign.effectiveLevel(k) + 0.5))
		enemyTotal[k] = if k == 1 then raw else math.clamp(raw, enemyTotal[k - 1] * 0.75, enemyTotal[k - 1] * 1.4)
	end
	return enemyTotal[n]
end
function Difficulty.Level(n: number)
	local chunk = Campaign.chunkForLevel(n)
	local e = Campaign.effectiveLevel(n)
	local enemies = Difficulty.EnemiesFor(n)
	local botStart = math.max(5, math.floor(Difficulty.EnemyTotalFor(n) / enemies + 0.5))
	return {
		level = n,
		mapId = chunk.id,
		chunkName = chunk.name,
		slots = enemies + 1, -- you + bots
		teams = false,
		neutral = Difficulty.NeutralFor(math.floor(e)), -- every neutral state starts with this many
		botStart = botStart,
		botThink = math.max(0.9, 4.5 - e * 0.075), -- seconds between bot decisions
		botAggro = math.min(1, 0.3 + e * 0.02), -- chance a bot acts each think
		botProd = math.min(1.15, 0.6 + e * 0.01), -- bot production multiplier
		seed = n * 7919,
	}
end

-- comeback help: each loss in a row on the same level makes the next try easier (enemy start, speed, production)
Difficulty.ComebackEase = 0.15
Difficulty.ComebackMax = 3
-- guaranteed card gifts when you reach these levels
Difficulty.LevelGifts = { [8] = "Watch", [12] = "Dasher", [16] = "Bumble", [20] = "Bunker" }

return Difficulty
