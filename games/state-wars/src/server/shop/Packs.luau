--!strict
-- Opening card packs from the shop.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Parent.players.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)

local Packs = {}

-- shop: squad packs (free blue one on a timer, others for gems)
Remotes.OpenPack.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	local pack = Config.Pack(id)
	if not prof or not pack or prof.Level < Config.Unlocks.Shop then
		return
	end
	if not pack.freeEvery and p:GetAttribute("NoPaidRandom") ~= false then
		return
	end -- paid packs blocked where restricted
	if pack.freeEvery then
		if os.time() < prof.FreePackAt then
			return
		end
		prof.FreePackAt = os.time() + pack.freeEvery
	else
		if prof.Gems < pack.gems then
			return
		end
		prof.Gems -= pack.gems
		Track.econ(p, false, "Gems", pack.gems, prof.Gems, Track.T.Shop, "Pack_" .. pack.id)
	end
	Remotes.PackOpened:FireClient(p, Cards.open(prof, pack))
	Profiles.push(p)
end)

return Packs
