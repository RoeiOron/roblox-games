--!strict
-- Choosing and buying profile pictures.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.PlayerData)

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Profiles)
local Teams = require(script.Parent.Parent.matchmaking.Teams)

local ProfilePictures = {}

Remotes.SetPic.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" or not Config.PicOwned(prof, id) then
		return
	end
	prof.Pic = id
	Profiles.push(p)
	if Teams.parties[p] then
		Teams.pushParty(Teams.parties[p])
	end
end)
Remotes.BuyPic.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" then
		return
	end
	local info, kind = Config.PicInfo(id)
	if kind ~= "Animal" or not info.gems or prof.Pics[id] or prof.Gems < info.gems then
		return
	end
	prof.Gems -= info.gems
	prof.Pics[id] = true
	prof.Pic = id
	Remotes.Granted:FireClient(p, { kind = "PicBought", id = id })
	Profiles.push(p)
	if Teams.parties[p] then
		Teams.pushParty(Teams.parties[p])
	end
end)

return ProfilePictures
