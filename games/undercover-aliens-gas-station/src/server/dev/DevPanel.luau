--!strict
-- Testing buttons, only for the accounts in Config.DevUserIds.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local StationState = require(script.Parent.Parent.station.StationState)
local DataService = require(script.Parent.Parent.data.StationData)
local Util = require(script.Parent.Parent.util.Util)
local Objectives = require(script.Parent.Parent.tutorial.Objectives)

local StationContext = require(script.Parent.Parent.station.StationContext)
local Saving = require(script.Parent.Parent.station.Saving)
local StationPlayers = require(script.Parent.Parent.station.StationPlayers)

local DevPanel = {}

-- Dev panel (DevPanel.client): only Config.DevUserIds (any server, Studio too) get IsDev and may use it
do
	local devRemote = Util.remote("DevPanel")
	local function isDev(plr: Player): boolean
		return table.find(Config.DevUserIds, plr.UserId) ~= nil
	end
	local function mark(plr: Player)
		if isDev(plr) then
			plr:SetAttribute("IsDev", true)
		end
	end
	for _, p in Players:GetPlayers() do
		mark(p)
	end
	Players.PlayerAdded:Connect(mark)
	local last: { [Player]: number } = {}
	devRemote.OnServerEvent:Connect(function(plr: Player, op: any)
		if not isDev(plr) or not StationContext.state or type(op) ~= "string" then
			return
		end
		local t = os.clock()
		if t - (last[plr] or 0) < 0.3 then
			return
		end
		last[plr] = t
		if op == "cash" then
			StationContext.state.cash += Config.DevCashGrant
			StationContext.notify(plr, "DEV: +" .. Config.fmt(Config.DevCashGrant), "cash")
		elseif op == "ap" then
			StationContext.state.ap += Config.DevApGrant
			StationContext.notify(plr, "DEV: +" .. tostring(Config.DevApGrant) .. " AP", "ok") -- (not "ap": that kind counts as recycling for the quests)
		elseif op == "quest" then
			Objectives.skip()
			StationContext.notify(plr, "DEV: quest finished", "ok")
		elseif op == "reset" then
			-- wipe the owner's station back to day 1: write a fresh save (and let go of the lock), stop saving
			-- here so this run can't overwrite it, then send everyone back to the lobby
			if plr ~= StationContext.owner or not StationContext.ownerId then
				StationContext.notify(plr, "DEV: only the station owner can reset it", "warn")
				return
			end
			while Saving.saveBusy do
				task.wait(0.1)
			end
			StationContext.ownerLoadedOk = false
			local fresh = StationState.new(Config, nil):toSaved()
			local ok = DataService.save(StationContext.ownerId :: number, fresh, true)
			StationContext.notify(
				nil,
				if ok then "DEV: station reset to day 1 — back to the lobby…" else "DEV: reset failed (save error)",
				if ok then "ok" else "warn"
			)
			if ok then
				task.wait(2)
				for _, p in Players:GetPlayers() do
					if not StationPlayers.sendToLobby(p) then
						p:Kick("Station reset to day 1 — rejoin to start fresh.")
					end
				end
			end
			return
		else
			return
		end
		StationContext.state.dirty = true
	end)
end

return DevPanel
