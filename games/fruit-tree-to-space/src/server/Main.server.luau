--!strict
-- The only server script: starts every service in order and wires up players.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Collision groups: climbers pass through branches/props but still hit the trunk. Divers (in a dive
-- tunnel, Dive) pass through EVERYTHING (the Sky / Space floors included) until the client sets
-- them down just above the ground. Faller: in the air after a jump / letting go of a tree = through
-- branches (TreeDecor), but you LAND on the floors. LayerFloor = the ring around each tree on the Sky
-- / Space floors + the glass cap over its hole: only Climbers (going up through the floor on the
-- trunk) and Divers pass through it. (Before: falling used the Climber group, so any jump on your ring
-- fell through the floor.)
for _, g in { "TreeDecor", "Climber", "Diver", "Faller", "LayerFloor" } do
	pcall(function()
		PhysicsService:RegisterCollisionGroup(g)
	end)
end
PhysicsService:CollisionGroupSetCollidable("Climber", "TreeDecor", false)
PhysicsService:CollisionGroupSetCollidable("Climber", "LayerFloor", false)
PhysicsService:CollisionGroupSetCollidable("Faller", "TreeDecor", false)
for _, other in { "Default", "TreeDecor", "Climber", "Diver", "Faller", "LayerFloor" } do
	PhysicsService:CollisionGroupSetCollidable("Diver", other, false)
end
do
	local world = workspace:FindFirstChild("World")
	local layers = world and world:FindFirstChild("Layers")
	for _, d in layers and layers:GetDescendants() or {} do
		if d:IsA("BasePart") and (d.Name == "RingSeg" or d.Name == "HoleCap") then
			d.CollisionGroup = "LayerFloor"
		end
	end
end

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.data.DataService)
local PlotService = require(script.Parent.plots.PlotService)
local TreeService = require(script.Parent.tree.TreeService)
local FruitService = require(script.Parent.fruit.FruitService)
local ShopService = require(script.Parent.shop.ShopService)
local MonetizationService = require(script.Parent.shop.MonetizationService)
local BaseStyleService = require(script.Parent.plots.BaseStyleService)
local PlantService = require(script.Parent.tree.PlantService)
local DevService = require(script.Parent.dev.DevService)
local LayerService = require(script.Parent.world.LayerService)
local GearService = require(script.Parent.gear.GearService)
local GearToolService = require(script.Parent.gear.GearToolService) -- Speed Coil / Jump Coil / Grapple Hook
local WorldTreeService = require(script.Parent.world.WorldTreeService)
local ItemService = require(script.Parent.gear.ItemService)
local SettingsService = require(script.Parent.data.SettingsService)
local QuickSellService = require(script.Parent.fruit.QuickSellService)
local AnnounceService = require(script.Parent.social.AnnounceService)
local WorldEventService = require(script.Parent.events.WorldEventService)
local CoPlayService = require(script.Parent.social.CoPlayService)
local StreakService = require(script.Parent.rewards.StreakService)
local CodesService = require(script.Parent.rewards.CodesService)
local HelperService = require(script.Parent.pets.HelperService)
local DecorService = require(script.Parent.plots.DecorService)
local AdRewardService = require(script.Parent.rewards.AdRewardService)
local RushService = require(script.Parent.events.RushService)
local BoundsService = require(script.Parent.world.BoundsService)
local PlaytimeService = require(script.Parent.rewards.PlaytimeService)
local MysteryService = require(script.Parent.fruit.MysteryService)
local SellPadService = require(script.Parent.fruit.SellPadService)
local ReplantService = require(script.Parent.tree.ReplantService)
local BadgeAwardService = require(script.Parent.rewards.BadgeAwardService)
local TopGrowersService = require(script.Parent.social.TopGrowersService)
local GoldRushService = require(script.Parent.events.GoldRushService)
local ServerState = require(script.Parent.data.ServerState)
local FunnelService = require(script.Parent.analytics.FunnelService) -- Creator Hub funnels: where do new players stop?
local DiveService = require(script.Parent.world.DiveService) -- money for diving off a tree
local BasketStyleService = require(script.Parent.gear.BasketStyleService) -- basket styles: Seeds + Robux looks
local GiftService = require(script.Parent.rewards.GiftService) -- gifts: pets + drinks
local RagdollService = require(script.Parent.ragdoll.RagdollService) -- ragdoll, punch, grab, PvP toggle, dummies

local remotes = ReplicatedStorage.SkyTree:FindFirstChild("Remotes")
if remotes then
	remotes:Destroy()
end
remotes = Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage.SkyTree
local notify = Instance.new("RemoteEvent") -- server -> client: show a message banner
notify.Name = "Notify"
notify.Parent = remotes

AnnounceService.Start(remotes) -- first: everyone else may announce
DataService.Start()
PlotService.Start()
TreeService.Start()
MonetizationService.Start(remotes)
FruitService.Start()
ShopService.Start(remotes)
BaseStyleService.Start(remotes)
PlantService.Start(remotes)
LayerService.Start(remotes)
GearService.Start(remotes)
GearToolService.Start(remotes)
WorldTreeService.Start(remotes)
ItemService.Start(remotes)
SettingsService.Start(remotes)
QuickSellService.Start(remotes)
SellPadService.Start(remotes) -- yellow SELL pads: step on one = basket sold
ReplantService.Start(remotes) -- the endgame: start over at the max tree (cash x1.5 each, Seed Shop, tree looks, Sky Steps)
WorldEventService.Init(remotes) -- Sky Weather + Server Luck
GoldRushService.Init() -- Gold Rush (Robux): every fruit golden for the whole server
CoPlayService.Start(remotes) -- friend boost + likes
StreakService.Start(remotes)
CodesService.Start(remotes)
HelperService.Start(remotes) -- eggs, helpers, crates
MysteryService.Start(remotes) -- Mystery Fruit reveal remote
DecorService.Start(remotes) -- plot decorations
AdRewardService.Start(remotes) -- rewarded video ads (off until eligible)
RushService.Start(remotes) -- Fruit Rush on the World Tree every ~30 min
BoundsService.Start() -- edge walls on the Sky/Space floors + out-of-map safety net
PlaytimeService.Start(remotes)
BadgeAwardService.Start() -- tree milestone badges
TopGrowersService.Start() -- all-servers Top Growers board on the World Tree
FunnelService.Start()
DiveService.Start(remotes)
BasketStyleService.Start(remotes) -- basket styles
GiftService.Start(remotes) -- gift pets + drinks to players in this server
require(script.Parent.feedback.FeedbackService).Start(remotes) -- free-text notes from players
require(script.Parent.rewards.QuestService).Start(remotes) -- daily quests
require(script.Parent.ragdoll.brain.DummyBrain).Start(RagdollService, remotes) -- living dummies: names, talk, fight back, medics
RagdollService.Start(remotes) -- ragdoll update
local BugService = require(script.Parent.bugs.BugService)
BugService.Start(remotes) -- bugs attack your tree
require(script.Parent.weapons.ToyService).Start(remotes) -- bat + fruit throw
require(script.Parent.weapons.WeaponService).Start(remotes) -- weapons booth: slingshot, bomb, axe, blaster, rocket
require(script.Parent.events.ChristmasService).Start() -- snow, winter sky, World Tree lights, dummy Christmas clothes
local BullyService = require(script.Parent.thieves.BullyService)
BullyService.Start(RagdollService, require(script.Parent.ragdoll.brain.DummyBrain), remotes, PlantService, BugService) -- tree thieves: tutorial, raids (every 2nd bug wave), /bully
DevService.Start()

-- One player per plot: Max Players (Creator Hub > Places > Configure) must equal the plots.
-- (Studio test servers always say 60, so this only checks live servers.)
if not game:GetService("RunService"):IsStudio() and Players.MaxPlayers > Config.MaxPlots then
	warn(
		string.format(
			"[SkyTree] Max Players is %d but there are only %d plots! Set Max Players to %d on Creator Hub (Places > Configure).",
			Players.MaxPlayers,
			Config.MaxPlots,
			Config.MaxPlots
		)
	)
end

local function onPlayerAdded(player: Player)
	if not DataService.Load(player) then
		return -- kicked or left: nothing was loaded, so nothing will be saved over their real save
	end
	SettingsService.OnPlayerAdded(player) -- "Imperial" attribute (m / km or ft / mi)
	StreakService.OnPlayerAdded(player) -- is today's streak reward ready?
	task.spawn(MonetizationService.LoadPasses, player) -- sets Pass_<Key> attributes
	PlaytimeService.OnPlayerAdded(player) -- today's Playtime Rewards continue where you left off
	ReplantService.OnPlayerAdded(player) -- Replant 2.0: Seeds for old Replants (once), on your sign
	local plot = PlotService.Assign(player)
	if not plot then
		player:Kick("This server is full, please join another one!")
		return
	end
	BaseStyleService.OnPlayerReady(player)
	TreeService.Build(player)
	CoPlayService.OnPlayerAdded(player) -- friends here? + likes on your sign
	HelperService.OnPlayerAdded(player) -- crate, offline earnings, egg policy check
	DecorService.OnPlayerAdded(player) -- build your placed decorations
	AdRewardService.OnPlayerAdded(player) -- free drinks left today
	BadgeAwardService.OnPlayerAdded(player) -- badges for trees you've already reached
	FunnelService.OnPlayerAdded(player) -- onboarding + tree progress funnels (new players only)

	-- Always spawn on your own plot
	local function onCharacter(character: Model)
		character:WaitForChild("HumanoidRootPart")
		task.wait()
		character:PivotTo(PlotService.SpawnCFrame(plot))
		PlantService.OnCharacterAdded(player)
		GearService.OnCharacterAdded(player)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

-- Last-second data, written right before the FINAL save. DataService runs this exactly once,
-- on leaving OR on server shutdown (whichever comes first), so nothing is lost either way.
DataService.BeforeRelease(function(player)
	PlaytimeService.OnPlayerLeaving(player) -- today's play time
	HelperService.OnPlayerLeaving(player) -- "last seen" for offline helper earnings
end)

Players.PlayerRemoving:Connect(function(player)
	BaseStyleService.OnPlayerLeaving(player)
	DecorService.OnPlayerLeaving(player) -- take your decorations off the plot
	local plot = PlotService.GetPlot(player)
	DataService.Remove(player) -- BeforeRelease hooks, then the final save (and unlock)
	PlotService.Release(player)
	if plot then
		plot:SetAttribute("TreeHeight", nil)
		LayerService.UpdateCaps(plot) -- tree gone: cover the holes again
	end
end)

-- STUDIO-ONLY test hooks (never exist in the live game): lets tools give coins / set tree ...
--   1) ServerStorage.DevCommand:Invoke(cmd, player, a, b)
--   2) ServerStorage:SetAttribute("DevCmd", '{"cmd":"weather","a":"Rain"}')  (JSON; optional "user")
--      (newer Studio blocks plugin threads from invoking game BindableFunctions; attributes work)
if game:GetService("RunService"):IsStudio() then
	local function runDev(cmd, player, a, b, c)
		if cmd == "coins" then
			DataService.Add(player, "Coins", a)
		elseif cmd == "tree" then
			DataService.Set(player, "TreeTier", a)
			DataService.Set(player, "TreeLevel", b)
			LayerService.OnTierChanged(player, a)
			TreeService.Build(player, "Evolve", 0)
		elseif cmd == "playtime" then -- a = seconds played today
			PlaytimeService.DevSetSeconds(player, a)
		elseif cmd == "playreset" then -- fresh day: no time, nothing claimed
			PlaytimeService.DevReset(player)
		elseif cmd == "item" then -- a = item key, b = amount
			ItemService.Give(player, a, b or 1)
		elseif cmd == "weather" then -- a = event name ("stop" ends it)
			if a == "stop" then
				WorldEventService.Stop()
			else
				WorldEventService.StartByName(a)
			end
		elseif cmd == "streak" then -- a = days since the last claim, b = streak length
			StreakService.DevSet(player, a, b or 0)
		elseif cmd == "helper" then -- a = helper key
			HelperService.DevGive(player, a)
		elseif cmd == "helpers" then -- a = "Buy"/"BuyMany"/"Equip"/"Unequip", b = egg or helper key, c = how many (BuyMany)
			HelperService.DevAction(player, a, b, c)
		elseif cmd == "decor" then -- a = decoration key, b = how many
			DecorService.DevGive(player, a, b)
		elseif cmd == "decors" then -- a = "Buy"/"Place"/"Remove", b, c = its arguments
			DecorService.DevAction(player, a, b, c)
		elseif cmd == "mystery" then -- a = "spawn" (next tree fruit is a Mystery Fruit) / "open" (open one now)
			if a == "open" then
				MysteryService.Open(player, b)
			else
				MysteryService.DevForce(player)
			end -- b = force a kind
		elseif cmd == "rush" then -- a = "start" (b = seconds until it goes live) / "end"
			RushService.Dev(a, b)
		elseif cmd == "ragdoll" then -- a = "me" / "reset" / "dummy" / "land" (b = studs)
			RagdollService.Dev(player, a, b)
		elseif cmd == "bugs" then -- a bug wave on your tree now
			BugService.Dev(player)
		elseif cmd == "bully" then -- a = "tutorial" / "raid" / "stop" / a player name (nil = you), b = count
			BullyService.Dev(player, a, b)
		elseif cmd == "ads" then -- a = true/false: show the ad button in this test
			AdRewardService.DevSetEnabled(a)
		elseif cmd == "shop" then -- a = "Grow" / "Bag" (same as pressing the button)
			ShopService.DevAction(player, a)
		elseif cmd == "pass" then -- a = pass key (Studio: id 0 = granted free, canBuy still checked)
			MonetizationService.PromptNamedPass(player, a)
		elseif cmd == "set" then -- a = data key, b = value (careful!)
			DataService.Set(player, a, b)
		elseif cmd == "receipt" then -- a = product key, b = purchase id: fake a Robux receipt (tests dedupe)
			local decision = MonetizationService.HandleReceipt({
				PlayerId = player.UserId,
				ProductId = Config.Products[a],
				PurchaseId = tostring(b),
				CurrencySpent = 0,
				PlaceIdWherePurchased = game.PlaceId,
			})
			return decision.Name
		elseif cmd == "replant" then -- Replant now (needs the max tree, like the real button)
			return tostring(ReplantService.Replant(player))
		elseif cmd == "savenow" then -- force a save right now
			return tostring(DataService.SaveNow(player))
		elseif cmd == "topgrowers" then -- write my score + redraw the all-servers board now
			return TopGrowersService.DevRefresh(player)
		elseif cmd == "golden" then -- a Golden Egg in every stall right now
			HelperService.StartGolden()
		elseif cmd == "stars" then -- drop a Shooting Star on your plot now
			return tostring(require(script.Parent.fruit.ShootingStarService).Drop(player))
		elseif cmd == "goldrush" then -- start / extend a Gold Rush now (a = "end" stops it)
			if a == "end" then
				ServerState.GoldRushUntil = 0
				workspace:SetAttribute("GoldRushUntil", 0)
			else
				GoldRushService.Start(player)
			end
		elseif cmd == "quest" then -- a = "reset" | "set" (b = "Pick,Sell,Grow") | "bump" (b = key, c = n)
			return tostring(require(script.Parent.rewards.QuestService).Dev(player, a, b, c))
		elseif cmd == "quake" then -- an earthquake right now (every tree's fruit falls)
			return tostring(FruitService.Quake())
		elseif cmd == "lucky" then -- pretend this is a private server (a = false: not)
			ServerState.SetLucky(a ~= false)
		end
		return true
	end
	local dev = Instance.new("BindableFunction")
	dev.Name = "DevCommand"
	dev.OnInvoke = runDev
	dev.Parent = game:GetService("ServerStorage")
	local ss = game:GetService("ServerStorage")
	ss:GetAttributeChangedSignal("DevCmd"):Connect(function()
		local ok, c = pcall(
			game:GetService("HttpService").JSONDecode,
			game:GetService("HttpService"),
			ss:GetAttribute("DevCmd") or ""
		)
		if not ok or type(c) ~= "table" then
			return
		end
		local player = c.user and Players:GetPlayerByUserId(c.user) or Players:GetPlayers()[1]
		if player then
			local okRun, ret = pcall(runDev, c.cmd, player, c.a, c.b, c.c)
			ss:SetAttribute("DevResult", if okRun then (if ret == true then "ok" else tostring(ret)) else tostring(ret))
		end
	end)
end

print("[SkyTree] Server started")
