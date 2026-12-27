--!strict
-- Pets as other services see them. Loads and saves them with the player.

local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local MonetizationService = require(script.Parent.Parent.shop.MonetizationService)

local PetsState = require(script.Parent.PetsState)
local EggShop = require(script.Parent.EggShop)
local EquipPets = require(script.Parent.EquipPets)
local Crates = require(script.Parent.Crates)
local PetGrants = require(script.Parent.PetGrants)
local GoldenEgg = require(script.Parent.GoldenEgg)
local BestPets = require(script.Parent.BestPets)

local HelperService = {}

-- Lifecycle
-- EGGS, once per save: some pets moved to a lower rarity (lower max level), so levels above the new
-- max come down and the copies they used come back; and the floors you had already unlocked count as
-- visited (their eggs stay open for you).
local function migrateV3(player: Player)
	if DataService.Get(player, "EggsV3") == 1 then
		return
	end
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	local lv = PetsState.levels(player)
	local changed = false
	for key, l in lv do
		local max = Config.HelperMaxLevel(key)
		if l > max then
			for x = max, l - 1 do
				owned[key] = (owned[key] or 0) + Config.HelperLevelCost(x)
			end
			lv[key] = max
			changed = true
		end
	end
	if changed then
		DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
		DataService.Set(player, "HelperLevels", PetsState.encodeCounts(lv, Config.HelperOrder))
	end
	for f = 2, math.min(DataService.Get(player, "Layer"), #Config.EggFloors) do
		DataService.ListAdd(player, "FloorsVisited", Config.EggFloors[f].Name)
	end
	DataService.Set(player, "EggsV3", 1)
end

function HelperService.OnPlayerAdded(player: Player)
	-- a Pet Slot bought in the Seed Shop (Replant 2.0) shows at once
	player:GetAttributeChangedSignal("ReplantPerks"):Connect(function()
		PetsState.publish(player)
	end)
	migrateV3(player)
	-- Index: older saves didn't track "found" yet -> everything you own now counts as found
	for key, n in PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers) do
		if n > 0 then
			PetsState.markFound(player, key)
		end
	end
	PetsState.publish(player)
	-- offline earnings (capped by the crate, like online)
	local lastSeen = DataService.Get(player, "LastSeen")
	if lastSeen > 0 then
		local away = math.clamp(os.time() - lastSeen, 0, 7 * 86400)
		local perMin = PetsState.IncomePerMinute(player)
		if perMin > 0 and away > 60 then
			local cap = perMin * Config.CrateCapMinutes
			local v = DataService.Get(player, "CrateValue")
			local newV = math.floor(math.min(cap, v + perMin * away / 60))
			if newV > v then
				DataService.Set(player, "CrateValue", newV)
				-- a big "welcome back" card + arrow to the crate (ComeBack) instead of a small toast: the
				-- offline cash is the reason to come back, so show it off
				local earned = newV - v
				task.delay(4, function()
					if player.Parent then
						player:SetAttribute("WelcomeBackCash", earned)
					end
				end)
			end
		end
	end
	DataService.Set(player, "LastSeen", os.time())
	for _, attr in { "TreeTier", "TreeLevel" } do
		player:GetAttributeChangedSignal(attr):Connect(function()
			PetsState.publish(player)
		end)
	end
	local plot = PlotService.GetPlot(player)
	if plot then
		Crates.crateLabel(plot)
	end
	-- PAID RANDOM ITEMS policy check (eggs here, Server Luck in WorldEventService).
	-- Until we know, and if Roblox can't tell us after 3 tries, we play it SAFE: restricted.
	PetsState.restricted[player] = true
	task.spawn(function()
		local known, isRestricted = false, true
		for attempt = 1, 3 do
			local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
			if ok and info then
				known, isRestricted = true, info.ArePaidRandomItemsRestricted == true
				break
			end
			task.wait(2 * attempt)
		end
		if not player.Parent then
			return
		end
		if not known then
			warn("[Helpers] PolicyService failed for", player.Name, "- paid random items blocked this session")
		end
		PetsState.restricted[player] = isRestricted
		player:SetAttribute("EggsRestricted", isRestricted)
		player:SetAttribute("RandomItemsRestricted", isRestricted)
	end)
end

-- Call BEFORE DataService.Remove (saves when you left, for offline earnings)
function HelperService.OnPlayerLeaving(player: Player)
	DataService.Set(player, "LastSeen", os.time())
end

function HelperService.Start(remotes: Folder)
	PetsState.notify = remotes:WaitForChild("Notify") :: RemoteEvent
	local remote = Instance.new("RemoteEvent")
	remote.Name = "Helpers"
	remote.Parent = remotes
	local hatch = Instance.new("RemoteEvent")
	hatch.Name = "Hatch" -- server -> client: (eggKey, helperKey) play the reveal
	hatch.Parent = remotes
	PetsState.hatchRemote = hatch
	remote.OnServerEvent:Connect(function(player, action, key, amount)
		local t = os.clock()
		if PetsState.last[player] and t - PetsState.last[player] < 0.4 then
			return
		end
		PetsState.last[player] = t
		if action == "Buy" then
			EggShop.buyEgg(player, key)
		elseif action == "BuyMany" then
			EggShop.buyEggs(player, key, amount)
		elseif action == "Equip" then
			EquipPets.equip(player, key)
		elseif action == "Unequip" then
			EquipPets.unequip(player, key)
		elseif action == "LevelUp" then
			EquipPets.levelUp(player, key)
		elseif action == "EquipBest" then
			BestPets.equipBest(player)
		elseif action == "LevelUpAll" then
			BestPets.levelUpAll(player)
		end
	end)
	MonetizationService.OnPassGranted("HelperSlots", PetsState.publish)
	-- ROBUX PETS: owning the pass = owning the pet. Given once: when you buy it, or on join if your save
	-- doesn't have it yet (e.g. bought while a server was down).
	for _, key in Config.RobuxPets do
		MonetizationService.OnPassGranted(Config.Helpers[key].Pass, function(p)
			if not DataService.IsLoaded(p) then
				return
			end
			local owned = PetsState.parseCounts(DataService.Get(p, "Helpers"), Config.Helpers)
			if (owned[key] or 0) < 1 and PetGrants.Grant(p, key) then
				BestPets.equipRobuxPet(p, key)
				if PetsState.hatchRemote then
					PetsState.hatchRemote:FireClient(p, "Robux", key) -- the big reveal (PetsAndEggs)
				end
			end
		end)
	end
	for _, plot in PlotService.GetPlots() do
		Crates.buildCrate(plot)
	end
	workspace:SetAttribute("EggRestockSeconds", Config.EggShop.RestockSeconds)
	-- Golden Egg: the first one 5-10 min after the server starts, then 10-15 min after the last one ENDED
	workspace:SetAttribute("GoldenEggUntil", 0)
	task.spawn(function()
		local G = Config.GoldenEgg
		task.wait(PetsState.rng:NextInteger(G.FirstAfter[1], G.FirstAfter[2]))
		while true do
			if #Players:GetPlayers() > 0 and EggShop.goldenUntil() <= PetsState.now() then
				GoldenEgg.StartGolden()
			end
			task.wait(G.Duration + PetsState.rng:NextInteger(G.MinGap, G.MaxGap)) -- (the gap counts from its end)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		PetsState.last[p] = nil
		PetsState.restricted[p] = nil
	end)
	-- helpers earn into the crate
	task.spawn(function()
		local ticks = 0
		while true do
			task.wait(PetsState.TICK)
			ticks += 1
			if ticks % 20 == 0 then -- once a minute: remember "last seen" (for offline earnings)
				for _, p in Players:GetPlayers() do
					DataService.Set(p, "LastSeen", os.time())
				end
			end
			for _, plot in PlotService.GetPlots() do
				local owner = PlotService.GetOwner(plot)
				if owner then
					local perMin = PetsState.IncomePerMinute(owner)
					if perMin > 0 then
						local cap = perMin * Config.CrateCapMinutes
						local v = DataService.Get(owner, "CrateValue")
						if v < cap then
							DataService.Set(
								owner,
								"CrateValue",
								math.floor(math.min(cap, v + perMin * PetsState.TICK / 60))
							)
						end
					end
					Crates.crateLabel(plot)
				else
					Crates.crateLabel(plot)
				end
			end
		end
	end)
end

HelperService.Cycle = PetsState.Cycle
HelperService.CrateCap = PetsState.CrateCap
HelperService.IncomePerMinute = PetsState.IncomePerMinute
HelperService.DevAction = PetGrants.DevAction
HelperService.Grant = PetGrants.Grant
HelperService.RollEgg = PetGrants.RollEgg
HelperService.TransferPet = PetGrants.TransferPet
HelperService.DevGive = PetGrants.DevGive
HelperService.StartGolden = GoldenEgg.StartGolden

return HelperService
