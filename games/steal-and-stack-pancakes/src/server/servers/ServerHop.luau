--!strict
-- Moves a player who is alone to a server with other people, since this game needs rivals.
-- Every server writes its player count to a shared list; the busiest one with room is chosen.

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Shared = ReplicatedStorage.Shared
local ServerHopSettings = require(Shared.settings.ServerHop)

local Server = script.Parent.Parent
local HopTicket = require(Server.servers.HopTicket)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local ServerHop = {}

local mapOk, map = pcall(function()
	return MemoryStoreService:GetSortedMap(ServerHopSettings.MAP)
end)
if not mapOk then
	warn("[ServerHop] MemoryStore unavailable (" .. tostring(map) .. ") - lone players will not be moved")
	map = nil
end

local function publish()
	if not map or RunService:IsStudio() then
		return
	end
	local n = #Players:GetPlayers()
	pcall(function()
		if n == 0 then
			map:RemoveAsync(game.JobId)
		else
			map:SetAsync(game.JobId, { n = n, at = os.time() }, ServerHopSettings.EXPIRY)
		end
	end)
end

local function hasRoom(server: any): boolean
	local isAlive = os.time() - server.at <= ServerHopSettings.EXPIRY
	return isAlive and server.n >= 1 and server.n < Players.MaxPlayers - ServerHopSettings.KEEP_FREE
end

local function busiestServer(): string?
	if not map then
		return nil
	end
	local ok, items = pcall(function()
		return map:GetRangeAsync(Enum.SortDirection.Ascending, 100)
	end)
	if not ok then
		return nil
	end
	local best, bestCount = nil, 0
	for _, item in ipairs(items) do
		if item.key ~= game.JobId and hasRoom(item.value) and item.value.n > bestCount then
			best, bestCount = item.key, item.value.n
		end
	end
	return best
end

local function moveIfAlone(player: Player)
	if RunService:IsStudio() or not ServerHopSettings.ENABLED or HopTicket.arrivedByHop(player) then
		return
	end
	task.wait(ServerHopSettings.DELAY_AFTER_JOIN)
	if player.Parent ~= Players or #Players:GetPlayers() ~= 1 then
		return -- they left, or someone else joined
	end
	local target = busiestServer()
	if not target then
		return
	end
	Notify:FireClient(player, "👋 Moving you to a server with other players...", "event")
	local options = Instance.new("TeleportOptions")
	options.ServerInstanceId = target
	options:SetTeleportData(HopTicket.data())
	local ok, err = pcall(function()
		TeleportService:TeleportAsync(game.PlaceId, { player }, options)
	end)
	if not ok then
		warn("[ServerHop] teleport failed:", err)
	end
end

function ServerHop.init()
	Players.PlayerAdded:Connect(function(player)
		publish()
		moveIfAlone(player)
	end)
	Players.PlayerRemoving:Connect(function()
		task.defer(publish)
	end)
	task.spawn(function()
		while true do
			publish()
			task.wait(ServerHopSettings.PUBLISH_EVERY)
		end
	end)
	game:BindToClose(function()
		if map and not RunService:IsStudio() then
			pcall(function()
				map:RemoveAsync(game.JobId)
			end)
		end
	end)
end

return ServerHop
