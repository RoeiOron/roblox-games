--!strict
-- What growing costs and how prices rise.

local Trees = require(script.Parent.Trees)
local Purchases = require(script.Parent.Purchases)

local Economy = {}

--   * every new tree earns x16 per fruit, every Evolve price is x18 per tree
--     (costs grow a bit faster than income -> each tree takes slightly longer: a new "era")
--   * every Grow level also makes fruit worth x1.6 more (Lv5 = x6.5) -> each upgrade
--     is felt right away, and Evolving is still a big x2+ jump on top of that.
--
-- THE PRICE LADDER (rebalanced): prices only ever go UP.
--   Before, a new tree's first Grow cost just 0.3x the Evolve you had just paid (Candy:
--   Evolve 3.15B, then Grow only 945M = less than ONE basket). Now:
--     Lv1->2 of a new tree = 1.2x the Evolve you just paid  (always more than one basket)
--     then 3 more equal steps (~x2 each) up to that tree's own Evolve price.
--   In "full baskets" every tree now feels the same: ~1.2 -> 1.5 -> 1.9 -> 2.3 -> 2.8 baskets
--   per step (slowly rising for later trees). Apple (the tutorial tree) keeps its own prices.
-- Evolve prices didn't change: Apple->Orange 30K ... Cloud->Candy 3.15B ... Star->Galaxy 331T.
-- Galaxy Lv4->5 ~3Qa. A max Rainbow Galaxy fruit is worth ~1 Qa. Replant pushes into Qi/Sx later.
Economy.Economy = {
	FruitBase = 100, -- Apple fruit, per kg, at Lv1
	FruitPerTier = 16,
	FruitPerLevel = 1.6,
	-- Apple Lv1->2... Lv4->5 (fast on purpose: tutorial). (analytics: 58% left between the first sell and
	-- Lv2): was 500 / 1500 / 4500 / 13500 -> first Grow right after the first sell.
	AppleGrow = { 40, 300, 1200, 5000 },
	EvolveBase = 30000,
	CostPerTier = 18,
	FirstGrowOverEvolve = 1.2, -- a new tree's first Grow = 1.2x the Evolve you just paid
}
Economy.E = Economy.Economy

-- Round a price to 3 significant digits so it reads nicely (36,000 not 35,987)
function Economy.NicePrice(x: number): number
	if x < 1000 then
		return math.floor(x + 0.5)
	end
	local step = 10 ^ (math.floor(math.log10(x)) - 2)
	return math.floor(x / step + 0.5) * step
end

-- Price to evolve from `tier` to the next tier (only at max level).
-- Apple->Orange 30K, Orange->Mango 540K, Mango->Cherry 9.7M ... Star->Galaxy ~331T
-- (tier 10 has no Evolve; its value is only used as the top of Galaxy's Grow ladder)
function Economy.EvolveCost(tier: number): number
	return math.floor(Economy.E.EvolveBase * Economy.E.CostPerTier ^ (tier - 1))
end

-- Price of the NEXT level (level = current level, 1..4). See "THE PRICE LADDER" above.
-- Orange: 36K, 70.8K, 139K, 274K (then Evolve 540K) · Candy: 3.78B, 7.44B, 14.6B, 28.8B (56.7B)
function Economy.GrowCost(tier: number, level: number): number
	if tier <= 1 then
		return Economy.E.AppleGrow[math.clamp(level, 1, 4)]
	end
	local first = Economy.EvolveCost(tier - 1) * Economy.E.FirstGrowOverEvolve
	local step = (Economy.EvolveCost(tier) / first) ^ (1 / 4) -- 4 equal steps up to this tree's Evolve
	return Economy.NicePrice(first * step ^ (level - 1))
end

-- Short big-number text: 1.25K, 3.40M, 7.1B, 2.00T, 1.50Qa, 9.99Qi, Sx, Sp, Oc, No, Dc
local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
function Economy.Abbrev(n: number): string
	if n ~= n then
		return "0"
	end
	local neg = n < 0
	n = math.abs(n)
	if n < 1000 then
		return (neg and "-" or "") .. tostring(math.floor(n))
	end
	local i = math.min(math.floor(math.log10(n) / 3), #SUFFIXES)
	local v = n / 10 ^ (i * 3)
	local s
	if v >= 100 then
		s = string.format("%d", math.floor(v))
	elseif v >= 10 then
		s = string.format("%.1f", math.floor(v * 10) / 10)
	else
		s = string.format("%.2f", math.floor(v * 100) / 100)
	end
	if s:find(".", 1, true) then
		s = s:gsub("0+$", ""):gsub("%.$", "") -- 1.50 -> 1.5, 30.0 -> 30
	end
	return (neg and "-" or "") .. s .. SUFFIXES[i]
end

-- Your next upgrade price (Grow, or Evolve at max level) -> base for cash packs
function Economy.NextUpgradeCost(tier: number, level: number): number
	tier = math.max(1, tier)
	if level < Trees.MaxLevel then
		return Economy.GrowCost(tier, level)
	end
	return Economy.EvolveCost(math.min(tier, Trees.MaxTier - 1))
end

-- the next `n` upgrades (Grow, Grow, ..., Evolve, next tree's Grow ...) added up
function Economy.UpgradesAheadCost(tier: number, level: number, n: number): number
	tier = math.max(1, tier)
	local total = 0
	for _ = 1, n do
		total += Economy.NextUpgradeCost(tier, level)
		if level < Trees.MaxLevel then
			level += 1
		elseif tier < Trees.MaxTier then
			tier += 1
			level = 1
		end
	end
	return total
end

function Economy.CashPackAmount(key: string, tier: number, level: number): number
	local info = Purchases.ProductInfo[key]
	-- the 5K floor is multiplied too, so the packs keep their order even for brand-new players
	local amount = math.floor(math.max(5000, Economy.NextUpgradeCost(tier, level)) * ((info and info.Multiplier) or 1))
	if info and info.Ahead then -- Vault: your next `Ahead` upgrades added up (a whole tree evolution), never less than before
		amount = math.max(amount, math.floor(Economy.UpgradesAheadCost(tier, level, info.Ahead)))
		-- the Vault must always beat buying Bags with the same Robux: Vault >= Bag x (Vault price / Bag
		-- price), plus 20% on top
		local bagInfo = Purchases.ProductInfo.CashMedium
		if bagInfo and key ~= "CashMedium" then
			local bag = Economy.CashPackAmount("CashMedium", tier, level)
			amount = math.max(amount, math.floor(bag * info.RobuxPrice / bagInfo.RobuxPrice * 1.2))
		end
	end
	return amount
end

return Economy
