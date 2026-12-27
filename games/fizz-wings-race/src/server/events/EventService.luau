--!strict
-- Starts and ends a holiday event, and connects its shop, hunt and rewards.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local AdminService = require(script.Parent.Parent.admin.AdminService)
local BadgeService = require(script.Parent.Parent.rewards.BadgeService)
local DataService = require(script.Parent.Parent.data.DataService)
local FlightService = require(script.Parent.Parent.flight.FlightService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local RewardsService = require(script.Parent.Parent.rewards.RewardsService)
local HalloweenKit = require(script.Parent.HalloweenKit)

local EventState = require(script.Parent.EventState)
local Pumpkins = require(script.Parent.Pumpkins)
local Costumes = require(script.Parent.Costumes)
local EventShop = require(script.Parent.EventShop)
local PumpkinHunt = require(script.Parent.PumpkinHunt)
local NightLook = require(script.Parent.NightLook)

local EventService = { Priority = 30 }

local function refreshBoard()
	if EventState.active then
		HalloweenKit.SetBoard(
			EventState.UI.BoardTitle,
			EventState.fill(EventState.UI.BoardLine, { time = Events.FormatLeft(Events.SecondsLeft(EventState.NAME)) }),
			EventState.UI.BoardSub
		)
	end
end

local function welcome(player: Player, profile: any)
	if not EventState.active then
		return
	end
	EventState.setLeaderstat(player, Events.Balance(profile.events, EventState.NAME))
	BadgeService.Award(player, EventState.H.BadgeKey)
end

local function setActive(on: boolean, live: boolean)
	if on == EventState.active then
		return
	end
	EventState.active = on
	ReplicatedStorage:SetAttribute(EventState.H.Attribute, on)
	if on then
		local ok, err = pcall(function()
			local _, spots = HalloweenKit.Build(EventState.H)
			EventState.huntSpots = spots
		end)
		if not ok then
			warn(`[EventService] Halloween decoration failed: {err}`)
		end
		NightLook.nightOn()
		refreshBoard()
		for _, player in ipairs(Players:GetPlayers()) do
			local profile = DataService.Get(player)
			if profile then
				welcome(player, profile)
				if live then
					EventState.notify(player, EventState.UI.Started, "LevelUp")
				end
			end
		end
	else
		HalloweenKit.Clear()
		EventState.huntSpots = {}
		NightLook.nightOff()
		for _, player in ipairs(Players:GetPlayers()) do
			EventState.setLeaderstat(player, nil)
			if live and EventState.isOver() then
				EventState.notify(player, EventState.UI.Ended, "Event")
				task.spawn(Pumpkins.convert, player)
			end
		end
	end
	print(`[EventService] Halloween {if on then "ON" else "OFF"}{if EventState.forced ~= nil then " (forced)" else ""}`)
end

local function wanted(): boolean
	if EventState.forced ~= nil then
		return EventState.forced
	end
	return Events.WindowOpen(EventState.NAME)
end

-- Admin
local function registerAdmin()
	AdminService.RegisterCommand("event", function(_player, args)
		local what = string.lower(args[1] or "status")
		if what == "on" then
			EventState.forced = true
			EventState.endedForTest = false
		elseif what == "off" then
			EventState.forced = false
		elseif what == "auto" then
			EventState.forced = nil
			EventState.endedForTest = false
		elseif what == "end" then
			if not RunService:IsStudio() then
				return "/event end is Studio only"
			end
			EventState.endedForTest = true
			EventState.forced = false
			setActive(false, true)
			for _, player in ipairs(Players:GetPlayers()) do
				task.spawn(Pumpkins.convert, player)
			end
			return "Halloween ended (test): leftover Pumpkins converted"
		elseif what ~= "status" then
			return "Usage: /event on|off|auto|status|end"
		end
		setActive(wanted(), true)
		return `Halloween {if EventState.active then "ON" else "OFF"} · window {if Events.WindowOpen(EventState.NAME)
			then "open"
			else "closed"} · forced {tostring(EventState.forced)} · {HalloweenKit.PartCount()} parts · ends in {Events.FormatLeft(
			Events.SecondsLeft(EventState.NAME)
		)}`
	end)
	AdminService.RegisterCommand("pumpkins", function(player, args)
		local n = AdminService.ParseNumber(args[1])
		if not n or n < 0 then
			return "Usage: /pumpkins N"
		end
		DataService.Update(player, function(p)
			EventState.wallet(p).pumpkins = math.floor(n)
			return "events"
		end)
		if EventState.active then
			EventState.setLeaderstat(player, math.floor(n))
		end
		return `Pumpkins = {math.floor(n)}`
	end)
	AdminService.RegisterCommand("eventday", function(player)
		DataService.Update(player, function(p)
			local w = EventState.wallet(p)
			w.found = { day = 0, ids = {} }
			w.cleared = { day = 0, ids = {} }
			w.converted = false
			return "events"
		end)
		return "Hunt + first clears reset (a new event day)"
	end)
end

-- Lifecycle
function EventService:Init()
	if RunService:IsStudio() and type(EventState.H.StudioForce) == "boolean" then
		EventState.forced = EventState.H.StudioForce
	end
end

function EventService:Start()
	registerAdmin()

	-- reward kinds for the event codes (Config.Codes SPOOKY / BOO, Event = "Halloween": RewardsService checks the event is on)
	RewardsService.RegisterKind("Pumpkins", function(player, reward, source)
		local paid = Pumpkins.Grant(player, tonumber(reward.Amount) or 0, source, true)
		if paid <= 0 then
			return false, nil
		end
		EventState.send(player, { kind = "Gain", amount = paid, source = "Code" })
		return true, EventState.fill(EventState.UI.Gain, { n = tostring(paid) })
	end)
	RewardsService.RegisterKind("PumpkinBoost", function(player, _reward, _source)
		if not EventState.active then
			return false, nil
		end
		local left = 0
		DataService.Update(player, function(p)
			local w = EventState.wallet(p)
			w.boostUntil = math.max(os.time(), w.boostUntil) + EventState.H.Boost.Seconds
			left = w.boostUntil - os.time()
			return "events"
		end)
		return true, EventState.fill(EventState.UI.BoostOn, { time = Format.Time(left) })
	end)

	FlightService.RingCollected:Connect(PumpkinHunt.onRing)
	FlightService.LevelCleared:Connect(PumpkinHunt.onCleared)

	RemoteService.Connect("EventAction", function(player, action: any, arg: any)
		if action == "Hunt" then
			PumpkinHunt.hunt(player, arg)
			return
		end
		local now = os.clock()
		if now - (EventState.lastAction[player] or -math.huge) < 0.4 then
			return
		end
		EventState.lastAction[player] = now
		if action == "Buy" then
			EventShop.buy(player, arg)
		elseif action == "Equip" then
			local item = EventShop.itemOf(arg)
			local profile = DataService.Get(player)
			if item and profile and (item.Kind == "Trail" or item.Kind == "Hat") and EventShop.owns(profile, item) then
				local c = Costumes.cosmeticsOf(profile)
				local slot = if item.Kind == "Trail" then "trail" else "hat"
				EventShop.equipCosmetic(player, item, c[slot] ~= item.Id)
			end
		end
	end)

	DataService.OnLoaded(function(player, profile)
		welcome(player, profile)
		task.spawn(Pumpkins.convert, player) -- does nothing before the event is over
		if not EventState.cosmeticsWatch[player] then
			EventState.cosmeticsWatch[player] = player.CharacterAdded:Connect(function(character)
				character:WaitForChild("Head", 10)
				character:WaitForChild("HumanoidRootPart", 10)
				task.wait(0.5) -- after the bottle / wings are put on
				Costumes.applyLooks(player)
			end)
		end
		if player.Character then
			task.spawn(Costumes.applyLooks, player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		EventState.lastHunt[player] = nil
		EventState.lastAction[player] = nil
		local watch = EventState.cosmeticsWatch[player]
		if watch then
			watch:Disconnect()
			EventState.cosmeticsWatch[player] = nil
		end
	end)

	ReplicatedStorage:SetAttribute(EventState.H.Attribute, false) -- the verdict is always published (clients never fall back to their own clock)
	setActive(wanted(), false)
	task.spawn(function()
		while true do
			task.wait(EventState.H.CheckSeconds)
			setActive(wanted(), true)
			refreshBoard()
		end
	end)
end

EventService.IsActive = Pumpkins.IsActive
EventService.Pumpkins = Pumpkins.Pumpkins
EventService.Grant = Pumpkins.Grant

return EventService
