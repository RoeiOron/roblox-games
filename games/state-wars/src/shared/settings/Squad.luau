--!strict
-- Generals, units and bases: rarity, abilities and levels.

local Squad = {}

-- SQUAD: 8 generals, 5 units, 4 bases. Found in packs as cards
-- levelled with cards + upgrade tokens. Rarity sets the card frame colour and the pack odds.
Squad.RarityOrder = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Limited" } -- Limited = Robux-only (never in packs)
Squad.Rarity = {
	Common = Color3.fromRGB(139, 147, 165),
	Uncommon = Color3.fromRGB(47, 174, 71),
	Rare = Color3.fromRGB(61, 127, 224),
	Epic = Color3.fromRGB(163, 63, 224),
	Legendary = Color3.fromRGB(232, 144, 31),
	Limited = Color3.fromRGB(232, 69, 106),
}
-- Generals (the active ability). power(lvl) = power * (1 + grow * (lvl - 1)); fields used by Match/HUD.
--   Boom: power = share of the target garrison destroyed. Zippy: speed bonus. Mama: damage reduction.
--   Gear: production bonus. Frost: enemy speed slow (production slow = half of it). Hex: troops drained per second.
--   Rex: duration of "every troop counts as 2" (power = seconds). Nova: biggest neutral garrison it can take.
Squad.Characters = {
	{
		id = "Boom",
		name = "CAPTAIN BOOM",
		rarity = "Rare",
		color = Color3.fromRGB(240, 138, 36),
		kind = "General",
		ability = "AIR STRIKE",
		abilityDesc = "Bombs the strongest enemy base near you",
		cooldown = 35,
		power = 0.40,
		grow = 0.08,
		cap = 0.9,
		stats = { { "TROOPS DESTROYED", "pct" }, { "COOLDOWN", "cd" } },
	},
	{
		id = "Zippy",
		name = "SCOUT ZIPPY",
		rarity = "Rare",
		color = Color3.fromRGB(70, 184, 90),
		kind = "General",
		ability = "TAILWIND",
		abilityDesc = "All your troops fly faster",
		cooldown = 25,
		duration = 7,
		power = 0.80,
		grow = 0.06,
		stats = { { "SPEED", "+pct" }, { "DURATION", "dur" }, { "COOLDOWN", "cd" } },
	},
	{
		id = "Mama",
		name = "MAMA BEAR",
		rarity = "Epic",
		color = Color3.fromRGB(160, 105, 47),
		kind = "General",
		ability = "BEAR HUG",
		abilityDesc = "All your bases take less damage",
		cooldown = 32,
		duration = 6,
		power = 0.40,
		grow = 0.05,
		cap = 0.75,
		stats = { { "DAMAGE TAKEN", "-pct" }, { "DURATION", "dur" }, { "COOLDOWN", "cd" } },
	},
	{
		id = "Gear",
		name = "PROF. GEARWICK",
		rarity = "Epic",
		color = Color3.fromRGB(79, 143, 240),
		kind = "General",
		ability = "TURBO FACTORY",
		abilityDesc = "Production boost in all your bases",
		cooldown = 35,
		duration = 8,
		power = 1.5,
		grow = 0.06,
		stats = { { "PRODUCTION", "+pct" }, { "DURATION", "dur" }, { "COOLDOWN", "cd" } },
	},
	{
		id = "Frost",
		name = "FROSTBYTE",
		rarity = "Legendary",
		color = Color3.fromRGB(127, 201, 240),
		kind = "General",
		ability = "BLIZZARD",
		abilityDesc = "Enemy troops slow down, enemy production drops",
		cooldown = 32,
		duration = 5,
		power = 0.60,
		grow = 0.04,
		cap = 0.85,
		stats = {
			{ "ENEMY SPEED", "-pct" },
			{ "ENEMY PRODUCTION", "-halfpct" },
			{ "DURATION", "dur" },
			{ "COOLDOWN", "cd" },
		},
	},
	{
		id = "Hex",
		name = "MADAME HEX",
		rarity = "Legendary",
		color = Color3.fromRGB(107, 47, 160),
		kind = "General",
		ability = "HEX",
		abilityDesc = "Strongest enemy base stops producing and loses troops",
		cooldown = 40,
		duration = 6,
		power = 2,
		grow = 0.08,
		stats = { { "TROOPS LOST / SEC", "num" }, { "DURATION", "dur" }, { "COOLDOWN", "cd" } },
	},
	{
		id = "Rex",
		name = "KING REX",
		rarity = "Limited",
		color = Color3.fromRGB(76, 175, 80),
		kind = "General",
		ability = "STAMPEDE",
		abilityDesc = "Every troop you send counts as 2",
		cooldown = 45,
		power = 6,
		grow = 0.04,
		passiveProd = 0.05,
		stats = { { "DURATION", "secs" }, { "COOLDOWN", "cd" }, { "PASSIVE PRODUCTION", "+5%" } },
	},
	{
		id = "Nova",
		name = "COMMANDER NOVA",
		rarity = "Limited",
		color = Color3.fromRGB(42, 47, 107),
		kind = "General",
		ability = "ORBITAL DROP",
		abilityDesc = "Instantly takes the nearest grey base",
		cooldown = 40,
		power = 25,
		grow = 0.05,
		passiveSpeed = 0.05,
		stats = { { "MAX TROOPS TAKEN", "num" }, { "COOLDOWN", "cd" }, { "PASSIVE SPEED", "+5%" } },
	},
}
-- small icon of each ability (rises with the general's shadow from your bases when you use it)
Squad.AbilityIcon = {
	Boom = "💣",
	Zippy = "💨",
	Mama = "🛡️",
	Gear = "⚙️",
	Frost = "❄️",
	Hex = "🔮",
	Rex = "🦖",
	Nova = "🚀",
}
-- Units (how your troops look + a passive). value(lvl) = base + per * (lvl - 1)
Squad.Units = {
	{
		id = "Rookie",
		name = "ROOKIE",
		rarity = "Common",
		kind = "Unit",
		shot = "dot",
		desc = "Starter troop. No bonus.",
		base = 0,
		per = 0,
		stat = "",
	},
	{
		id = "Dasher",
		name = "DASHER",
		rarity = "Common",
		kind = "Unit",
		shot = "drop",
		desc = "Troops move faster",
		base = 0.06,
		per = 0.005,
		stat = "MOVE SPEED",
		fmt = "+pct",
	},
	{
		id = "Bumble",
		name = "BUMBLEBOT",
		rarity = "Uncommon",
		kind = "Unit",
		shot = "hexa",
		desc = "Fewer losses when armies clash mid-air",
		base = 0.12,
		per = 0.01,
		stat = "CLASH LOSSES",
		fmt = "-pct",
	},
	{
		id = "Rock",
		name = "ROCKHEAD",
		rarity = "Rare",
		kind = "Unit",
		shot = "rock",
		desc = "More damage against grey bases",
		base = 0.15,
		per = 0.015,
		stat = "DAMAGE VS GREY",
		fmt = "+pct",
	},
	{
		id = "Ghost",
		name = "GHOSTIE",
		rarity = "Epic",
		kind = "Unit",
		shot = "ghost",
		desc = "Some troops fly through enemy armies untouched",
		base = 0.15,
		per = 0.01,
		stat = "PASS THROUGH",
		fmt = "pct",
	},
}
-- Bases (what your bases look like in the squad + a passive)
Squad.Bases = {
	{
		id = "Outpost",
		name = "OUTPOST",
		rarity = "Common",
		kind = "Base",
		desc = "Production bonus",
		base = 0.04,
		per = 0.005,
		stat = "PRODUCTION",
		fmt = "+pct",
	},
	{
		id = "Bunker",
		name = "BUNKER",
		rarity = "Common",
		kind = "Base",
		desc = "Your first base and every base you capture get extra troops",
		base = 3,
		per = 0.34,
		stat = "EXTRA TROOPS",
		fmt = "+int",
	},
	{
		id = "Watch",
		name = "WATCHTOWER",
		rarity = "Uncommon",
		kind = "Base",
		desc = "Grey zone slows enemy troops and the cannon shoots them",
		base = 1.5,
		per = -0.05,
		stat = "SHOOTS EVERY",
		fmt = "sec",
		range = 6,
		slow = 0.4,
	}, -- range: zone radius in studs; slow: speed lost inside,
	{
		id = "Citadel",
		name = "CITADEL",
		rarity = "Rare",
		kind = "Base",
		desc = "Enemies need more troops to capture your bases",
		base = 0.10,
		per = 0.01,
		stat = "EXTRA DEFENSE",
		fmt = "+pct",
	},
}
Squad.DefaultUnit = "Rookie"
Squad.DefaultBase = "Outpost"
-- old hero ids -> new ones, for saves made before the rename
Squad.HeroRename = { Eagle = "Boom", Nobu = "Zippy", Maximus = "Mama", Louis = "Gear", Zero = "Frost", Mort = "Hex" }

function Squad.Character(id: string?)
	for _, c in Squad.Characters do
		if c.id == id then
			return c
		end
	end
	return nil
end
local itemIndex: { [string]: any } = {}
for _, list in { Squad.Characters, Squad.Units, Squad.Bases } do
	for _, it in list do
		itemIndex[it.id] = it
	end
end
function Squad.Item(id: string?): any
	return if id then itemIndex[id] else nil
end
function Squad.AllItems(): { any }
	local out = {}
	for _, list in { Squad.Characters, Squad.Units, Squad.Bases } do
		for _, it in list do
			out[#out + 1] = it
		end
	end
	return out
end
function Squad.HeroPower(c: any, lvl: number?): number
	local v = c.power * (1 + (c.grow or 0.1) * math.max(0, (lvl or 1) - 1))
	return if c.cap then math.min(v, c.cap) else v
end
function Squad.ItemValue(it: any, lvl: number?): number -- unit/base passive at a level
	return it.base + it.per * math.max(0, (lvl or 1) - 1)
end
Squad.HeroMaxLevel = 10
function Squad.HeroUpgradeCost(lvl: number): (number, number) -- cards, tokens to go lvl -> lvl+1
	return lvl, 10 * lvl
end
-- ghost troops: a fixed pseudo-random subset of each army (same on server and client)
function Squad.IsGhost(squadId: number, u: number, pct: number): boolean
	if pct <= 0 then
		return false
	end
	local h = (squadId * 7919 + u * 104729) % 1009
	return h / 1009 < pct
end

return Squad
