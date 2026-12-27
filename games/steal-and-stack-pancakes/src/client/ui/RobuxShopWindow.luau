--!strict
-- The Robux shop: lucky drops, packs and passes, special gear, boosts. Nothing with an id of 0 is shown.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local ShopSettings = require(Shared.settings.Shop)
local Format = require(Shared.logic.Format)

local Client = script.Parent.Parent
local DropCard = require(Client.ui.DropCard)
local Hud = require(Client.ui.Hud)
local PlayerStats = require(Client.ui.PlayerStats)
local ShopCards = require(Client.ui.ShopCards)
local Theme = require(Client.ui.Theme)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local BuyPassRemote = Remotes.BuyPass :: RemoteEvent

local RobuxShopWindow = {}

local CARD = Vector2.new(720, 120)

type ProductDef = ShopSettings.ProductDef

local function onSale(): { ProductDef }
	local list = {}
	for _, product in ipairs(ShopSettings.DevProducts) do
		if product.id > 0 and not product.hidden then
			table.insert(list, product)
		end
	end
	return list
end

local function sellOnClick(b: TextButton, key: string)
	b.MouseButton1Click:Connect(function()
		BuyPassRemote:FireServer(key)
	end)
end

local function addProduct(page: ScrollingFrame, order: number, product: ProductDef, stat: string): Frame
	local card, b = ShopCards.addCard(page, order, product.icon, product.name, stat)
	ShopCards.showRobuxPrice(b, product.price)
	sellOnClick(b, product.key)
	return card
end

-- gear

local function addGearItem(page: ScrollingFrame, order: number, gear: GearSettings.GearDef)
	local b = ShopCards.addGear(page, order, gear)
	local passKey = "Gear_" .. gear.key
	sellOnClick(b, passKey)
	PlayerStats.watch({ "Rebirths", "Pass_" .. passKey }, function()
		local owned = PlayerStats.ownsPass(passKey)
		if PlayerStats.number("Rebirths") < gear.rebirth then
			ShopCards.setButton(
				b,
				(if owned then "OWNED · REBIRTH %d" else "🔒 REBIRTH %d"):format(gear.rebirth),
				Theme.DISABLED
			)
		elseif owned then
			ShopCards.setButton(b, "OWNED", Theme.DISABLED)
		else
			ShopCards.showRobuxPrice(b, gear.robux or 0)
		end
	end)
end

local function buildGear(page: ScrollingFrame)
	for i, gear in ipairs(GearSettings.List) do
		if gear.passId then
			addGearItem(page, i, gear)
		end
	end
	for _, product in ipairs(onSale()) do
		if product.traps then
			local card = addProduct(page, 50 + product.traps, product, product.desc)
			local stat = card:FindFirstChild("Stat") :: TextLabel
			PlayerStats.watch({ "Traps" }, function()
				stat.Text = ("%s  ·  you have %d"):format(product.desc, PlayerStats.number("Traps"))
			end)
		end
	end
end

-- packs and passes

local function addPass(page: ScrollingFrame, order: number, pass: any)
	local _, b = ShopCards.addCard(page, order, pass.icon, pass.name, pass.desc)
	sellOnClick(b, pass.key)
	PlayerStats.watch({ "Pass_" .. pass.key }, function()
		if PlayerStats.ownsPass(pass.key) then
			ShopCards.setButton(b, "OWNED", Theme.DISABLED)
		else
			ShopCards.showRobuxPrice(b, pass.price)
		end
	end)
end

local function buildPacks(page: ScrollingFrame)
	local order = 0
	for _, product in ipairs(onSale()) do
		if product.pack then
			order += 1
			addProduct(page, order, product, product.desc)
		end
	end
	for i, pass in ipairs(ShopSettings.GamePasses) do
		if pass.id > 0 then
			addPass(page, if pass.key == "VIP" then 5 else 10 + i, pass) -- VIP right after the packs
		end
	end
end

-- boosts

local function buildBoosts(page: ScrollingFrame)
	for i, product in ipairs(onSale()) do
		if not product.drop and not product.pack and not product.traps then
			local stat = if product.coins
				then ("+%s coins (x rebirths)"):format(Format.short(product.coins))
				else product.desc
			addProduct(page, i, product, stat)
		end
	end
end

local function buildDrops(page: ScrollingFrame)
	local order = 0
	for _, product in ipairs(onSale()) do
		if product.drop then
			order += 1
			sellOnClick(DropCard.add(page, order, product), product.key)
		end
	end
end

function RobuxShopWindow.init()
	local window = Windows.create("robux", "💎 ROBUX SHOP", Vector2.new(780, 620))
	local pages = ShopCards.makeTabs(window, { "DROPS", "PACKS", "GEAR", "BOOSTS" })
	ShopCards.useGrid(pages.DROPS, DropCard.SIZE, 10)
	ShopCards.useGrid(pages.PACKS, CARD, 10)
	ShopCards.useGrid(pages.GEAR, CARD, 10)
	ShopCards.useGrid(pages.BOOSTS, CARD, 10)
	buildGear(pages.GEAR)
	buildDrops(pages.DROPS)
	buildPacks(pages.PACKS)
	buildBoosts(pages.BOOSTS)
	Hud.menuButtons.shop.MouseButton1Click:Connect(function()
		Windows.toggle("robux")
	end)
end

return RobuxShopWindow
