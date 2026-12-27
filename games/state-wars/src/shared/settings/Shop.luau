--!strict
-- Card packs, gem prices, Robux products and daily offers.

local Squad = require(script.Parent.Squad)

local Shop = {}

-- Squad packs (SHOP). Cards are drawn by rarity from every general, unit and base.
Shop.Packs = {
	{
		id = "Blue",
		name = "SQUAD PACK",
		stars = 1,
		gems = 0,
		freeEvery = 4 * 3600,
		cards = 2,
		tokens = 10,
		color = Color3.fromRGB(61, 139, 224),
		odds = { Common = 60, Uncommon = 28, Rare = 10, Epic = 2 },
	},
	{
		id = "Red",
		name = "BIG SQUAD PACK",
		stars = 2,
		gems = 60,
		cards = 4,
		tokens = 30,
		color = Color3.fromRGB(224, 69, 69),
		odds = { Common = 35, Uncommon = 33, Rare = 22, Epic = 9.5, Legendary = 0.5 },
	},
	{
		id = "Orange",
		name = "MEGA SQUAD PACK",
		stars = 3,
		gems = 125,
		cards = 7,
		tokens = 60,
		color = Color3.fromRGB(242, 162, 58),
		odds = { Common = 17, Uncommon = 32, Rare = 32, Epic = 18.5, Legendary = 0.5 },
	}, -- Limited generals (Rex, Nova) are Robux-only, never in packs
}
function Shop.Pack(id: string?)
	for _, p in Shop.Packs do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- SHOP. Robux buys gems / bundles / mythics; gems buy everything else. product = Roblox developer
-- product id
Shop.Shop = {
	Bundles = {
		{
			id = "Starter",
			name = "STARTER PACK",
			robux = 149,
			product = 3718570562,
			gems = 300,
			packs = { Blue = 10 },
			coinBoost = true,
			color = Color3.fromRGB(61, 127, 224),
		},
		{
			id = "Premium",
			name = "PREMIUM PACK",
			robux = 349,
			product = 3718570566,
			gems = 1000,
			packs = { Red = 5 },
			coinBoost = true,
			color = Color3.fromRGB(224, 69, 106),
		},
	},
	Mythics = { { id = "Rex", robux = 349, product = 3718570567 }, { id = "Nova", robux = 349, product = 3718570572 } },
	Gems = {
		{ id = "GemsFree", amount = 5, freeEvery = 24 * 3600 },
		{ id = "Gems50", amount = 50, robux = 25, product = 3718570530 },
		{ id = "Gems300", amount = 300, robux = 129, product = 3718570557, tag = "MOST POPULAR" },
		{ id = "Gems750", amount = 750, robux = 249, product = 3718570558 },
		{ id = "Gems1500", amount = 1500, robux = 449, product = 3718570560, tag = "BEST OFFER" },
	},
	Coins = {
		{ id = "CoinsFree", amount = 360, freeEvery = 24 * 3600 },
		{ id = "Coins480", amount = 480, gems = 50 },
		{ id = "Coins3360", amount = 3360, gems = 300, tag = "MOST POPULAR" },
		{ id = "Coins9000", amount = 9000, gems = 750 },
		{ id = "Coins19200", amount = 19200, gems = 1500, tag = "BEST OFFER" },
	},
	Tokens = {
		{ id = "TokensFree", amount = 15, freeEvery = 24 * 3600 },
		{ id = "Tokens100", amount = 100, gems = 50 },
		{ id = "Tokens630", amount = 630, gems = 300 },
		{ id = "Tokens1750", amount = 1750, gems = 750 },
		{ id = "Tokens3800", amount = 3800, gems = 1500, tag = "BEST OFFER" },
	},
	-- daily offers: 3 cards bundles (rarity, cards, gem price), items picked per player per day
	Offers = {
		{ rarity = "Common", cards = 5, gems = 20 },
		{ rarity = "Uncommon", cards = 5, gems = 50 },
		{ rarity = "Rare", cards = 10, gems = 100 },
	},
}
Shop.CoinBoost = 0.5 -- bundle owners earn +50% coins from battles
function Shop.ShopEntry(id: string?): any
	for _, group in { Shop.Shop.Gems, Shop.Shop.Coins, Shop.Shop.Tokens, Shop.Shop.Bundles } do
		for _, e in group do
			if e.id == id then
				return e
			end
		end
	end
	return nil
end
-- the 3 daily offer items for a player on a given day (same on client and server)
function Shop.DailyOffers(userId: number, day: number): { string }
	local rng = Random.new(userId % 100000 * 1000 + day)
	local out = {}
	for i, o in Shop.Shop.Offers do
		local pool = {}
		for _, it in Squad.AllItems() do
			if it.rarity == o.rarity then
				pool[#pool + 1] = it.id
			end
		end
		out[i] = pool[rng:NextInteger(1, #pool)]
	end
	return out
end

return Shop
