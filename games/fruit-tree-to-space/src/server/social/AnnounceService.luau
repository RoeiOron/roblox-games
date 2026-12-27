--!strict
--[[
	AnnounceService — SERVER-WIDE shout-outs. Everyone sees a banner + a system chat line
	(Announce on the client). If the announcement is about YOU, your screen also gets
	confetti.

	The remote only goes server -> client: clients can't announce anything.
]]

local AnnounceService = {}

local remote: RemoteEvent? = nil

function AnnounceService.Start(remotes: Folder)
	local r = Instance.new("RemoteEvent")
	r.Name = "Announce"
	r.Parent = remotes
	remote = r
end

-- text, banner color, and (optional) the player it's about -> their confetti
function AnnounceService.All(text: string, color: Color3?, about: Player?)
	if remote then
		remote:FireAllClients(text, color or Color3.fromRGB(255, 230, 120), about and about.UserId or 0)
	end
end

return AnnounceService
