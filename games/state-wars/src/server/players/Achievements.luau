--!strict
-- Achievements that unlock profile pictures.

local Remotes = require(script.Parent.Parent.Remotes)

local Achievements = {}

-- achievements unlock profile pics (Config.Pics.Ach); stat ones are checked on every profile push
function Achievements.grant(p: Player, prof: any, id: string)
	if prof.Achs[id] then
		return
	end
	prof.Achs[id] = true
	Remotes.Granted:FireClient(p, { kind = "Pic", id = id })
end

return Achievements
