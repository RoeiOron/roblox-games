--!strict
-- Gifts, streaks, codes, badges and chests.

local Economy = require(script.Parent.Economy)

local Rewards = {}

-- PLAYTIME REWARDS ("Gifts"): 12 gifts per DAY. Your play time today is saved, so leaving
-- and coming back keeps your progress. Everything resets at midnight UTC.
-- Fast at first (every 2-3 min), then the gaps grow, last one at 2 hours.
-- Kind: "Cash" (Mult x your next upgrade price), "Item" (a drink into your bag),
--       "Basket" (next coin basket size for free; Cash fallback at 8+), "Gear" (exclusive boots; Cash fallback if owned).
-- Cash is a SMALL share of your next upgrade: a nice push, never a skip of the early game.
-- Skip All = Robux product (claims today's remaining gifts).
Rewards.Playtime = {
	SkipRobuxPrice = 99,
	SkipImage = 78106470050076, -- the Robux item picture (Creator Hub)
	Rewards = {
		{ Minutes = 2, Kind = "Cash", Mult = 0.1 },
		{ Minutes = 4, Kind = "Item", Item = "ClimbSoda" },
		{ Minutes = 6, Kind = "Cash", Mult = 0.15 },
		{ Minutes = 9, Kind = "Item", Item = "CashShake" },
		{ Minutes = 13, Kind = "Cash", Mult = 0.25 },
		{ Minutes = 18, Kind = "Item", Item = "ClimbSoda" },
		{ Minutes = 25, Kind = "Cash", Mult = 0.35 },
		{ Minutes = 35, Kind = "Item", Item = "MegaCashShake" },
		{ Minutes = 50, Kind = "Basket", Mult = 0.5 }, -- Mult = cash fallback if your basket is 8+
		{ Minutes = 70, Kind = "Cash", Mult = 0.6 },
		{ Minutes = 95, Kind = "Item", Item = "MegaClimbSoda" },
		{ Minutes = 120, Kind = "Gear", Gear = "Golden Boots", Mult = 1.5 },
	},
	-- bought Skip All with nothing left today? You get these instead
	SkipFallbackItems = { "MegaCashShake", "MegaClimbSoda" },
}
-- (the "Skip All" Developer Product id is Config.Products.PlaytimeSkip, further down)

-- Cash a Cash-type playtime reward gives right now (server recomputes at claim time).
-- Small floor only (the old $1,000 floor was 2x a new player's first upgrade!).
function Rewards.PlaytimeCash(mult: number, tier: number, level: number): number
	return math.max(25, math.floor(Economy.NextUpgradeCost(tier, level) * mult))
end

-- Playtime day number (UTC). Server and client agree because both use Unix time.
function Rewards.PlayDay(unixTime: number): number
	return math.floor(unixTime / 86400)
end

-- DAILY LOGIN STREAK (StreakService): come back every day (UTC) for a 7-day calendar.
-- Miss a day -> back to Day 1. After Day 7 it starts over (the streak number keeps going).
-- Kinds: "Cash" (Mult x next upgrade price), "Item" (one drink), "Bundle" (drinks + cash)
Rewards.Streak = {
	Rewards = {
		{ Kind = "Cash", Mult = 0.2 },
		{ Kind = "Item", Item = "CashShake" },
		{ Kind = "Item", Item = "ClimbSoda" },
		{ Kind = "Cash", Mult = 0.35 },
		{ Kind = "Item", Item = "MegaClimbSoda" },
		{ Kind = "Item", Item = "MegaCashShake" },
		{ Kind = "Bundle", Items = { "MegaCashShake", "MegaClimbSoda" }, Mult = 0.75 },
	},
}

-- CODES (CodesService): typed in the Codes window, each works once per player.
-- Add new ones here for updates / likes goals. Codes are NOT case sensitive.
-- Rewards: Cash = Mult x next upgrade price, Items = list of drinks, Eggs = free egg hatches.
Rewards.Codes = {
	RELEASE = { Cash = 0.5, Items = { "MegaCashShake" } },
	-- the new-player code in the game description: cash + 2 drinks + 2 starter eggs
	NEWPLAYER = { Cash = 1, Items = { "CashShake", "ClimbSoda" }, Eggs = { "SproutEgg", "JungleEgg" } },
	SKYHIGH = { Items = { "ClimbSoda", "CashShake" } },
}
-- the likes goal shown on the board at spawn (update by hand when it's reached + add a code)
Rewards.LikesGoal = { Goal = 1000, Reward = "a new code with Mega drinks!" }
-- Roblox group: joining gives a one-time reward. 0 = no group yet (create one, put its id here)
Rewards.Group = { Id = 672775829, Items = { "MegaCashShake", "MegaClimbSoda" } } -- "Grow a Tree to SPACE" community

-- BADGES (BadgeAwardService): given when your tree reaches a tree number (Tier). A Replant
-- counts as having reached them all. Ids from Creator Hub (Associated Items > Badges).
Rewards.Badges = {
	{ Key = "Planted", Tier = 1, Id = 1946822943757150 }, -- "Planted Your First Tree"
	{ Key = "FirstEvolve", Tier = 2, Id = 1354218344311675 }, -- Orange Tree
	{ Key = "AboveClouds", Tier = 5, Id = 3501997014988411 }, -- Cloud Tree (the Sky floor)
	{ Key = "SpaceExplorer", Tier = 8, Id = 2115893137612686 }, -- Moon Tree (Space)
	{ Key = "GalaxyGrower", Tier = 10, Id = 1626266152698085 }, -- Galaxy Tree
}

-- SHOOTING STARS (ShootingStarService): during a Meteor Shower, stars fall on every
-- player's plot. Run to yours and grab it before it fades (only the plot's owner can). Free.
Rewards.ShootingStar = {
	Weather = "Meteors", -- the weather that drops them
	PerPlayer = 2, -- stars per player per Meteor Shower
	Lifetime = 60, -- seconds a star stays on the ground before it fades away
	FallTime = 1.6, -- seconds the fall from the sky takes
	MinRadius = 20, -- where it lands: studs from the middle of your plot
	MaxRadius = 54,
	Reward = { Kind = "Cash", Mult = 0.3 }, -- x your next upgrade price
	BonusChance = 0.25, -- and sometimes a Mega drink on top
	BonusItems = { "MegaCashShake", "MegaClimbSoda" },
}

-- EVOLVE CHEST: EVERY Evolve gives a chest with a random prize (EvolveChestService). It opens after
-- the "NEW TREE!" reveal with the Mystery Fruit show (Mystery), odds included.
--   Cash / Jackpot: Mult x your next upgrade price (Config.PlaytimeCash) · Egg: a free hatch from
--   your best egg (like Mystery Fruit) · Decor: a Rare+ plot decoration (DecorRarities).
--   Your FIRST Evolve always gives a pet (FirstEvolve).
Rewards.EvolveChest = {
	Delay = 6, -- seconds after the Evolve, so the "NEW TREE!" card plays first
	Rewards = {
		{ Kind = "Cash", Pct = 45, Mult = 0.35, Icon = "💰", Name = "Cash pile" },
		{ Kind = "Egg", Pct = 30, Icon = "🥚", Name = "Free pet hatch from your best egg" },
		{ Kind = "Decor", Pct = 20, Icon = "🏡", Name = "Rare+ plot decoration" },
		{ Kind = "Jackpot", Pct = 5, Mult = 1.2, Icon = "💎", Name = "JACKPOT (a whole upgrade of cash)" },
	},
	FirstEvolve = "Egg",
	DecorRarities = { Rare = 70, Epic = 25, Legendary = 5 },
}

return Rewards
