--!strict
--[[
	RewardUtil — one place that GIVES a reward table, so streaks, codes and the group reward
	all work the same way (server only).
	  { Kind = "Cash", Mult = 0.2 }            -> Mult x your next upgrade price
	  { Kind = "Item", Item = "CashShake" }     -> one drink into your Items bag
	  { Items = {...}, Cash = 0.5 } / Bundle    -> several drinks (+ optional cash)
	Returns a short text like "+$2.5B, Mega Cash Shake" for the message.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local ItemService = require(script.Parent.Parent.gear.ItemService)

local RewardUtil = {}

local function giveCash(player: Player, mult: number): string
	local amount = Config.PlaytimeCash(mult, DataService.Get(player, "TreeTier"), DataService.Get(player, "TreeLevel"))
	DataService.Add(player, "Coins", amount)
	return "+$" .. Config.Abbrev(amount)
end

local function giveItem(player: Player, key: string): string?
	if ItemService.Give(player, key, 1) then
		local item = Config.Items[key]
		return item.Icon .. " " .. item.Name
	end
	return nil
end

function RewardUtil.Grant(player: Player, r): string
	local parts = {}
	local cash = (r.Kind == "Cash" and r.Mult) or r.Cash or (r.Kind == "Bundle" and r.Mult) or nil
	if cash and cash > 0 then
		table.insert(parts, giveCash(player, cash))
	end
	if r.Item then
		table.insert(parts, giveItem(player, r.Item))
	end
	for _, key in r.Items or {} do
		table.insert(parts, giveItem(player, key))
	end
	return table.concat(parts, ", ")
end

-- What a reward LOOKS like (same text the client shows on cards), without giving it
function RewardUtil.Describe(r): string
	local parts = {}
	if r.Kind == "Cash" or r.Cash then
		table.insert(parts, "💰 Cash")
	end
	if r.Item and Config.Items[r.Item] then
		table.insert(parts, Config.Items[r.Item].Name)
	end
	for _, key in r.Items or {} do
		if Config.Items[key] then
			table.insert(parts, Config.Items[key].Name)
		end
	end
	return table.concat(parts, " + ")
end

return RewardUtil
