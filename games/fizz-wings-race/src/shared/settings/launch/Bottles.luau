--!strict
-- Every bottle in the shop.

local Bottles = {}

-- Bottles. A bottle only gives more Fizz per shake; the flight fuel comes from your Fizz level
-- (Config.FizzFuel). WINS prices: about half the wings ladder, so bottles and wings alternate. (The
-- notes below are the OLD Fizz prices.)
-- A price must fit under the Fizz cap (Rebirth: 300 x 1.6^r) of the rebirth it is meant for, because the bar never holds more than the cap.
-- ECONOMY: price = ~0.8 x FizzCap(r) of its rebirth (it does not fit the rebirth before: 0.8 > 1 / 1.6), PerShake x ~1.7 per tier:
--   Glass r0 (250 of 300: the first purchase, ~1 min) · 2L r6 (4K of 5K) · Keg r10 (26K of 33K) · Extinguisher r14 (170K of 216K) · Cooler r18 (1.1M of 1.4M)
--   Golden r22 (7.4M of 9.3M) · Rocket r26 (48M of 61M). Fuel seconds per bottle: Config.Flight.Bottles.
-- Model: ServerStorage.BottleModels.<Id>
Bottles.Bottles = {
	-- The Ids and stats stay (saves keep working), the names are new and 4 drinks were added AFTER the
	-- event bottle (indexes 10-13 so no saved index moves; FizzPadsConfig.BottleTierById gives them the
	-- tiers 9-12 for the multiplier). Icons: ShopArt builders.drink n = index.
	{ Id = "SodaCan", Name = "Fizz Pop", PerShake = 1, Price = 0 },
	{ Id = "GlassBottle", Name = "Frosty Flask", PerShake = 2, Price = 100 }, -- WINS: the tutorial buys it after the first launches
	{ Id = "TwoLiter", Name = "Lime Blaster", PerShake = 3.5, Price = 400 },
	{ Id = "PartyKeg", Name = "Disco Keg", PerShake = 6, Price = 1_500 },
	{ Id = "FireExtinguisher", Name = "Foam Cannon", PerShake = 10, Price = 6_000 },
	{ Id = "WaterCooler", Name = "Arctic Tank", PerShake = 17, Price = 25_000 },
	{ Id = "GoldenSoda", Name = "Golden Nectar", PerShake = 28, Price = 100_000 },
	{ Id = "RainbowRocket", Name = "Rainbow Rocket", PerShake = 48, Price = 400_000 },
	-- EVENT bottles (Event = the Shared.Events name): never sold for Fizz, never on a bottle pad / in a
	-- Robux offer; bought with the event currency in the event shop (Events.<name>.Shop) and kept forever.
	-- Real stats: = Fire Extinguisher.
	{ Id = "PumpkinSpice", Name = "Pumpkin Spice", PerShake = 10, Price = 0, Event = "Halloween" },
	-- the late-game drinks (same ladder: price ~0.8 x FizzCap(r) of its rebirth, ~4 rebirths apart, PerShake x ~1.7): r30 / r34 / r38 / r42
	{ Id = "LavaSurge", Name = "Lava Surge", PerShake = 80, Price = 1_500_000 },
	{ Id = "ToxicBrew", Name = "Toxic Brew", PerShake = 135, Price = 6_000_000 },
	{ Id = "GalaxyJug", Name = "Galaxy Jug", PerShake = 230, Price = 25_000_000 },
	{ Id = "RoyalFizz", Name = "Royal Fizz", PerShake = 390, Price = 100_000_000 },
}

return Bottles
