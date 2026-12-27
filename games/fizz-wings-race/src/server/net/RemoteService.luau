--!strict
-- Creates ReplicatedStorage.Remotes: one RemoteEvent per name in Config.RemoteEvents, idempotent.
-- Client -> server handlers get the per-player limit from Config.RateLimits and only run once the
-- player's data is loaded.
--
-- API
--   RemoteService.Get(name) -> RemoteEvent
--   RemoteService.Connect(name, handler) -> connection   handler(player, ...)
--   RemoteService.Fire(name, player, ...)  /  RemoteService.FireAll(name, ...)
--   RemoteService.Is.Number(v, min?, max?) / Integer(v, min?, max?) / String(v, maxLen?) / Boolean(v)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local RateLimiter = require(script.Parent.RateLimiter)
local DataService = require(script.Parent.Parent.data.DataService)

local RemoteService = { Priority = 2 }

local remotes: { [string]: RemoteEvent } = {}

function RemoteService:Init()
	local folder = ReplicatedStorage:FindFirstChild("Remotes")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in ipairs(Config.RemoteEvents) do
		local remote = (folder :: Folder):FindFirstChild(name)
		if not (remote and remote:IsA("RemoteEvent")) then
			remote = Instance.new("RemoteEvent");
			(remote :: RemoteEvent).Name = name;
			(remote :: RemoteEvent).Parent = folder
		end
		remotes[name] = remote :: RemoteEvent
	end
end

function RemoteService:Start() end

function RemoteService.Get(name: string): RemoteEvent
	local remote = remotes[name]
	if not remote then
		error(`[RemoteService] Unknown remote "{name}" (add it to Config.RemoteEvents)`, 2)
	end
	return remote
end

function RemoteService.Connect(name: string, handler: (Player, ...any) -> ()): RBXScriptConnection
	local perSecond = Config.RateLimits[name]
	if type(perSecond) ~= "number" then
		error(`[RemoteService] No Config.RateLimits.{name}`, 2)
	end
	local limiter = RateLimiter.new(perSecond)
	return RemoteService.Get(name).OnServerEvent:Connect(function(player: Player, ...)
		if not DataService.Get(player) then
			return
		end
		if not limiter:Allow(player) then
			return
		end
		handler(player, ...)
	end)
end

function RemoteService.Fire(name: string, player: Player, ...: any)
	RemoteService.Get(name):FireClient(player, ...)
end

function RemoteService.FireAll(name: string, ...: any)
	RemoteService.Get(name):FireAllClients(...)
end

-- Argument checks for remote handlers
local function isNumber(v: any, min: number?, max: number?): boolean
	return typeof(v) == "number"
		and v == v
		and v > -math.huge
		and v < math.huge
		and (min == nil or v >= min)
		and (max == nil or v <= max)
end

RemoteService.Is = {
	Number = isNumber,
	Integer = function(v: any, min: number?, max: number?): boolean
		return isNumber(v, min, max) and v % 1 == 0
	end,
	String = function(v: any, maxLen: number?): boolean
		return typeof(v) == "string" and #v <= (maxLen or 100)
	end,
	Boolean = function(v: any): boolean
		return typeof(v) == "boolean"
	end,
}

return RemoteService
