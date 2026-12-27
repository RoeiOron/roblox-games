--!strict
--[[
	WorldEventService — things that happen to the WHOLE server at once:

	• SKY WEATHER: every 15-20 min a random event (Rain, Thunderstorm, Snow, Meteor Shower,
	  Golden Hour) runs for a few minutes. Weather mutations can grow on fruit, fruit may grow
	  faster, and the sky changes for everyone (Weather on the client).
	  Admin-only events (Rainbow Storm, Cosmic Rain) are for the weekly live event:
	  type  /weather RainbowStorm  in chat (Config.AdminUserIds or the game owner).
	• SERVER LUCK (Robux product): x2 mutation luck for everyone for 15 min, announced.
	• SHOOTING STARS: a Meteor Shower drops stars on every plot (ShootingStarService).

	Replicated through Workspace attributes (everyone reads them, only the server writes):
	  Weather (name or ""), WeatherEnds, ServerLuckUntil   (server time)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local ServerState = require(script.Parent.Parent.data.ServerState)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local WorldEventService = {}

local rng = Random.new()
local token = 0 -- each event gets a number, so an old timer can't end a newer event

local function now(): number
	return workspace:GetServerTimeNow()
end

local function clock(seconds: number): string
	return string.format("%d:%02d", math.floor(seconds / 60), math.floor(seconds % 60))
end

function WorldEventService.Stop()
	if not ServerState.Weather then
		return
	end
	ServerState.Weather = nil
	token += 1
	workspace:SetAttribute("Weather", "")
	workspace:SetAttribute("WeatherEnds", 0)
	AnnounceService.All("☀️ The weather cleared.", Color3.fromRGB(255, 240, 200))
end

function WorldEventService.Start(def)
	ServerState.Weather = def
	token += 1
	local mine = token
	workspace:SetAttribute("Weather", def.Name)
	workspace:SetAttribute("WeatherEnds", now() + def.Duration)
	local extra = ""
	local mutation = Config.WeatherMutation(def.Name)
	if mutation then
		extra = string.format(" %s fruit can grow (x%d)!", mutation.Name, mutation.Multiplier)
	elseif def.LuckMult then
		extra = string.format(" Golden & Rainbow chance x%d!", def.LuckMult)
	end
	if def.SpawnMult and def.SpawnMult > 1 then
		extra ..= string.format(" Fruit grows x%s faster!", tostring(def.SpawnMult))
	end
	AnnounceService.All(string.format("%s for %s!%s", def.Display, clock(def.Duration), extra), def.Color)
	if def.Name == Config.ShootingStar.Weather then
		-- shooting stars fall on every plot while this shower lasts (required here, lazily)
		task.spawn(function()
			require(script.Parent.Parent.fruit.ShootingStarService).Shower(def.Duration, function()
				return token == mine
			end)
		end)
	end
	task.delay(def.Duration, function()
		if token == mine then
			WorldEventService.Stop()
		end
	end)
end

function WorldEventService.StartByName(name: string): boolean
	local def = Config.WeatherByName(name)
	if not def then
		return false
	end
	WorldEventService.Start(def)
	return true
end

local function randomEvent()
	local total = 0
	for _, e in Config.Weather.Events do
		if not e.Admin then
			total += e.Weight or 1
		end
	end
	local r = rng:NextNumber() * total
	for _, e in Config.Weather.Events do
		if not e.Admin then
			r -= e.Weight or 1
			if r <= 0 then
				return e
			end
		end
	end
	return Config.Weather.Events[1]
end

-- Server Luck (Robux)
local function grantServerLuck(player: Player): boolean
	local base = math.max(ServerState.LuckUntil, now())
	ServerState.LuckUntil = base + Config.ServerLuck.Minutes * 60
	workspace:SetAttribute("ServerLuckUntil", ServerState.LuckUntil)
	AnnounceService.All(
		string.format(
			"🍀 %s gave the whole server x%d LUCK for %d min! Thank them!",
			player.DisplayName,
			Config.ServerLuck.Multiplier,
			Config.ServerLuck.Minutes
		),
		Color3.fromRGB(120, 255, 140),
		player
	)
	return true
end

-- Admin chat command: /weather <Name>   (or /weather stop)
local function isAdmin(userId: number): boolean
	if RunService:IsStudio() or userId == game.CreatorId then
		return true
	end
	return table.find(Config.AdminUserIds, userId) ~= nil
end

local function setupAdminCommand()
	local ok = pcall(function()
		local cmd = Instance.new("TextChatCommand")
		cmd.Name = "WeatherCommand"
		cmd.PrimaryAlias = "/weather"
		cmd.Parent = TextChatService
		cmd.Triggered:Connect(function(source: TextSource, text: string)
			if not isAdmin(source.UserId) then
				return
			end
			local arg = text:match("^%S+%s+(%S+)")
			if arg == "stop" then
				WorldEventService.Stop()
			elseif arg then
				WorldEventService.StartByName(arg)
			end
		end)
	end)
	if not ok then
		warn("[WorldEventService] could not create the /weather command")
	end
end

function WorldEventService.Init(_remotes: Folder)
	workspace:SetAttribute("Weather", "")
	workspace:SetAttribute("WeatherEnds", 0)
	workspace:SetAttribute("ServerLuckUntil", 0)
	-- A paid LUCK BOOST counts as a "paid random item" (Roblox policy): players in regions
	-- where those are restricted can't buy it (HelperService sets RandomItemsRestricted
	-- from PolicyService). They still enjoy luck someone else bought (free to them).
	MonetizationService.RegisterNamedProduct("ServerLuck", grantServerLuck, function(p)
		return p:GetAttribute("RandomItemsRestricted") == false
	end)
	setupAdminCommand()
	-- random weather forever
	task.spawn(function()
		while true do
			task.wait(rng:NextInteger(Config.Weather.MinGap, Config.Weather.MaxGap))
			if not ServerState.Weather and #Players:GetPlayers() > 0 then
				WorldEventService.Start(randomEvent())
			end
		end
	end)
end

return WorldEventService
