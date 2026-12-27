--!strict
-- Free daily claims, gem purchases, daily offers and army colours.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local DataService = require(script.Parent.Parent.players.PlayerData)
local Track = require(script.Parent.Parent.analytics.Track)

local Remotes = require(script.Parent.Parent.Remotes)
local Profiles = require(script.Parent.Parent.players.Profiles)
local Cards = require(script.Parent.Parent.squad.Cards)

local Shop = {}

-- cosmetics: buy if not owned, then equip
Remotes.BuyCosmetic.OnServerEvent:Connect(function(p: Player, kind: any, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(kind) ~= "string" or typeof(id) ~= "string" then
		return
	end
	local list = if kind == "Color" then Config.Colors else nil -- Shapes/unit styles removed
	if not list then
		return
	end
	for _, item in list do
		if item.id == id then
			if not prof.Owned[id] then
				if prof.Coins < item.price then
					return
				end
				prof.Coins -= item.price
				Track.econ(p, false, "Coins", item.price, prof.Coins, Track.T.Shop, "Color_" .. id)
				prof.Owned[id] = true
			end
			(prof :: any)[kind] = id
			if kind == "Color" then
				prof.ColorChosen = true
			end
			Profiles.push(p)
			return
		end
	end
end)

-- shop: free daily claims and gem purchases (coins, tokens); Robux items go through ProcessReceipt
Remotes.ShopBuy.OnServerEvent:Connect(function(p: Player, id: any)
	local prof = DataService.get(p)
	if not prof or typeof(id) ~= "string" or prof.Level < Config.Unlocks.Shop then
		return
	end
	local e = Config.ShopEntry(id)
	if not e or e.robux then
		return
	end
	if e.freeEvery then
		if os.time() < (prof.FreeAt[id] or 0) then
			return
		end
		prof.FreeAt[id] = os.time() + e.freeEvery
	else
		if prof.Gems < e.gems then
			return
		end
		prof.Gems -= e.gems
		Track.econ(p, false, "Gems", e.gems, prof.Gems, Track.T.Shop, id)
	end
	local kind = if string.sub(id, 1, 4) == "Gems"
		then "Gems"
		elseif string.sub(id, 1, 5) == "Coins" then "Coins"
		else "Tokens"
	local amount = e.amount
	if kind == "Gems" then
		amount = Config.GiveFreeGems(prof, e.amount)
	else
		(prof :: any)[kind] += e.amount
	end
	Track.econ(
		p,
		true,
		kind,
		amount,
		(prof :: any)[kind],
		if e.freeEvery then Track.T.TimedReward else Track.T.Shop,
		id
	)
	Remotes.Granted:FireClient(p, { kind = kind, amount = amount })
	Profiles.push(p)
end)

-- shop: daily offers (cards of one item for gems), one buy per offer per day
local function today(): number
	return os.time() // 86400
end
Remotes.BuyOffer.OnServerEvent:Connect(function(p: Player, i: any)
	local prof = DataService.get(p)
	if not prof or typeof(i) ~= "number" or prof.Level < Config.Unlocks.Shop then
		return
	end
	local o = Config.Shop.Offers[i]
	if not o then
		return
	end
	if prof.OfferDay ~= today() then
		prof.OfferDay = today()
		prof.OffersBought = {}
	end
	if prof.OffersBought[tostring(i)] or prof.Gems < o.gems then
		return
	end
	local id = Config.DailyOffers(p.UserId, today())[i]
	prof.Gems -= o.gems
	Track.econ(p, false, "Gems", o.gems, prof.Gems, Track.T.Shop, "Offer_" .. tostring(id))
	prof.OffersBought[tostring(i)] = true
	local isNew = Cards.give(prof, id, o.cards)
	Remotes.PackOpened:FireClient(p, { pack = "Offer", cards = { { id = id, new = isNew, n = o.cards } }, tokens = 0 })
	Profiles.push(p)
end)

return Shop
