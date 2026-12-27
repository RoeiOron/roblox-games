--!strict
-- Simple greedy bot: attack the cheapest reachable state, pool up to 3 bases, dump capped bases to the front.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local BotAI = {}

local function dist(a: any, b: any): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

function BotAI.think(m: any, s: number)
	local slot = m.slots[s]
	local rng: Random = m.rng

	-- power-up when ready
	if m.t >= slot.readyAt and rng:NextNumber() < Config.BotAbilityChance then
		m:useAbility(s)
	end

	if rng:NextNumber() > (m.spec.botAggro or 1) then
		return
	end

	local mine = {}
	for _, r in m.regions do
		if r.owner == s then
			mine[#mine + 1] = r
		end
	end
	if #mine == 0 then
		return
	end

	local pending = {}
	for _, q in m.squads do
		if q.team == slot.team then
			pending[q.target] = (pending[q.target] or 0) + q.n
		end
	end

	local bestSrc, bestT, bestScore = nil, nil, math.huge
	for _, t in m.regions do
		if t.team ~= slot.team then
			local def = if t.owner ~= 0 then m.slots[t.owner].mods.defMult else 1
			local need = t.troops * def + 1 - (pending[t.id] or 0)
			if need > 0 then
				table.sort(mine, function(a, b)
					return dist(a, t) < dist(b, t)
				end)
				local srcs, sum, far = {}, 0, 0
				local function growth(): number
					if t.owner == 0 then
						return 0
					end
					return far / Config.SquadSpeed * Config.ProduceRate * def
				end
				for _, r in mine do
					if r.troops >= Config.BotMinSend then
						srcs[#srcs + 1] = r.id
						sum += math.floor(r.troops)
						far = math.max(far, dist(r, t))
						if sum > (need + growth()) * Config.BotSafety or #srcs >= Config.BotMaxSources then
							break
						end
					end
				end
				if #srcs > 0 and sum > (need + growth()) * Config.BotSafety then
					local score = need + far * 0.35 + rng:NextNumber(0, 8)
					if t.owner == 0 then
						score -= 5
					end
					if score < bestScore then
						bestScore, bestSrc, bestT = score, srcs, t.id
					end
				end
			end
		end
	end
	if bestSrc and bestT then
		m:send(s, bestSrc, bestT)
		return
	end

	-- nothing worth attacking: move a full base toward the front line
	for _, r in mine do
		if r.troops >= m:cap(r) * 0.9 then
			local front, bd = nil, math.huge
			for _, f in mine do
				if f ~= r then
					for _, t in m.regions do
						if t.team ~= slot.team then
							local d = dist(f, t)
							if d < bd then
								bd, front = d, f
							end
						end
					end
				end
			end
			if front then
				m:send(s, { r.id }, front.id)
			end
			return
		end
	end
end

return BotAI
