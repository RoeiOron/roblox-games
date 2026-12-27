--!strict
-- Edit it here; Config.lua requires it.
return {
	TwoXFizz = {
		Id = 2040208433,
		Name = "2x Fizz",
		Price = 99, -- must match Creator Hub
		Description = "Double Fizz from every shake, forever!",
		FizzMult = 2,
	},
	TwoXWins = {
		Id = 2036404888,
		Name = "2x Wins",
		Price = 149,
		Description = "Double Wins from every launch, forever!",
		WinsMult = 2,
	},
	FastAuto = {
		Id = 2037940940,
		Name = "Fast Auto-Shake",
		Price = 149,
		Description = "AUTO shakes twice as fast!",
	},
	PetSlots = {
		Id = 2037964876,
		Name = "+2 Pet Slots",
		Price = 99,
		Description = "Equip 2 more pets!",
	},
	TripleHatch = {
		Id = 2040790341,
		Name = "Triple Hatch",
		Price = 199,
		Description = "Hatch 3 eggs at once!",
	},
	VIP = {
		Id = 2037940941,
		Name = "VIP",
		Price = 249,
		Description = "x1.25 Fizz forever + VIP chat tag!",
		FizzMult = 1.25,
	},
	GoldFountain = {
		Id = 2039542676,
		Name = "Gold Fountain",
		Price = 29,
		Description = "x3 Fizz forever!",
		FountainMult = 3,
	},
	RoseFountain = {
		Id = 2037730859,
		Name = "Rose Fountain",
		Price = 167,
		Description = "x10 Fizz forever!",
		FountainMult = 10,
	},
	DiamondFountain = {
		Id = 0,
		Name = "Diamond Fountain",
		Price = 359,
		Description = "x25 Fizz forever!",
		FountainMult = 25,
	},
	RubyFountain = {
		Id = 2039968650,
		Name = "Ruby Fountain",
		Price = 999,
		Description = "x100 Fizz forever!",
		FountainMult = 100,
	},
	RainbowFountain = {
		Id = 2036290837,
		Name = "Rainbow Fountain",
		Price = 3_999,
		Description = "x1,000 Fizz forever!",
		FountainMult = 1_000,
	},
	AutoRebirth = {
		Id = 2053236685,
		Name = "Auto Rebirth",
		Price = 199,
		Description = "Rebirths for you the moment your bar is full!",
	},
	TitanBundle = {
		Id = 2036752859,
		Name = "Titan Bundle",
		Price = 499,
		Description = "2x Fizz + 2x Wins + Fast Auto + a permanent x3 Fizz bonus!",
		Includes = { "TwoXFizz", "TwoXWins", "FastAuto", "GoldFountain" },
	},
}
