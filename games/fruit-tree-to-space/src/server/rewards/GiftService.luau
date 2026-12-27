--!strict
--[[
	GiftService: GIFTS to other players in the same server. Pets (My Pets) and drinks (Items: the
	shakes and sodas) only; no cash, boots, passes or Robux pets. Remote "Gift" (client Gift
	-> server): ("Pet", friendUserId, petKey) / ("Item", friendUserId, itemKey) Checked here
	  • the friend is in THIS server and isn't you; both saves are loaded
	  • you own one (HelperService.TransferPet / ItemService.Take); Robux pets refused
	  • drinks: the friend's bag has room (Config.MaxItemStack)
	  • one gift every 2 s, max 40 per server visit
	Both players get a message (Notify).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local HelperService = require(script.Parent.Parent.pets.HelperService)
local ItemService = require(script.Parent.Parent.gear.ItemService)

local GiftService = {}

local COOLDOWN = 2
local MAX_PER_VISIT = 40

local last: { [Player]: number } = {}
local sent: { [Player]: number } = {}
local notify: RemoteEvent? = nil

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function onGift(player: Player, kind: any, userId: any, key: any)
	if typeof(kind) ~= "string" or typeof(userId) ~= "number" or typeof(key) ~= "string" or #key > 40 then
		return
	end
	local to = Players:GetPlayerByUserId(userId)
	if not to or to == player then
		return
	end
	if not (DataService.IsLoaded(player) and DataService.IsLoaded(to)) then
		return
	end
	local t = os.clock()
	if last[player] and t - last[player] < COOLDOWN then
		say(player, "🎁 One gift at a time!")
		return
	end
	if (sent[player] or 0) >= MAX_PER_VISIT then
		say(player, "🎁 That's a lot of gifts! Rejoin to give more.")
		return
	end
	last[player] = t
	if kind == "Pet" then
		local h = Config.Helpers[key]
		if not h then
			return
		end
		local ok, why = HelperService.TransferPet(player, to, key)
		if not ok then
			if why == "robux" then
				say(player, "🔒 Robux pets can't be gifted.")
			end
			return
		end
		sent[player] = (sent[player] or 0) + 1
		say(player, string.format("🎁 You gave %s %s to %s!", h.Icon, h.Name, to.DisplayName))
		say(to, string.format("🎁 %s gave you a %s %s! (🐾 My Pets)", player.DisplayName, h.Icon, h.Name))
	elseif kind == "Item" then
		local item = Config.Items[key]
		if not item then
			return
		end
		if ItemService.Count(to, key) >= Config.MaxItemStack then
			say(player, string.format("🎒 %s's bag is full of %s!", to.DisplayName, item.Name))
			return
		end
		if not ItemService.Take(player, key, 1) then
			return
		end
		ItemService.Give(to, key, 1)
		sent[player] = (sent[player] or 0) + 1
		say(player, string.format("🎁 You gave %s %s to %s!", item.Icon, item.Name, to.DisplayName))
		say(to, string.format("🎁 %s gave you a %s %s! (🎒 Items)", player.DisplayName, item.Icon, item.Name))
	end
end

function GiftService.Start(remotes: Folder)
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Gift" -- client -> server: (kind "Pet" | "Item", friend's UserId, key)
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onGift)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		sent[p] = nil
	end)
end

return GiftService
