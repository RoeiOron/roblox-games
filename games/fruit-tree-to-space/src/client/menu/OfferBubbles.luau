--!strict
-- Offer bubbles on the side of the screen.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)
local camera = workspace.CurrentCamera
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)

local OfferBubbles: any = {}

-- BOOST ADS (top-right): a shelf of shiny round offers (spinning rays, bobbing icon, pulse).
-- It shows the best 3 things you can still get: Server Luck first (with its live timer while
-- it runs), then passes you don't own, then gifts/cash. Tap = the normal Roblox purchase
-- prompt (the server validates everything); "Skip Gifts" opens the Gifts window first, so you
-- see exactly what you'd get. It steps aside while a Fruit Rush is live (its panel sits there).
OfferBubbles.ads = Instance.new("Frame")
OfferBubbles.ads.Name = "BoostAds"
OfferBubbles.ads.AnchorPoint = Vector2.new(1, 0)
OfferBubbles.ads.Position = UDim2.new(1, -10, 0, 4)
OfferBubbles.ads.Size = UDim2.fromOffset(258, 106)
OfferBubbles.ads.BackgroundTransparency = 1
OfferBubbles.ads.Parent = MenuParts.gui
local adsScale = Instance.new("UIScale")
adsScale.Parent = OfferBubbles.ads
local function fitAds()
	-- narrow screens too: shrink so the shelf doesn't run into the money in the middle
	local vs = camera.ViewportSize
	adsScale.Scale = math.clamp(math.min(vs.Y / 800, vs.X / 1500) * 1.12, 0.6, 1.12)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitAds)
fitAds()
do
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.Padding = UDim.new(0, 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = OfferBubbles.ads
end

OfferBubbles.AD_LOOK = {
	ServerLuck = { icon = "🍀", name = "x2 Luck", color = Color3.fromRGB(60, 200, 90) },
	X2Cash = { icon = "💰", name = "x2 Cash", color = Color3.fromRGB(255, 170, 30) },
	FastClimb = { icon = "⚡", name = "x2 Climb", color = Color3.fromRGB(160, 80, 240) },
	HelperSlots = { icon = "🐾", name = "+2 Pets", color = Color3.fromRGB(60, 150, 255) },
	RainbowTrail = { icon = "🌈", name = "Rainbow", color = Color3.fromRGB(240, 90, 200) },
	SellAnywhere = { icon = "💸", name = "Sell Any", color = Color3.fromRGB(30, 180, 120) },
	PlaytimeSkip = { icon = "🎁", name = "All Gifts", color = Color3.fromRGB(170, 70, 235) },
	CashBig = { icon = "🏦", name = "Vault", color = Color3.fromRGB(235, 60, 60) },
	CashSmall = { icon = "💵", name = "Cash", color = Color3.fromRGB(240, 100, 60) },
	GoldRush = { icon = "💰", name = "Gold Rush", color = Color3.fromRGB(255, 185, 30) },
}
OfferBubbles.adFx = {} -- animated bits: { rays, pulse (UIScale), icon, base, phase }
OfferBubbles.adNames = {} :: { [string]: TextLabel }
OfferBubbles.adSig = ""

local function adPrice(key: string): number?
	local p = Config.GamePasses[key] or Config.ProductInfo[key]
	return p and p.RobuxPrice
end

function OfferBubbles.adBubble(key: string, order: number)
	local look = OfferBubbles.AD_LOOK[key]
	local b = Instance.new("TextButton")
	b.Name = key .. "Ad"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromOffset(82, 106)
	b.LayoutOrder = order
	b.Parent = OfferBubbles.ads
	MenuParts.bouncy(b)
	local fx = Instance.new("Frame") -- everything that pulses
	fx.BackgroundTransparency = 1
	fx.Size = UDim2.fromScale(1, 1)
	fx.Parent = b
	local pulse = Instance.new("UIScale")
	pulse.Parent = fx
	-- glow + spinning rays
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromOffset(41, 46)
	glow.Size = UDim2.fromOffset(84, 84)
	glow.BackgroundColor3 = look.color
	glow.BackgroundTransparency = 0.3
	glow.ZIndex = 1
	glow.Parent = fx
	MenuParts.corner(glow, 42)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
	local rays = Instance.new("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromOffset(41, 46)
	rays.Size = UDim2.fromOffset(10, 10)
	rays.BackgroundTransparency = 1
	rays.Parent = fx
	for k = 0, 3 do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		ray.Size = UDim2.fromOffset(110, 11)
		ray.Rotation = k * 45
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		ray.BorderSizePixel = 0
		ray.ZIndex = 1
		ray.Parent = rays
		local rg = Instance.new("UIGradient")
		rg.Color = ColorSequence.new(look.color:Lerp(Color3.new(1, 1, 1), 0.4))
		rg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		rg.Parent = ray
	end
	-- the round button itself
	local ball = Instance.new("Frame")
	ball.AnchorPoint = Vector2.new(0.5, 0.5)
	ball.Position = UDim2.fromOffset(41, 46)
	ball.Size = UDim2.fromOffset(62, 62)
	ball.BackgroundColor3 = look.color
	ball.ZIndex = 2
	ball.Parent = fx
	MenuParts.corner(ball, 31)
	MenuParts.border(ball, MenuParts.INK, 3)
	MenuParts.shine(ball)
	local hi = Instance.new("Frame") -- glossy highlight on top
	hi.Position = UDim2.fromOffset(12, 6)
	hi.Size = UDim2.fromOffset(38, 14)
	hi.BackgroundColor3 = Color3.new(1, 1, 1)
	hi.BackgroundTransparency = 0.6
	hi.ZIndex = 3
	hi.Parent = ball
	MenuParts.corner(hi, 7)
	local icon = MenuParts.label(fx, look.icon, UDim2.fromOffset(46, 46), UDim2.fromOffset(18, 23), 42, nil, 0)
	icon.ZIndex = 5
	-- price pill on top
	local price = adPrice(key)
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromOffset(41, 0)
	pill.Size = UDim2.fromOffset(62, 22)
	pill.BackgroundColor3 = Color3.fromRGB(60, 210, 70)
	pill.ZIndex = 6
	pill.Visible = price ~= nil
	pill.Parent = fx
	MenuParts.corner(pill, 11)
	MenuParts.border(pill, MenuParts.INK, 2.5)
	MenuParts.label(
		pill,
		UIKit.ROBUX .. " " .. tostring(price or ""),
		UDim2.new(1, -6, 1, -4),
		UDim2.fromOffset(3, 2),
		18,
		nil,
		2
	).ZIndex =
		7
	-- name under it
	local name = MenuParts.label(fx, look.name, UDim2.new(1, 14, 0, 24), UDim2.new(0, -7, 1, -24), 22, nil, 3)
	name.ZIndex = 6
	OfferBubbles.adNames[key] = name
	table.insert(
		OfferBubbles.adFx,
		{ rays = rays, pulse = pulse, icon = icon, base = icon.Position, phase = order * 1.3 }
	)
	b.Activated:Connect(function()
		if key == "PlaytimeSkip" then
			openWindow:Fire("Gifts") -- see the gifts first; Skip All is in there
		elseif Config.GamePasses[key] then
			buyInfo:Fire("Pass", key)
		else
			if key == "ServerLuck" and MenuParts.attr("RandomItemsRestricted") ~= false then
				return
			end
			buyInfo:Fire("Product", key)
		end
	end)
end

return OfferBubbles
