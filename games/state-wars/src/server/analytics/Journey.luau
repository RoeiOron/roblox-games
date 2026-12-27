--!strict
-- Where each player is and how the session goes, for analytics.

local Track = require(script.Parent.Track)

local Remotes = require(script.Parent.Parent.Remotes)

local Journey: any = { where = {}, joined = {}, battles = {}, lastEnd = {}, lastResult = {}, flags = {} }
Journey.OK = {
	Home = true,
	Shop = true,
	Squad = true,
	Upgrades = true,
	Stats = true,
	Battle = true,
	ModeMenu = true,
	Queue = true,
	PackReveal = true,
	Result = true,
	Wheel = true,
	Daily = true,
	Tutorial = true,
}
Journey.mid = function(p: Player, m: any): string
	return tostring(m.id) .. "_" .. tostring(p.UserId)
end
Journey.owned = function(m: any, s: number): number
	local n = 0
	for _, r in m.regions do
		if r.owner == s then
			n += 1
		end
	end
	return n
end
Journey.modeName = function(m: any): string
	return if m.tut then "Tutorial" else m.mode
end
-- where the player was when they left: in a battle (and how it was going) or the lobby screen the client reported
Journey.leaveSpot = function(p: Player, m: any?): (string, string?)
	if m and not m.ended and m.humans[p] then
		local share = Journey.owned(m, m.humans[p]) / math.max(#m.regions, 1)
		return "Battle_" .. Journey.modeName(m),
			if share < 0.25 then "losing" elseif share < 0.6 then "even" else "winning"
	end
	local w = Journey.where[p] or "Home"
	if w == "Result" then
		w = if Journey.lastResult[p] == "Won" then "Result_Won" else "Result_Lost"
	end
	return w, nil
end
-- battle funnel steps 2 and 3, checked every tick
Journey.progress = function(m: any)
	for p, s in m.humans do
		local f = Journey.flags[p]
		if f and f.mid == Journey.mid(p, m) and not f.half then
			local own = Journey.owned(m, s)
			if not f.cap and own >= 2 then
				f.cap = true
				Track.step(p, "Battle", f.mid, 2, "First Capture")
			end
			if own * 2 >= #m.regions then
				f.half = true
				Track.step(p, "Battle", f.mid, 3, "Half the Map")
			end
		end
	end
end

Remotes.Where.OnServerEvent:Connect(function(p: Player, s: any) -- the lobby screen the player is on (for "LeftGame")
	if typeof(s) == "string" and Journey.OK[s] then
		Journey.where[p] = s
	end
end)

return Journey
