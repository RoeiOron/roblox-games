--!strict
--[[
	ItemService — your ITEMS bag (drinks) + the timed x2 BOOSTS they give.

	• Items are saved in the "Items" data key as "CashShake:2,ClimbSoda:1" (attributes can't
	  hold tables, so we encode a small map as text; order = Config.ItemOrder).
	• Using an item starts its boost: player attribute Boost<Kind>Until = server time when
	  it ends (BoostCashUntil / BoostClimbUntil). Selling checks BoostCashUntil (FruitService);
	  the climbing client checks BoostClimbUntil.
	• ONE boost of a kind at a time: you can't drink a Cash Shake while x2 Cash is running.
	  (So boosts stay short — max 5 minutes — and you never waste a drink.)

	SERVER-SIDE VALIDATION (remote "UseItem" (key)):
	  • key must be a real item, you must own at least one
	  • the same boost must not be running
	  • rate limited
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)

local ItemService = {}

local notify: RemoteEvent?
local lastUse: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

-- "CashShake:2,ClimbSoda:1" -> { CashShake = 2, ClimbSoda = 1 } (unknown keys are dropped)
function ItemService.Parse(s: string): { [string]: number }
	local bag = {}
	for key, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		if Config.Items[key] then
			bag[key] = math.clamp(tonumber(n) or 0, 0, Config.MaxItemStack)
		end
	end
	return bag
end

local function encode(bag: { [string]: number }): string
	local parts = {}
	for _, key in Config.ItemOrder do
		if (bag[key] or 0) > 0 then
			table.insert(parts, key .. ":" .. bag[key])
		end
	end
	return table.concat(parts, ",")
end

function ItemService.Count(player: Player, key: string): number
	return ItemService.Parse(DataService.Get(player, "Items"))[key] or 0
end

-- Put items in the bag (server code only). Returns false for an unknown item.
function ItemService.Give(player: Player, key: string, amount: number?): boolean
	if not Config.Items[key] then
		return false
	end
	local bag = ItemService.Parse(DataService.Get(player, "Items"))
	bag[key] = math.min((bag[key] or 0) + (amount or 1), Config.MaxItemStack)
	DataService.Set(player, "Items", encode(bag))
	return true
end

-- Take items out of the bag (server code only: GiftService). False = not enough of them.
function ItemService.Take(player: Player, key: string, amount: number?): boolean
	local n = amount or 1
	local bag = ItemService.Parse(DataService.Get(player, "Items"))
	if not Config.Items[key] or (bag[key] or 0) < n then
		return false
	end
	bag[key] -= n
	DataService.Set(player, "Items", encode(bag))
	return true
end

-- Seconds left on a boost ("Cash" / "Climb"), 0 if none
function ItemService.BoostLeft(player: Player, kind: string): number
	return math.max(0, (player:GetAttribute("Boost" .. kind .. "Until") or 0) - now())
end

local function clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function use(player: Player, key: any)
	if typeof(key) ~= "string" then
		return
	end
	local item = Config.Items[key]
	if not item then
		return
	end
	local t = os.clock()
	if lastUse[player] and t - lastUse[player] < 0.4 then
		return
	end
	lastUse[player] = t

	local bag = ItemService.Parse(DataService.Get(player, "Items"))
	if (bag[key] or 0) < 1 then
		return -- doesn't own one (the client can't make items up)
	end
	local left = ItemService.BoostLeft(player, item.Boost)
	if left > 0 then
		say(player, string.format("⏳ x2 %s is already running (%s left)!", item.Boost, clock(left)))
		return
	end
	bag[key] -= 1
	DataService.Set(player, "Items", encode(bag))
	player:SetAttribute("Boost" .. item.Boost .. "Until", now() + item.Minutes * 60)
	say(
		player,
		string.format("%s x2 %s for %d min!", item.Icon, item.Boost == "Cash" and "Cash" or "Climb Speed", item.Minutes)
	)
end

function ItemService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "UseItem"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(use)
	Players.PlayerRemoving:Connect(function(p)
		lastUse[p] = nil
	end)
end

return ItemService
