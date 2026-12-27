--!strict
-- leaderstats (Config.Leaderstats) + client state replication: full snapshot when data loads, then
-- only changed fields, max Config.StateUpdatesPerSecond.
-- Wire format: StateUpdate:FireClient(player, isSnapshot: boolean, fields: {[string]: any})
--   bottles is sent with string keys (StateController converts back).
--
-- API (for values that are NOT saved, e.g. owned passes, inGroup, onPad):
--   StateService.SetSession(player, key, value)   key must not be a profile field
--   StateService.GetSession(player, key) -> any

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.Parent.net.RemoteService)

local StateService = { Priority = 3 }

local HIDDEN = { receipts = true, funnel = true, codes = true } -- never sent to the client
local INTERVAL = 1 / Config.StateUpdatesPerSecond

local pending: { [Player]: { [string]: boolean } } = {}
local scheduled: { [Player]: boolean } = {}
local lastSent: { [Player]: number } = {}
local ready: { [Player]: boolean } = {} -- snapshot already sent
local session: { [Player]: { [string]: any } } = {}
local gone: { [Player]: boolean } = {} -- Left the game; SetSession is ignored from now on

local function wireValue(key: string, value: any): any
	if DataService.NUMERIC_KEY_MAPS[key] and type(value) == "table" then
		local out = {}
		for k, v in pairs(value) do
			out[tostring(k)] = v
		end
		return out
	end
	return value
end

local function valueOf(player: Player, profile: any, key: string): any
	local value = profile[key]
	if value == nil and session[player] then
		value = session[player][key]
	end
	return value
end

local function flush(player: Player)
	scheduled[player] = nil
	local keys = pending[player]
	pending[player] = nil
	local profile = DataService.Get(player)
	if not keys or not profile or player.Parent == nil then
		return
	end
	local fields = {}
	local any = false
	for key in pairs(keys) do
		local value = valueOf(player, profile, key)
		if not HIDDEN[key] and value ~= nil then
			fields[key] = wireValue(key, value)
			any = true
		end
	end
	if any then
		lastSent[player] = os.clock()
		RemoteService.Fire("StateUpdate", player, false, fields)
	end
end

local function queue(player: Player, keys: { [string]: any })
	if not ready[player] then
		return -- the snapshot will carry it
	end
	local set = pending[player] or {}
	pending[player] = set
	for key in pairs(keys) do
		set[key] = true
	end
	if scheduled[player] then
		return
	end
	scheduled[player] = true
	-- next send no sooner than INTERVAL after the last one (batches same-frame updates too)
	task.delay(math.max(0, (lastSent[player] or 0) + INTERVAL - os.clock()), flush, player)
end

local function sendSnapshot(player: Player, profile: any)
	local fields = {}
	for key, value in pairs(profile) do
		if not HIDDEN[key] then
			fields[key] = wireValue(key, value)
		end
	end
	for key, value in pairs(session[player] or {}) do
		fields[key] = value
	end
	ready[player] = true
	pending[player] = nil
	lastSent[player] = os.clock()
	RemoteService.Fire("StateUpdate", player, true, fields)
end

local function makeLeaderstats(player: Player, profile: any)
	local folder = player:FindFirstChild("leaderstats") or Instance.new("Folder")
	folder.Name = "leaderstats"
	for _, stat in ipairs(Config.Leaderstats) do
		local value = folder:FindFirstChild(stat.Name) or Instance.new("NumberValue")
		value.Name = stat.Name;
		(value :: NumberValue).Value = tonumber(profile[stat.Field]) or 0
		value.Parent = folder
	end
	folder.Parent = player
end

local function updateLeaderstats(player: Player, changed: { [string]: any }, profile: any)
	local folder = player:FindFirstChild("leaderstats")
	if not folder then
		return
	end
	for _, stat in ipairs(Config.Leaderstats) do
		if changed[stat.Field] then
			local value = folder:FindFirstChild(stat.Name)
			if value and value:IsA("NumberValue") then
				value.Value = tonumber(profile[stat.Field]) or 0
			end
		end
	end
end

function StateService.SetSession(player: Player, key: string, value: any)
	if gone[player] or player.Parent ~= Players then
		return -- A late SetSession (e.g. LaunchService resetting a leaving player) would leak the table
	end
	local values = session[player]
	if not values then
		values = {}
		session[player] = values
	end
	(values :: any)[key] = value
	queue(player, { [key] = true })
end

function StateService.GetSession(player: Player, key: string): any
	return session[player] and session[player][key]
end

function StateService:Init() end

function StateService:Start()
	DataService.OnLoaded(function(player, profile)
		makeLeaderstats(player, profile)
		sendSnapshot(player, profile)
	end)
	DataService.Changed:Connect(function(player, changed, profile)
		updateLeaderstats(player, changed, profile)
		queue(player, changed)
	end)
	Players.PlayerRemoving:Connect(function(player)
		gone[player] = true
		local function clear()
			pending[player] = nil
			scheduled[player] = nil
			lastSent[player] = nil
			ready[player] = nil
			session[player] = nil
		end
		clear()
		task.delay(2, function() -- again after the other PlayerRemoving handlers ran
			clear()
			gone[player] = nil
		end)
	end)
end

return StateService
