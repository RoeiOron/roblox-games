--!strict
-- Players waiting for a multiplayer battle.

local Queues = {}

Queues.queues = { FFA = { players = {}, startAt = nil :: number? }, TVT = { players = {}, startAt = nil :: number? } }

function Queues.leave(p: Player)
	for _, q in Queues.queues do
		local i = table.find(q.players, p)
		if i then
			table.remove(q.players, i)
		end
	end
end

return Queues
