--!strict
--[[
	EvolveChestService — a prize chest on EVERY Evolve. Config.EvolveChest.

	ShopService calls Give(player, newTier) right after a paid Evolve. The prize is rolled and
	GIVEN at once (it's in your save even if you leave), then after Config.EvolveChest.Delay
	seconds the client plays the reveal: the same show as a Mystery Fruit (Mystery, remote
	"Mystery" with source = "Chest": a gold chest instead of the "?" fruit, and the chest odds).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local HelperService = require(script.Parent.Parent.pets.HelperService)
local DecorService = require(script.Parent.Parent.plots.DecorService)
local AnnounceService = require(script.Parent.Parent.social.AnnounceService)

local EvolveChestService = {}
local C = Config.EvolveChest
local rng = Random.new()

local function pick(list: { any }, weight: (any) -> number): any
	local total = 0
	for _, x in list do
		total += weight(x)
	end
	local r = rng:NextNumber() * total
	for _, x in list do
		r -= weight(x)
		if r < 0 then
			return x
		end
	end
	return list[1]
end

local function rollDecor(): string?
	local rarity = pick({ "Rare", "Epic", "Legendary" }, function(r)
		return C.DecorRarities[r] or 0
	end)
	local keys = {}
	for key, d in Config.Decorations do
		if d.Rarity == rarity then
			table.insert(keys, key)
		end
	end
	if #keys == 0 then
		for key, d in Config.Decorations do
			if d.Rarity ~= "Common" then
				table.insert(keys, key)
			end
		end
	end
	table.sort(keys)
	return keys[rng:NextInteger(1, math.max(#keys, 1))]
end

local function cash(player: Player, mult: number): number
	local amount = Config.PlaytimeCash(mult, DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel"))
	DataService.Add(player, "Coins", amount)
	return amount
end

function EvolveChestService.Give(player: Player, newTier: number)
	local reward = pick(C.Rewards, function(r)
		return r.Pct
	end)
	if newTier == 2 and (DataService.Get(player, "Replants") or 0) == 0 then
		for _, r in C.Rewards do
			if r.Kind == C.FirstEvolve then
				reward = r
			end -- the very first Evolve: a pet!
		end
	end

	local result
	if reward.Kind == "Egg" then
		local egg = Config.FreeEggFor(DataService.Get(player, "FloorsVisited"))
		local key = HelperService.RollEgg(egg, player)
		if key and HelperService.Grant(player, key, "Evolve Chest") then
			local h = Config.Helpers[key]
			result = {
				kind = "Pet",
				pet = key,
				rarity = h.Rarity,
				title = h.Name .. "!",
				sub = "Free " .. Config.Eggs[egg].Name .. " hatch!",
			}
		else
			reward = C.Rewards[1] -- (no pet possible: cash instead)
		end
	elseif reward.Kind == "Decor" then
		local key = rollDecor()
		local d = key and Config.Decorations[key]
		if d and DecorService.Give(player, key) then
			local rar = Config.Rarities[d.Rarity]
			result = {
				kind = "Decor",
				icon = d.Icon,
				title = d.Name .. "!",
				sub = string.upper(d.Rarity) .. " decoration · place it at the Styles stall",
				color = rar and rar.Color or Color3.fromRGB(120, 200, 255),
			}
			if d.Rarity == "Legendary" then
				task.delay(C.Delay + 3, function()
					AnnounceService.All(
						string.format(
							"%s %s found a LEGENDARY %s in an Evolve Chest!",
							d.Icon,
							player.DisplayName,
							d.Name
						),
						rar and rar.Color,
						player
					)
				end)
			end
		else
			reward = C.Rewards[1]
		end
	end
	if reward.Kind == "Cash" or reward.Kind == "Jackpot" then
		local amount = cash(player, reward.Mult)
		local jackpot = reward.Kind == "Jackpot"
		result = {
			kind = reward.Kind,
			icon = reward.Icon,
			title = "+$" .. Config.Abbrev(amount),
			sub = jackpot and "JACKPOT!" or "Cash pile!",
			color = jackpot and Color3.fromRGB(255, 200, 40) or Color3.fromRGB(90, 220, 90),
		}
	end

	if result then
		result.source = "Chest"
		task.delay(C.Delay, function()
			local remote = ReplicatedStorage.SkyTree.Remotes:FindFirstChild("Mystery")
			if remote and player.Parent then
				remote:FireClient(player, result)
			end
		end)
	end
end

return EvolveChestService
