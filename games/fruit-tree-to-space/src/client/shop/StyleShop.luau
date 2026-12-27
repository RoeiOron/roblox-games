--!strict
--[[
	The "Base Styles" window. Opens when you press E at the style stall on YOUR plot.

	The client only DISPLAYS and ASKS: it fires BaseStyle("Buy"/"Equip", name).
	The server checks coins/ownership and changes the plot (see BaseStyleService).
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local styleRemote = remotes:WaitForChild("BaseStyle")
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)

local player = Players.LocalPlayer

local fmt = Config.Abbrev -- 1.5K, 2.3M ... Qa, Qi (shared formatter)

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end

local function stroke(parent: Instance, color: Color3, thickness: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end

local function text(parent: Instance, size: UDim2, pos: UDim2, str: string, textSize: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextSize = textSize
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.TextStrokeTransparency = 0.5
	l.Text = str
	l.Parent = parent
	return l
end

-- Window
local gui = Instance.new("ScreenGui")
gui.Name = "StyleShop"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.DisplayOrder = 10 -- above the HUD and tutorial pointers
gui.Parent = player:WaitForChild("PlayerGui")

local window = Instance.new("Frame")
window.AnchorPoint = Vector2.new(0.5, 0.5)
window.Position = UDim2.fromScale(0.5, 0.5)
window.Size = UDim2.fromOffset(760, 470)
window.BackgroundColor3 = Color3.fromRGB(40, 36, 52)
window.Parent = gui
corner(window, 18)
stroke(window, Color3.fromRGB(255, 200, 90), 4)
UIKit.skin(window, { top = 84 }) -- blue glossy frame + LEGO-stud panel
local scale = Instance.new("UIScale")
scale.Parent = window

-- colored header bar, drawn under the title texts
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 80)
header.BackgroundColor3 = Color3.fromRGB(190, 85, 225)
header.Parent = window
corner(header, 18)
UIKit.skinHeader(header)

text(window, UDim2.new(1, 0, 0, 56), UDim2.fromOffset(0, 6), "🎨 Base Styles", 38, Color3.fromRGB(255, 220, 110))
text(
	window,
	UDim2.new(1, 0, 0, 22),
	UDim2.fromOffset(0, 54),
	"Change how your plot looks. Styles are just for looks!",
	18,
	Color3.fromRGB(255, 245, 255)
)

local close = Instance.new("TextButton")
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -12, 0, 12)
close.Size = UDim2.fromOffset(46, 46)
close.BackgroundColor3 = Color3.fromRGB(220, 70, 70)
close.FontFace = Config.FONT
close.TextSize = 28
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = window
corner(close, 12)
stroke(close, Color3.fromRGB(30, 20, 20), 2)

-- "Decor" -> the Decorations window (DecorShop), same stall
local decorBtn = Instance.new("TextButton")
decorBtn.Name = "DecorButton"
decorBtn.Position = UDim2.fromOffset(12, 12)
decorBtn.Size = UDim2.fromOffset(150, 46)
decorBtn.BackgroundColor3 = Color3.fromRGB(240, 140, 80)
decorBtn.FontFace = Config.FONT
decorBtn.TextSize = 24
decorBtn.TextColor3 = Color3.new(1, 1, 1)
decorBtn.TextStrokeTransparency = 0.4
decorBtn.Text = "🌻 Decor"
decorBtn.Parent = window
corner(decorBtn, 12)
stroke(decorBtn, Color3.fromRGB(30, 20, 20), 2)

local grid = Instance.new("Frame")
grid.BackgroundTransparency = 1
grid.Position = UDim2.fromOffset(20, 90)
grid.Size = UDim2.new(1, -40, 1, -106)
grid.Parent = window
local layout = Instance.new("UIGridLayout")
layout.CellSize = UDim2.fromOffset(170, 176)
layout.CellPadding = UDim2.fromOffset(10, 10)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = grid

-- Cards
local cards = {}

local function owned(name: string): boolean
	for entry in string.gmatch(player:GetAttribute("OwnedStyles") or "", "[^,]+") do
		if entry == name then
			return true
		end
	end
	return false
end

for i, style in Config.BaseStyles do
	local card = Instance.new("Frame")
	card.LayoutOrder = i
	card.Parent = grid
	corner(card, 12)
	local cardStroke = Instance.new("UIStroke")
	cardStroke.Thickness = 3
	cardStroke.Color = Color3.fromRGB(15, 15, 25)
	cardStroke.Parent = card
	UIKit.skinCard(card, Color3.fromRGB(70, 145, 235))

	text(card, UDim2.new(1, 0, 0, 30), UDim2.fromOffset(0, 4), style.Name, 22)

	-- preview: a mini checker floor with border + hedge + lamp
	local preview = Instance.new("Frame")
	preview.Position = UDim2.fromOffset(15, 38)
	preview.Size = UDim2.new(1, -30, 0, 70)
	preview.BackgroundColor3 = style.Colors.Border
	preview.Parent = card
	corner(preview, 8)
	local inner = Instance.new("Frame")
	inner.Position = UDim2.fromOffset(6, 6)
	inner.Size = UDim2.new(1, -12, 1, -12)
	inner.BackgroundTransparency = 1
	inner.ClipsDescendants = true
	inner.Parent = preview
	for gx = 0, 6 do
		for gy = 0, 2 do
			local tile = Instance.new("Frame")
			tile.BorderSizePixel = 0
			tile.Size = UDim2.fromScale(1 / 7, 1 / 3)
			tile.Position = UDim2.fromScale(gx / 7, gy / 3)
			tile.BackgroundColor3 = (gx + gy) % 2 == 0 and style.Colors.TileA or style.Colors.TileB
			tile.Parent = inner
		end
	end
	local hedge = Instance.new("Frame")
	hedge.BorderSizePixel = 0
	hedge.Size = UDim2.new(1, 0, 0, 8)
	hedge.BackgroundColor3 = style.Colors.Hedge
	hedge.Parent = inner
	local lamp = Instance.new("Frame")
	lamp.AnchorPoint = Vector2.new(1, 0)
	lamp.Position = UDim2.new(1, -4, 0, 12)
	lamp.Size = UDim2.fromOffset(10, 10)
	lamp.BackgroundColor3 = style.Colors.Lamp
	lamp.Parent = inner
	corner(lamp, 5)

	local price = text(card, UDim2.new(1, 0, 0, 22), UDim2.fromOffset(0, 110), "", 18)

	local button = Instance.new("TextButton")
	button.Position = UDim2.new(0, 12, 1, -42)
	button.Size = UDim2.new(1, -24, 0, 34)
	button.FontFace = Config.FONT
	button.TextSize = 20
	button.TextColor3 = Color3.new(1, 1, 1)
	button.TextStrokeTransparency = 0.4
	button.Parent = card
	corner(button, 10)
	stroke(button, Color3.fromRGB(20, 20, 30), 2)

	button.Activated:Connect(function()
		if owned(style.Name) then
			styleRemote:FireServer("Equip", style.Name)
		elseif style.GamePassId then
			buyInfo:Fire("Style", style.Name) -- ℹa Robux look: the info card first
		else
			styleRemote:FireServer("Buy", style.Name)
		end
	end)

	cards[style.Name] = { style = style, price = price, button = button, stroke = cardStroke }
end

local function refresh()
	local coins = player:GetAttribute("Coins") or 0
	local equipped = player:GetAttribute("BaseStyle")
	for name, c in cards do
		local style = c.style
		local isOwned = owned(name)
		c.stroke.Color = name == equipped and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(15, 15, 25)
		if style.GamePassId then
			c.price.Text = isOwned and "Owned" or ("R$ " .. tostring(style.RobuxPrice or "?"))
			c.price.TextColor3 = Color3.fromRGB(120, 255, 160)
		else
			c.price.Text = isOwned and "Owned" or (style.Price == 0 and "FREE" or ("$" .. fmt(style.Price)))
			c.price.TextColor3 = Color3.fromRGB(255, 225, 110)
		end
		c.button.BackgroundTransparency = 0
		if name == equipped then
			c.button.Text = "✔ Equipped"
			c.button.BackgroundColor3 = Color3.fromRGB(90, 90, 105)
		elseif isOwned then
			c.button.Text = "Equip"
			c.button.BackgroundColor3 = Color3.fromRGB(255, 160, 40) -- orange pops on the blue cards
		elseif style.GamePassId then
			c.button.Text = "Buy (Robux)"
			c.button.BackgroundColor3 = Color3.fromRGB(40, 170, 90)
		else
			c.button.Text = "Buy"
			c.button.BackgroundColor3 = Color3.fromRGB(60, 180, 70)
			c.button.BackgroundTransparency = coins >= style.Price and 0 or 0.5
		end
	end
end
for _, attrName in { "Coins", "OwnedStyles", "BaseStyle" } do
	player:GetAttributeChangedSignal(attrName):Connect(refresh)
end
refresh()

local openedAtStall = false -- opened from the menu button -> don't auto-close by distance

-- FIRST 5 MINUTES: styles + decorations unlock at Config.Unlocks.StylesDecor (Mango Tree).
-- Until then YOUR stall shows a lock and its prompt is off (only on this client; the server
-- refuses coin purchases too). Anyone who already owns a style or a decoration keeps access.
local function lockedNow(): boolean
	return (player:GetAttribute("TreeTier") or 0) < Config.Unlocks.StylesDecor
		and (player:GetAttribute("OwnedStyles") or "Meadow") == "Meadow"
		and (player:GetAttribute("Decor") or "") == ""
end
local lockBubble = Instance.new("BillboardGui")
lockBubble.Name = "StylesLockBubble"
lockBubble.Size = UDim2.fromOffset(230, 56)
lockBubble.StudsOffsetWorldSpace = Vector3.new(0, 4, 0)
lockBubble.MaxDistance = 120
lockBubble.Enabled = false
lockBubble.Parent = player:WaitForChild("PlayerGui")
do
	local l = text(
		lockBubble,
		UDim2.fromScale(1, 1),
		UDim2.new(),
		"🔒 Unlocks at the " .. Config.Trees[Config.Unlocks.StylesDecor].Name,
		22,
		Color3.fromRGB(255, 225, 110)
	)
	l.TextScaled = true
	l.TextStrokeTransparency = 0
end
local function refreshLock()
	local index = player:GetAttribute("PlotIndex")
	local plot = index and workspace.World.Plots:FindFirstChild("Plot" .. index)
	local stall = plot and plot:FindFirstChild("StyleStall")
	local locked = lockedNow()
	if stall then
		local prompt = stall:FindFirstChild("StylePrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			prompt.Enabled = not locked
		end
		lockBubble.Adornee = stall:FindFirstChild("LabelAnchor") or stall:FindFirstChildWhichIsA("BasePart", true)
	end
	lockBubble.Enabled = locked and stall ~= nil
end
for _, attrName in { "TreeTier", "OwnedStyles", "Decor", "PlotIndex" } do
	player:GetAttributeChangedSignal(attrName):Connect(refreshLock)
end
task.spawn(function() -- the stall can stream in later
	while true do
		refreshLock()
		task.wait(3)
	end
end)

local function open()
	if lockedNow() then
		return
	end
	refresh()
	gui.Enabled = true
	-- shrink to fit small screens (phones), like the other windows; the top bar isn't room
	local vs = workspace.CurrentCamera.ViewportSize
	local fit = math.clamp(
		math.min((vs.X - 20) / 760, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / 470),
		0.4,
		1
	)
	scale.Scale = fit * 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
end
local function hide()
	gui.Enabled = false
end
close.Activated:Connect(hide)

-- Open from the style stall on MY plot (the prompt exists on every plot)
ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if prompt.Name ~= "StylePrompt" or who ~= player then
		return
	end
	local index = player:GetAttribute("PlotIndex")
	local myPlot = index and workspace.World.Plots:FindFirstChild("Plot" .. index)
	if myPlot and prompt:IsDescendantOf(myPlot) then
		open()
		openedAtStall = true
	end
end)

-- The Styles button in the left menu (Menu) opens it from anywhere
local openWindow = ClientEvents.get("OpenWindow")

decorBtn.Activated:Connect(function()
	hide()
	openWindow:Fire("Decor")
end)
openWindow.Event:Connect(function(which)
	if which == "Styles" then
		if gui.Enabled then
			hide()
		else
			open()
			openedAtStall = false
		end
	elseif gui.Enabled then
		hide() -- another window opened
	end
end)

-- Close when walking away from the stall
task.spawn(function()
	while true do
		task.wait(0.5)
		if gui.Enabled and openedAtStall then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local index = player:GetAttribute("PlotIndex")
			local stall = index and workspace.World.Plots:FindFirstChild("Plot" .. index)
			stall = stall and stall:FindFirstChild("StyleStall")
			if root and stall and (root.Position - stall:GetPivot().Position).Magnitude > 25 then
				hide()
			end
		end
	end
end)

return nil
