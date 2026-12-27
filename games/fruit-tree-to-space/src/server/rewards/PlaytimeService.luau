--!strict
--[[
	PlaytimeService — PLAYTIME REWARDS ("Gifts"): 12 gifts per DAY.

	• Your play time TODAY is saved (data keys PlayDay / PlaySeconds / PlayClaimed), so
	  leaving and coming back keeps the timers and the gifts you already claimed.
	• Everything resets at midnight UTC (Config.PlayDay). After all 12 are claimed:
	  "come back tomorrow" (no endless rounds).
	• "Skip All" (Developer Product) claims every gift left today.
	• Gifts give cash (a small share of your next upgrade), drinks for your Items bag
	  (ItemService), +1 basket, and the exclusive Golden Boots.

	HOW THE CLOCK WORKS
	Instead of saving a start time (server clocks differ between servers), we save how many
	seconds you played today. While you're in a server we publish a VIRTUAL start time:
	    PlaytimeStart = now - PlaySeconds
	so "elapsed = now - PlaytimeStart" keeps counting from where you left off.
	Every 10 s (and when you leave) PlaySeconds is updated from the running clock.

	Replicated to the client (read-only attributes): PlaytimeStart, PlaytimeClaimed ("1,2,5"),
	PlaytimeResetAt (Unix time of the next reset). The client only draws timers from them.

	SERVER-SIDE VALIDATION (remote "ClaimPlaytime" (index)):
	  • index must be a whole number 1..#Rewards, not claimed yet today
	  • enough time must have passed, measured with the SERVER clock
	  • the reward is computed here (cash scales with your progress)
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local GearService = require(script.Parent.Parent.gear.GearService)
local ItemService = require(script.Parent.Parent.gear.ItemService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local PlaytimeService = {}

local REWARDS = Config.Playtime.Rewards
local SYNC_EVERY = 10 -- seconds between saving the running clock into PlaySeconds

local notify: RemoteEvent?
local claimed: { [Player]: { [number]: boolean } } = {}
local lastClaim: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function today(): number
	return Config.PlayDay(os.time())
end

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

-- claimed set -> saved data + attribute
local function publish(player: Player)
	local list = {}
	for i in claimed[player] or {} do
		table.insert(list, i)
	end
	table.sort(list)
	local s = table.concat(list, ",")
	DataService.Set(player, "PlayClaimed", s)
	player:SetAttribute("PlaytimeClaimed", s)
end

local function setClock(player: Player, day: number, seconds: number)
	player:SetAttribute("PlaytimeStart", now() - seconds)
	player:SetAttribute("PlaytimeResetAt", (day + 1) * 86400)
end

-- A fresh day: no time played, nothing claimed
local function startDay(player: Player, day: number)
	claimed[player] = {}
	DataService.Set(player, "PlayDay", day)
	DataService.Set(player, "PlaySeconds", 0)
	setClock(player, day, 0)
	publish(player)
end

local function elapsed(player: Player): number
	return now() - (player:GetAttribute("PlaytimeStart") or now())
end

-- Save the running clock into PlaySeconds; roll over at midnight UTC
local function sync(player: Player)
	if not claimed[player] then
		return
	end
	local day = today()
	if DataService.Get(player, "PlayDay") ~= day then
		startDay(player, day)
		say(player, "🎁 New day! Your Playtime Rewards reset.")
		return
	end
	DataService.Set(player, "PlaySeconds", math.floor(elapsed(player)))
end

local function grant(player: Player, r)
	local tier, level = DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel")
	if r.Kind == "Cash" then
		local amount = Config.PlaytimeCash(r.Mult, tier, level)
		DataService.Add(player, "Coins", amount)
		return "🎁 +$" .. Config.Abbrev(amount) .. "!"
	elseif r.Kind == "Item" then
		local item = Config.Items[r.Item]
		if item and ItemService.Give(player, r.Item, r.Amount or 1) then
			return string.format("🎁 %s %s! Drink it from your Items bag.", item.Icon, item.Name)
		end
	elseif r.Kind == "Basket" then
		-- the next COIN basket size for free (2 -> 4 or 4 -> 8). Never a Robux size.
		local _, size = Config.BagUpgradeCost(DataService.Get(player, "BagCapacity"))
		if size then
			DataService.Set(player, "BagCapacity", size)
			return "🎁 Bigger basket! It holds " .. size .. " fruit now."
		end
		local amount = Config.PlaytimeCash(r.Mult or 0.5, tier, level) -- basket already 8+: cash instead
		DataService.Add(player, "Coins", amount)
		return "🎁 +$" .. Config.Abbrev(amount) .. "!"
	elseif r.Kind == "Gear" then
		if GearService.GrantExclusive(player, r.Gear) then
			return "👑 " .. r.Gear .. " unlocked! Only from Playtime Rewards!"
		end
		local amount = Config.PlaytimeCash(r.Mult, tier, level) -- already owned: cash
		DataService.Add(player, "Coins", amount)
		return "🎁 +$" .. Config.Abbrev(amount) .. "!"
	end
	return nil
end

local function allClaimed(player: Player): boolean
	for i = 1, #REWARDS do
		if not claimed[player][i] then
			return false
		end
	end
	return true
end

local function onClaim(player: Player, index: any)
	if typeof(index) ~= "number" or index ~= math.floor(index) or index < 1 or index > #REWARDS then
		return
	end
	local c = claimed[player]
	if not c or c[index] then
		return
	end
	local t = os.clock()
	if lastClaim[player] and t - lastClaim[player] < 0.25 then
		return
	end
	lastClaim[player] = t
	sync(player) -- (also handles a midnight rollover first)
	c = claimed[player]
	if c[index] then
		return
	end
	local r = REWARDS[index]
	if elapsed(player) < r.Minutes * 60 - 1 then
		return -- SERVER-SIDE: not unlocked yet (the client can't fake the clock)
	end
	c[index] = true
	local msg = grant(player, r)
	publish(player)
	if msg then
		say(player, msg)
	end
	if allClaimed(player) then
		task.delay(2, function()
			if player.Parent then
				say(player, "🎁 All of today's gifts claimed! New gifts tomorrow.")
			end
		end)
	end
end

-- Robux "Skip All": claim everything left today
local function skipAll(player: Player): boolean
	if not claimed[player] then
		return false -- not loaded: Roblox will retry the receipt later
	end
	sync(player)
	local c = claimed[player]
	local any = false
	for i, r in REWARDS do
		if not c[i] then
			c[i] = true
			grant(player, r)
			any = true
		end
	end
	if not any then
		-- nothing left today (bought twice?): never take Robux for nothing
		for _, key in Config.Playtime.SkipFallbackItems do
			ItemService.Give(player, key, 1)
		end
		say(player, "🎁 All gifts were already claimed: here are 2 Mega drinks instead!")
	else
		say(player, "🎁 All of today's Playtime Rewards claimed!")
	end
	publish(player)
	return true
end

-- Call right after DataService.Load
function PlaytimeService.OnPlayerAdded(player: Player)
	local day = today()
	if DataService.Get(player, "PlayDay") ~= day then
		startDay(player, day)
		return
	end
	local c = {}
	for n in string.gmatch(DataService.Get(player, "PlayClaimed"), "%d+") do
		local i = tonumber(n)
		if i and REWARDS[i] then
			c[i] = true
		end
	end
	claimed[player] = c
	setClock(player, day, DataService.Get(player, "PlaySeconds"))
	publish(player)
end

-- Call BEFORE DataService.Remove (so the last seconds get saved)
function PlaytimeService.OnPlayerLeaving(player: Player)
	sync(player)
	claimed[player] = nil
	lastClaim[player] = nil
end

-- STUDIO TEST HOOKS: only called by the Studio-only DevCommand in Main
function PlaytimeService.DevSetSeconds(player: Player, seconds: number)
	if claimed[player] then
		setClock(player, today(), seconds)
		sync(player)
	end
end
function PlaytimeService.DevReset(player: Player)
	if claimed[player] then
		startDay(player, today())
	end
end

function PlaytimeService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "ClaimPlaytime"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onClaim)
	MonetizationService.RegisterNamedProduct("PlaytimeSkip", skipAll)
	task.spawn(function()
		while true do
			task.wait(SYNC_EVERY)
			for _, p in Players:GetPlayers() do
				sync(p)
			end
		end
	end)
end

return PlaytimeService
