--!strict
-- Robux purchases. The receipt is saved with the profile, so a purchase is granted only once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)
local MarketplaceService = game:GetService("MarketplaceService")

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Parent.players.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)

local Purchases = {}

local function grantProduct(prof: any, productId: number): (boolean, any)
	if productId == Config.Wheel.product then -- lucky wheel spin (35 R$)
		prof.Spins += 1
		return true, { kind = "Spin" }
	end
	for _, b in Config.Shop.Bundles do
		if b.product == productId then
			prof.Gems += b.gems
			prof.CoinBoost = true
			prof.Bought[b.id] = true
			local packs = {}
			for packId, n in b.packs do
				local pk = Config.Pack(packId)
				for _ = 1, n do
					if pk then
						packs[#packs + 1] = Cards.open(prof, pk)
					end
				end
			end
			return true, { kind = "Bundle", id = b.id, gems = b.gems, packs = packs }
		end
	end
	for _, m in Config.Shop.Mythics do
		if m.product == productId then
			local isNew = Cards.give(prof, m.id, 1)
			if not isNew then
				Cards.give(prof, m.id, 4)
			end -- already owned: 5 cards instead
			prof.Bought[m.id] = true
			return true, { kind = "Mythic", id = m.id, new = isNew }
		end
	end
	for _, a in Config.Pics.Animals do
		if a.product and a.product == productId then
			prof.Pics[a.id] = true
			prof.Pic = a.id
			return true, { kind = "PicBought", id = a.id }
		end
	end
	for _, g in Config.Shop.Gems do
		if g.product and g.product == productId then
			prof.Gems += g.amount
			return true, { kind = "Gems", amount = g.amount }
		end
	end
	return false, nil
end
MarketplaceService.ProcessReceipt = function(info: any)
	local p = Players:GetPlayerByUserId(info.PlayerId)
	local prof = p and DataService.get(p)
	if not p or not prof then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local pid = tostring(info.PurchaseId)
	if table.find(prof.Receipts, pid) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local ok, what = grantProduct(prof, info.ProductId)
	if not ok then
		warn("[Shop] unknown product", info.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	table.insert(prof.Receipts, pid)
	while #prof.Receipts > 50 do
		table.remove(prof.Receipts, 1)
	end
	if what and (what.kind == "Gems" or what.kind == "Bundle") then
		Track.econ(p, true, "Gems", what.amount or what.gems or 0, prof.Gems, Track.T.IAP, tostring(info.ProductId))
	end
	Track.custom(p, "RobuxPurchase", 1, tostring(what and what.kind or "?"))
	DataService.save(p)
	Profiles.push(p)
	if what and what.packs then
		for _, res in what.packs do
			Remotes.PackOpened:FireClient(p, res)
		end
	elseif what and what.kind == "Mythic" then
		Remotes.PackOpened:FireClient(
			p,
			{ pack = "Mythic", cards = { { id = what.id, new = what.new, n = if what.new then 1 else 5 } }, tokens = 0 }
		)
	elseif what then
		Remotes.Granted:FireClient(p, what)
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

return Purchases
