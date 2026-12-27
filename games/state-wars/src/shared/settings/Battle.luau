--!strict
-- How troops grow, march, fight and take bases. Server and client share these so both see the same
-- battle.

local Battle = {}

Battle.ProduceRate = 1 -- units/sec per owned base before upgrades
Battle.CapBase = 40 -- cap = (CapBase + CapPerRootArea * sqrt(area)) * capMult
Battle.CapPerRootArea = 2.2
Battle.OverCapDecay = 1 -- units/sec lost while above cap
Battle.StartTroops = 10 -- your first base
Battle.SquadSpeed = 7 -- studs/sec
Battle.SquadCollideDist = 2.2 -- opposing streams closer than this fight
-- units march as a stream of rows ("waves"); server and client use the same layout
Battle.RowSpacing = 1.5 -- studs between rows along the path
Battle.RowLateral = 1.2 -- studs between units inside a row
function Battle.RowWidth(n: number): number
	if n <= 3 then
		return math.max(1, n)
	end
	return math.clamp(math.ceil(math.sqrt(n * 0.7)), 5, 9)
end
Battle.UnitHitDist = 0.9 -- two enemy units closer than this (studs) wipe each other out, wherever they are heading
Battle.UnitTaper = 2.5 -- studs over which units fan out of a base and squeeze back into the target
-- Per-unit layout of an army of n, shared by server and client so both see the same dots:
--   lon[i] = distance behind the head, lat[i] = sideways offset, order = unit indices sorted by lon.
-- Inside each row the middle unit leads and the wings trail (a soft chevron), so every unit reaches
-- the target on its own and the base count drops one at a time.
local layoutCache: { [number]: any } = {}
function Battle.UnitLayout(n: number): any
	local hit = layoutCache[n]
	if hit then
		return hit
	end
	local w = Battle.RowWidth(n)
	local lon, lat = table.create(n), table.create(n)
	for i = 1, n do
		local r = (i - 1) // w
		local c = (i - 1) % w
		local inRow = math.min(w, n - r * w)
		local mid = (inRow - 1) / 2
		local a = math.abs(c - mid)
		local rank = 0
		for c2 = 0, inRow - 1 do
			local a2 = math.abs(c2 - mid)
			if a2 < a or (a2 == a and c2 < c) then
				rank += 1
			end
		end
		lon[i] = (r + rank / inRow) * Battle.RowSpacing
		lat[i] = (c - mid) * Battle.RowLateral
	end
	local order = table.create(n)
	for i = 1, n do
		order[i] = i
	end
	table.sort(order, function(x, y)
		return lon[x] < lon[y]
	end)
	local L = { lon = lon, lat = lat, order = order, n = n }
	layoutCache[n] = L
	return L
end
-- sideways spread of a unit that is s studs along a path of length len (0 at both bases)
function Battle.UnitSpread(s: number, len: number): number
	local k = math.min(s, len - s) / Battle.UnitTaper
	if k >= 1 then
		return 1
	end
	if k <= 0 then
		return 0
	end
	return k * k * (3 - 2 * k)
end
-- killed-unit flags packed 6 per character (chars 48..111), so snapshots stay small
function Battle.PackFlags(flags: { boolean }, n: number): string
	local out = table.create((n + 5) // 6)
	for b = 0, (n - 1) // 6 do
		local v = 0
		for j = 0, 5 do
			if flags[b * 6 + j + 1] then
				v += 2 ^ j
			end
		end
		out[#out + 1] = string.char(48 + v)
	end
	return table.concat(out)
end
function Battle.FlagAt(packed: string, i: number): boolean
	local ch = string.byte(packed, (i - 1) // 6 + 1)
	if not ch then
		return false
	end
	return (ch - 48) // 2 ^ ((i - 1) % 6) % 2 == 1
end
Battle.PathCurve = 0 -- straight lines
Battle.SendRateLimit = 0.08 -- min seconds between Send requests per player
Battle.SuddenDeath = 45 -- FFA: seconds left once only 2 players remain; most bases (then troops) wins
Battle.FillWait = 30 -- s to wait for humans before filling seats with bots
Battle.FullCountdown = 5 -- once the queue is full, start within this many seconds

-- FFA: 4 players, TVT 3v3. Own upright maps: FFA 8-10 states, 3v3 10-12, fixed fair starts in each
-- map.
Battle.Modes = {
	FFA = {
		slots = 4,
		teams = false,
		maps = { "ffa_europe", "ffa_horn", "ffa_africa", "ffa_mideast", "ffa_usa", "ffa_samerica" },
		botThink = 1.6,
		botAggro = 0.85,
		botProd = 1,
		neutral = 10,
		timeLimit = 480,
	},
	TVT = {
		slots = 6,
		teams = true,
		maps = { "tvt_europe", "tvt_usa", "tvt_africa", "tvt_eastusa" },
		botThink = 1.8,
		botAggro = 0.85,
		botProd = 1,
		neutral = 10,
		timeLimit = 480,
	},
}

-- Special bases: some grey bases start as a special building (WATCHTOWER cannon, CITADEL, OUTPOST).
-- The building belongs to the base, not the player: whoever captures it gets its effect there (at item
-- level `lvl`). Not in the tutorial battle or before level `fromLevel`.
Battle.SpecialBases = { share = 0.2, max = 4, types = { "Watch", "Citadel", "Outpost" }, lvl = 5, fromLevel = 2 }

return Battle
