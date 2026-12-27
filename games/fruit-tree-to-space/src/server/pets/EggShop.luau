--!strict
-- Buying and hatching eggs. The server checks the floor, the stock and the price.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)
local ServerState = require(script.Parent.Parent.data.ServerState) -- lucky private server

local PetsState = require(script.Parent.PetsState)

local EggShop = {}

local function boughtThisCycle(player: Player): { [string]: number }
	if DataService.Get(player, "EggCycle") ~= PetsState.Cycle() then
		DataService.Set(player, "EggCycle", PetsState.Cycle())
		DataService.Set(player, "EggBought", "")
	end
	return PetsState.parseCounts(DataService.Get(player, "EggBought"), Config.Eggs)
end

-- Golden Egg: the real end time of the current one (0 = none) and how many you bought in it
function EggShop.goldenUntil(): number
	return math.floor(workspace:GetAttribute("GoldenEggUntil") or 0)
end
local function goldenBought(player: Player): number
	local untilT, n = string.match(DataService.Get(player, "GoldenBought") or "", "^(%d+):(%d+)$")
	if untilT and tonumber(untilT) == EggShop.goldenUntil() then
		return tonumber(n) or 0
	end
	return 0
end

-- Buy `want` eggs at once (1 = a normal hatch, more = multi-hatch). Every number is checked
-- here: the amount is clamped to 1..MaxPerHatch, then to the stock left and to your coins.
function EggShop.buyEggs(player: Player, key: any, want: any)
	local egg = typeof(key) == "string" and Config.Eggs[key]
	if not egg then
		return
	end
	local n = math.floor(tonumber(want) or 1)
	if n ~= n then
		return
	end -- NaN from a bad client
	n = math.clamp(n, 1, Config.EggShop.MaxPerHatch)
	if PetsState.restricted[player] then
		PetsState.say(player, "🥚 Eggs aren't available in your country.")
		return
	end
	-- a floor you've never been to is locked
	local fl = Config.EggFloors[egg.Floor]
	if not Config.FloorVisited(DataService.Get(player, "FloorsVisited"), egg.Floor) then
		PetsState.say(player, "🔒 Go up to the " .. fl.Display .. " floor to unlock its eggs!")
		return
	end
	if not Config.EggShop.AnyStall then -- (old mode) each floor's eggs are sold ON that floor
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root or Config.FloorAtY(root.Position.Y) ~= egg.Floor then
			PetsState.say(player, string.format("%s %s is sold at the %s Egg stall!", egg.Icon, egg.Name, fl.Display))
			return
		end
	end
	local stock, bought, left
	local goldenEnd, goldenHad = 0, 0
	if egg.Golden then
		-- only while a Golden Egg is out (its real end time), Config.GoldenEgg.Stock each
		goldenEnd = EggShop.goldenUntil()
		if goldenEnd <= PetsState.now() then
			PetsState.say(player, "✨ The Golden Egg is gone! Watch for the next one.")
			return
		end
		goldenHad = goldenBought(player)
		left = Config.GoldenEgg.Stock - goldenHad
	elseif Config.EggShop.Unlimited then
		left = Config.EggShop.MaxPerHatch -- no restock, no limit
	else
		stock = Config.EggStock(PetsState.Cycle())
		bought = boughtThisCycle(player)
		left = (stock[key] or 0) - (bought[key] or 0)
	end
	if left <= 0 then
		PetsState.say(
			player,
			egg.Golden and "✨ You got all your Golden Eggs! Watch for the next one."
				or "🥚 Sold out! New eggs at the next restock."
		)
		return
	end
	local price = Config.EggPrice(key)
	local coins = DataService.Get(player, "Coins")
	if coins < price then
		PetsState.say(player, "💸 Need $" .. Config.Abbrev(price - coins) .. " more!")
		return
	end
	n = math.min(n, left, math.floor(coins / price))
	DataService.Add(player, "Coins", -price * n)
	if egg.Golden then
		DataService.Set(player, "GoldenBought", string.format("%d:%d", goldenEnd, goldenHad + n))
	elseif bought then -- (old restock mode only)
		bought[key] = (bought[key] or 0) + n
		DataService.Set(player, "EggBought", PetsState.encodeCounts(bought, Config.EggOrder))
	end

	-- roll every egg; remember which KINDS are new (the summary screen marks them "NEW!")
	local foundBefore = {}
	for k in string.gmatch(DataService.Get(player, "PetsFound") or "", "[^,]+") do
		foundBefore[k] = true
	end
	local owned = PetsState.parseCounts(DataService.Get(player, "Helpers"), Config.Helpers)
	local eq = PetsState.equippedList(player)
	local results, newKinds = {}, {}
	local lucky = ServerState.LuckyFor(player)
	for i = 1, n do
		local helperKey = PetsState.rollHelper(key, lucky)
		results[i] = helperKey
		owned[helperKey] = (owned[helperKey] or 0) + 1
		if not foundBefore[helperKey] then
			foundBefore[helperKey] = true
			table.insert(newKinds, helperKey)
		end
		PetsState.markFound(player, helperKey)
		-- auto-equip into a free slot (new players don't have to find the button)
		if #eq < PetsState.slots(player) then
			table.insert(eq, helperKey)
		end
	end
	DataService.Set(player, "Helpers", PetsState.encodeCounts(owned, Config.HelperOrder))
	DataService.Set(player, "EquippedHelpers", table.concat(eq, ","))
	PetsState.publish(player)
	if PetsState.hatchRemote then
		-- the client plays the reveal: 1 egg = (key, helperKey), many = (key, {results}, {newKinds})
		if n == 1 then
			PetsState.hatchRemote:FireClient(player, key, results[1])
		else
			PetsState.hatchRemote:FireClient(player, key, results, newKinds)
		end
	end
	-- shout out Epic+ hatches: only the 2 rarest kinds, so a big multi-hatch doesn't spam the server
	local shout, seen = {}, {}
	for _, hk in results do
		local h = Config.Helpers[hk]
		if not seen[hk] and Config.Rarities[h.Rarity].Order >= Config.Rarities.Epic.Order then
			seen[hk] = true
			table.insert(shout, hk)
		end
	end
	table.sort(shout, function(a, b)
		return Config.Rarities[Config.Helpers[a].Rarity].Order > Config.Rarities[Config.Helpers[b].Rarity].Order
	end)
	for i = 1, math.min(2, #shout) do
		local h = Config.Helpers[shout[i]]
		task.delay(n == 1 and 2.5 or 4 + i, function() -- after the reveal animation
			AnnounceService.All(
				string.format(
					"%s %s hatched a %s %s!",
					h.Golden and "✨" or h.Icon,
					player.DisplayName,
					h.Rarity:upper(),
					h.Name
				),
				Config.Rarities[h.Rarity].Color,
				player
			)
		end)
	end
end
function EggShop.buyEgg(player: Player, key: any)
	EggShop.buyEggs(player, key, 1)
end

return EggShop
