--!strict
--[[
	quick-sell buttons above the
	bottom bar, so a full basket never means a long walk back:

	  • Basket FULL      -> [Teleport to Sell] (free)  +  [Sell Anywhere] (opens the offer)
	  • Own the pass -> [SELL HARVEST · $X] whenever your basket has fruit

	The client only ASKS (remote "QuickSell": "Teleport" / "Sell"); QuickSellService on the
	server checks the basket, the pass and the cooldowns.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local quickSell = remotes:WaitForChild("QuickSell")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local fmt = Config.Abbrev
local INK = Color3.fromRGB(15, 15, 22)
local TELEPORT_COOLDOWN = 3 -- same as the server

local function attr(name: string): any
	return player:GetAttribute(name)
end

local function openWindow(): BindableEvent?
	return ClientEvents.find("OpenWindow") :: BindableEvent?
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeQuickSell"
gui.ResetOnSpawn = false
gui.DisplayOrder = 4
gui.Parent = player:WaitForChild("PlayerGui")

local row = Instance.new("Frame")
row.AnchorPoint = Vector2.new(0.5, 1)
row.Position = UDim2.new(0.5, 0, 1, -110) -- just above the bottom bar
row.Size = UDim2.fromOffset(560, 54)
row.BackgroundTransparency = 1
row.Parent = gui
local rowScale = Instance.new("UIScale")
rowScale.Parent = row
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.Padding = UDim.new(0, 12)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = row

local function fit()
	-- like the bars (the HUD): phones (short screens) get the smaller size, and the row
	-- sits right above the (smaller) bottom bar
	local vs = camera.ViewportSize
	local hs = vs.Y < 600 and math.clamp(vs.Y / 620, 0.55, 1) or 1
	rowScale.Scale = math.clamp(math.min((vs.X - 24) / 590, hs), 0.45, 1)
	row.Position = UDim2.new(0.5, 0, 1, -(16 + 82 * hs + 12))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

local function button(order: number, width: number, color: Color3): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.LayoutOrder = order
	b.Size = UDim2.fromOffset(width, 50)
	b.BackgroundColor3 = color
	b.Visible = false
	b.Parent = row
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = b
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, -12, 1, -10)
	l.Position = UDim2.fromOffset(6, 5)
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Parent = b
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 26
	tc.Parent = l
	local ts = Instance.new("UIStroke")
	ts.Color = INK
	ts.Thickness = 2.5
	ts.Parent = l
	-- little press bounce
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.MouseButton1Down:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.08), { Scale = 0.93 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseLeave:Connect(function()
		sc.Scale = 1
	end)
	return b, l
end

local teleportB, teleportT = button(1, 250, Color3.fromRGB(40, 150, 255))
local offerB, offerT = button(2, 220, Color3.fromRGB(30, 170, 110))
local sellB, sellT = button(3, 300, Color3.fromRGB(30, 170, 110))
teleportT.Text = "🚀 Teleport to Sell"

-- State
local teleportReadyAt = 0

local function basketWorth(): number
	-- the same multiplier as the server's SellAll (Config.SellMultiplier: passes, drinks, friends, Replants)
	return (attr("FruitValue") or 0) * Config.SellMultiplier(player)
end

local function refresh()
	local count, cap = attr("FruitCount") or 0, attr("BagCapacity") or 3
	local full = count > 0 and count >= cap
	local hasPass = attr("Pass_SellAnywhere") == true
	-- SELL HARVEST / Sell Anywhere now live in the bottom bar (the HUD's SellButton, where the
	-- Basket upgrade was). This row keeps the free Teleport to Sell.
	sellB.Visible = false
	sellT.Text = "💸 SELL HARVEST · $" .. fmt(basketWorth())
	teleportB.Visible = full and not hasPass
	offerB.Visible = false
	offerT.Text = "💸 Sell Anywhere"
	local waiting = os.clock() < teleportReadyAt
	teleportB.BackgroundTransparency = waiting and 0.5 or 0
end

teleportB.Activated:Connect(function()
	if os.clock() < teleportReadyAt then
		return
	end
	teleportReadyAt = os.clock() + TELEPORT_COOLDOWN
	local stop = ClientEvents.find("StopClimbing")
	if stop then
		stop:Fire() -- let go of the trunk first (the HUD)
	end
	quickSell:FireServer("Teleport")
	refresh()
	task.delay(TELEPORT_COOLDOWN, refresh)
end)

sellB.Activated:Connect(function()
	quickSell:FireServer("Sell")
end)

offerB.Activated:Connect(function()
	local ow = openWindow()
	if ow then
		ow:Fire("Offer", "SellAnywhere") -- the timed offer popup (Menu)
	end
end)

for _, n in
	{
		"FruitCount",
		"FruitValue",
		"BagCapacity",
		"Pass_SellAnywhere",
		"Pass_X2Cash",
		"BoostCashUntil",
		"FriendBoost",
		"Replants",
	}
do
	player:GetAttributeChangedSignal(n):Connect(refresh)
end
refresh()

return nil
