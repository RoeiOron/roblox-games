--!strict
-- Star ratings and notes from players. They are saved for us and never shown to other players.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local FeedbackSettings = require(Shared.settings.Feedback)

local Server = script.Parent.Parent
local PlayerData = require(Server.data.PlayerData)

local Remotes = ReplicatedStorage.Remotes
local FeedbackRemote = Remotes.Feedback :: RemoteFunction

local Feedback = {}

local DEVICES = { Phone = true, Tablet = true, PC = true, Console = true }
local ATTEMPTS = 3

local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore(FeedbackSettings.STORE)
end)
if not storeOk then
	warn("[Feedback] DataStore unavailable (" .. tostring(store) .. ") - feedback will NOT be saved")
	store = nil
end

local sending: { [Player]: boolean } = {}

-- Players can type anything: keep one line of readable text, up to the limit.
local function clean(text: string): string
	text = text:gsub("[%c]", " "):gsub("%s+", " ")
	text = text:match("^%s*(.-)%s*$") or ""
	local len = utf8.len(text)
	if not len then
		return "" -- broken text
	end
	if len > FeedbackSettings.MAX_CHARS then
		text = text:sub(1, (utf8.offset(text, FeedbackSettings.MAX_CHARS + 1) or (#text + 1)) - 1)
	end
	return text
end

local function countDiscoveries(index: { [string]: boolean }): number
	local n = 0
	for _ in pairs(index) do
		n += 1
	end
	return n
end

-- The time comes first in the key, so listing the store returns the oldest notes first.
local function saveNote(player: Player, entry: { [string]: any }): boolean
	if not store then
		return false
	end
	local key = ("fb_%d_%d"):format(entry.at, player.UserId)
	for i = 1, ATTEMPTS do
		local ok = pcall(function()
			store:SetAsync(key, entry)
		end)
		if ok then
			return true
		end
		task.wait(1.5 * i)
	end
	return false
end

local function submit(player: Player, rating: any, text: any, device: any): (boolean, string)
	if sending[player] then
		return false, "Sending..."
	end
	if type(rating) ~= "number" or rating ~= math.floor(rating) or rating < 1 or rating > 5 then
		return false, "Pick 1 to 5 stars first"
	end
	if text ~= nil and type(text) ~= "string" then
		return false, "Bad note"
	end
	local profile = PlayerData.getProfile(player)
	if not profile then
		return false, "Still loading - try again"
	end
	local now = os.time()
	local wait = profile.FeedbackAt + FeedbackSettings.COOLDOWN - now
	if wait > 0 then
		return false, ("Thanks! You can send another note in %d min"):format(math.ceil(wait / 60))
	end

	sending[player] = true
	local ok = saveNote(player, {
		u = player.UserId,
		n = player.Name,
		r = rating,
		t = if text then clean(text) else "",
		at = now,
		dev = if type(device) == "string" and DEVICES[device] then device else "?",
		rb = profile.Rebirths,
		idx = countDiscoveries(profile.Index),
		mins = math.floor((now - profile.FirstJoin) / 60),
		ver = game.PlaceVersion,
		studio = RunService:IsStudio() or nil,
	})
	sending[player] = nil
	if not ok then
		return false, "Couldn't send right now - try again later"
	end
	profile.FeedbackAt = now
	PlayerData.sync(player)
	return true, "Thanks for the feedback! 🥞 Like the game? Give it a 👍 on its page!"
end

function Feedback.init()
	FeedbackRemote.OnServerInvoke = submit
	Players.PlayerRemoving:Connect(function(player)
		sending[player] = nil
	end)
end

return Feedback
