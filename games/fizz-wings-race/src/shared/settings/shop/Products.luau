--!strict
-- Edit it here; Config.lua requires it.
local Training = require(script.Parent.Parent.features.TrainingConfig)
local FizzPads = require(script.Parent.Parent.features.FizzPadsConfig)

local P: { [string]: any } = {
	-- Fizz Packs are bar fills: amount = CapFraction x the current Fizz cap (clamped to the cap)
	FizzPackS = {
		Id = 3720045290,
		Name = "Fizz Pack S",
		Price = 29,
		Kind = "Fizz",
		Size = 1,
		CapFraction = 0.25,
		LevelShare = 0.275,
	},
	FizzPackM = {
		Id = 3720045414,
		Name = "Fizz Pack M",
		Price = 67,
		Kind = "Fizz",
		Size = 5,
		CapFraction = 0.6,
		LevelShare = 1.1,
	},
	FizzPackL = {
		Id = 3720045497,
		Name = "Fizz Pack L",
		Price = 149,
		Kind = "Fizz",
		Size = 25,
		CapFraction = 1.0,
		LevelShare = 5.5,
	},
	-- Cover = how much of your NEXT wings the pack pays (Formulas.WinsPackAmount): S 40%, M the next
	-- wings, L the next TWO wings. Size = the floor in launches of your own Wins (L 3,000: a player who
	-- owns every wing still gets a big pile). Cover = how many next wings, Times = x that.
	WinsPackS = { Id = 3720045602, Name = "Wins Pack S", Price = 29, Kind = "Wins", Size = 100, Cover = 1 },
	WinsPackM = { Id = 3720045690, Name = "Wins Pack M", Price = 79, Kind = "Wins", Size = 600, Cover = 3 },
	WinsPackL = {
		Id = 3720045765,
		Name = "Wins Pack L",
		Price = 199,
		Kind = "Wins",
		Size = 1_800,
		Cover = 3,
		Times = 3,
	},
	FizzBoost30 = {
		Id = 3720045845,
		Name = "2x Fizz Boost (30 min)",
		Price = 49,
		Kind = "Boost",
		Boost = "fizz2x",
		Seconds = 1_800,
	},
	WinsBoost30 = {
		Id = 3720045929,
		Name = "2x Wins Boost (30 min)",
		Price = 49,
		Kind = "Boost",
		Boost = "wins2x",
		Seconds = 1_800,
	},
	-- Prices are proposals: change them BEFORE the Creator Hub products are made.
	FizzBoost10 = {
		Id = 3723247039,
		Name = "2x Fizz Boost (10 min)",
		Price = 19,
		Kind = "Boost",
		Boost = "fizz2x",
		Seconds = 600,
	},
	FizzBoost60 = {
		Id = 3723247189,
		Name = "2x Fizz Boost (1 hour)",
		Price = 89,
		Kind = "Boost",
		Boost = "fizz2x",
		Seconds = 3_600,
	},
	WinsBoost10 = {
		Id = 3723247328,
		Name = "2x Wins Boost (10 min)",
		Price = 19,
		Kind = "Boost",
		Boost = "wins2x",
		Seconds = 600,
	},
	WinsBoost60 = {
		Id = 3723247365,
		Name = "2x Wins Boost (1 hour)",
		Price = 89,
		Kind = "Boost",
		Boost = "wins2x",
		Seconds = 3_600,
	},
	-- PRO PACK: 30 min of 2x Fizz + 2x Wins and a Fizz Pack S bar fill (parts cost 49 + 49 + 29 = 127)
	ProPack = {
		Id = 3723247390,
		Name = "PRO PACK",
		Price = 67,
		Kind = "Bundle",
		Boosts = { fizz2x = 1_800, wins2x = 1_800 },
		FizzPack = "FizzPackS",
		Parts = { "FizzBoost30", "WinsBoost30", "FizzPackS" },
	},
	-- SERVER BOOST: 2x Fizz for EVERY player on this server for Seconds (server-wide, not saved; buying again extends it)
	ServerBoost = { Id = 3723247607, Name = "Server Boost", Price = 119, Kind = "ServerBoost", Seconds = 900 },
	UltraPack = { Id = 3720045989, Name = "ULTRA PACK", Price = 399, Kind = "Ultra" },
	-- Level-clear card: pays 2x the Wins of the clear you just made on top (= 3x in total). Needs a clear this session (session `lastFinishWins`).
	WinsTriple = { Id = 3722587117, Name = "3x Wins", Price = 84, Kind = "FinishTriple", Times = 3 },
	-- SKIP REBIRTH: one rebirth without the full bar; the Fizz is kept (the cap only grows). Rebirth
	-- window button.
	RebirthSkip = { Id = 3723247633, Name = "Skip Rebirth", Price = 129, Kind = "RebirthSkip" },
	-- CLAIM 10X on the Offline Earnings popup: pays (Times - 1) x the Fizz of this session's offline
	-- welcome on top, clamped to the bar.
	OfflineBoost = { Id = 3723247655, Name = "Offline x10", Price = 29, Kind = "OfflineBoost", Times = 10 },
	-- One pet each (+100% / +150% Fizz when equipped). Prices are proposals, change them BEFORE the
	-- Creator Hub products are made. Kind Pet: MonetizationService.grantProduct (paid pets may go above
	-- the inventory cap, like the ULTRA PACK cat).
	FizzFoxPet = { Id = 3723247727, Name = "Daily Fizz Fox", Price = 149, Kind = "Pet", Pet = "DailyFizzFox" },
	ColaCatPet = { Id = 3723247774, Name = "Ultra Cola Cat", Price = 249, Kind = "Pet", Pet = "UltraColaCat" },
	-- every Halloween item at once: both cosmetics, the Pumpkin Spice drink, Bat + Vampire Wings (Vampire
	-- equipped). Kind EventBundle: MonetizationService.grantProduct. Sold in the Halloween window's shop
	-- (Events.Halloween.Shop, Robux row). the HUD's "ONLY R$3 2X FIZZ" card: doubles the Fizz you have
	-- right now (clamped to the bar), can be bought again. Kind DoubleFizz:
	-- MonetizationService.grantProduct.
	DoubleFizz = { Id = 3723247693, Name = "2x Fizz Now", Price = 3, Kind = "DoubleFizz" },
	HalloweenBundle = {
		Id = 3723247977,
		Name = "Halloween Mega Pack",
		Price = 499,
		Kind = "EventBundle",
		Cosmetics = { "GhostTrail", "PumpkinHead" },
		Bottles = { 9 },
		Wings = { 9, 14 },
		EquipWings = 14,
	},
}

-- One product per Robux pad of TrainingConfig. Id comes from TrainingConfig.Tiers[tier].ProductId (0 =
-- not created yet), so TrainingService.promptLocked and the shop use the same product.
-- Kind TrainPad: MonetizationService sets profile.trainUnlocked["T<tier>"] = true (forever).
for tier, def in ipairs(Training.Tiers) do
	if def.Price > 0 then
		P["TrainPad" .. tier] = {
			Id = def.ProductId,
			Name = string.format("%s Training Pad (%dx Fizz)", def.Name, def.Mult),
			Price = def.Price,
			Kind = "TrainPad",
			Tier = tier,
			Mult = def.Mult,
			Color = def.Name,
		}
	end
end

-- one product per number pad (FizzPadsConfig.Pads[i].Robux / ProductId). Kind FizzPad:
-- profile.padsBought["P<i>"] = true forever (FizzPadService.Unlocked) and the pad is equipped.
-- Stepping on a pad you don't own prompts it (FizzPadService).
for i, pad in ipairs(FizzPads.Pads) do
	if (pad.Robux or 0) > 0 then
		P["FizzPad" .. i] = {
			Id = pad.ProductId or 0,
			Name = string.format("+%s Fizz Pad", tostring(pad.Step)),
			Price = pad.Robux,
			Kind = "FizzPad",
			Index = i,
			Step = pad.Step,
		}
	end
end

-- One product per drink / wings that can be bought with Robux (the free first item and the event gear
-- have none). Id 0 = not created on Roblox yet: the Backpack button then says COMING SOON (free admin test buy in Studio). Kind GearBottle /
-- GearWings: MonetizationService.grantProduct.
local GEAR = {
	Bottle = {
		{ 2, "Frosty Flask", 19 },
		{ 3, "Lime Blaster", 39 },
		{ 4, "Disco Keg", 69 },
		{ 5, "Foam Cannon", 99 },
		{ 6, "Arctic Tank", 149 },
		{ 7, "Golden Nectar", 229 },
		{ 8, "Rainbow Rocket", 349 },
		{ 10, "Lava Surge", 499 },
		{ 11, "Toxic Brew", 699 },
		{ 12, "Galaxy Jug", 999 },
		{ 13, "Royal Fizz", 1_499 },
	},
	Wings = {
		{ 2, "Paper Gliders", 19 },
		{ 3, "Timber Wings", 29 },
		{ 4, "Feather Glide", 49 },
		{ 5, "Steel Flyers", 79 },
		{ 6, "Jet Blasters", 119 },
		{ 7, "Dragon Wings", 179 },
		{ 8, "Rainbow Dash", 279 },
		{ 10, "Angel Halo", 449 },
		{ 11, "Crystal Wings", 649 },
		{ 12, "Phoenix Fire", 899 },
		{ 13, "Galaxy Wings", 1_299 },
		{ 14, "Vampire Wings", 249 }, -- LIMITED, Robux only
	},
}
-- Creator Hub ids of the gear products (universe 10771863252)
local GEAR_IDS: { [string]: number } = {
	GearBottle2 = 3723248756,
	GearBottle3 = 3723248783,
	GearBottle4 = 3723248813,
	GearBottle5 = 3723248829,
	GearBottle6 = 3723248859,
	GearBottle7 = 3723248881,
	GearBottle8 = 3723248907,
	GearBottle10 = 3723248938,
	GearBottle11 = 3723248964,
	GearBottle12 = 3723248988,
	GearBottle13 = 3723249013,
	GearWings2 = 3723249225,
	GearWings3 = 3723249250,
	GearWings4 = 3723249277,
	GearWings5 = 3723250195,
	GearWings6 = 3723249317,
	GearWings7 = 3723249329,
	GearWings8 = 3723249361,
	GearWings10 = 3723249392,
	GearWings11 = 3723249414,
	GearWings12 = 3723249439,
	GearWings13 = 3723249457,
	GearWings14 = 3723249485,
}
for _, row in ipairs(GEAR.Bottle) do
	P["GearBottle" .. row[1]] = {
		Id = GEAR_IDS["GearBottle" .. row[1]] or 0,
		Name = row[2] .. " (drink)",
		Price = row[3],
		Kind = "GearBottle",
		Index = row[1],
	}
end
for _, row in ipairs(GEAR.Wings) do
	P["GearWings" .. row[1]] = {
		Id = GEAR_IDS["GearWings" .. row[1]] or 0,
		Name = row[2] .. " (wings)",
		Price = row[3],
		Kind = "GearWings",
		Index = row[1],
	}
end

-- One product per Robux price (Config.Retry: price = min(MaxRobux, FirstTierRobux + paid retries so
-- far)).
-- Kind FlightRetry: MonetizationService tells FlightService, which resumes the flight at the last ring after Config.Retry.TimerSeconds.
-- Id = 0 here; the real ids are pasted into Config.Retry.Products[price] and patched in at the bottom of Config (0 = not created yet: the button
-- is hidden on live servers, in Studio an admin can test it for free).
for price = 3, 15 do
	P["FlightRetry" .. price] =
		{ Id = 0, Name = "Retry last ring (R$" .. price .. ")", Price = price, Kind = "FlightRetry" }
end

return P
