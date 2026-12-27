--!strict
--[[
	GoldRushService — GOLD RUSH.

	Whoever buys it gives the WHOLE server Config.GoldRush.Minutes where:
	  • every tree fruit grows GOLDEN (x3) or better (FruitService.rollMutation), and the fruit
	    already on the trees turns golden at once (FruitService.GoldRushConvert)
	  • fruit grows faster (ServerState.SpawnMultiplier)
	Buying again adds more minutes. Announced with the buyer's name (a social buy: everyone in
	the server gets it). Works in every server, public and private.
	Every fruit is golden (nothing random), so it isn't a "paid random item": no policy block.

	Replicated: Workspace attribute GoldRushUntil (server time; 0 = none). The clients show the
	chip + timer (Weather) and the timer on its shop bubble (Menu).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local ServerState = require(script.Parent.Parent.data.ServerState)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)
local FruitService = require(script.Parent.Parent.fruit.FruitService)

local GoldRushService = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

-- start (or extend) a Gold Rush; by = the buyer (nil = an admin / test)
function GoldRushService.Start(by: Player?): boolean
	local G = Config.GoldRush
	local extending = ServerState.GoldRush()
	ServerState.GoldRushUntil = math.max(ServerState.GoldRushUntil, now()) + G.Minutes * 60
	local untilT = ServerState.GoldRushUntil
	workspace:SetAttribute("GoldRushUntil", untilT)
	if not extending then
		FruitService.GoldRushConvert() -- the fruit on the trees turns golden right now
	end
	local who = by and by.DisplayName or "Someone"
	if extending then
		AnnounceService.All(
			string.format("💰 %s added %d more minutes of GOLD RUSH! Thank them!", who, G.Minutes),
			G.Color,
			by
		)
	else
		AnnounceService.All(
			string.format(
				"💰 %s started a GOLD RUSH! Every fruit is GOLDEN (x3) for %d min! Thank them!",
				who,
				G.Minutes
			),
			G.Color,
			by
		)
	end
	task.delay(math.max(0, untilT - now() - 60), function()
		if ServerState.GoldRushUntil == untilT then
			AnnounceService.All("💰 Gold Rush: 1 minute left!", G.Color)
		end
	end)
	task.delay(math.max(0, untilT - now()), function()
		if ServerState.GoldRushUntil == untilT then
			workspace:SetAttribute("GoldRushUntil", 0)
		end
	end)
	return true
end

function GoldRushService.Init()
	workspace:SetAttribute("GoldRushUntil", 0)
	MonetizationService.RegisterNamedProduct("GoldRush", function(player: Player)
		return GoldRushService.Start(player)
	end)
end

return GoldRushService
