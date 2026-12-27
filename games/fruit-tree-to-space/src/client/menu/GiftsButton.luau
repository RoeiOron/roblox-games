--!strict
-- The gift button and its timer.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local MenuButton = require(script.Parent.MenuButton)
local MenuTiles = require(script.Parent.MenuTiles)
local OfferBubbles = require(script.Parent.OfferBubbles)

local GiftsButton = {}

-- GIFTS: Playtime Rewards as a round bubble at the END of the money line at the top of the screen
-- (the HUD's TopBar), the same look as the Robux bubbles. While a gift is READY a green "FREE"
-- sign sits over it and it floats, its rays spin and a red "!" shows; otherwise it waits quietly with
-- the next-gift timer under it (no FREE sign then).
local GIFT_COLOR = Color3.fromRGB(170, 70, 235)
local giftsBtn = Instance.new("TextButton")
giftsBtn.Name = "GiftsButton"
giftsBtn.Text = ""
giftsBtn.AutoButtonColor = false
giftsBtn.BackgroundTransparency = 1
giftsBtn.Size = UDim2.fromOffset(76, 56) -- = the ball; the FREE sign + timer stick out
giftsBtn.LayoutOrder = 3
MenuParts.bouncy(giftsBtn)
task.spawn(function() -- into the top bar (built by the HUD) as soon as it exists
	local top = player.PlayerGui:WaitForChild("SkyTreeTopBar", 60)
	local bar = top and top:WaitForChild("TopBar", 10)
	giftsBtn.Parent = bar or MenuParts.gui
end)
GiftsButton.giftFx = Instance.new("Frame") -- everything that floats
GiftsButton.giftFx.BackgroundTransparency = 1
GiftsButton.giftFx.Size = UDim2.fromScale(1, 1)
GiftsButton.giftFx.Parent = giftsBtn
GiftsButton.giftPulse = Instance.new("UIScale")
GiftsButton.giftPulse.Parent = GiftsButton.giftFx
do
	local glow = Instance.new("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromOffset(38, 28)
	glow.Size = UDim2.fromOffset(80, 80)
	glow.BackgroundColor3 = GIFT_COLOR
	glow.BackgroundTransparency = 0.3
	glow.ZIndex = 1
	glow.Parent = GiftsButton.giftFx
	MenuParts.corner(glow, 40)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	gg.Parent = glow
end
GiftsButton.giftRays = Instance.new("Frame") -- only while a gift is ready
GiftsButton.giftRays.AnchorPoint = Vector2.new(0.5, 0.5)
GiftsButton.giftRays.Position = UDim2.fromOffset(38, 28)
GiftsButton.giftRays.Size = UDim2.fromOffset(10, 10)
GiftsButton.giftRays.BackgroundTransparency = 1
GiftsButton.giftRays.Visible = false
GiftsButton.giftRays.Parent = GiftsButton.giftFx
for k = 0, 3 do
	local ray = Instance.new("Frame")
	ray.AnchorPoint = Vector2.new(0.5, 0.5)
	ray.Position = UDim2.fromScale(0.5, 0.5)
	ray.Size = UDim2.fromOffset(104, 11)
	ray.Rotation = k * 45
	ray.BackgroundColor3 = Color3.new(1, 1, 1)
	ray.BorderSizePixel = 0
	ray.ZIndex = 1
	ray.Parent = GiftsButton.giftRays
	local rg = Instance.new("UIGradient")
	rg.Color = ColorSequence.new(Color3.fromRGB(255, 230, 120))
	rg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	rg.Parent = ray
end
do
	local ball = Instance.new("Frame") -- the round button itself
	ball.AnchorPoint = Vector2.new(0.5, 0.5)
	ball.Position = UDim2.fromOffset(38, 28)
	ball.Size = UDim2.fromOffset(58, 58)
	ball.BackgroundColor3 = GIFT_COLOR
	ball.ZIndex = 2
	ball.Parent = GiftsButton.giftFx
	MenuParts.corner(ball, 29)
	MenuParts.border(ball, MenuParts.INK, 3)
	MenuParts.shine(ball)
	local hi = Instance.new("Frame") -- glossy highlight on top
	hi.Position = UDim2.fromOffset(11, 5)
	hi.Size = UDim2.fromOffset(36, 13)
	hi.BackgroundColor3 = Color3.new(1, 1, 1)
	hi.BackgroundTransparency = 0.6
	hi.ZIndex = 3
	hi.Parent = ball
	MenuParts.corner(hi, 7)
end
GiftsButton.giftIcon =
	MenuParts.label(GiftsButton.giftFx, "🎁", UDim2.fromOffset(42, 42), UDim2.fromOffset(17, 7), 40, nil, 0)
GiftsButton.giftIcon.ZIndex = 5
-- the FREE sign over it (where the Robux bubbles show their price): ONLY while a gift is ready
GiftsButton.freeSign = Instance.new("Frame")
GiftsButton.freeSign.Name = "FreeSign"
GiftsButton.freeSign.AnchorPoint = Vector2.new(0.5, 0)
GiftsButton.freeSign.Position = UDim2.fromOffset(38, -6)
GiftsButton.freeSign.Size = UDim2.fromOffset(60, 22)
GiftsButton.freeSign.BackgroundColor3 = Color3.fromRGB(60, 210, 70)
GiftsButton.freeSign.ZIndex = 6
GiftsButton.freeSign.Visible = false
GiftsButton.freeSign.Parent = GiftsButton.giftFx
MenuParts.corner(GiftsButton.freeSign, 11)
MenuParts.border(GiftsButton.freeSign, MenuParts.INK, 2.5)
MenuParts.label(GiftsButton.freeSign, "FREE", UDim2.new(1, -6, 1, -4), UDim2.fromOffset(3, 2), 18, nil, 2).ZIndex = 7
-- under it: the next-gift timer / READY! (set 4x a second by the timers loop)
GiftsButton.giftTimerText =
	MenuParts.label(GiftsButton.giftFx, "Gifts", UDim2.fromOffset(110, 22), UDim2.fromOffset(-17, 59), 20, nil, 3)
GiftsButton.giftTimerText.ZIndex = 6
MenuTiles.badges.Gifts = MenuButton.redBadge(giftsBtn)
MenuTiles.badges.Gifts.Position = UDim2.fromOffset(66, 46) -- bottom-right of the ball (the FREE sign is on top)
giftsBtn.Activated:Connect(function()
	MenuButton.setStrip(false)
	openWindow:Fire("Gifts")
end)

function GiftsButton.refreshBoostAds()
	OfferBubbles.ads.Visible = workspace:GetAttribute("RushState") ~= "Live" and not Config.IsQuietStart(player)
	-- three Robux bubbles: x2 Luck + Gold Rush + Vault. (Passes are on the big offer card on
	-- the left and the Gifts bubble is on the money line, so nothing shows up twice.)
	local list = {}
	local function add(k: string)
		if #list < 3 and not table.find(list, k) then
			table.insert(list, k)
		end
	end
	if MenuParts.attr("RandomItemsRestricted") == false then
		add("ServerLuck")
	end
	add("GoldRush")
	add("CashBig")
	add("CashSmall") -- only shows where Server Luck isn't sold
	local sig = table.concat(list, ",")
	if sig ~= OfferBubbles.adSig then
		OfferBubbles.adSig = sig
		for _, c in OfferBubbles.ads:GetChildren() do
			if c:IsA("GuiButton") then
				c:Destroy()
			end
		end
		table.clear(OfferBubbles.adFx)
		table.clear(OfferBubbles.adNames)
		for i, k in list do
			OfferBubbles.adBubble(k, i)
		end
	end
	-- Server Luck running: the bubble shows its timer (buying again adds 15 more minutes)
	local luckName = OfferBubbles.adNames.ServerLuck
	if luckName then
		local left = (workspace:GetAttribute("ServerLuckUntil") or 0) - MenuParts.now()
		luckName.Text = left > 0 and MenuParts.clock(left) or OfferBubbles.AD_LOOK.ServerLuck.name
		luckName.TextColor3 = left > 0 and Color3.fromRGB(140, 255, 140) or Color3.new(1, 1, 1)
	end
	-- Gold Rush running: its bubble shows the time left (buying again adds more minutes)
	local rushName = OfferBubbles.adNames.GoldRush
	if rushName then
		local left = (workspace:GetAttribute("GoldRushUntil") or 0) - MenuParts.now()
		rushName.Text = left > 0 and MenuParts.clock(left) or OfferBubbles.AD_LOOK.GoldRush.name
		rushName.TextColor3 = left > 0 and Color3.fromRGB(255, 230, 120) or Color3.new(1, 1, 1)
	end
end
workspace:GetAttributeChangedSignal("RushState"):Connect(GiftsButton.refreshBoostAds)

return GiftsButton
