--!strict
-- Choosing and levelling generals, units and bases.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Parent.players.Profiles)

local SquadRequests = {}

Remotes.SetChar.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" then
		return
	end
	if not Config.Character(id) or not prof.Heroes[id] then
		return
	end
	prof.Char = id
	Profiles.push(p)
end)

-- squad: level a hero with cards + tokens
Remotes.UpgradeHero.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" then
		return
	end
	local h = prof.Heroes[id]
	if not h or h.lvl >= Config.HeroMaxLevel then
		return
	end
	local cards, tokens = Config.HeroUpgradeCost(h.lvl)
	if h.cards < cards or prof.Tokens < tokens then
		return
	end
	h.cards -= cards
	prof.Tokens -= tokens
	Track.econ(p, false, "Tokens", tokens, prof.Tokens, Track.T.Shop, "Level_" .. id)
	h.lvl += 1
	Profiles.push(p)
end)

-- squad: equip a general, unit or base you own
Remotes.Equip.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" or not prof.Heroes[id] then
		return
	end
	local it = Config.Item(id)
	if not it then
		return
	end
	if it.kind == "General" then
		prof.Char = id
	elseif it.kind == "Unit" then
		prof.Unit = id
	else
		prof.Base = id
	end
	Profiles.push(p)
end)

return SquadRequests
