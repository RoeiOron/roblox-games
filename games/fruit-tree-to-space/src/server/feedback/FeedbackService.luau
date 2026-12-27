--!strict
--[[
	FeedbackService — free-text notes from players.

	Remote "Feedback": client -> server (text: string, device: string) Each note is saved as its own
	key in the DataStore "Feedback_v1": fb_<unix time>_<userId> { t, u, text, tier, level, replants,
	device, studio } Read them: Creator Hub > the experience > Data Stores > Feedback_v1. Nothing is
	ever shown to other players. SERVER-SIDE: string only, trimmed, 3..MaxLength chars, one note per
	Cooldown seconds, at most PerSession notes per server visit.
]]

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local DataService = require(script.Parent.Parent.data.DataService)

local FeedbackService = {}

local MAX_LEN = 500
local COOLDOWN = 30
local PER_SESSION = 10

local store: DataStore? = nil
local last: { [Player]: number } = {}
local count: { [Player]: number } = {}
local remote: RemoteEvent

local function reply(player: Player, ok: boolean, msg: string)
	remote:FireClient(player, ok, msg)
end

local function onFeedback(player: Player, text: any, device: any)
	if typeof(text) ~= "string" then
		return
	end
	text = string.gsub(text, "[%c]", " ") -- no control characters
	text = string.match(text, "^%s*(.-)%s*$") or ""
	if #text < 3 then
		reply(player, false, "Write a little more first 🙂")
		return
	end
	text = string.sub(text, 1, MAX_LEN)
	local now = os.clock()
	if last[player] and now - last[player] < COOLDOWN then
		reply(player, false, "Thanks! Wait a few seconds before the next one.")
		return
	end
	if (count[player] or 0) >= PER_SESSION then
		reply(player, false, "Thanks! That's plenty for now 🙂")
		return
	end
	last[player] = now
	count[player] = (count[player] or 0) + 1
	local entry = {
		t = os.time(),
		u = player.UserId,
		text = text,
		tier = DataService.IsLoaded(player) and DataService.Get(player, "TreeTier") or nil,
		level = DataService.IsLoaded(player) and DataService.Get(player, "TreeLevel") or nil,
		replants = DataService.IsLoaded(player) and DataService.Get(player, "Replants") or nil,
		device = (typeof(device) == "string" and string.sub(device, 1, 12)) or "?",
		studio = RunService:IsStudio() or nil,
	}
	reply(player, true, "✅ Thank you! We read every note.")
	if not store then
		warn("[FeedbackService] no DataStore: note not saved: " .. text)
		return
	end
	task.spawn(function()
		local key = string.format("fb_%d_%d", entry.t, player.UserId)
		for attempt = 1, 3 do
			local ok, err = pcall(function()
				(store :: DataStore):SetAsync(key, entry)
			end)
			if ok then
				return
			end
			warn("[FeedbackService] save failed (" .. attempt .. "): " .. tostring(err))
			task.wait(2 * attempt)
		end
	end)
end

function FeedbackService.Start(remotes: Folder)
	local ok, ds = pcall(function()
		return DataStoreService:GetDataStore("Feedback_v1")
	end)
	if ok then
		store = ds
	else
		warn("[FeedbackService] DataStore unavailable: " .. tostring(ds))
	end
	remote = remotes:FindFirstChild("Feedback") :: RemoteEvent?
		or (function()
			local r = Instance.new("RemoteEvent")
			r.Name = "Feedback"
			r.Parent = remotes
			return r
		end)()
	remote.OnServerEvent:Connect(onFeedback)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		count[p] = nil
	end)
end

return FeedbackService
