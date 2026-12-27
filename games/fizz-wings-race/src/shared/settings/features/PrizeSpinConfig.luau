--!strict
-- The prize wheel the race winner (1st place) spins. Prizes depend on the player's rebirth level.
-- Rewards reuse RewardsService.Grant kinds: Fizz (SecondsOfAuto), Wins (ZoneWinsTimes), Egg, Boost
-- (fizz2x / wins2x). No glide prize.
-- Amount scale: Mult = Brackets[tier].Mult;  Fizz = auto-seconds x Mult;  Wins = zone-wins x Mult.

local PrizeSpinConfig = {}

-- Highest bracket whose MinRebirths <= the player's rebirths (same thresholds as the tier portals 0/8/20/30/40)
PrizeSpinConfig.Brackets = {
	{ MinRebirths = 0, Mult = 1, Egg = "SodaEgg" },
	{ MinRebirths = 8, Mult = 2, Egg = "SodaEgg" },
	{ MinRebirths = 20, Mult = 3, Egg = "GoldenEgg" },
	{ MinRebirths = 30, Mult = 5, Egg = "GoldenEgg" },
	{ MinRebirths = 40, Mult = 8, Egg = "GoldenEgg" },
}

-- Prize templates. Weight = chance share; Tier colours the tile (Common/Rare/Epic/Legendary).
-- Kind "Fizz"/"Wins" scale with Mult; Egg uses the bracket's egg; Boost is fixed.
PrizeSpinConfig.Prizes = {
	{ Id = "fizzS", Kind = "Fizz", SecondsOfAuto = 300, Weight = 26, Tier = "Common" },
	{ Id = "winsS", Kind = "Wins", ZoneWinsTimes = 15, Weight = 26, Tier = "Common" },
	{ Id = "fizzM", Kind = "Fizz", SecondsOfAuto = 900, Weight = 12, Tier = "Rare" },
	{ Id = "winsM", Kind = "Wins", ZoneWinsTimes = 45, Weight = 12, Tier = "Rare" },
	{ Id = "egg", Kind = "Egg", Weight = 9, Tier = "Epic" },
	{ Id = "fizz2x", Kind = "Boost", Boost = "fizz2x", Seconds = 900, Weight = 6, Tier = "Epic" },
	{ Id = "wins2x", Kind = "Boost", Boost = "wins2x", Seconds = 900, Weight = 6, Tier = "Epic" },
	{ Id = "fizzL", Kind = "Fizz", SecondsOfAuto = 3600, Weight = 2, Tier = "Legendary" },
	{ Id = "winsL", Kind = "Wins", ZoneWinsTimes = 180, Weight = 1, Tier = "Legendary" },
}

PrizeSpinConfig.TierColors = {
	Common = Color3.fromRGB(120, 170, 230),
	Rare = Color3.fromRGB(90, 210, 120),
	Epic = Color3.fromRGB(190, 110, 255),
	Legendary = Color3.fromRGB(255, 190, 40),
}

PrizeSpinConfig.TileIcons = { Fizz = "🥤", Wins = "🏆", Egg = "🥚", Boost = "⚡" }

PrizeSpinConfig.StripTiles = 40 -- tiles in the strip
PrizeSpinConfig.WinnerIndex = 32 -- the tile that ends under the pointer
PrizeSpinConfig.SpinSeconds = 4.5
PrizeSpinConfig.AutoClaimSeconds = 15 -- claimed for the player after this long
PrizeSpinConfig.Ui = {
	Title = "🏁 RACE WINNER PRIZE!",
	Claim = "CLAIM",
	Spinning = "Spinning…",
	Got = "You won {label}!",
}

function PrizeSpinConfig.BracketFor(rebirths: number)
	local best = PrizeSpinConfig.Brackets[1]
	for _, b in ipairs(PrizeSpinConfig.Brackets) do
		if rebirths >= b.MinRebirths then
			best = b
		end
	end
	return best
end

return PrizeSpinConfig
