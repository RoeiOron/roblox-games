--!strict
--[[
	BasketStyleService: BASKET STYLES. The style changes how the basket on your back LOOKS (client
	BackBasket + BasketLook); its size still comes from BagCapacity. Styles:
	Config.BasketStyles. Remote "BasketStyle" (client -> server): ("Equip", key) wear a style you
	own ("Classic" is free for everyone) ("Buy", key) Seeds style: pay its Seeds once, it's yours
	and goes on at once Robux style: opens the info card (MonetizationService.ShowInfo -> BuyPass) A
	Robux style bought IN the game goes on at once (OnPassGranted also runs on join: then nothing
	changes, so your pick stays). Data: BasketStyle, BasketStylesOwned ("Wicker,Picnic").
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local BasketStyleService = {}

local lastAct: { [Player]: number } = {}
local joinedAt: { [Player]: number } = {}
local notify: RemoteEvent? = nil

local function inList(list: string, key: string): boolean
	return ("," .. list .. ","):find("," .. key .. ",", 1, true) ~= nil
end

function BasketStyleService.Owns(player: Player, key: string): boolean
	local st = Config.BasketStyleByKey(key)
	if not st then
		return false
	end
	if st.Pass then
		return MonetizationService.HasPass(player, st.Pass)
	elseif st.Seeds then
		return inList(DataService.Get(player, "BasketStylesOwned") or "", st.Key)
	end
	return true -- Classic
end

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function onAction(player: Player, action: any, key: any)
	if typeof(action) ~= "string" or typeof(key) ~= "string" or #key > 40 then
		return
	end
	if not DataService.IsLoaded(player) then
		return
	end
	local t = os.clock()
	if lastAct[player] and t - lastAct[player] < 0.3 then
		return
	end
	lastAct[player] = t
	local st = Config.BasketStyleByKey(key)
	if not st then
		return
	end
	if BasketStyleService.Owns(player, st.Key) then
		if action == "Equip" or action == "Buy" then
			DataService.Set(player, "BasketStyle", st.Key)
		end
		return
	end
	if action ~= "Buy" then
		return
	end
	if st.Pass then
		MonetizationService.ShowInfo(player, "Pass", st.Pass)
	elseif st.Seeds then
		local seeds = DataService.Get(player, "Seeds") or 0
		if seeds < st.Seeds then
			say(
				player,
				string.format(
					"🌰 %s needs %d Seeds (you have %d). Replant your tree to get Seeds!",
					st.Name,
					st.Seeds,
					seeds
				)
			)
			return
		end
		DataService.Set(player, "Seeds", seeds - st.Seeds)
		local list = DataService.Get(player, "BasketStylesOwned") or ""
		DataService.Set(player, "BasketStylesOwned", list == "" and st.Key or (list .. "," .. st.Key))
		DataService.Set(player, "BasketStyle", st.Key)
		say(player, "🧺 New basket style: " .. st.Name .. "!")
	end
end

function BasketStyleService.Start(remotes: Folder)
	notify = remotes:FindFirstChild("Notify") :: RemoteEvent?
	local remote = Instance.new("RemoteEvent")
	remote.Name = "BasketStyle" -- client -> server: ("Equip", key) / ("Buy", key)
	remote.Parent = remotes
	remote.OnServerEvent:Connect(onAction)

	Players.PlayerAdded:Connect(function(p)
		joinedAt[p] = os.clock()
	end)
	for _, p in Players:GetPlayers() do
		joinedAt[p] = joinedAt[p] or os.clock()
	end
	Players.PlayerRemoving:Connect(function(p)
		lastAct[p] = nil
		joinedAt[p] = nil
	end)

	for _, st in Config.BasketStyles do
		if st.Pass then
			MonetizationService.OnPassGranted(st.Pass, function(p)
				-- bought just now in the game -> wear it at once (on join it only means "you own it":
				-- MonetizationService.LoadPasses sets PassesLoaded when the join check is done)
				if DataService.IsLoaded(p) and p:GetAttribute("PassesLoaded") == true then
					DataService.Set(p, "BasketStyle", st.Key)
					say(p, "🧺 Your " .. st.Name .. " basket is on!")
				end
			end)
		end
	end
end

return BasketStyleService
