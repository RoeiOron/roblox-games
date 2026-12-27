--!strict
-- Collects the shop files in this folder, plus packs and purchase prompts.

local ShopSettings = {}

-- Gamepasses (create in Creator Hub, paste IDs)
-- Only the highest owned Fountain applies.
ShopSettings.Passes = require(script.Parent.Passes)

ShopSettings.FountainOrder = { "GoldFountain", "RoseFountain", "DiamondFountain", "RubyFountain", "RainbowFountain" }

-- Developer products (create in Creator Hub, paste IDs)
ShopSettings.Products = require(script.Parent.Products)

ShopSettings.FizzPack = {
	MinimumBase = 1_000, -- Fizz Pack S gives at least this (x Size)
	SecondsOfAuto = 600, -- base amount = fizzPerShake * AutoPerSecond * SecondsOfAuto
}

ShopSettings.UltraPack = {
	OfferSeconds = 15 * 60,
	ReofferSeconds = 24 * 3600,
	FirstOfferAfterSeconds = 5 * 60, -- session time before the first offer
	BoostSeconds = 3_600, -- both fizz2x and wins2x
	FizzPack = "FizzPackL",
	Pet = "UltraColaCat",
}

ShopSettings.Prompts = {
	-- the smart Wins / Fizz Pack prompt comes on EVERY try that can't be afforded (they only run on a real
	-- attempt: buy button, egg, wings, bottle), at most once per this many seconds
	MinSecondsBetweenAuto = 8,
	NoAutoPromptFirstSeconds = 0,
}

-- MonetizationService (server) + Store / ShopController (client), Step 8
ShopSettings.Monetization = {
	Retries = 3, -- UserOwnsGamePassAsync / GetProductInfo / PolicyService tries (delay doubles from RetryBaseDelay)
	RetryBaseDelay = 1,
	ReceiptDataWaitSeconds = 30, -- ProcessReceipt waits this long for the buyer's data to load, then NotProcessedYet
	UltraCheckSeconds = 15, -- how often the server checks who should get the ULTRA PACK offer
	TouchPromptCooldown = 5, -- seconds before the same Fountain / Titan display prompts again
	VipAttribute = "VIP", -- player Attribute the client chat tag reads
	VipTag = "[VIP]",
	VipTagColor = "#FFCD32", -- HUD yellow
	DeterministicKinds = {
		Fizz = true,
		Wins = true,
		Boost = true,
		Ultra = true,
		FinishTriple = true,
		Bundle = true,
		ServerBoost = true,
		TrainPad = true,
		FizzPad = true,
		RebirthSkip = true,
		OfflineBoost = true,
		GearBottle = true,
		GearWings = true,
		FlightRetry = true,
		Pet = true,
		EventBundle = true,
		DoubleFizz = true,
	}, -- every Product.Kind must be here (no paid random items)
	TestReceiptPrefix = "TEST_", -- /buy admin command receipt ids
}

-- Shop panel (ShopController, Window_Shop). Heights in px at HUD scale 1; Window_Shop.Content is 532 x 400.
ShopSettings.Shop = require(script.Parent.Shop)

return ShopSettings
