--!strict
--[[
	DecorService — PLOT DECORATIONS (status items, no stats).

	• SHOP: opened at the Styles stall ("Decor" tab). The stock rotates every
	  Config.DecorRestockSeconds for everyone (Config.DecorStock(cycle): same in every server),
	  so a rare piece showing up is an event. Each player may buy the stock once per restock.
	• PLACE: Config.DecorSpots are fixed spots on the free side/front/back of every plot.
	  Owned ("Decor" = "Bench:2") vs placed ("DecorPlaced" = "1:Bench,3:Gnome"): you can place
	  as many of a kind as you own; removing one puts it back in your inventory.
	• The SERVER builds the props in your runtime plot -> every visitor sees them.
	  Epic/Legendary purchases are announced to the server (status!).

	SERVER-SIDE VALIDATION (remote "Decor", rate limited):
	  ("Buy", key)          known item, in stock this restock, not bought out, tier high enough,
	                        enough coins
	  ("Place", spot, key)  spot is a real spot number, you own a free copy of key
	  ("Remove", spot)      spot is a real spot number
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.PlotService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local DecorModels = require(script.Parent.DecorModels)

local DecorService = {}

local notify: RemoteEvent?
local last: { [Player]: number } = {}
local folders: { [Model]: Folder } = {}

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

function DecorService.Cycle(): number
	return math.floor(workspace:GetServerTimeNow() / Config.DecorRestockSeconds)
end

-- "Key:2,Key2:1" <-> table (unknown keys dropped)
local function parseCounts(s: string): { [string]: number }
	local t = {}
	for key, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		if Config.Decorations[key] then
			t[key] = tonumber(n)
		end
	end
	return t
end
local function encodeCounts(t: { [string]: number }): string
	local parts = {}
	for _, key in Config.DecorOrder do
		if (t[key] or 0) > 0 then
			table.insert(parts, key .. ":" .. t[key])
		end
	end
	return table.concat(parts, ",")
end
-- "1:Bench,3:Gnome" <-> { [1] = "Bench", [3] = "Gnome" }
local function parsePlaced(s: string): { [number]: string }
	local t = {}
	for i, key in string.gmatch(s or "", "(%d+):([%w_]+)") do
		i = tonumber(i)
		if Config.DecorSpots[i] and Config.Decorations[key] then
			t[i] = key
		end
	end
	return t
end
local function encodePlaced(t: { [number]: string }): string
	local parts = {}
	for i = 1, #Config.DecorSpots do
		if t[i] then
			table.insert(parts, i .. ":" .. t[i])
		end
	end
	return table.concat(parts, ",")
end

-- Props in the world
local function render(plot: Model)
	local folder = folders[plot]
	if not folder then
		return
	end
	folder:ClearAllChildren()
	local owner = PlotService.GetOwner(plot)
	if not owner then
		return
	end
	local center = PlotService.GetCenter(plot)
	for i, key in parsePlaced(DataService.Get(owner, "DecorPlaced")) do
		local model = DecorModels.Build(key)
		local cf = Config.DecorSpotCFrame(center, i)
		if model and cf then
			model:SetAttribute("Spot", i)
			model:PivotTo(cf)
			model.Parent = folder
		end
	end
end

local function renderFor(player: Player)
	local plot = PlotService.GetPlot(player)
	if plot then
		render(plot)
	end
end

-- Actions
local function boughtThisCycle(player: Player): { [string]: number }
	if DataService.Get(player, "DecorCycle") ~= DecorService.Cycle() then
		DataService.Set(player, "DecorCycle", DecorService.Cycle())
		DataService.Set(player, "DecorBought", "")
	end
	return parseCounts(DataService.Get(player, "DecorBought"))
end

local function buy(player: Player, key: any)
	local d = typeof(key) == "string" and Config.Decorations[key]
	if not d then
		return
	end
	local tier, level = DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel")
	if tier < Config.Unlocks.StylesDecor then -- decorations unlock with the tree (first 5 minutes)
		say(player, "🔒 Decorations unlock at the " .. Config.Trees[Config.Unlocks.StylesDecor].Name .. "!")
		return
	end
	if tier < (d.MinTier or 1) then
		say(player, "🔒 Grow your tree further to unlock the " .. d.Name .. "!")
		return
	end
	local stock = Config.DecorStock(DecorService.Cycle())
	local bought = boughtThisCycle(player)
	if (bought[key] or 0) >= (stock[key] or 0) then
		say(player, "🌻 Sold out! New decorations at the next restock.")
		return
	end
	local price = Config.DecorPrice(key, tier, level)
	local coins = DataService.Get(player, "Coins")
	if coins < price then
		say(player, "💸 Need $" .. Config.Abbrev(price - coins) .. " more!")
		return
	end
	DataService.Add(player, "Coins", -price)
	bought[key] = (bought[key] or 0) + 1
	DataService.Set(player, "DecorBought", encodeCounts(bought))
	local owned = parseCounts(DataService.Get(player, "Decor"))
	owned[key] = (owned[key] or 0) + 1
	DataService.Set(player, "Decor", encodeCounts(owned))

	-- auto-place on the first free spot, so it shows up right away
	local placed = parsePlaced(DataService.Get(player, "DecorPlaced"))
	local spotText = ""
	for i = 1, #Config.DecorSpots do
		if not placed[i] then
			placed[i] = key
			DataService.Set(player, "DecorPlaced", encodePlaced(placed))
			renderFor(player)
			spotText = " It's on spot " .. i .. "!"
			break
		end
	end
	say(player, d.Icon .. " Bought a " .. d.Name .. "!" .. spotText)
	if Config.Rarities[d.Rarity].Order >= Config.Rarities.Epic.Order then
		AnnounceService.All(
			string.format("%s %s got a %s %s for their plot!", d.Icon, player.DisplayName, d.Rarity:upper(), d.Name),
			Config.Rarities[d.Rarity].Color,
			player
		)
	end
end

local function place(player: Player, spot: any, key: any)
	if typeof(spot) ~= "number" or spot ~= spot or not Config.DecorSpots[spot] then
		return
	end
	if typeof(key) ~= "string" or not Config.Decorations[key] then
		return
	end
	local owned = parseCounts(DataService.Get(player, "Decor"))
	local placed = parsePlaced(DataService.Get(player, "DecorPlaced"))
	local inUse = 0
	for i, k in placed do
		if k == key and i ~= spot then
			inUse += 1
		end
	end
	if (owned[key] or 0) <= inUse then
		say(player, "🌻 All your " .. Config.Decorations[key].Name .. "s are already placed.")
		return
	end
	placed[spot] = key -- replacing a prop puts the old one back in your inventory
	DataService.Set(player, "DecorPlaced", encodePlaced(placed))
	renderFor(player)
end

local function remove(player: Player, spot: any)
	if typeof(spot) ~= "number" or not Config.DecorSpots[spot] then
		return
	end
	local placed = parsePlaced(DataService.Get(player, "DecorPlaced"))
	if placed[spot] then
		placed[spot] = nil
		DataService.Set(player, "DecorPlaced", encodePlaced(placed))
		renderFor(player)
	end
end

local function handle(player: Player, action: any, a: any, b: any)
	if action == "Buy" then
		buy(player, a)
	elseif action == "Place" then
		place(player, a, b)
	elseif action == "Remove" then
		remove(player, a)
	end
end

-- Lifecycle
function DecorService.OnPlayerAdded(player: Player)
	renderFor(player)
end

-- Call BEFORE PlotService.Release (clears the props off the plot)
function DecorService.OnPlayerLeaving(player: Player)
	local plot = PlotService.GetPlot(player)
	if plot and folders[plot] then
		folders[plot]:ClearAllChildren()
	end
	last[player] = nil
end

-- STUDIO TEST HOOKS
function DecorService.DevAction(player: Player, action: string, a: any, b: any)
	handle(player, action, a, b)
end
function DecorService.DevGive(player: Player, key: string, n: number?)
	if not Config.Decorations[key] then
		return
	end
	local owned = parseCounts(DataService.Get(player, "Decor"))
	owned[key] = (owned[key] or 0) + (n or 1)
	DataService.Set(player, "Decor", encodeCounts(owned))
end
-- GIVE a decoration for free (Evolve Chest). It lands in your owned decor, ready to place.
function DecorService.Give(player: Player, key: string): boolean
	if not Config.Decorations[key] then
		return false
	end
	DecorService.DevGive(player, key, 1)
	return true
end

function DecorService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Decor"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(function(player, action, a, b)
		local t = os.clock()
		if last[player] and t - last[player] < 0.3 then
			return
		end
		last[player] = t
		handle(player, action, a, b)
	end)
	for _, plot in PlotService.GetPlots() do
		local f = Instance.new("Folder")
		f.Name = "PlacedDecor"
		f.Parent = plot
		folders[plot] = f
	end
	workspace:SetAttribute("DecorRestockSeconds", Config.DecorRestockSeconds)
end

return DecorService
