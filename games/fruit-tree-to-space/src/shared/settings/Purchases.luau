--!strict
-- Robux products and passes.

local Purchases = {}

-- Robux ids. 0 = not created yet. (In Studio, an id of 0 is granted for free so we can test the flow.)
Purchases.Products = { -- Developer Products (can be bought many times)
	-- (the old "+5 Basket" product is gone: baskets are now the 3 passes below)
	PlaytimeSkip = 3715986023, -- Playtime Rewards "Skip All" (claims every gift now)
	ServerLuck = 3715986104, -- x2 mutation luck for the whole server, 15 min
	-- Gold Rush: every fruit GOLDEN for the whole server, 10 min
	GoldRush = 3716639535,
}

-- Game Passes (bought once). Shown on the CLIMBING bar + the gear stall.
-- Each owned pass sets the player attribute "Pass_<Key>" = true (server only).
Purchases.GamePasses = {
	FastClimb = { Id = 2006048433, RobuxPrice = 230, Display = "x2 Climb Speed" },
	-- (Auto Climb is FREE for everyone: toggle on the climbing bar + tap a fruit to fetch it)
	X2Cash = { Id = 2005034429, RobuxPrice = 230, Display = "x2 Cash" },
	RainbowTrail = { Id = 2007050399, RobuxPrice = 99, Display = "Rainbow Boots" },
	-- sell your basket from anywhere (QuickSellService). Free alternative: Teleport to Sell.
	SellAnywhere = { Id = 2006894418, RobuxPrice = 99, Display = "Sell Anywhere" },
	-- +2 equipped helper slots (HelperService)
	HelperSlots = { Id = 2005838413, RobuxPrice = 149, Display = "+2 Helper Slots" },
	-- basket passes (Config.Bag.Passes). Owning one sets your basket to its Capacity (ShopService)
	BigBasket = { Id = 2006516405, RobuxPrice = 49, Display = "Big Basket", Capacity = 16 },
	HugeBasket = { Id = 2007710401, RobuxPrice = 99, Display = "Huge Basket", Capacity = 32 },
	GiantBasket = { Id = 2006768425, RobuxPrice = 179, Display = "Giant Basket", Capacity = 64 },
	-- AFK AUTO FARM: your character keeps picking the best fruit on your tree and sells when the basket is
	-- full (the HUD AFK loop + QuickSellService)
	AutoFarm = { Id = 2004999502, RobuxPrice = 349, Display = "AFK Auto Farm" },
	-- weapons booth. Id 0 = not created yet: free in Studio, not for sale live
	WeaponAxe = { Id = 0, RobuxPrice = 49, Display = "🪓 Axe" },
	WeaponBlaster = { Id = 0, RobuxPrice = 49, Display = "💨 Knockback Blaster" },
	WeaponRocket = { Id = 0, RobuxPrice = 99, Display = "🚀 Rocket Launcher" },
	-- SKY STEPS for Robux: the perk without replanting, Super Steps, block styles
	SkySteps = { Id = 2004903486, RobuxPrice = 79, Display = "Sky Steps" },
	SuperSteps = { Id = 2005563402, RobuxPrice = 99, Display = "Super Steps" },
	StepsRainbow = { Id = 2005167457, RobuxPrice = 29, Display = "Rainbow Steps" },
	StepsLava = { Id = 2006445434, RobuxPrice = 29, Display = "Lava Steps" },
	StepsGalaxy = { Id = 2006997409, RobuxPrice = 29, Display = "Galaxy Steps" },
	StepsCloud = { Id = 2006943507, RobuxPrice = 29, Display = "Cloud Steps" },
	-- ROBUX PETS: Config.Helpers with Source = "Robux"
	PetStarUnicorn = { Id = 2005857506, RobuxPrice = 149, Display = "Star Unicorn" },
	PetPhoenix = { Id = 2006253467, RobuxPrice = 249, Display = "Phoenix" },
	PetInfernoDragon = { Id = 2006619491, RobuxPrice = 399, Display = "Inferno Dragon" },
	-- GEAR TOOLS: Config.GearTools
	SpeedCoil = { Id = 2005197741, RobuxPrice = 15, Display = "Speed Coil" },
	JumpCoil = { Id = 2006181794, RobuxPrice = 15, Display = "Jump Coil" },
	GrappleHook = { Id = 2006757772, RobuxPrice = 15, Display = "Grapple Hook" },
	-- BASKET STYLES: Config.BasketStyles with a Pass
	BasketGolden = { Id = 2014760471, RobuxPrice = 35, Display = "Golden Basket" },
	BasketRainbow = { Id = 2014406493, RobuxPrice = 35, Display = "Rainbow Basket" },
	BasketGalaxy = { Id = 2013686491, RobuxPrice = 35, Display = "Galaxy Basket" },
	BasketCandy = { Id = 2016824281, RobuxPrice = 35, Display = "Candy Basket" },
	BasketLava = { Id = 2014136473, RobuxPrice = 35, Display = "Lava Basket" },
}

-- GEAR TOOLS: Robux tools you HOLD (Tools, server GearToolService gives them; client GearTools
-- = the 1-2-3 slot bar above the bottom buttons). One in your hand at a time. They can't replace
-- climbing / boots
--   • the Grapple Hook never grabs a tree, fruit or the World Tree, only reaches MaxRise studs above
--     your feet, and follows the Sky Steps floor rules (no locked floors, not at a live Fruit Rush)
--   • the coils only change running / jumping (climb speed = boots + x2 Climb, as before)
Purchases.GearTools = {
	{ Key = "SpeedCoil", Name = "Speed Coil", Icon = "💨", Color = Color3.fromRGB(80, 200, 255), WalkSpeed = 42 },
	{ Key = "JumpCoil", Name = "Jump Coil", Icon = "🦘", Color = Color3.fromRGB(110, 230, 90), JumpHeight = 18 },
	{
		Key = "GrappleHook",
		Name = "Grapple Hook",
		Icon = "⚓",
		Color = Color3.fromRGB(255, 160, 60),
		Range = 130,
		MaxRise = 60,
		Speed = 95,
		Cooldown = 0.8,
	},
}
function Purchases.GearToolByKey(key: string)
	for _, t in Purchases.GearTools do
		if t.Key == key then
			return t
		end
	end
	return nil
end

-- Developer Products shown in the Shop (Config.Products holds their ids). Cash packs scale with YOUR
-- progress: Amount = Multiplier x your next upgrade price, Pile = 1.5 upgrades, Bag = 5, VAULT = a
-- WHOLE tree evolution: your next 5 upgrades added up (Ahead = 5: the 4 Grows + the Evolve of a tree,
-- from wherever you are), so a pack is always worth something (never useless late, never game-breaking
-- early).
Purchases.Products.CashSmall = 3715985908
Purchases.Products.CashMedium = 3715985969
Purchases.Products.CashBig = 3715985994
Purchases.ProductInfo = {
	CashSmall = { RobuxPrice = 25, Display = "Pile of Cash", Multiplier = 1.5, Icon = "💵", Image = 125540644917864 },
	CashMedium = { RobuxPrice = 79, Display = "Bag of Cash", Multiplier = 5, Icon = "💰", Image = 89908064535695 },
	CashBig = {
		RobuxPrice = 199,
		Display = "Vault of Cash",
		Multiplier = 15,
		Ahead = 5,
		Icon = "🏦",
		Image = 83438213935819,
	},
	ServerLuck = { RobuxPrice = 79, Display = "Server Luck x2", Icon = "🍀", Image = 104501219720149 },
	GoldRush = { RobuxPrice = 99, Display = "Gold Rush", Icon = "💰", Image = 72813553065048 },
}

return Purchases
