--!strict
-- Starting over at the biggest tree, and what it gives.

local Trees = require(script.Parent.Trees)
local Economy = require(script.Parent.Economy)
local Social = require(script.Parent.Social)

local Replant = {}

-- REPLANT: the endgame rebirth (ReplantService). At the max tree (Galaxy Lv5) you start over from an
-- Apple tree. REPLANT 2.0
--   • cash x1.5 per Replant ON TOP of the last one (x1.5, x2.25, x3.4, x5.1 ...): fruit sales and
--     helper income. (It used to ADD +50% each time, so every new Replant was worth less.)
--   • +15% BASE climb speed per Replant (x1.15, x1.3 ...), added (so climbing never gets silly fast)
--   • Seeds for the Seed Shop (Config.ReplantPerks) + a new tree look (Config.TreeLooks)
-- Starts over: cash, crate cash, the basket's fruit, the tree, and the COIN boots.
-- You keep: pets (+levels, Index), Robux + Golden boots, basket size, decor, styles, drinks, floors,
-- Seeds, perks and tree looks.
Replant.Replant = {
	BonusPerReplant = 0.5, -- cash x(1 + this) per Replant, compounding
	ClimbPerReplant = 0.15,
	SeedsPerReplant = 3, -- per Replant (Replants made before 2.0 were paid out once: ReplantService)
}
function Replant.ReplantMultiplier(replants: number?): number
	return (1 + Replant.Replant.BonusPerReplant) ^ math.max(0, replants or 0)
end
-- What a basket sells for = its fruit value x this. The SAME rules as FruitService.SellAll (x2 Cash
-- pass, x2 Cash drink, friends in the server, Replants), read from the player's attributes, so
-- every screen shows the same number (top bar basket, SELL NOW button).
function Replant.SellMultiplier(player: Player): number
	local m = 1
	if player:GetAttribute("Pass_X2Cash") then
		m *= 2
	end
	if (player:GetAttribute("BoostCashUntil") or 0) > workspace:GetServerTimeNow() then
		m *= 2
	end
	local friends = player:GetAttribute("FriendBoost") or 0
	if friends > 0 then
		m *= 1 + math.min(Social.FriendBoost.Max, Social.FriendBoost.PerFriend * friends)
	end
	return m * Replant.ReplantMultiplier(player:GetAttribute("Replants") or 0)
end
function Replant.ReplantClimbMult(replants: number?): number
	return 1 + Replant.Replant.ClimbPerReplant * math.max(0, replants or 0)
end

-- SEED SHOP (Replant 2.0): permanent perks, bought with the Seeds you get for replanting.
-- Data key ReplantPerks = "SkySteps:1,HeadStart:2". Costs[i] = the price of level i.
Replant.ReplantPerks = {
	{
		Key = "SkySteps",
		Icon = "🧱",
		Name = "Sky Steps",
		Costs = { 2 },
		Desc = "Jump in the air: a block pops up under your feet!",
	},
	{
		Key = "HeadStart",
		Icon = "💵",
		Name = "Head Start",
		Costs = { 2, 4, 6 },
		Tiers = { 3, 4, 5 },
		Desc = "Start every Replant with the cash to reach a bigger tree",
	},
	{
		Key = "KeepBoots",
		Icon = "👟",
		Name = "Keep Boots",
		Costs = { 3, 5, 8 },
		Keep = { 2, 4, 6 },
		Desc = "Keep your first coin boots when you Replant",
	},
	{
		Key = "PetSlot",
		Icon = "🐾",
		Name = "Pet Slot",
		Costs = { 4, 8 },
		Desc = "+1 pet working for you at the same time",
	},
	{
		Key = "FastFruit",
		Icon = "🍎",
		Name = "Fast Fruit",
		Costs = { 2, 4, 6 },
		PerLevel = 0.15,
		Desc = "Fruit grows on your tree +15% faster per level",
	},
}
function Replant.PerkByKey(key: string?)
	for _, p in Replant.ReplantPerks do
		if p.Key == key then
			return p
		end
	end
	return nil
end
-- the level of one perk in a "Key:n,Key2:m" list (0 = not bought)
function Replant.PerkLevel(perks: string?, key: string): number
	for k, n in string.gmatch(perks or "", "([%w_]+):(%d+)") do
		if k == key then
			return tonumber(n) or 0
		end
	end
	return 0
end
-- cash to go from Apple Lv1 to `tier` Lv1 (every Grow + Evolve on the way)
function Replant.CostToReach(tier: number): number
	local total = 0
	for t = 1, math.min(tier, Trees.MaxTier) - 1 do
		for level = 1, Trees.MaxLevel - 1 do
			total += Economy.GrowCost(t, level)
		end
		total += Economy.EvolveCost(t)
	end
	return total
end
function Replant.HeadStartTier(level: number): number -- 0 = no Head Start
	local tiers = Replant.PerkByKey("HeadStart").Tiers
	return level >= 1 and tiers[math.min(level, #tiers)] or 0
end
function Replant.HeadStartCash(level: number): number
	local tier = Replant.HeadStartTier(level)
	return tier > 0 and Replant.CostToReach(tier) or 0
end
function Replant.KeepBootsCount(level: number): number -- how many coin boots a Replant keeps
	local keep = Replant.PerkByKey("KeepBoots").Keep
	return level >= 1 and keep[math.min(level, #keep)] or 0
end
function Replant.FastFruitMult(level: number): number -- tree fruit spawns this many times faster
	return 1 + Replant.PerkByKey("FastFruit").PerLevel * math.max(0, level)
end
function Replant.PetSlotBonus(level: number): number -- extra pets working at once
	return math.max(0, level)
end

-- TREE LOOKS (Replant 2.0): every Replant unlocks a new look for ALL your trees
-- (Main.TreeLooks paints them). Data key TreeLook = the look you picked ("" = Normal);
-- a Replant that unlocks a look switches you to it. Color = its card + sparkles + Sky Steps.
Replant.TreeLooks = {
	{ Key = "Normal", Name = "Normal", Icon = "🌳", Replants = 0, Color = Color3.fromRGB(110, 205, 255) },
	{ Key = "Golden", Name = "Golden", Icon = "✨", Replants = 1, Color = Color3.fromRGB(255, 200, 50) },
	{ Key = "Crystal", Name = "Crystal", Icon = "💎", Replants = 2, Color = Color3.fromRGB(120, 215, 255) },
	{ Key = "Rainbow", Name = "Rainbow", Icon = "🌈", Replants = 3, Color = Color3.fromRGB(255, 110, 200) },
}
function Replant.LookByKey(key: string?)
	if key == nil or key == "" then
		key = "Normal"
	end
	for _, l in Replant.TreeLooks do
		if l.Key == key then
			return l
		end
	end
	return nil
end
-- the newest look unlocked after `replants` Replants
function Replant.NewestLook(replants: number): string
	local best = "Normal"
	for _, l in Replant.TreeLooks do
		if replants >= l.Replants then
			best = l.Key
		end
	end
	return best
end

return Replant
