--!strict
-- Troops on the way: moving, fighting other troops, watchtowers and arriving at a base.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local MatchNumbers = require(script.Parent.MatchNumbers)

local Marching = {}

function Marching:_arrive(q: any, n: number)
	local r = self.regions[q.target]
	n *= q.w or 1 -- Rex stampede troops count double
	if r.owner ~= 0 and r.team == q.team then
		r.troops += n -- reinforce own / ally
		return
	end
	local att = self.slots[q.owner]
	local def = 1
	if r.owner ~= 0 then
		local d = self.slots[r.owner]
		def = math.max(d.mods.defMult, 1 + MatchNumbers.special(r, "Citadel")) -- Citadel (the player's, or this base's own building)
		if d.hugUntil > self.t then
			def /= (1 - (d.hugPct or 0))
		end -- Mama Bear
	else
		n *= 1 + att.mods.rock -- Rockhead vs grey bases
	end
	local needed = r.troops * def -- attackers needed to wipe the garrison
	if n > needed then
		r.troops = n - needed + att.mods.bunker -- Bunker: captured bases get extra troops
		r.owner = q.owner
		r.team = q.team
		r.hexUntil = nil
		att.caps = (att.caps or 0) + 1 -- stats
		table.insert(self.hits, { r.id, 0 }) -- 0 = captured
	else
		r.troops -= n / def
		table.insert(self.hits, { r.id, -9000 - q.owner }) -- a troop hit this base (client: attacker's soft hit sound)
	end
end

-- units reach the target one at a time, in layout order (the base count drops 1 by 1)
function Marching:_moveUnits(dt: number)
	local squads = self.squads
	for i = #squads, 1, -1 do
		local q = squads[i]
		q.d += self:_speed(q) * dt
		local lay = q.lay
		while q.ptr <= q.n0 do
			local u = lay.order[q.ptr]
			if q.d - lay.lon[u] < q.L then
				break
			end
			if not q.dead[u] then
				q.dead[u] = true
				q.n -= 1
				self:_arrive(q, 1)
			end
			q.ptr += 1
		end
		if q.n <= 0 then
			table.remove(squads, i)
		else
			q.x, q.z = MatchNumbers.bez(q, math.min(1, q.d / q.L))
		end
	end
end

-- any two enemy units that touch wipe each other out, whatever direction either one is heading
local CELL = 2
function Marching:_unitFights()
	local squads = self.squads
	if #squads < 2 then
		return
	end
	local teams = {}
	for _, q in squads do
		teams[q.team] = true
	end
	if next(teams, next(teams)) == nil then
		return
	end -- only one team in the air
	local HIT = Config.UnitHitDist
	local HIT2 = HIT * HIT
	local grid: { [number]: { any } } = {}
	local units = {}
	for _, q in squads do
		local lay, L, d = q.lay, q.L, q.d
		for k = q.ptr, q.n0 do
			local u = lay.order[k]
			local sAlong = d - lay.lon[u]
			if sAlong <= 0 then
				break
			end -- the rest is still inside the base
			if not q.dead[u] and not (q.ghost > 0 and Config.IsGhost(q.id, u, q.ghost)) then -- Ghostie troops can't be hit
				local t = sAlong / L
				local x, z = MatchNumbers.bez(q, t)
				local x2, z2 = MatchNumbers.bez(q, math.min(1, t + 0.01))
				local dx, dz = x2 - x, z2 - z
				local dl = math.max(math.sqrt(dx * dx + dz * dz), 1e-4)
				local off = lay.lat[u] * Config.UnitSpread(sAlong, L)
				x, z = x - dz / dl * off, z + dx / dl * off
				local cx, cz = math.floor(x / CELL), math.floor(z / CELL)
				local rec = { q, u, x, z, cx, cz }
				units[#units + 1] = rec
				local key = cx * 65536 + cz
				local cell = grid[key]
				if cell then
					cell[#cell + 1] = rec
				else
					grid[key] = { rec }
				end
			end
		end
	end
	for _, a in units do
		local qa = a[1]
		if not qa.dead[a[2]] then
			for gx = a[5] - 1, a[5] + 1 do
				for gz = a[6] - 1, a[6] + 1 do
					local cell = grid[gx * 65536 + gz]
					if cell then
						for _, b in cell do
							local qb = b[1]
							if qb.team ~= qa.team and not qb.dead[b[2]] then
								local dx, dz = a[3] - b[3], a[4] - b[4]
								if dx * dx + dz * dz <= HIT2 then
									-- Bumblebot: a troop may survive the clash (never both)
									local saveA = qa.bumble > 0 and self.rng:NextNumber() < qa.bumble
									local saveB = not saveA and qb.bumble > 0 and self.rng:NextNumber() < qb.bumble
									if not saveB then
										qb.dead[b[2]] = true
										qb.killed[b[2]] = true
										qb.n -= 1
									end
									if not saveA then
										qa.dead[a[2]] = true
										qa.killed[a[2]] = true
										qa.n -= 1
										break
									end
								end
							end
						end
					end
					if qa.dead[a[2]] then
						break
					end
				end
				if qa.dead[a[2]] then
					break
				end
			end
		end
	end
	for i = #squads, 1, -1 do
		if squads[i].n <= 0 then
			table.remove(squads, i)
		end
	end
end

-- world position of unit u of squad q (nil while still inside the base or already arrived)
function Marching:_unitPos(q: any, u: number): (number?, number?)
	local sAlong = q.d - q.lay.lon[u]
	if sAlong <= 0 or sAlong >= q.L then
		return nil, nil
	end
	local t = sAlong / q.L
	local x, z = MatchNumbers.bez(q, t)
	local x2, z2 = MatchNumbers.bez(q, math.min(1, t + 0.01))
	local dx, dz = x2 - x, z2 - z
	local dl = math.max(math.sqrt(dx * dx + dz * dz), 1e-4)
	local off = q.lay.lat[u] * Config.UnitSpread(sAlong, q.L)
	return x - dz / dl * off, z + dx / dl * off
end

-- Watchtower bases shoot down the nearest enemy troop in range every few seconds
function Marching:_watchtowers(dt: number)
	if #self.squads == 0 then
		return
	end
	for _, r in self.regions do
		if r.owner ~= 0 then
			local every = self.slots[r.owner].mods.watch
			if r.special == "Watch" then
				local own = MatchNumbers.special(r, "Watch")
				every = if every then math.min(every, own) else own
			end
			if every then
				r.watchCd = (r.watchCd or 0) - dt
				if r.watchCd <= 0 then
					local R2 = (Config.Item("Watch") :: any).range ^ 2
					local bestQ, bestU, bd, bx, bz = nil, nil, R2, 0, 0
					for _, q in self.squads do
						if q.team ~= r.team then -- attackers coming at this base count too
							for k = q.ptr, q.n0 do
								local u = q.lay.order[k]
								if not q.dead[u] then
									local x, z = self:_unitPos(q, u)
									if not x then
										break
									end
									local d = (x - r.x) ^ 2 + (z - r.z) ^ 2
									if d < bd then
										bestQ, bestU, bd, bx, bz = q, u, d, x, z
									end
								end
							end
						end
					end
					if bestQ and bestU then
						bestQ.dead[bestU] = true
						bestQ.killed[bestU] = true
						bestQ.n -= 1
						r.watchCd = every
						table.insert(self.shots, { r.id, bx, bz })
					else
						r.watchCd = 0.2 -- look again soon
					end
				end
			end
		end
	end
	for i = #self.squads, 1, -1 do
		if self.squads[i].n <= 0 then
			table.remove(self.squads, i)
		end
	end
end

return Marching
