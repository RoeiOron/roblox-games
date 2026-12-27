--!strict
--[[
	The "Upgrade Gear" window. Opens from the Boots stall on any plot (BootsPrompt) or the Boots
	button in the left menu (OpenWindow event, "Boots"). Also animates every Rainbow Boots part (tag
	"RainbowBoot") so the colors cycle.

	The client only DISPLAYS and ASKS: it fires Gear("Buy"/"Equip"/"Unequip", name).
	The server checks coins/order/ownership and builds boots + trail (see GearService).
]]

local CollectionService = game:GetService("CollectionService")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local gearRemote = remotes:WaitForChild("Gear")
local hintSeen = remotes:WaitForChild("HintSeen")
local purchase = remotes:WaitForChild("Purchase")

local player = Players.LocalPlayer
local fmt = Config.Abbrev

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number, border: boolean?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	if border ~= false then
		s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	s.Parent = parent
	return s
end

local function text(parent: Instance, size: UDim2, pos: UDim2, str: string, textSize: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextSize = textSize
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = str
	l.Parent = parent
	stroke(l, Color3.fromRGB(15, 15, 25), 2, false)
	return l
end

local RAINBOW = {
	Color3.fromRGB(255, 40, 40),
	Color3.fromRGB(255, 150, 30),
	Color3.fromRGB(255, 240, 40),
	Color3.fromRGB(60, 230, 70),
	Color3.fromRGB(40, 150, 255),
	Color3.fromRGB(170, 70, 255),
}
local function colorSequence(colors: { Color3 }): ColorSequence
	if #colors == 1 then
		return ColorSequence.new(colors[1])
	end
	local keys = {}
	for i, c in colors do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c))
	end
	return ColorSequence.new(keys)
end

-- Window
local gui = Instance.new("ScreenGui")
gui.Name = "GearShop"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.DisplayOrder = 10 -- above the HUD and tutorial pointers
gui.Parent = player:WaitForChild("PlayerGui")

local window = Instance.new("Frame")
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.53)
window.Size = UDim2.fromOffset(820, 500)
window.BackgroundColor3 = Color3.fromRGB(32, 44, 70)
window.Parent = gui
corner(window, 18)
stroke(window, Color3.fromRGB(15, 15, 25), 5)
UIKit.skin(window, { top = 84 }) -- blue glossy frame + LEGO-stud panel
local scale = Instance.new("UIScale")
scale.Parent = window

-- header strip
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 74)
header.BackgroundColor3 = Color3.fromRGB(255, 160, 30)
header.Parent = window
corner(header, 18)
local hg = Instance.new("UIGradient")
hg.Rotation = 90
hg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200))
hg.Parent = header
UIKit.skinHeader(header)
text(header, UDim2.new(1, 0, 0, 46), UDim2.fromOffset(0, 4), "🛠️ Upgrade Gear", 40)
local speedLabel = text(header, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 48), "", 20, Color3.fromRGB(255, 250, 210))

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 12)
close.Size = UDim2.fromOffset(50, 50)
close.BackgroundColor3 = Color3.fromRGB(225, 60, 60)
close.FontFace = Config.FONT
close.TextSize = 30
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = window
corner(close, 12)
stroke(close, Color3.fromRGB(15, 15, 25), 3)

local grid = Instance.new("ScrollingFrame")
grid.BackgroundTransparency = 1
grid.BorderSizePixel = 0
grid.Position = UDim2.fromOffset(16, 88)
grid.Size = UDim2.new(1, -32, 1, -100)
grid.ScrollBarThickness = 8
grid.AutomaticCanvasSize = Enum.AutomaticSize.Y
grid.CanvasSize = UDim2.new()
grid.Parent = window
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(182, 196)
layout.CellPadding = UDim2.fromOffset(12, 12)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid
local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 4)
pad.PaddingLeft = UDim.new(0, 4)
pad.Parent = grid

-- Cards
local cards = {}

-- coin boots: position in the ladder
local ladderIndex = {}
do
	local k = 0
	for _, g in Config.Gear do
		if Config.IsLadderGear(g) then
			k += 1
			ladderIndex[g.Name] = k
		end
	end
end

local function owns(g): boolean
	if g.GamePass then
		return player:GetAttribute("Pass_" .. g.GamePass) == true
	end
	if g.Exclusive then
		return ("," .. (player:GetAttribute("Exclusives") or "") .. ","):find("," .. g.Name .. ",", 1, true) ~= nil
	end
	return ladderIndex[g.Name] <= (player:GetAttribute("ClimbLevel") or 0)
end

-- Robux boots first (the flashy ones), then exclusives, then the coin ladder
local order = {}
for _, g in Config.Gear do
	if g.GamePass then
		table.insert(order, g)
	end
end
for _, g in Config.Gear do
	if g.Exclusive then
		table.insert(order, g)
	end
end
for _, g in Config.Gear do
	if Config.IsLadderGear(g) then
		table.insert(order, g)
	end
end

for i, g in order do
	local card = Instance.new("Frame")
	card.LayoutOrder = i
	card.Parent = grid
	corner(card, 12)
	local cardStroke = stroke(card, Color3.fromRGB(15, 15, 25), 3)
	UIKit.skinCard(
		card,
		g.GamePass and Color3.fromRGB(150, 85, 225)
			or g.Exclusive and Color3.fromRGB(230, 160, 40)
			or Color3.fromRGB(60, 130, 230)
	)

	text(card, UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 6), g.Name, 21)

	-- preview: the trail's colors as a fading streak
	local preview = Instance.new("Frame")
	preview.Position = UDim2.fromOffset(14, 38)
	preview.Size = UDim2.new(1, -28, 0, 44)
	preview.BackgroundColor3 = Color3.new(1, 1, 1)
	preview.Parent = card
	corner(preview, 22)
	local pg = Instance.new("UIGradient")
	pg.Color = colorSequence(g.Rainbow and RAINBOW or g.Colors)
	pg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.75, 0.25),
		NumberSequenceKeypoint.new(1, 0.9),
	})
	pg.Parent = preview
	local shine = TweenService:Create(
		pg,
		TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Offset = Vector2.new(0.08, 0) }
	)
	shine:Play()

	text(
		card,
		UDim2.new(1, 0, 0, 24),
		UDim2.fromOffset(0, 88),
		string.format("⚡ Climb x%s", tostring(g.Climb)),
		21,
		Color3.fromRGB(150, 255, 150)
	)
	local price = text(card, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 114), "", 19)

	local button = Instance.new("TextButton")
	button.Position = UDim2.new(0, 12, 1, -46)
	button.Size = UDim2.new(1, -24, 0, 36)
	button.FontFace = Config.FONT
	button.TextSize = 21
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Parent = card
	corner(button, 10)
	stroke(button, Color3.fromRGB(15, 15, 25), 3)
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Color = Color3.fromRGB(15, 15, 25)
	ts.Parent = button

	button.Activated:Connect(function()
		if player:GetAttribute("Trail") == g.Name then
			gearRemote:FireServer("Unequip")
		elseif owns(g) then
			gearRemote:FireServer("Equip", g.Name)
		else
			gearRemote:FireServer("Buy", g.Name)
		end
	end)

	cards[g.Name] = { gear = g, price = price, button = button, stroke = cardStroke }
end

-- BASKET card (first in the grid): coins double it 2 -> 4 -> 8, then the Robux basket passes
local bag = {}
do
	local card = Instance.new("Frame")
	card.LayoutOrder = -2
	card.Parent = grid
	corner(card, 12)
	stroke(card, Color3.fromRGB(15, 15, 25), 3)
	UIKit.skinCard(card, Color3.fromRGB(240, 140, 30))
	text(card, UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 6), "🧺 Basket", 21)
	bag.size = text(card, UDim2.new(1, 0, 0, 44), UDim2.fromOffset(0, 38), "", 34, Color3.fromRGB(255, 250, 210))
	text(card, UDim2.new(1, 0, 0, 24), UDim2.fromOffset(0, 88), "carry more fruit!", 19, Color3.fromRGB(150, 255, 150))
	bag.price = text(card, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 114), "", 19)
	local button = Instance.new("TextButton")
	button.Position = UDim2.new(0, 12, 1, -46)
	button.Size = UDim2.new(1, -24, 0, 36)
	button.FontFace = Config.FONT
	button.TextSize = 21
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Parent = card
	corner(button, 10)
	stroke(button, Color3.fromRGB(15, 15, 25), 3)
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Color = Color3.fromRGB(15, 15, 25)
	ts.Parent = button
	button.Activated:Connect(function()
		purchase:FireServer("Bag") -- the server checks coins / opens the Robux pass offer
	end)
	bag.button = button
end

-- BASKET STYLES card, right after the basket: the look you wear, in 3D -> "See styles" opens Shop >
-- Baskets at the styles (BasketStyles)
local styleCard = {}
do
	local BasketLook = require(ReplicatedStorage.SkyTree.Shared.visuals.BasketLook)
	local card = Instance.new("Frame")
	card.Name = "BasketStylesCard"
	card.LayoutOrder = -1
	card.Parent = grid
	corner(card, 12)
	stroke(card, Color3.fromRGB(15, 15, 25), 3)
	UIKit.skinCard(card, Color3.fromRGB(235, 95, 165))
	text(card, UDim2.new(1, -8, 0, 26), UDim2.fromOffset(4, 6), "🎨 Basket Styles", 21)
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = UDim2.new(1, -20, 0, 76)
	vp.Position = UDim2.fromOffset(10, 32)
	vp.Ambient = Color3.fromRGB(185, 185, 185)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-0.6, -1, -0.8)
	vp.Parent = card
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.Parent = vp
	vp.CurrentCamera = cam
	text(
		card,
		UDim2.new(1, 0, 0, 22),
		UDim2.fromOffset(0, 112),
		"Golden, Lava, Galaxy...",
		17,
		Color3.fromRGB(255, 240, 170)
	)
	local button = Instance.new("TextButton")
	button.Position = UDim2.new(0, 12, 1, -46)
	button.Size = UDim2.new(1, -24, 0, 36)
	button.FontFace = Config.FONT
	button.TextSize = 21
	button.TextColor3 = Color3.new(1, 1, 1)
	button.BackgroundColor3 = Color3.fromRGB(255, 160, 40)
	button.Text = "See styles"
	button.Parent = card
	corner(button, 10)
	stroke(button, Color3.fromRGB(15, 15, 25), 3)
	local ts = Instance.new("UIStroke")
	ts.Thickness = 2
	ts.Color = Color3.fromRGB(15, 15, 25)
	ts.Parent = button
	button.Activated:Connect(function()
		local ow = ClientEvents.find("OpenWindow")
		if ow then
			ow:Fire("BasketStyles")
		end -- (this window hides itself when another one opens)
	end)
	local function show()
		vp:ClearAllChildren()
		cam = Instance.new("Camera")
		cam.FieldOfView = 30
		cam.Parent = vp
		vp.CurrentCamera = cam
		local m, r = BasketLook.Preview(
			BasketLook.Valid(player:GetAttribute("BasketStyle")),
			math.max(8, player:GetAttribute("BagCapacity") or 8),
			5
		)
		m.Parent = vp
		cam.CFrame = CFrame.lookAt(Vector3.new(0, r * 0.9, r * 2.6), Vector3.new(0, r * 0.08, 0))
		styleCard.model = m
	end
	show()
	player:GetAttributeChangedSignal("BasketStyle"):Connect(show)
	player:GetAttributeChangedSignal("BagCapacity"):Connect(show)
end

local function refreshBag(coins: number)
	local cap = player:GetAttribute("BagCapacity") or Config.Bag.StartCapacity
	local cost, size = Config.BagUpgradeCost(cap)
	local nextPass = Config.NextBagPass(cap)
	bag.button.BackgroundTransparency = 0
	if cost and size then
		bag.size.Text = string.format("%d → %d", cap, size)
		bag.price.Text = "$" .. fmt(cost)
		bag.price.TextColor3 = Color3.fromRGB(255, 225, 90)
		bag.button.Text = "Upgrade"
		bag.button.BackgroundColor3 = Color3.fromRGB(70, 195, 70)
		bag.button.BackgroundTransparency = coins >= cost and 0 or 0.5
	elseif nextPass then
		local pass = Config.GamePasses[nextPass]
		bag.size.Text = string.format("%d → %d", cap, pass.Capacity)
		bag.price.Text = "R$ " .. tostring(pass.RobuxPrice)
		bag.price.TextColor3 = Color3.fromRGB(120, 255, 160)
		bag.button.Text = "Buy (Robux)"
		bag.button.BackgroundColor3 = Color3.fromRGB(40, 185, 90)
	else
		bag.size.Text = tostring(cap)
		bag.price.Text = "MAX"
		bag.price.TextColor3 = Color3.fromRGB(120, 255, 160)
		bag.button.Text = "✔ Max"
		bag.button.BackgroundColor3 = Color3.fromRGB(90, 95, 115)
	end
end

local function refresh()
	local coins = player:GetAttribute("Coins") or 0
	local equipped = player:GetAttribute("Trail") or ""
	local climbLevel = player:GetAttribute("ClimbLevel") or 0
	local rainbow = player:GetAttribute("Pass_RainbowTrail") == true
	local fast = player:GetAttribute("Pass_FastClimb") == true
	speedLabel.Text = string.format(
		"Basket %d  ·  climb speed x%s%s",
		player:GetAttribute("BagCapacity") or Config.Bag.StartCapacity,
		tostring(Config.GearClimbMult(climbLevel, rainbow, player:GetAttribute("Exclusives"))),
		fast and " (x2 pass!)" or ""
	)
	refreshBag(coins)

	for name, c in cards do
		local g = c.gear
		local isOwned = owns(g)
		c.stroke.Color = name == equipped and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(15, 15, 25)
		c.stroke.Thickness = name == equipped and 4 or 3
		c.button.BackgroundTransparency = 0
		if g.GamePass then
			c.price.Text = isOwned and "Owned" or ("R$ " .. tostring(Config.GamePasses[g.GamePass].RobuxPrice))
			c.price.TextColor3 = Color3.fromRGB(120, 255, 160)
		elseif g.Exclusive then
			c.price.Text = isOwned and "Owned" or "🎁 2h Playtime Reward"
			c.price.TextColor3 = Color3.fromRGB(255, 220, 90)
		else
			c.price.Text = isOwned and "Owned" or ("$" .. fmt(g.Price))
			c.price.TextColor3 = Color3.fromRGB(255, 225, 90)
		end
		if name == equipped then
			c.button.Text = "✔ Equipped"
			c.button.BackgroundColor3 = Color3.fromRGB(90, 95, 115)
		elseif isOwned then
			c.button.Text = "Equip"
			c.button.BackgroundColor3 = Color3.fromRGB(255, 160, 40) -- orange pops on the blue cards
		elseif g.GamePass then
			c.button.Text = "Buy (Robux)"
			c.button.BackgroundColor3 = Color3.fromRGB(40, 185, 90)
		elseif g.Exclusive then
			c.button.Text = "🎁 Exclusive"
			c.button.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
		elseif ladderIndex[name] ~= climbLevel + 1 then
			c.button.Text = "🔒 Locked"
			c.button.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
		else
			c.button.Text = "Buy"
			c.button.BackgroundColor3 = Color3.fromRGB(70, 195, 70)
			c.button.BackgroundTransparency = coins >= g.Price and 0 or 0.5
		end
	end
end
for _, attrName in
	{ "Coins", "Trail", "ClimbLevel", "Pass_RainbowTrail", "Pass_FastClimb", "Exclusives", "BagCapacity" }
do
	player:GetAttributeChangedSignal(attrName):Connect(function()
		if gui.Enabled then
			refresh()
		end
	end)
end

local camera = workspace.CurrentCamera
local function fitScale(): number -- shrink the window on small screens (phones)
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	return math.clamp(
		math.min((vs.X - 20) / 820, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / 500),
		0.4,
		1
	)
end

local openStall: Instance? = nil
local function open(stall: Instance)
	openStall = stall
	refresh()
	gui.Enabled = true
	local fit = fitScale()
	scale.Scale = fit * 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	hintSeen:FireServer("Gear") -- the tutorial arrow to this stall can stop now
	local cap = player:GetAttribute("BagCapacity") or Config.Bag.StartCapacity
	if
		Config.BagUpgradeCost(cap)
		and (player:GetAttribute("Coins") or 0) >= (Config.BagUpgradeCost(cap) or math.huge)
	then
		hintSeen:FireServer("Bag") -- ...and the "bigger basket" arrow (the basket card is right here)
	end
end
local function hide()
	gui.Enabled = false
	openStall = nil
end
close.Activated:Connect(hide)

-- The Boots stall on any plot opens the window
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if prompt.Name ~= "BootsPrompt" or who ~= player then
		return
	end
	local stall = prompt:FindFirstAncestor("BootsStall")
	if stall then
		open(stall)
	end
end)

-- ...and so does the Boots button in the left menu (Menu)
local openWindow = ClientEvents.get("OpenWindow")

openWindow.Event:Connect(function(which)
	if which == "Boots" then
		if gui.Enabled then
			hide()
		else
			open(nil :: any)
		end
	elseif gui.Enabled then
		hide() -- another window opened
	end
end)

-- Rainbow Boots: cycle the hue of every tagged part (visual only)
RunService.RenderStepped:Connect(function()
	local t = os.clock()
	if gui.Enabled and styleCard.model then -- the basket on the Basket Styles card sways
		styleCard.model:PivotTo(CFrame.Angles(0, math.sin(t * 0.9) * 0.7, 0))
	end
	for i, p in CollectionService:GetTagged("RainbowBoot") do
		if p:IsA("BasePart") then
			p.Color = Color3.fromHSV((t * 0.35 + i * 0.13) % 1, 0.85, 1)
		end
	end
end)

-- Close when walking away from the stall
task.spawn(function()
	while true do
		task.wait(0.5)
		if gui.Enabled then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if
				root
				and openStall
				and openStall.Parent
				and openStall:IsA("Model")
				and (root.Position - openStall:GetPivot().Position).Magnitude > 30
			then
				hide()
			end
		end
	end
end)

return nil
