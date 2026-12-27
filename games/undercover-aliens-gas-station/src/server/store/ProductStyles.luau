--!strict
-- How each product looks.

local ProductStyles = {}

ProductStyles.C = Color3.fromRGB
ProductStyles.WHITE = ProductStyles.C(245, 245, 240)
ProductStyles.SILVER = ProductStyles.C(200, 202, 206)
ProductStyles.CARDBOARD = ProductStyles.C(190, 146, 92)

-- how each product looks: kind = shape; brand / icon / sub are printed on the front like a real package
ProductStyles.STYLES = {
	Cereal = {
		kind = "box",
		color = ProductStyles.C(240, 180, 40),
		accent = ProductStyles.C(200, 40, 40),
		label = "CRUNCHY O's",
		icon = "🥣",
		sub = "HONEY OAT · 500g",
	},
	BlackTea = {
		kind = "box",
		color = ProductStyles.C(40, 90, 60),
		accent = ProductStyles.C(220, 190, 120),
		label = "EARL BLACK",
		icon = "🍵",
		sub = "20 TEA BAGS",
	},
	Croissant = {
		kind = "box",
		color = ProductStyles.C(250, 240, 220),
		accent = ProductStyles.C(200, 130, 50),
		label = "CROISSANTS",
		icon = "🥐",
		sub = "BUTTER · 4 PCS",
		window = true,
	},
	Canned = {
		kind = "can",
		color = ProductStyles.C(190, 60, 40),
		accent = ProductStyles.WHITE,
		label = "SOUP",
		icon = "🍅",
		sub = "TOMATO",
	},
	CannedFish = {
		kind = "can",
		color = ProductStyles.C(60, 110, 170),
		accent = ProductStyles.WHITE,
		label = "SARDINES",
		icon = "🐟",
		flat = true,
	},
	Soda = { kind = "soda", color = ProductStyles.C(30, 140, 220), accent = ProductStyles.WHITE, label = "FIZZ" },
	LightSoda = {
		kind = "soda",
		color = ProductStyles.SILVER,
		accent = ProductStyles.C(30, 140, 220),
		label = "FIZZ ZERO",
	},
	SodaPack = {
		kind = "pack",
		color = ProductStyles.C(200, 40, 40),
		accent = ProductStyles.WHITE,
		label = "FIZZ COLA",
		sub = "4 PACK",
	},
	Chips = {
		kind = "bag",
		color = ProductStyles.C(230, 50, 40),
		accent = ProductStyles.C(250, 210, 60),
		label = "CRISPY",
		icon = "🥔",
		sub = "SEA SALT",
	},
	Nuts = {
		kind = "bag",
		color = ProductStyles.C(150, 100, 50),
		accent = ProductStyles.WHITE,
		label = "NUTTY",
		icon = "🥜",
		sub = "ROASTED",
	},
	Bread = { kind = "loaf", color = ProductStyles.C(205, 150, 85), accent = ProductStyles.WHITE, label = "SLICED" },
	Produce = { kind = "fruit", color = ProductStyles.C(200, 30, 35), accent = ProductStyles.C(80, 140, 40) },
	Pear = { kind = "fruit", color = ProductStyles.C(170, 200, 70), accent = ProductStyles.C(110, 80, 40), tall = true },
	Juice = {
		kind = "carton",
		color = ProductStyles.C(250, 150, 30),
		accent = ProductStyles.WHITE,
		label = "SUNNY",
		icon = "🍊",
		sub = "ORANGE JUICE",
	},
	AlmondMilk = {
		kind = "carton",
		color = ProductStyles.C(240, 232, 210),
		accent = ProductStyles.C(120, 90, 60),
		label = "ALMOND",
		icon = "🥛",
		sub = "UNSWEETENED",
	},
	Water = {
		kind = "bottle",
		color = ProductStyles.C(170, 215, 245),
		accent = ProductStyles.C(40, 110, 200),
		label = "SPRING",
	},
	Sparkling = {
		kind = "bottle",
		color = ProductStyles.C(150, 210, 200),
		accent = ProductStyles.C(30, 150, 120),
		label = "BUBBLY",
	},
	Beer = {
		kind = "glassbottle",
		color = ProductStyles.C(120, 70, 35),
		accent = ProductStyles.C(240, 210, 120),
		label = "ROOT",
	}, -- Root Soda
	BeerPack = {
		kind = "carrier",
		color = ProductStyles.C(150, 95, 45),
		accent = ProductStyles.C(250, 235, 200),
		label = "CREAM SODA",
	}, -- Cream Soda 6-Pack
	IceCream = {
		kind = "tub",
		color = ProductStyles.C(250, 220, 230),
		accent = ProductStyles.C(200, 80, 120),
		label = "FROSTY",
		icon = "🍦",
		sub = "STRAWBERRY",
	},
	Burger = {
		kind = "flatbox",
		color = ProductStyles.C(200, 60, 40),
		accent = ProductStyles.WHITE,
		label = "BURGER",
		icon = "🍔",
	},
	Pizza = {
		kind = "flatbox",
		color = ProductStyles.C(240, 240, 235),
		accent = ProductStyles.C(200, 50, 40),
		label = "PIZZA",
		icon = "🍕",
	},
	Camping = {
		kind = "canister",
		color = ProductStyles.C(40, 110, 200),
		accent = ProductStyles.SILVER,
		label = "CAMP GAS",
	},
	MotorOil = {
		kind = "jug",
		color = ProductStyles.C(30, 30, 34),
		accent = ProductStyles.C(250, 200, 30),
		label = "MOTOR OIL",
		sub = "10W-40",
	},
	Battery = {
		kind = "battery",
		color = ProductStyles.C(30, 30, 34),
		accent = ProductStyles.C(250, 200, 30),
		label = "12V MAX",
	},
	Cleaner = { kind = "spray", color = ProductStyles.C(70, 170, 235), accent = ProductStyles.WHITE, label = "SHINE" },
	WeedKiller = { kind = "spray", color = ProductStyles.C(80, 170, 70), accent = ProductStyles.WHITE, label = "GROW" }, -- Plant Food
	Pills = {
		kind = "jar",
		color = ProductStyles.WHITE,
		accent = ProductStyles.C(240, 130, 40),
		label = "VITA",
		icon = "💊",
	}, -- Vitamins
	HandCream = { kind = "tube", color = ProductStyles.C(245, 190, 210), accent = ProductStyles.WHITE, label = "SOFT" },
	SpyPlushie = { kind = "plush", color = ProductStyles.C(110, 210, 90), accent = ProductStyles.C(20, 20, 24) },
}

return ProductStyles
