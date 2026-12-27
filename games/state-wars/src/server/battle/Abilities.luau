--!strict
-- Using a general's ability, and how abilities change speed.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Abilities = {}

function Abilities:useAbility(s: number): boolean
	local slot = self.slots[s]
	if not slot or not slot.alive or not slot.char or self.t < slot.readyAt then
		return false
	end
	local c = slot.char
	local pw = Config.HeroPower(c, slot.heroLvl)
	slot.readyAt = self.t + c.cooldown
	local function enemyBases(): { any }
		local out = {}
		for _, r in self.regions do
			if r.owner ~= 0 and r.team ~= slot.team then
				out[#out + 1] = r
			end
		end
		return out
	end
	local function distToMine(r: any): number
		local best = math.huge
		for _, o in self.regions do
			if o.owner == s then
				best = math.min(best, (o.x - r.x) ^ 2 + (o.z - r.z) ^ 2)
			end
		end
		return best
	end
	if c.id == "Boom" then -- air strike: the strongest of the 3 enemy bases closest to you
		local list = enemyBases()
		table.sort(list, function(x, y)
			return distToMine(x) < distToMine(y)
		end)
		local best = nil
		for i = 1, math.min(3, #list) do
			if not best or list[i].troops > best.troops then
				best = list[i]
			end
		end
		if best then
			local killed = math.floor(best.troops * pw)
			best.troops -= killed
			table.insert(self.hits, { best.id, -math.max(killed, 1) })
		end
	elseif c.id == "Zippy" then
		slot.rushUntil = self.t + c.duration
	elseif c.id == "Mama" then -- bear hug: every own base takes less damage
		slot.hugUntil = self.t + c.duration
		slot.hugPct = pw
	elseif c.id == "Gear" then
		slot.overdriveUntil = self.t + c.duration
	elseif c.id == "Frost" then
		self.slowBy[slot.team] = { self.t + c.duration, pw }
		self.chillBy[slot.team] = { self.t + c.duration, pw * 0.5 }
	elseif c.id == "Hex" then -- the strongest enemy base stops producing and bleeds troops
		local best = nil
		for _, r in enemyBases() do
			if not best or r.troops > best.troops then
				best = r
			end
		end
		if best then
			best.hexUntil = self.t + c.duration
			best.hexRate = pw
			table.insert(self.hits, { best.id, -1 })
		end
	elseif c.id == "Rex" then
		slot.stampedeUntil = self.t + pw
	elseif c.id == "Nova" then -- orbital drop: take the nearest grey base that is small enough
		local best, bd = nil, math.huge
		for _, r in self.regions do
			if r.owner == 0 and r.troops <= pw then
				local d = distToMine(r)
				if d < bd then
					best, bd = r, d
				end
			end
		end
		if not best then
			slot.readyAt = self.t + 2
			return false
		end -- nothing to take: almost no cooldown
		best.owner = s
		best.team = slot.team
		best.troops = 5 + slot.mods.bunker
		table.insert(self.hits, { best.id, 0 })
	end
	table.insert(self.casts, s)
	return true
end

-- strongest active effect cast by another team
function Abilities:_enemyEffect(list: any, team: number): number
	local best = 0
	for t, e in list do
		if t ~= team and e[1] > self.t then
			best = math.max(best, e[2])
		end
	end
	return best
end

function Abilities:_speed(q: any): number
	local sl = self.slots[q.owner]
	local mult = sl.mods.speedMult
	if sl.rushUntil > self.t and sl.char then
		mult *= 1 + Config.HeroPower(sl.char, sl.heroLvl)
	end
	mult *= 1 - self:_enemyEffect(self.slowBy, q.team)
	-- Watchtower: the grey zone around an enemy tower slows the squad while its head is inside
	local W = Config.Item("Watch") :: any
	local hx, hz = q.x or q.sx, q.z or q.sz
	for _, r in self.regions do
		if
			r.owner ~= 0
			and r.team ~= q.team
			and (self.slots[r.owner].mods.watch or r.special == "Watch")
			and (hx - r.x) ^ 2 + (hz - r.z) ^ 2 < W.range * W.range
		then
			mult *= 1 - W.slow
			break
		end
	end
	return Config.SquadSpeed * mult
end

return Abilities
