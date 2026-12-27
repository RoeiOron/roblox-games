--!strict
-- How much a basket holds, and basket styles.

local Purchases = require(script.Parent.Purchases)

local Baskets = {}

-- Basket (how many fruit you can carry before you must sell)
-- Every upgrade DOUBLES the basket, so each one feels big:
--   COINS: 4 -> 8 | ROBUX passes (bought once, forever): 16 / 32 / 64 start with 4 (was 2 -> 4 $1.2K ->
--   8 $45K). Old saves at 2 or 3 become 4 on join (BagRoundUp).
Baskets.Bag = {
	StartCapacity = 4,
	-- coin steps, in order. 4 -> 8 sits between Apple Lv5 ($5K) and the first Evolve ($30K)
	CoinSteps = {
		{ From = 4, To = 8, Cost = 6000 },
	},
	MaxCoinCapacity = 8, -- coin upgrades stop here; bigger baskets are the passes below
	-- Robux basket passes (keys in Config.GamePasses, each has a Capacity).
	-- You always get the BIGGEST one you own, so buying Giant first is fine.
	Passes = { "BigBasket", "HugeBasket", "GiantBasket" },
	MaxCapacity = 64,
}

-- Next coin step for this basket size: returns cost, newSize (nil = no coin step left)
function Baskets.BagUpgradeCost(capacity: number): (number?, number?)
	for _, s in Baskets.Bag.CoinSteps do
		if s.To > capacity then
			return s.Cost, s.To
		end
	end
	return nil, nil
end

-- Smallest basket pass that is BIGGER than your basket (nil = you're at the top)
function Baskets.NextBagPass(capacity: number): string?
	for _, key in Baskets.Bag.Passes do
		if Purchases.GamePasses[key].Capacity > capacity then
			return key
		end
	end
	return nil
end

-- Old saves used +1 / +5 steps (3..60). Round UP to the new sizes, never down:
-- 3 -> 4, 5..7 -> 8, 8+ stays (old Robux buyers keep what they paid for).
function Baskets.BagRoundUp(capacity: number): number
	if capacity >= Baskets.Bag.MaxCoinCapacity then
		return math.min(capacity, Baskets.Bag.MaxCapacity)
	end
	if capacity <= Baskets.Bag.StartCapacity then
		return Baskets.Bag.StartCapacity
	end
	local _, size = Baskets.BagUpgradeCost(capacity - 1) -- first coin size >= capacity
	return size or Baskets.Bag.MaxCoinCapacity
end

-- BASKET STYLES. The basket on your back keeps its SIZE (BagCapacity) and gets the style's look
-- (client: BackBasket + ReplicatedStorage.SkyTree.BasketLook). Data keys: BasketStyle = the one
-- you wear ("Classic" = the old look: wicker, silver trim at 32, gold at 64), BasketStylesOwned =
-- Seeds styles bought ("Wicker,Picnic"). Seeds styles: pay once (BasketStyleService "Buy"); Robux
-- styles: the game pass in Pass (info card first). Switch any time in Shop > Baskets.
Baskets.BasketStyles = {
	{ Key = "Classic", Name = "Classic", Icon = "🧺", Desc = "Gets silver + gold trim when it grows" },
	{ Key = "Wicker", Name = "Wicker", Icon = "🌾", Seeds = 3, Desc = "Light woven straw" },
	{ Key = "Crate", Name = "Wooden Crate", Icon = "📦", Seeds = 3, Desc = "Old planks + iron bands" },
	{ Key = "Picnic", Name = "Picnic", Icon = "🍉", Seeds = 3, Desc = "Red + white picnic cloth" },
	{ Key = "Golden", Name = "Golden", Icon = "👑", Pass = "BasketGolden", Desc = "Solid gold that sparkles" },
	{
		Key = "Rainbow",
		Name = "Rainbow",
		Icon = "🌈",
		Pass = "BasketRainbow",
		Desc = "Every color + rainbow sparkles",
	},
	{ Key = "Galaxy", Name = "Galaxy", Icon = "🌌", Pass = "BasketGalaxy", Desc = "Deep space full of stars" },
	{ Key = "Candy", Name = "Candy", Icon = "🍭", Pass = "BasketCandy", Desc = "Sweet pink candy stripes" },
	{ Key = "Lava", Name = "Lava", Icon = "🔥", Pass = "BasketLava", Desc = "Hot rock, glowing, on fire" },
}
function Baskets.BasketStyleByKey(key: string?)
	for _, s in Baskets.BasketStyles do
		if s.Key == key then
			return s
		end
	end
	return nil
end
function Baskets.BasketStyleByPass(passKey: string?)
	for _, s in Baskets.BasketStyles do
		if s.Pass ~= nil and s.Pass == passKey then
			return s
		end
	end
	return nil
end

return Baskets
