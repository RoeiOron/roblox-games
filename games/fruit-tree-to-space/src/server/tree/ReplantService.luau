--!strict
--[[
	ReplantService: REPLANT, the endgame rebirth. REPLANT 2.0.

	At the max tree (Config.MaxTier, Config.MaxLevel = Galaxy Lv5) you start over from an Apple tree.
	Every Replant gives, forever:
	  • cash x1.5 ON TOP of the last one (Config.ReplantMultiplier: x1.5, x2.25, x3.4 ...; used by
	    FruitService.SellAll and HelperService income)
	  • +15% BASE climb speed (Config.ReplantClimbMult, used by Config.ClimbSpeed)
	  • Seeds (Config.Replant.SeedsPerReplant) for the SEED SHOP (Config.ReplantPerks):
	      Sky Steps (SkyStepsService + SkySteps), Head Start, Keep Boots,
	      Pet Slot (HelperService), Fast Fruit (FruitService)
	  • a new TREE LOOK for all your trees (Config.TreeLooks: Golden, Crystal, Rainbow; TreeLooks)
	  • Replants on your plot sign and on your tree's label
	The count shows on the leaderboard (leaderstats "Replants").

	  Starts over: coins, crate cash, the fruit in your basket, the tree (Apple Lv1), the COIN boots.
	  Head Start = you start with some cash; Keep Boots = you keep the first few coin boots. You
	  keep: pets (+ levels, Index), Robux + Golden boots, basket size, decor, styles, drinks, floors,
	  Seeds, perks and tree looks.

	Replants made before Replant 2.0 get their Seeds once when the player joins (ReplantV2).

	SERVER-SIDE: the client only ASKS (remotes "Replant" and "SeedShop", from Replant).
	The server checks the max tree, that you're not on your tree, your Seeds and perk levels,
	rate-limits, does the change and saves right away.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local TreeService = require(script.Parent.TreeService)
local FruitService = require(script.Parent.Parent.fruit.FruitService)
local GearService = require(script.Parent.Parent.gear.GearService)
local WorldTreeService = require(script.Parent.Parent.world.WorldTreeService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local SkyStepsService = require(script.Parent.Parent.world.SkyStepsService)
local CoPlayService = require(script.Parent.Parent.social.CoPlayService)

local ReplantService = {}

local COOLDOWN = 3
local SHOP_COOLDOWN = 0.4 -- between Seed Shop clicks
local LOOK_COOLDOWN = 2 -- a new look rebuilds the whole tree
local last: { [Player]: number } = {}
local lastShop: { [Player]: number } = {}
local lastLook: { [Player]: number } = {}
local notify: RemoteEvent? = nil
local onReplant: { (Player, number) -> () } = {} -- other services (badges...) listen here

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

-- climbing, or high up next to the trunk (same rule as ShopService's Grow/Evolve)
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

-- Replants on your plot sign
local function updateSign(player: Player)
	local plot = PlotService.GetPlot(player)
	if plot then
		CoPlayService.RefreshSign(plot)
	end
end

-- "SkySteps:1,HeadStart:2" with one perk set to `level` (in Config.ReplantPerks order)
local function withPerk(perks: string, key: string, level: number): string
	local parts = {}
	for _, p in Config.ReplantPerks do
		local lv = p.Key == key and level or Config.PerkLevel(perks, p.Key)
		if lv > 0 then
			table.insert(parts, p.Key .. ":" .. lv)
		end
	end
	return table.concat(parts, ",")
end

-- COIN boots by number: 1 = the first ones (Leaf Boots), 2 = the next ...
local function ladderIndex(gear): number
	local n = 0
	for _, g in Config.Gear do
		if Config.IsLadderGear(g) then
			n += 1
			if g == gear then
				return n
			end
		end
	end
	return math.huge
end
local function ladderGear(index: number)
	local n = 0
	for _, g in Config.Gear do
		if Config.IsLadderGear(g) then
			n += 1
			if n == index then
				return g
			end
		end
	end
	return nil
end

function ReplantService.OnReplant(fn: (Player, number) -> ())
	table.insert(onReplant, fn)
end

function ReplantService.Replant(player: Player): boolean
	local t = os.clock()
	if last[player] and t - last[player] < COOLDOWN then
		return false
	end
	last[player] = t
	local tier, level = DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel")
	if tier < Config.MaxTier or level < Config.MaxLevel then
		say(player, "🌳 Grow your tree to the very top first!")
		return false
	end
	local plot = PlotService.GetPlot(player)
	if not plot or plot:GetAttribute("Evolving") then
		return false
	end
	if isOnTree(player, plot) then
		say(player, "🧗 Get off your tree first!")
		return false
	end

	local perks = DataService.Get(player, "ReplantPerks")
	local n = DataService.Get(player, "Replants") + 1
	DataService.Set(player, "Replants", n)
	-- Head Start: the cash to reach a bigger tree (0 without the perk)
	DataService.Set(player, "Coins", Config.HeadStartCash(Config.PerkLevel(perks, "HeadStart")))
	DataService.Set(player, "CrateValue", 0)
	DataService.Set(player, "FruitCount", 0)
	DataService.Set(player, "FruitValue", 0)
	DataService.Set(player, "TreeTier", 1)
	DataService.Set(player, "TreeLevel", 1)
	-- Seeds + the newest tree look (before the new tree is built, so it already has it)
	local seeds = Config.Replant.SeedsPerReplant
	DataService.Add(player, "Seeds", seeds)
	local newLook = Config.NewestLook(n)
	local unlocked = newLook ~= Config.NewestLook(n - 1)
	if unlocked then
		DataService.Set(player, "TreeLook", newLook)
	end
	-- the COIN boots start over too (Keep Boots keeps the first few); Robux boots (Rainbow) +
	-- exclusives (Golden) are yours for good. Wearing coin boots you just lost? Switch to the best
	-- pair you still own (or bare feet).
	local keep =
		math.min(DataService.Get(player, "ClimbLevel"), Config.KeepBootsCount(Config.PerkLevel(perks, "KeepBoots")))
	DataService.Set(player, "ClimbLevel", keep)
	local worn = DataService.Get(player, "Trail")
	local wornGear = worn ~= "" and Config.GearByName(Config.MigrateGearName(worn)) or nil
	if wornGear and Config.IsLadderGear(wornGear) and ladderIndex(wornGear) > keep then
		local pick = ""
		for _, g in Config.Gear do -- an owned Robux / Golden pair first
			if not Config.IsLadderGear(g) and GearService.Owns(player, g.Name) then
				pick = g.Name
				break
			end
		end
		if pick == "" and keep > 0 then -- else the best coin boots you kept
			local g = ladderGear(keep)
			pick = g and g.Name or ""
		end
		DataService.Set(player, "Trail", pick)
	end
	GearService.Refresh(player)
	WorldTreeService.OnHeightChanged(player, Config.TreeHeight(tier, level), Config.TreeHeight(1, 1))
	FruitService.OnTreeEvolved(plot) -- the old tree's fruit goes

	-- anyone standing on this tree is moved down to the ground first
	local center = PlotService.GetCenter(plot)
	local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
	for _, other in Players:GetPlayers() do
		if other.Character and isOnTree(other, plot) then
			local pos = center + toMarket * 42 + Vector3.new(0, 5, 0)
			other.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z)))
		end
	end
	-- 1) clients break the Galaxy tree into bits, 2) ~1.6 s later a fresh Apple tree is planted
	local old = plot.Tree:FindFirstChild("Tree")
	if old then
		old:SetAttribute("Dissolve", workspace:GetServerTimeNow())
	end
	plot:SetAttribute("Evolving", true)
	task.delay(old and 1.6 or 0, function()
		plot:SetAttribute("Evolving", nil)
		if player.Parent and PlotService.GetPlot(player) == plot then
			TreeService.Build(player, "Plant")
		end
	end)
	updateSign(player)

	local mult = Config.FormatMult(Config.ReplantMultiplier(n))
	local climb = math.floor((Config.ReplantClimbMult(n) - 1) * 100 + 0.5)
	AnnounceService.All(
		string.format("🌱 %s REPLANTED! Cash x%s + climb +%d%% forever!", player.DisplayName, mult, climb),
		Color3.fromRGB(150, 255, 120),
		player
	)
	local look = Config.LookByKey(newLook)
	say(
		player,
		string.format(
			"🌱 Replant #%d! Cash x%s · climb +%d%% · +%d 🌰 Seeds%s",
			n,
			mult,
			climb,
			seeds,
			unlocked and look and string.format(" · %s %s trees!", look.Icon, look.Name) or ""
		)
	)
	for _, fn in onReplant do
		task.spawn(fn, player, n)
	end
	task.spawn(DataService.SaveNow, player)
	return true
end

-- SEED SHOP

function ReplantService.BuyPerk(player: Player, key: string): boolean
	local perk = Config.PerkByKey(key)
	if not perk then
		return false
	end
	local perks = DataService.Get(player, "ReplantPerks")
	local level = Config.PerkLevel(perks, key)
	if key == "SkySteps" and level == 0 and SkyStepsService.Owns(player) then
		say(player, "🧱 You already have Sky Steps!") -- (the Robux pass)
		return false
	end
	if level >= #perk.Costs then
		say(player, string.format("%s %s is maxed!", perk.Icon, perk.Name))
		return false
	end
	local cost = perk.Costs[level + 1]
	local seeds = DataService.Get(player, "Seeds")
	if seeds < cost then
		say(player, string.format("🌰 You need %d Seeds (you have %d). Replant to get more!", cost, seeds))
		return false
	end
	DataService.Set(player, "Seeds", seeds - cost)
	DataService.Set(player, "ReplantPerks", withPerk(perks, key, level + 1))
	if key == "SkySteps" then
		DataService.Set(player, "SkyStepsOff", 0)
		say(player, "🧱 Sky Steps! Jump, then press Jump again in the air: a block pops up under you!")
	else
		say(
			player,
			string.format(
				"%s %s%s! Yours forever.",
				perk.Icon,
				perk.Name,
				#perk.Costs > 1 and (" Lv " .. (level + 1)) or ""
			)
		)
	end
	task.spawn(DataService.SaveNow, player)
	return true
end

function ReplantService.SetLook(player: Player, key: string): boolean
	local look = Config.LookByKey(key)
	if not look or DataService.Get(player, "Replants") < look.Replants then
		return false
	end
	local current = Config.LookByKey(DataService.Get(player, "TreeLook"))
	if current and current.Key == look.Key then
		return false
	end
	local t = os.clock()
	if lastLook[player] and t - lastLook[player] < LOOK_COOLDOWN then
		return false
	end
	local plot = PlotService.GetPlot(player)
	if not plot or plot:GetAttribute("Evolving") then
		return false
	end
	if isOnTree(player, plot) then
		say(player, "🧗 Get off your tree first!")
		return false
	end
	lastLook[player] = t
	DataService.Set(player, "TreeLook", look.Key == "Normal" and "" or look.Key)
	if DataService.Get(player, "TreeTier") >= 1 then
		TreeService.Build(player) -- the same tree, painted (no grow animation)
	end
	return true
end

-- On join (before the plot / tree are built): Replants made before Replant 2.0 pay out their
-- Seeds once and get their newest look; then goes on the sign.
function ReplantService.OnPlayerAdded(player: Player)
	if DataService.Get(player, "ReplantV2") == 0 then
		local n = DataService.Get(player, "Replants")
		if n > 0 then
			DataService.Add(player, "Seeds", n * Config.Replant.SeedsPerReplant)
			if DataService.Get(player, "TreeLook") == "" then
				DataService.Set(player, "TreeLook", Config.NewestLook(n))
			end
		end
		DataService.Set(player, "ReplantV2", 1)
	end
	task.spawn(function()
		for _ = 1, 50 do -- PlotService.Assign runs right after this
			if not player.Parent then
				return
			end
			if PlotService.GetPlot(player) then
				updateSign(player)
				return
			end
			task.wait(0.2)
		end
	end)
end

function ReplantService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Replant"
	remote.Parent = remotes
	remote.OnServerEvent:Connect(function(player)
		ReplantService.Replant(player)
	end)

	-- Seed Shop: ("Buy", perkKey) / ("Look", lookKey) / ("SkySteps", on: boolean)
	local shop = Instance.new("RemoteEvent")
	shop.Name = "SeedShop"
	shop.Parent = remotes
	shop.OnServerEvent:Connect(function(player, action, arg)
		if typeof(action) ~= "string" then
			return
		end
		local t = os.clock()
		if lastShop[player] and t - lastShop[player] < SHOP_COOLDOWN then
			return
		end
		lastShop[player] = t
		if action == "Buy" and typeof(arg) == "string" then
			ReplantService.BuyPerk(player, arg)
		elseif action == "Look" and typeof(arg) == "string" then
			ReplantService.SetLook(player, arg)
		elseif action == "SkySteps" and typeof(arg) == "boolean" then
			if SkyStepsService.Owns(player) then
				DataService.Set(player, "SkyStepsOff", arg and 0 or 1)
			end
		end
	end)
	SkyStepsService.Start(remotes) -- the Sky Steps blocks other players see

	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
		lastShop[p] = nil
		lastLook[p] = nil
	end)
end

return ReplantService
