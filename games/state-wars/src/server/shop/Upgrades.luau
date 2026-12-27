--!strict
-- Permanent upgrades bought with coins.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Parent.players.Profiles)

local Upgrades = {}

Remotes.BuyUpgrade.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" then
		return
	end
	for _, u in Config.Upgrades do
		if u.id == id then
			local lvl = prof.Upgrades[id] or 0
			local cost = Config.UpgradeCost(lvl)
			if lvl < u.maxLevel and prof.Coins >= cost then
				prof.Coins -= cost
				Track.econ(p, false, "Coins", cost, prof.Coins, Track.T.Shop, "Upgrade_" .. id)
				prof.Upgrades[id] = lvl + 1
				Profiles.push(p)
			end
			return
		end
	end
end)

return Upgrades
