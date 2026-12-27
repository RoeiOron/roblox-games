--!strict
-- Starts every part of the menu and refreshes it when the player's numbers change.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local OfferCards = require(script.Parent.OfferCards)
require(script.Parent.MenuButton)
require(script.Parent.MenuTiles)
local Badges = require(script.Parent.Badges)
local Windows = require(script.Parent.Windows)
local ShopWindow = require(script.Parent.ShopWindow)
local ComingSoon = require(script.Parent.ComingSoon)
local SettingsWindow = require(script.Parent.SettingsWindow)
local FeedbackWindow = require(script.Parent.FeedbackWindow)
local OfferWindow = require(script.Parent.OfferWindow)
local GiftsWindow = require(script.Parent.GiftsWindow)
local DrinksWindow = require(script.Parent.DrinksWindow)
local ActiveBoosts = require(script.Parent.ActiveBoosts)
local OfferBubbles = require(script.Parent.OfferBubbles)
local GiftsButton = require(script.Parent.GiftsButton)

-- Opening windows
local function hideAll()
	ShopWindow.shopWin.Visible, ComingSoon.soonWin.Visible, OfferWindow.offerWin.Visible, GiftsWindow.rewardsWin.Visible =
		false, false, false, false
	DrinksWindow.itemsWin.Visible = false
	SettingsWindow.settingsWin.Visible = false
	FeedbackWindow.fbWin.Visible = false
	OfferWindow.offerKey = nil
end

openWindow.Event:Connect(function(which: string, extra: any)
	local wasShop = ShopWindow.shopWin.Visible
	local wasRewards = GiftsWindow.rewardsWin.Visible
	local wasItems = DrinksWindow.itemsWin.Visible
	local wasSettings = SettingsWindow.settingsWin.Visible
	hideAll()
	if which == "Gifts" then
		if wasRewards then
			return
		end -- the button toggles
		GiftsWindow.refreshRewards()
		Windows.popIn(GiftsWindow.rewardsWin, GiftsWindow.rewardsScale)
	elseif which == "Shop" then
		if wasShop and extra ~= "Cash" then
			return
		end -- the button toggles
		ShopWindow.refreshShop()
		ShopWindow.shop.select(extra == "Cash" and "Cash" or (ShopWindow.shop.selected or "Passes"))
		UIKit.popIn(ShopWindow.shop, camera)
	elseif which == "SkySteps" then -- the Sky Steps tab of the Shop (from the Seed Shop, hints...)
		ShopWindow.refreshShop()
		ShopWindow.shop.select("SkySteps")
		UIKit.popIn(ShopWindow.shop, camera)
	elseif which == "BasketStyles" then -- basket styles live in the Shop's Baskets tab (BasketStyles scrolls to them)
		ShopWindow.refreshShop()
		ShopWindow.shop.select("Baskets")
		UIKit.popIn(ShopWindow.shop, camera)
	elseif which == "Items" then
		if wasItems then
			return
		end -- the tile toggles
		Badges.itemsSeenTotal = MenuParts.itemTotal() -- you've seen your new drinks now
		Badges.refreshBadges()
		DrinksWindow.refreshItems()
		Windows.popIn(DrinksWindow.itemsWin, DrinksWindow.itemsScale)
	elseif which == "Settings" then
		if wasSettings then
			return
		end -- the tile toggles
		SettingsWindow.paintSettings()
		Windows.popIn(SettingsWindow.settingsWin, SettingsWindow.settingsScale)
	elseif which == "Feedback" then
		FeedbackWindow.fbStatus.Text = ""
		Windows.popIn(FeedbackWindow.fbWin, FeedbackWindow.fbScale)
	elseif which == "Soon" then
		local s = ComingSoon.SOON[extra] or ComingSoon.SOON.Eggs
		ComingSoon.soonIcon.Text, ComingSoon.soonText.Text = s[1], s[2]
		Windows.popIn(ComingSoon.soonWin, ComingSoon.soonScale)
	elseif which == "Offer" then
		local o = OfferWindow.OFFERS[extra]
		if not o or MenuParts.hasPass(extra) then
			return
		end
		OfferWindow.offerKey = extra
		OfferWindow.offerTitle.Text = o.title
		OfferWindow.offerTitle.Parent.BackgroundColor3 = o.color
		OfferWindow.offerIcon.Text = o.icon
		OfferWindow.offerDesc.Text = o.desc
		OfferWindow.offerBuyText.Text = "Buy  R$ " .. Config.GamePasses[extra].RobuxPrice
		OfferWindow.offerEnds = os.clock() + OfferWindow.OFFER_SECONDS
		Windows.popIn(OfferWindow.offerWin, OfferWindow.offerScale)
	end
end)

-- green "+" at the right end of the money pill (top bar) -> Shop, cash section
task.spawn(function()
	local top = player.PlayerGui:WaitForChild("SkyTreeTopBar", 60)
	local bar = top and top:WaitForChild("TopBar", 10)
	local money = bar and bar:WaitForChild("Money", 10)
	if not money then
		return
	end
	local plus = MenuParts.chunkyButton(money, Color3.fromRGB(60, 200, 80), UDim2.fromOffset(42, 42))
	plus.Name = "PlusButton"
	plus.AnchorPoint = Vector2.new(1, 0.5)
	plus.Position = UDim2.new(1, -7, 0.5, 0)
	plus.ZIndex = 5
	MenuParts.label(plus, "+", UDim2.fromScale(1, 1), UDim2.fromOffset(0, -2), 38, nil, 2.5).ZIndex = 6
	plus.Activated:Connect(function()
		openWindow:Fire("Shop", "Cash")
	end)
end)

-- Live updates
local function refreshAll()
	OfferCards.refreshOffers()
	GiftsButton.refreshBoostAds()
	Badges.refreshBadges()
	if ShopWindow.shopWin.Visible then
		ShopWindow.refreshShop()
	end
	if DrinksWindow.itemsWin.Visible then
		DrinksWindow.refreshItems()
	end
	if OfferWindow.offerKey and MenuParts.hasPass(OfferWindow.offerKey) then -- just bought it
		OfferWindow.offerWin.Visible = false
		OfferWindow.offerKey = nil
	end
end
for _, n in
	{
		"Coins",
		"TreeTier",
		"TreeLevel",
		"ClimbLevel",
		"OwnedStyles",
		"BagCapacity",
		"Items",
		"PlotIndex",
		"Pass_FastClimb",
		"Pass_AutoClimb",
		"Pass_X2Cash",
		"Pass_RainbowTrail",
		"Pass_SellAnywhere",
		"Pass_BigBasket",
		"Pass_HugeBasket",
		"Pass_GiantBasket",
		"Pass_HelperSlots",
		"RandomItemsRestricted",
		"Pass_AutoFarm",
		"Pass_PetInfernoDragon",
		"Pass_PetPhoenix",
		"Pass_PetStarUnicorn",
		"Replants",
	}
do
	player:GetAttributeChangedSignal(n):Connect(refreshAll)
end
refreshAll()

player:GetAttributeChangedSignal("PlaytimeClaimed"):Connect(function()
	if GiftsWindow.rewardsWin.Visible then
		GiftsWindow.refreshRewards()
	end
end)

-- timers (4x a second is plenty)
task.spawn(function()
	while true do
		local ready, left = GiftsWindow.giftState()
		local text = ready and "READY!" or (left and MenuParts.clock(left) or MenuParts.clock(GiftsWindow.resetLeft()))
		local color = ready and Color3.fromRGB(120, 255, 120)
			or (left and Color3.new(1, 1, 1) or Color3.fromRGB(170, 175, 190))
		GiftsButton.giftTimerText.Text = text
		GiftsButton.giftTimerText.TextColor3 = color
		if ready ~= Badges.giftReady then
			Badges.giftReady = ready
			Badges.refreshBadges()
		end
		if GiftsWindow.rewardsWin.Visible then
			GiftsWindow.refreshRewards()
		end
		if DrinksWindow.itemsWin.Visible then
			DrinksWindow.refreshItems()
		end
		ActiveBoosts.refreshChips()
		GiftsButton.refreshBoostAds()
		task.wait(0.25)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	local t = os.clock()
	for _, r in OfferCards.spinners do
		r.Rotation = (r.Rotation + dt * 40) % 360
	end
	for _, b in OfferCards.bobbers do
		b.obj.Position = b.base + UDim2.fromOffset(0, math.sin(t * 2.5 + b.phase) * 4)
	end
	-- Gifts bubble (top bar): the FREE sign, the float and the spinning rays ONLY while a gift is ready
	GiftsButton.giftRays.Visible = Badges.giftReady
	GiftsButton.freeSign.Visible = Badges.giftReady
	if Badges.giftReady then
		GiftsButton.giftRays.Rotation = (GiftsButton.giftRays.Rotation + dt * 60) % 360
		GiftsButton.giftFx.Position = UDim2.fromOffset(0, math.sin(t * 3) * 4)
		GiftsButton.giftPulse.Scale = 1 + 0.06 * math.sin(t * 4)
		GiftsButton.giftIcon.Rotation = math.sin(t * 6) * 8
	elseif GiftsButton.giftPulse.Scale ~= 1 then
		GiftsButton.giftFx.Position = UDim2.new()
		GiftsButton.giftPulse.Scale = 1
		GiftsButton.giftIcon.Rotation = 0
	end
	if OfferBubbles.ads.Visible then
		for _, a in OfferBubbles.adFx do
			a.rays.Rotation = (a.rays.Rotation + dt * 50) % 360
			a.pulse.Scale = 1 + 0.05 * math.sin(t * 3 + a.phase)
			a.icon.Position = a.base + UDim2.fromOffset(0, math.sin(t * 2.5 + a.phase) * 3)
		end
	end
	-- (no offer countdown on purpose: see the OFFER popup section)
end)

return nil
