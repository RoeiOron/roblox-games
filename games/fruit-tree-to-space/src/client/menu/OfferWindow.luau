--!strict
-- A short offer with a countdown.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local buyPass = remotes:WaitForChild("BuyPass")

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)

local OfferWindow: any = {}

-- OFFER popup (from the climbing bar). Honest: no countdown, it stays until you close it.
OfferWindow.OFFER_SECONDS = 15 -- (unused: the countdown bar was removed on purpose)
local offerBody
OfferWindow.offerWin, offerBody, OfferWindow.offerScale =
	Windows.window("Offer", 440, 340, "", Color3.fromRGB(150, 70, 235))
-- was offerWin:FindFirstChildWhichIsA("Frame"):FindFirstChildOfClass("TextLabel") = nil since the
-- UIKit skin: every Offer popup errored ("attempt to index nil with 'Text'") and the Sell / x2 buttons did nothing
OfferWindow.offerTitle = OfferWindow.offerWin.Header.Title
OfferWindow.offerIcon = MenuParts.label(offerBody, "", UDim2.new(1, 0, 0, 80), UDim2.new(), 74, nil, 0)
OfferWindow.offerDesc = MenuParts.label(offerBody, "", UDim2.new(1, -10, 0, 54), UDim2.fromOffset(5, 84), 24, nil, 2.5)
OfferWindow.offerDesc.TextWrapped = true
local offerBuy = MenuParts.chunkyButton(
	offerBody,
	Color3.fromRGB(60, 200, 80),
	UDim2.new(0.62, 0, 0, 52),
	UDim2.new(0.19, 0, 0, 146)
)
OfferWindow.offerBuyText = MenuParts.label(offerBuy, "", UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 32, nil, 3)
OfferWindow.offerBuyText.ZIndex = 6
-- countdown bar
local barBack = Instance.new("Frame")
barBack.Position = UDim2.new(0, 10, 1, -26)
barBack.Size = UDim2.new(1, -20, 0, 16)
barBack.BackgroundColor3 = Color3.fromRGB(20, 25, 40)
barBack.Parent = offerBody
MenuParts.corner(barBack, 8)
local barFill = Instance.new("Frame")
barFill.Size = UDim2.fromScale(1, 1)
barFill.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
barFill.Parent = barBack
MenuParts.corner(barFill, 8)
local timerText = MenuParts.label(
	offerBody,
	"",
	UDim2.new(1, 0, 0, 20),
	UDim2.new(0, 0, 1, -50),
	18,
	Color3.fromRGB(255, 230, 150),
	2
)
barBack.Visible = false
timerText.Visible = false

OfferWindow.OFFERS = {
	FastClimb = {
		color = Color3.fromRGB(150, 70, 235),
		icon = "⚡",
		title = "x2 Climb Speed!",
		desc = "Climb twice as fast on every tree, forever.",
	},
	X2Cash = {
		color = Color3.fromRGB(255, 150, 20),
		icon = "💰",
		title = "x2 Cash!",
		desc = "Every basket you sell pays DOUBLE, forever.",
	},
	SellAnywhere = {
		color = Color3.fromRGB(30, 170, 110),
		icon = "💸",
		title = "Sell Anywhere!",
		desc = "Sell your basket from anywhere, even from the top of your tree. Forever.",
	},
}
OfferWindow.offerKey = nil :: string?
OfferWindow.offerEnds = 0
offerBuy.Activated:Connect(function()
	if OfferWindow.offerKey then
		buyPass:FireServer(OfferWindow.offerKey)
	end
end)

return OfferWindow
