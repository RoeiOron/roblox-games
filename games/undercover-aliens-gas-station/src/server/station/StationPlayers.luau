--!strict
-- Players joining, leaving, and going back to the lobby.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local Funnel = require(script.Parent.Parent.analytics.Funnel)

local StationContext = require(script.Parent.StationContext)
local Saving = require(script.Parent.Saving)
local StationBoot = require(script.Parent.StationBoot)

local StationPlayers = {}

-- the lobby is this same place's public servers (LobbyPlaceId 0 = this place)
function StationPlayers.sendToLobby(plr: Player): boolean
	if RunService:IsStudio() then
		return false
	end
	local placeId = if Config.LobbyPlaceId ~= 0 then Config.LobbyPlaceId else game.PlaceId
	return (pcall(function()
		TeleportService:TeleportAsync(placeId, { plr })
	end))
end

local function hostIdOf(plr: Player): number?
	local data = plr:GetJoinData().TeleportData
	if type(data) == "table" and type(data.hostId) == "number" then
		return data.hostId
	end
	return nil
end

local function onJoin(plr: Player)
	local hostId = hostIdOf(plr)
	if not hostId and not StationContext.booted and StationPlayers.sendToLobby(plr) then
		return
	end
	Funnel.step(plr, "station")
	if StationContext.booted then
		if StationContext.owner then
			StationContext.notify(plr, "You're crew at " .. StationContext.owner.DisplayName .. "'s station.", "info")
		end
		return
	end
	if StationContext.bootPending then
		if hostId == plr.UserId then
			StationBoot.boot(plr)
		end
		return
	end
	if not hostId or hostId == plr.UserId then
		StationBoot.boot(plr)
		return
	end
	StationContext.bootPending = true
	task.delay(30, function()
		if not StationContext.booted then
			local first = Players:GetPlayers()[1]
			if first then
				StationBoot.boot(first)
			end
		end
	end)
end

Players.PlayerAdded:Connect(onJoin)
for _, p in Players:GetPlayers() do
	task.spawn(onJoin, p)
end

Players.PlayerRemoving:Connect(function(plr)
	-- where do players quit? the quest step and the day they left at (custom events: QuitQuest / QuitDay)
	if StationContext.state then
		pcall(function()
			Funnel.event(plr, "QuitQuest", StationContext.state.quest or 0)
			Funnel.event(plr, "QuitDay", StationContext.state.day or 0)
		end)
	end
	StationContext.endVotes[plr] = nil
	if plr == StationContext.owner then
		StationContext.ownerGone = true
		StationContext.owner = nil
		task.spawn(Saving.save, true)
		StationContext.notify(nil, "The station owner left — progress here is no longer saved.", "warn")
	end
end)

game:BindToClose(function()
	Saving.save(true)
	local t0 = os.clock()
	while Saving.saveBusy and os.clock() - t0 < 25 do
		task.wait(0.2)
	end
end)

return StationPlayers
