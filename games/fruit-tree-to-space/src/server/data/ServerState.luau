--!strict
--[[
	ServerState — tiny shared state for THIS server (no requires but Config, so anyone can use
	it without circular requires):
	  • Weather      : the running Sky Weather event (a Config.Weather.Events entry) or nil
	  • LuckUntil    : server time when the bought Server Luck boost ends
	  • LuckyServer  : this is a private (VIP) server = a LUCKY server (Config.LuckyServer)
	  • GoldRushUntil: server time when the bought Gold Rush ends (GoldRushService)
	Written by WorldEventService / GoldRushService, read by FruitService, MysteryService and
	HelperService. Replicated to clients as Workspace attributes (LuckyServer, GoldRushUntil...).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local ServerState = {
	Weather = nil :: any,
	LuckUntil = 0,
	-- a Roblox private server has a PrivateServerId AND an owner (reserved servers have no owner)
	LuckyServer = game.PrivateServerId ~= "" and game.PrivateServerOwnerId ~= 0,
	GoldRushUntil = 0,
}
workspace:SetAttribute("LuckyServer", ServerState.LuckyServer)

function ServerState.LuckMultiplier(): number
	return ServerState.LuckUntil > workspace:GetServerTimeNow() and Config.ServerLuck.Multiplier or 1
end

-- do the lucky-server perks count for this player? Like Server Luck: not where paid random
-- items are restricted (PolicyService -> HelperService sets RandomItemsRestricted = false/true).
function ServerState.LuckyFor(player: Player?): boolean
	return ServerState.LuckyServer and player ~= nil and player:GetAttribute("RandomItemsRestricted") == false
end

-- Studio test only (dev cmd "lucky"): pretend this is / isn't a private server
function ServerState.SetLucky(on: boolean)
	ServerState.LuckyServer = on
	workspace:SetAttribute("LuckyServer", on)
end

-- is a Gold Rush running right now?
function ServerState.GoldRush(): boolean
	return ServerState.GoldRushUntil > workspace:GetServerTimeNow()
end

-- tree fruit grows this much faster right now (weather, Gold Rush)
function ServerState.SpawnMultiplier(): number
	local w = ServerState.Weather
	return ((w and w.SpawnMult) or 1) * (ServerState.GoldRush() and Config.GoldRush.SpawnMult or 1)
end

return ServerState
