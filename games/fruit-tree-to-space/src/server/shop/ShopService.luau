--!strict
--[[
	ShopService — purchase requests from the client: "Grow" (level up / evolve) and "Bag"
	(coins double the basket 2 -> 4 -> 8, then the Robux basket passes 16 / 32 / 64).
	(Climb speed is sold as Climbing Boots -> GearService.)
	Also grants the Robux CASH PACKS (Developer Products, amount scales with progress).

	SERVER-SIDE VALIDATION:
	  • the client only sends the item NAME; the server decides the price
	  • checks the item exists, the player can afford it, and it isn't maxed
	  • rate limit so spamming the remote does nothing
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local TreeService = require(script.Parent.Parent.tree.TreeService)
local FruitService = require(script.Parent.Parent.fruit.FruitService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local MonetizationService = require(script.Parent.MonetizationService)
local LayerService = require(script.Parent.Parent.world.LayerService)
local WorldTreeService = require(script.Parent.Parent.world.WorldTreeService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local EvolveChestService = require(script.Parent.Parent.tree.EvolveChestService) -- a prize on every Evolve

local ShopService = {}

local lastPurchase: { [Player]: number } = {}

local notify

local function tryPay(player: Player, cost: number): boolean
	if DataService.Get(player, "Coins") < cost then
		notify(player, "💸 Need $" .. Config.Abbrev(cost - DataService.Get(player, "Coins")) .. " more!")
		return false
	end
	DataService.Add(player, "Coins", -cost)
	return true
end

function notify(player: Player, text: string)
	local remote = ReplicatedStorage.SkyTree.Remotes:FindFirstChild("Notify")
	if remote then
		remote:FireClient(player, text)
	end
end

-- Is this player on (or high up next to) the tree of `plot`? (climbing or standing on top)
local function isOnTree(player: Player, plot: Model): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local center = PlotService.GetCenter(plot)
	local radius, bottom = plot:GetAttribute("TrunkRadius"), plot:GetAttribute("TrunkBottomY")
	if not (root and radius and bottom) then
		return false
	end
	local flat = Vector3.new(root.Position.X - center.X, 0, root.Position.Z - center.Z).Magnitude
	return flat < radius + 10 and root.Position.Y > bottom + 6
end

local function grow(player: Player)
	local tier = DataService.Get(player, "TreeTier")
	local level = DataService.Get(player, "TreeLevel")
	local plot = PlotService.GetPlot(player)
	if not plot or tier < 1 then
		return -- no tree planted yet
	end
	if plot:GetAttribute("Evolving") then
		return -- the old tree is still breaking apart
	end
	-- SERVER-SIDE: no growing/evolving while you're on your own tree (you'd fall inside)
	if isOnTree(player, plot) then
		notify(player, "🧗 Get off your tree first!")
		return
	end

	if level < Config.MaxLevel then
		-- Height upgrade: the tree gets taller from the top
		if not tryPay(player, Config.GrowCost(tier, level)) then
			return
		end
		local before = Config.TreeHeight(tier, level)
		DataService.Set(player, "TreeLevel", level + 1)
		local delta = Config.TreeHeight(tier, level + 1) - before
		FruitService.OnTreeGrew(plot, delta, plot:GetAttribute("FillTopY"))
		TreeService.Build(player, "Grow", delta)
		WorldTreeService.OnHeightChanged(player, before, before + delta)
	elseif tier < Config.MaxTier then
		-- Evolve into the next tree
		if not tryPay(player, Config.EvolveCost(tier)) then
			return
		end
		DataService.Set(player, "TreeTier", tier + 1)
		DataService.Set(player, "TreeLevel", 1)
		AnnounceService.All(
			string.format("🌳 %s's tree evolved into a %s!", player.DisplayName, Config.Trees[tier + 1].Name),
			Config.Trees[tier + 1].FruitColor,
			player
		)
		WorldTreeService.OnHeightChanged(player, Config.TreeHeight(tier, level), Config.TreeHeight(tier + 1, 1))
		FruitService.OnTreeEvolved(plot)
		LayerService.OnTierChanged(player, tier + 1) -- new floor unlocked?
		EvolveChestService.Give(player, tier + 1) -- rolled + given now, revealed after the NEW TREE card
		-- anyone else on this tree is moved safely down to the ground first
		local center = PlotService.GetCenter(plot)
		local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
		for _, other in game:GetService("Players"):GetPlayers() do
			if other ~= player and other.Character and isOnTree(other, plot) then
				local pos = center + toMarket * 42 + Vector3.new(0, 5, 0)
				other.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z)))
				notify(other, "🌳 That tree is evolving - you were moved down!")
			end
		end
		-- 1) clients break the old tree into bits, 2) ~1.6 s later the new one grows
		local old = plot.Tree:FindFirstChild("Tree")
		if old then
			old:SetAttribute("Dissolve", workspace:GetServerTimeNow())
		end
		plot:SetAttribute("Evolving", true)
		task.delay(old and 1.6 or 0, function()
			plot:SetAttribute("Evolving", nil)
			if player.Parent and PlotService.GetPlot(player) == plot then
				TreeService.Build(player, "Evolve", 0)
			end
		end)
	end
end

-- Robux basket pass owned (bought now, or owned on join): the basket becomes that size.
-- max() so a smaller pass never shrinks a bigger basket. BagCapacity is saved, and the
-- pass is re-checked on every join anyway, so the size can never get lost.
local function applyBagPass(player: Player, key: string)
	local size = Config.GamePasses[key].Capacity
	if DataService.Get(player, "BagCapacity") < size then
		DataService.Set(player, "BagCapacity", size)
		notify(player, "🧺 " .. Config.GamePasses[key].Display .. "! Your basket holds " .. size .. " fruit now.")
	end
end

-- Basket button: coins DOUBLE it (2 -> 4 -> 8), after that it opens the next basket pass
local function bag(player: Player)
	local cap = DataService.Get(player, "BagCapacity")
	local cost, size = Config.BagUpgradeCost(cap)
	if cost and size then
		if tryPay(player, cost) then
			DataService.Set(player, "BagCapacity", size)
		end
		return
	end
	local nextPass = Config.NextBagPass(cap)
	if nextPass then
		MonetizationService.ShowInfo(player, "Pass", nextPass) -- ℹinfo card first
	end
end

-- Robux cash packs: amount = Multiplier x your next upgrade price, computed HERE at grant
-- time (the client only shows an estimate). Called by MonetizationService after payment.
local function cashPackGranter(key: string)
	return function(player: Player): boolean
		local amount =
			Config.CashPackAmount(key, DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel"))
		DataService.Add(player, "Coins", amount)
		notify(player, "💰 +$" .. Config.Abbrev(amount) .. "! Thanks for the support!")
		return true
	end
end

local ACTIONS = { Grow = grow, Bag = bag }

local function onPurchase(player: Player, itemName: any)
	if typeof(itemName) ~= "string" or not ACTIONS[itemName] then
		return
	end
	local now = os.clock()
	if lastPurchase[player] and now - lastPurchase[player] < 0.4 then
		return
	end
	lastPurchase[player] = now
	ACTIONS[itemName](player)
end

-- Studio tests only (DevCmd "shop"): run an action as if the button was pressed
function ShopService.DevAction(player: Player, name: string)
	if game:GetService("RunService"):IsStudio() and ACTIONS[name] then
		ACTIONS[name](player)
	end
end

function ShopService.Start(remotes: Folder)
	local purchase = Instance.new("RemoteEvent")
	purchase.Name = "Purchase"
	purchase.Parent = remotes
	purchase.OnServerEvent:Connect(onPurchase)
	for _, key in Config.Bag.Passes do
		MonetizationService.OnPassGranted(key, function(p)
			applyBagPass(p, key)
		end)
		-- SERVER-SIDE: refuse a pass that wouldn't make your basket bigger
		MonetizationService.SetPassCanBuy(key, function(p)
			return DataService.Get(p, "BagCapacity") < Config.GamePasses[key].Capacity
		end)
	end
	for _, key in { "CashSmall", "CashMedium", "CashBig" } do
		MonetizationService.RegisterNamedProduct(key, cashPackGranter(key))
	end

	game:GetService("Players").PlayerRemoving:Connect(function(player)
		lastPurchase[player] = nil
	end)
end

return ShopService
