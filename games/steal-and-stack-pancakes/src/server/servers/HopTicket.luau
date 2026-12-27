--!strict
-- The note a player carries when we move them, so nobody is moved twice and their save has time to land.

local HopTicket = {}

function HopTicket.data(): { hopped: boolean }
	return { hopped = true }
end

function HopTicket.arrivedByHop(player: Player): boolean
	local ok, join = pcall(function()
		return player:GetJoinData()
	end)
	local ticket = ok and type(join) == "table" and join.TeleportData
	return type(ticket) == "table" and ticket.hopped == true
end

return HopTicket
