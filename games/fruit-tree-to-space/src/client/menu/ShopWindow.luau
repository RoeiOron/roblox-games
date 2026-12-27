--!strict
-- Passes, cash and baskets.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)
local fmt = Config.Abbrev
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local OfferCards = require(script.Parent.OfferCards)

local ShopWindow = {}

-- SHOP window: the shared UIKit look (striped awning, tabs, LEGO-stud panel, sunburst cards)
--   tabs: Passes · Cash & Luck · Baskets · Codes (opens Codes)
local R = UIKit.ROBUX
ShopWindow.shop = UIKit.window(MenuParts.popups, {
	name = "Shop",
	title = "SHOP",
	theme = "awning",
	w = 820,
	h = 600,
	tabs = {
		{ key = "Passes", text = "⭐ Passes" },
		{ key = "Cash", text = "💰 Cash & Luck" },
		{ key = "Baskets", text = "🧺 Baskets" },
		{ key = "SkySteps", text = "🧱 Sky Steps", color = Color3.fromRGB(80, 170, 255) }, -- a real tab (filled by SkySteps)
		{
			key = "Codes",
			text = "🎟️ Codes",
			color = Color3.fromRGB(255, 150, 40),
			action = function()
				openWindow:Fire("Codes")
			end,
		},
	},
})
local shopScale
ShopWindow.shopWin, shopScale = ShopWindow.shop.frame, ShopWindow.shop.scale
local shopCards = {}

-- PASSES (bought once, forever)
local PASS_LOOK = {
	RainbowTrail = {
		desc = "Rainbow boots + trail, climb x4",
		c1 = Color3.fromRGB(255, 130, 220),
		c2 = Color3.fromRGB(200, 60, 200),
		tag = "BEST!",
	},
	X2Cash = {
		desc = "Every sale pays double",
		c1 = Color3.fromRGB(255, 215, 80),
		c2 = Color3.fromRGB(255, 150, 20),
		tag = "POPULAR",
	},
	FastClimb = {
		desc = "Climb 2x faster, always",
		c1 = Color3.fromRGB(200, 150, 255),
		c2 = Color3.fromRGB(130, 70, 235),
	},
	SellAnywhere = {
		desc = "Sell your basket from anywhere",
		c1 = Color3.fromRGB(120, 235, 170),
		c2 = Color3.fromRGB(30, 170, 110),
	},
	HelperSlots = {
		desc = "Equip 2 more helpers at once",
		c1 = Color3.fromRGB(110, 205, 255),
		c2 = Color3.fromRGB(40, 150, 245),
	},
	AutoFarm = {
		desc = "Climbs, picks + sells for you (AFK)",
		c1 = Color3.fromRGB(255, 140, 140),
		c2 = Color3.fromRGB(215, 40, 60),
		tag = "AFK",
	},
	SpeedCoil = {
		desc = "Hold it: run 75% faster",
		c1 = Color3.fromRGB(140, 225, 255),
		c2 = Color3.fromRGB(30, 140, 230),
		tag = "NEW",
	},
	JumpCoil = {
		desc = "Hold it: jump 2.5x higher",
		c1 = Color3.fromRGB(170, 245, 140),
		c2 = Color3.fromRGB(40, 170, 70),
		tag = "NEW",
	},
	GrappleHook = {
		desc = "Tap a spot, fly there on a rope",
		c1 = Color3.fromRGB(255, 205, 130),
		c2 = Color3.fromRGB(230, 120, 30),
		tag = "NEW",
	},
	PetInfernoDragon = {
		desc = "Robux pet · power x70",
		c1 = Color3.fromRGB(255, 150, 100),
		c2 = Color3.fromRGB(205, 40, 30),
		tag = "BEST PET",
	},
	PetPhoenix = {
		desc = "Robux pet · power x50",
		c1 = Color3.fromRGB(255, 205, 110),
		c2 = Color3.fromRGB(235, 100, 20),
	},
	PetStarUnicorn = {
		desc = "Robux pet · power x34",
		c1 = Color3.fromRGB(255, 195, 240),
		c2 = Color3.fromRGB(160, 100, 255),
	},
}
local SHOP_PASSES = {}
for _, f in OfferCards.FEATURED_PASSES do
	table.insert(SHOP_PASSES, { key = f.key, icon = f.icon, name = f.name })
end
table.insert(SHOP_PASSES, { key = "HelperSlots", icon = "🐾", name = "+2 Helpers" })
for _, t in Config.GearTools do -- Speed Coil / Jump Coil / Grapple Hook
	table.insert(SHOP_PASSES, { key = t.Key, icon = t.Icon, name = t.Name })
end
for _, k in Config.RobuxPets do -- Robux pets
	local h = Config.Helpers[k]
	table.insert(SHOP_PASSES, { key = h.Pass, icon = h.Icon, name = h.Name })
end

local passGrid = UIKit.grid(ShopWindow.shop.page("Passes"), 1)
for i, f in SHOP_PASSES do
	local look = PASS_LOOK[f.key]
	local c =
		UIKit.card(passGrid, i, { icon = f.icon, title = f.name, desc = look.desc, color = look.c1, color2 = look.c2 })
	if look.tag then
		UIKit.tag(c.card, look.tag, Color3.fromRGB(255, 70, 70))
	end
	c.button.Activated:Connect(function()
		if not MenuParts.hasPass(f.key) then
			buyInfo:Fire("Pass", f.key)
		end
	end)
	shopCards[f.key] = c
end

-- the Robux pets' Shop cards show the pet itself (3D, turning slowly) instead of an emoji
do
	local models = game:GetService("ReplicatedStorage").SkyTree:WaitForChild("HelperModels", 10)
	local spinning: { Model } = {}
	for _, k in Config.RobuxPets do
		local c = shopCards[Config.Helpers[k].Pass]
		local template = models and models:FindFirstChild(k)
		if c and template then
			local vp = Instance.new("ViewportFrame")
			vp.Name = "PetModel"
			vp.BackgroundTransparency = 1
			vp.Size = UDim2.fromScale(1.7, 1.7)
			vp.Position = UDim2.fromScale(-0.35, -0.42)
			vp.ZIndex = c.icon.ZIndex
			vp.Ambient = Color3.fromRGB(190, 190, 190)
			vp.LightColor = Color3.new(1, 1, 1)
			vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
			vp.Parent = c.icon
			local cam = Instance.new("Camera")
			cam.FieldOfView = 30
			cam.Parent = vp
			vp.CurrentCamera = cam
			local m = template:Clone()
			m.Parent = vp
			local h = template:GetAttribute("Height") or 5
			cam.CFrame = CFrame.lookAt(Vector3.new(0, h * 0.55, h * 2.6), Vector3.new(0, h * 0.48, 0))
			c.icon.Text = ""
			table.insert(spinning, m)
		end
	end
	if #spinning > 0 then
		RunService.RenderStepped:Connect(function()
			if ShopWindow.shop.frame.Visible then
				local cf = CFrame.Angles(0, os.clock() * 0.8, 0)
				for _, m in spinning do
					m:PivotTo(cf)
				end
			end
		end)
	end
end

-- CASH & LUCK (dev products; cash amount follows your progress, computed on the server)
local CASH_LOOK = {
	CashSmall = { Color3.fromRGB(255, 140, 100), Color3.fromRGB(230, 60, 50) },
	CashMedium = { Color3.fromRGB(255, 120, 90), Color3.fromRGB(215, 40, 45), "POPULAR" },
	CashBig = { Color3.fromRGB(255, 100, 80), Color3.fromRGB(195, 25, 40), "BEST VALUE" },
	ServerLuck = { Color3.fromRGB(120, 235, 150), Color3.fromRGB(30, 165, 90) },
	GoldRush = { Color3.fromRGB(255, 230, 100), Color3.fromRGB(225, 150, 20), "NEW" },
}
local cashGrid = UIKit.grid(ShopWindow.shop.page("Cash"), 1, "Cash grows with your tree!")
for i, key in { "CashSmall", "CashMedium", "CashBig", "ServerLuck", "GoldRush" } do
	local info = Config.ProductInfo[key]
	local look = CASH_LOOK[key]
	local c = UIKit.card(
		cashGrid,
		i,
		{
			icon = info.Icon,
			title = info.Display,
			desc = "",
			color = look[1],
			color2 = look[2],
			rays = Color3.fromRGB(255, 240, 170),
		}
	)
	if look[3] then
		UIKit.tag(c.card, look[3], Color3.fromRGB(255, 190, 30))
	end
	c.button.Activated:Connect(function()
		if key == "ServerLuck" and MenuParts.attr("RandomItemsRestricted") ~= false then
			return -- not available in this country (paid random items policy)
		end
		buyInfo:Fire("Product", key)
	end)
	shopCards[key] = c
end
-- Server Luck is a paid LUCK BOOST -> Roblox wants the new odds as numbers before you buy.
-- A clearly labelled "Details" button opens the full odds table (Odds).
do
	local details = UIKit.button(
		shopCards.ServerLuck.card,
		Color3.fromRGB(30, 90, 60),
		UDim2.fromOffset(78, 30),
		UDim2.fromOffset(8, 8),
		UIKit.Z.Tag,
		"Details",
		17
	)
	details.Name = "OddsDetails"
	details.Activated:Connect(function()
		local ev = ClientEvents.find("ShowOdds")
		if ev then
			ev:Fire("ServerLuck")
		end
	end)
end

-- BASKET PASSES (bought once). Coins double the basket up to 8; these go 16 / 32 / 64.
-- A pass that wouldn't make YOUR basket bigger is greyed out (the server refuses it too).
local BASKET_LOOK = {
	BigBasket = { Color3.fromRGB(255, 185, 90), Color3.fromRGB(235, 120, 30) },
	HugeBasket = { Color3.fromRGB(205, 220, 240), Color3.fromRGB(120, 150, 195) }, -- silver
	GiantBasket = { Color3.fromRGB(255, 225, 90), Color3.fromRGB(225, 160, 20), "BIGGEST" }, -- golden
}
local basketGrid = UIKit.grid(ShopWindow.shop.page("Baskets"), 1, "Bigger basket = fewer trips!")
for i, key in Config.Bag.Passes do
	local pass = Config.GamePasses[key]
	local look = BASKET_LOOK[key]
	local c =
		UIKit.card(basketGrid, i, { icon = "🧺", title = pass.Display, desc = "", color = look[1], color2 = look[2] })
	if look[3] then
		UIKit.tag(c.card, look[3], Color3.fromRGB(255, 70, 70))
	end
	-- the size, big, on the basket
	UIKit.label(
		c.card,
		tostring(pass.Capacity),
		UDim2.fromOffset(70, 44),
		UDim2.new(0.5, 4, 0, 50),
		40,
		UIKit.Z.CardText,
		Color3.fromRGB(255, 240, 110),
		4
	)
	c.button.Activated:Connect(function()
		if not MenuParts.hasPass(key) and (MenuParts.attr("BagCapacity") or 0) < pass.Capacity then
			buyInfo:Fire("Pass", key)
		end
	end)
	shopCards[key] = c
end
ShopWindow.shop.page("SkySteps") -- Sky Steps cards: built by SkySteps into this page
ShopWindow.shop.select("Passes")

local function setPrice(c, state: string, robux: number?)
	-- state: "buy" (green, Robux price) / "owned" / "bigger" / "na" (grey)
	if state == "buy" then
		c.text.Text = R .. " " .. tostring(robux)
		c.button.BackgroundColor3 = UIKit.GREEN
	else
		c.text.Text = (state == "owned" and "✔ Owned") or (state == "bigger" and "✔ Bigger") or "—"
		c.button.BackgroundColor3 = UIKit.GREY
	end
end

function ShopWindow.refreshShop()
	for _, f in SHOP_PASSES do
		local pass = Config.GamePasses[f.key]
		local soon = pass and pass.Id == 0 and not RunService:IsStudio() -- not created on Creator Hub yet
		setPrice(
			shopCards[f.key],
			MenuParts.hasPass(f.key) and "owned" or (soon and "na" or "buy"),
			pass and pass.RobuxPrice
		)
	end
	local tier, level = MenuParts.attr("TreeTier") or 1, MenuParts.attr("TreeLevel") or 1
	for _, key in { "CashSmall", "CashMedium", "CashBig" } do
		local c = shopCards[key]
		c.desc.Text = "+$" .. fmt(Config.CashPackAmount(key, tier, level)) .. " cash"
		setPrice(c, "buy", Config.ProductInfo[key].RobuxPrice)
	end
	-- Server Luck: honest odds (Rainbow chance on a fruit, low -> high on the tree),
	-- the same exact numbers as the Details table (Config.MutationOdds, clear weather)
	local luck = shopCards.ServerLuck
	local m = Config.ServerLuck.Multiplier
	-- a lucky private server already doubles every chance (Server Luck stacks on top)
	local base = (workspace:GetAttribute("LuckyServer") == true and MenuParts.attr("RandomItemsRestricted") == false)
			and Config.LuckyServer.FruitLuckMult
		or 1
	local low = Config.TreeFruit.MinHeightFraction
	local function rainbow(h: number, mult: number): number
		for _, o in Config.MutationOdds(h, nil, mult) do
			if o.Name == "Rainbow" then
				return o.Pct
			end
		end
		return 0
	end
	luck.desc.Text = string.format(
		"x%d luck for EVERYONE, %d min. Rainbow %.1f-%.0f%% → %.1f-%.0f%%",
		m,
		Config.ServerLuck.Minutes,
		rainbow(low, base),
		rainbow(1, base),
		rainbow(low, base * m),
		rainbow(1, base * m)
	)
	setPrice(luck, "buy", Config.ProductInfo.ServerLuck.RobuxPrice)
	if MenuParts.attr("RandomItemsRestricted") == true then
		luck.desc.Text = "Not available in your country."
		setPrice(luck, "na")
	end
	-- Gold Rush: everyone in the server gets golden fruit (shows the time left while it runs)
	local rush = shopCards.GoldRush
	local rushLeft = (workspace:GetAttribute("GoldRushUntil") or 0) - MenuParts.now()
	rush.desc.Text = rushLeft > 0
			and string.format(
				"ON now: %s left. Buy = +%d min for everyone!",
				MenuParts.clock(rushLeft),
				Config.GoldRush.Minutes
			)
		or string.format("Every fruit GOLDEN (x3) for EVERYONE here, %d min!", Config.GoldRush.Minutes)
	setPrice(rush, "buy", Config.ProductInfo.GoldRush.RobuxPrice)
	local cap = MenuParts.attr("BagCapacity") or 0
	for _, key in Config.Bag.Passes do
		local c, pass = shopCards[key], Config.GamePasses[key]
		local owned = MenuParts.hasPass(key)
		c.desc.Text = string.format("Carry %d fruit, forever", pass.Capacity)
		setPrice(c, owned and "owned" or (cap < pass.Capacity and "buy" or "bigger"), pass.RobuxPrice)
	end
end

return ShopWindow
