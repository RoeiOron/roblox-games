--!strict
-- ONE equipped pet at a time (Config.PetSlots = 1), so every bonus is the pet's whole effect (the old
-- numbers were summed over 3 slots). Proposal, to tune with the economy sim: Soda egg 0.15-1.5, Golden
-- egg 0.6-5, event egg 0.3-3.5, specials 1.0 / 1.5. Edit it here; Config.lua requires it.
return {
	FizzyCat = { Name = "Fizzy Cat", Rarity = "Common", Bonus = 0.15 },
	BubbleDog = { Name = "Bubble Dog", Rarity = "Uncommon", Bonus = 0.25 },
	ColaBunny = { Name = "Cola Bunny", Rarity = "Rare", Bonus = 0.45 },
	LimeFox = { Name = "Lime Fox", Rarity = "Epic", Bonus = 0.80 },
	GoldenFizzDragon = { Name = "Golden Fizz Dragon", Rarity = "Legendary", Bonus = 1.50 },

	GoldCat = { Name = "Gold Cat", Rarity = "Common", Bonus = 0.60 },
	GoldDog = { Name = "Gold Dog", Rarity = "Uncommon", Bonus = 1.00 },
	GoldBunny = { Name = "Gold Bunny", Rarity = "Rare", Bonus = 1.50 },
	DiamondFox = { Name = "Diamond Fox", Rarity = "Epic", Bonus = 2.50 },
	RainbowUnicorn = { Name = "Rainbow Unicorn", Rarity = "Legendary", Bonus = 5.00 },

	DailyFizzFox = { Name = "Daily Fizz Fox", Rarity = "Special", Bonus = 1.00 },
	UltraColaCat = { Name = "Ultra Cola Cat", Rarity = "Special", Bonus = 1.50 },

	-- Halloween 2026 (the Haunted Egg, hatched with Pumpkins)
	PumpkinCat = { Name = "Pumpkin Cat", Rarity = "Common", Bonus = 0.30 },
	GhostDog = { Name = "Ghost Dog", Rarity = "Uncommon", Bonus = 0.60 },
	BatBunny = { Name = "Bat Bunny", Rarity = "Rare", Bonus = 1.00 },
	CandyFox = { Name = "Candy Fox", Rarity = "Epic", Bonus = 1.80 },
	JackDragon = { Name = "Jack-o'-Dragon", Rarity = "Legendary", Bonus = 3.50 },
}
