--!strict
-- Holds the latest player state from the server (StateUpdate). Read-only on the client.
-- API
--   StateController.Get() -> state             same table forever (empty until loaded)
--   StateController.GetValue(key) -> any
--   StateController.IsLoaded() -> boolean
--   StateController.WaitForLoad() -> state     yields until the first snapshot
--   StateController.Observe(key, fn) -> conn   fn(value) now (if loaded) and on every change
--   StateController.Changed  Signal(changed: {[string]: true}, state, isSnapshot)
--   StateController.Loaded   Signal(state)     once, after the first snapshot

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)

-- Sent with string keys by the server (see DataService.NUMERIC_KEY_MAPS)
local NUMERIC_KEY_MAPS = { bottles = true }

local StateController = { Priority = 1 }
StateController.Changed = Signal.new()
StateController.Loaded = Signal.new()

local state: { [string]: any } = {}
local loaded = false

local function decode(key: string, value: any): any
	if NUMERIC_KEY_MAPS[key] and type(value) == "table" then
		local out = {}
		for k, v in pairs(value) do
			local n = tonumber(k)
			if n then
				out[n] = v
			end
		end
		return out
	end
	return value
end

local function onStateUpdate(isSnapshot: any, fields: any)
	if type(fields) ~= "table" then
		return
	end
	if isSnapshot == true then
		table.clear(state)
	end
	local changed = {}
	for key, value in pairs(fields) do
		if type(key) == "string" then
			state[key] = decode(key, value)
			changed[key] = true
		end
	end
	if Config.Debug.PrintStateUpdates then
		print("[State]", if isSnapshot then "snapshot" else "update", fields)
	end
	local first = not loaded
	loaded = true
	StateController.Changed:Fire(changed, state, isSnapshot == true)
	if first then
		StateController.Loaded:Fire(state)
	end
end

function StateController.Get(): { [string]: any }
	return state
end

function StateController.GetValue(key: string): any
	return state[key]
end

function StateController.IsLoaded(): boolean
	return loaded
end

function StateController.WaitForLoad(): { [string]: any }
	if not loaded then
		StateController.Loaded:Wait()
	end
	return state
end

function StateController.Observe(key: string, fn: (any) -> ()): any
	if loaded then
		task.spawn(fn, state[key])
	end
	return StateController.Changed:Connect(function(changed)
		if changed[key] then
			fn(state[key])
		end
	end)
end

function StateController:Init()
	local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("StateUpdate") :: RemoteEvent
	remote.OnClientEvent:Connect(onStateUpdate)
end

function StateController:Start() end

return StateController
