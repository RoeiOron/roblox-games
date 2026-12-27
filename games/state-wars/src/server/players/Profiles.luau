--!strict
-- Sends a player their own saved profile.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.PlayerData)

local Remotes = require(script.Parent.Parent.Remotes)
local Achievements = require(script.Parent.Achievements)

local Profiles = {}

function Profiles.push(p: Player)
	local prof = DataService.get(p)
	if prof then
		for _, a in Config.Pics.Ach do
			if not prof.Achs[a.id] and Config.AchDone(prof, a) then
				Achievements.grant(p, prof, a.id)
			end
		end
		Remotes.Profile:FireClient(p, prof)
	end
end

-- client asks for its profile once its listeners are connected (avoids the join race)
Remotes.Profile.OnServerEvent:Connect(function(p: Player)
	Profiles.push(p)
end)

return Profiles
