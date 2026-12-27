--!strict
-- The coins shop: the pan ladder and the upgrades. It opens at the market stall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local EconomySettings = require(Shared.settings.Economy)
local GearSettings = require(Shared.settings.Gear)
local Format = require(Shared.logic.Format)
local ShopMath = require(Shared.logic.ShopMath)

local Client = script.Parent.Parent
local PlayerStats = require(Client.ui.PlayerStats)
local ShopCards = require(Client.ui.ShopCards)
local Theme = require(Client.ui.Theme)
local Toasts = require(Client.ui.Toasts)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local BuyUpgradeRemote = Remotes.BuyUpgrade :: RemoteFunction
local BuyGearRemote = Remotes.BuyGear :: RemoteFunction

local ShopWindow = {}

local CARD = Vector2.new(700, 120)
local UPGRADES = { { key = "Plate", icon = "🍽" }, { key = "Balance", icon = "⚖" } }

local panButtons: { [string]: TextButton } = {}
local upgradeButtons: { [string]: TextButton } = {}

local function buildPans(page: ScrollingFrame)
	for i, gear in ipairs(GearSettings.List) do
		if gear.kind == "pan" then
			local b = ShopCards.addGear(page, i, gear)
			panButtons[gear.key] = b
			b.MouseButton1Click:Connect(function()
				Toasts.showResult(BuyGearRemote:InvokeServer(gear.key))
			end)
		end
	end
end

local function buildUpgrades(page: ScrollingFrame)
	for i, upgrade in ipairs(UPGRADES) do
		local def = EconomySettings.Upgrades[upgrade.key]
		local _, b = ShopCards.addCard(page, i, upgrade.icon, def.name, def.desc)
		upgradeButtons[upgrade.key] = b
		b.MouseButton1Click:Connect(function()
			Toasts.showResult(BuyUpgradeRemote:InvokeServer(upgrade.key))
		end)
	end
end

-- A better pan replaces the ones below it, so those count as owned too.
local function bestPanIndex(): number
	local owned = PlayerStats.list("GearOwned")
	local best = 0
	for i, gear in ipairs(GearSettings.List) do
		if gear.kind == "pan" and (gear.cost == 0 or table.find(owned, gear.key)) then
			best = i
		end
	end
	return best
end

local function refreshPans(coins: number)
	local rebirths = PlayerStats.number("Rebirths")
	local best = bestPanIndex()
	for i, gear in ipairs(GearSettings.List) do
		local b = panButtons[gear.key]
		if not b then
			continue
		elseif i <= best then
			ShopCards.setButton(b, "OWNED", Theme.DISABLED)
		elseif rebirths < gear.rebirth then
			ShopCards.setButton(b, ("🔒 REBIRTH %d"):format(gear.rebirth), Theme.DISABLED)
		else
			ShopCards.setButton(
				b,
				"$" .. Format.short(gear.cost),
				if coins >= gear.cost then Theme.BUY else Theme.DISABLED
			)
		end
	end
end

local function refreshUpgrades(coins: number)
	for key, b in pairs(upgradeButtons) do
		local level = PlayerStats.number(key .. "Level")
		if level >= EconomySettings.Upgrades[key].maxLevel then
			ShopCards.setButton(b, ("MAX  Lv %d"):format(level), Theme.DISABLED)
		else
			local cost = ShopMath.upgradeCost(key, level)
			ShopCards.setButton(
				b,
				("Lv %d  $%s"):format(level + 1, Format.short(cost)),
				if coins >= cost then Theme.BUY else Theme.DISABLED
			)
		end
	end
end

function ShopWindow.init()
	local window = Windows.create("shop", "🛒 SHOP", Vector2.new(760, 600))
	local header = window:FindFirstChild("Header") :: Frame
	local coinsLabel = Widgets.label(
		header,
		"Coins",
		"$0",
		UDim2.fromOffset(260, 64),
		UDim2.new(1, -330, 0, 0),
		30,
		Color3.new(1, 1, 1),
		Enum.TextXAlignment.Right
	)
	coinsLabel.ZIndex = 3
	Widgets.outline(coinsLabel, 3)
	local pages = ShopCards.makeTabs(window, { "PANS", "UPGRADES" })
	ShopCards.useGrid(pages.PANS, CARD, 10)
	ShopCards.useGrid(pages.UPGRADES, CARD, 10)
	buildPans(pages.PANS)
	buildUpgrades(pages.UPGRADES)
	PlayerStats.watch({ "Coins", "Rebirths", "GearOwned", "PlateLevel", "BalanceLevel" }, function()
		local coins = PlayerStats.number("Coins")
		coinsLabel.Text = "$" .. Format.short(coins)
		refreshPans(coins)
		refreshUpgrades(coins)
	end)
end

return ShopWindow
