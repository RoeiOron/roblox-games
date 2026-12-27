--!strict
-- Money and basket at the top of the screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local HudParts = require(script.Parent.HudParts)

local TopBar: any = {}

-- Menu adds the green "+" (Shop) to the money and the Gifts bubble at the end. It sits in the
-- free part of Roblox's own top bar (GuiService.TopbarInset = right of Roblox's buttons), centered
-- when there's room, and shrinks on small screens (fitTop). (The old top-left panel with the tree name
-- + the m | ft switch is gone: the units switch lives in Menu > Settings now, Menu.)
TopBar.GuiService = game:GetService("GuiService")
local INK = Color3.fromRGB(15, 15, 22)
-- heights in m or ft: the server saves the choice (Menu > Settings) and sets "Imperial"
-- (first time: by country). Every height text uses Config.FormatHeight.
function TopBar.imperial(): boolean
	return player:GetAttribute("Imperial") == true
end

local PILL_H = 56
local MONEY_W, BASKET_W, GIFT_W, TOP_GAP = 280, 236, 76, 24
local BASKET_H = 40 -- the basket pill is slimmer than the money pill
local TOP_W = MONEY_W + BASKET_W + GIFT_W + 2 * TOP_GAP -- the line's width at scale 1

TopBar.topGui = Instance.new("ScreenGui")
TopBar.topGui.Name = "SkyTreeTopBar"
TopBar.topGui.ResetOnSpawn = false
TopBar.topGui.IgnoreGuiInset = true -- (0, 0) = the real top-left corner of the screen
TopBar.topGui.DisplayOrder = 4
TopBar.topGui.Parent = player:WaitForChild("PlayerGui")

local topBar = Instance.new("Frame")
topBar.Name = "TopBar"
topBar.AnchorPoint = Vector2.new(0.5, 0)
topBar.Position = UDim2.new(0.5, 0, 0, 10)
topBar.Size = UDim2.fromOffset(TOP_W, PILL_H)
topBar.BackgroundTransparency = 1
topBar.Parent = TopBar.topGui
TopBar.topScale = Instance.new("UIScale")
TopBar.topScale.Parent = topBar
do
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.HorizontalAlignment = Enum.HorizontalAlignment.Center
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, TOP_GAP) -- room for the round icons sticking out on the left
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = topBar
end

local function topPill(
	name: string,
	order: number,
	width: number,
	c1: Color3,
	c2: Color3,
	height: number?
): (Frame, UIGradient, UIScale)
	local f = Instance.new("Frame")
	f.Name = name
	f.LayoutOrder = order
	f.Size = UDim2.fromOffset(width, height or PILL_H)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.Parent = topBar
	HudParts.corner(f, 18)
	HudParts.stroke(f, INK, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(c1, c2)
	g.Parent = f
	local gloss = Instance.new("Frame") -- glossy strip along the top
	gloss.Position = UDim2.fromOffset(34, 5)
	gloss.Size = UDim2.new(1, -48, 0, 9)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.6
	gloss.BorderSizePixel = 0
	gloss.Parent = f
	HudParts.corner(gloss, 5)
	local sc = Instance.new("UIScale") -- "pop" when the number changes
	sc.Parent = f
	return f, g, sc
end
-- the round icon sticking out on the left of a pill
local function pillIcon(pill: Frame, c1: Color3, c2: Color3, size: number?): Frame
	local b = Instance.new("Frame")
	b.Name = "Icon"
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(0, 6, 0.5, 0)
	local s = size or 66
	b.Size = UDim2.fromOffset(s, s)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.ZIndex = 3
	b.Parent = pill
	HudParts.corner(b, s / 2)
	HudParts.stroke(b, INK, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(c1, c2)
	g.Parent = b
	return b
end
local function pillText(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	max: number,
	color: Color3,
	align: Enum.TextXAlignment,
	z: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.TextXAlignment = align
	l.ZIndex = z or 4
	l.Text = ""
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke") -- Contextual = an outline around the letters
	s.Color = INK
	s.Thickness = 3
	s.Parent = l
	return l
end

-- MONEY: counts up smoothly and "pops" every time you earn
local _, moneyScale
TopBar.money, _, moneyScale = topPill("Money", 1, MONEY_W, Color3.fromRGB(120, 230, 95), Color3.fromRGB(35, 150, 60))
local moneyBase = 1 -- the resting scale (the whole line is scaled by topScale)
do -- a gold coin with a "$"
	local coin = pillIcon(TopBar.money, Color3.fromRGB(255, 240, 130), Color3.fromRGB(235, 160, 25))
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromOffset(48, 48)
	ring.BackgroundTransparency = 1
	ring.ZIndex = 4
	ring.Parent = coin
	HudParts.corner(ring, 24)
	local rs = Instance.new("UIStroke")
	rs.Color = Color3.fromRGB(200, 120, 15)
	rs.Thickness = 2.5
	rs.Parent = ring
	local d = pillText(
		coin,
		UDim2.fromScale(1, 1),
		UDim2.fromOffset(0, -1),
		40,
		Color3.fromRGB(255, 250, 220),
		Enum.TextXAlignment.Center,
		5
	)
	d.Text = "$"
	d:FindFirstChildOfClass("UIStroke").Color = Color3.fromRGB(150, 85, 0)
end
-- (room on the right for Menu's green "+")
local moneyLabel = pillText(
	TopBar.money,
	UDim2.new(1, -96, 1, -10),
	UDim2.fromOffset(44, 5),
	40,
	Color3.new(1, 1, 1),
	Enum.TextXAlignment.Center
)
moneyLabel.Text = "$0"

local shownMoney, targetMoney = 0, nil
local moneyConn: RBXScriptConnection? = nil
local function renderMoney(v: number)
	moneyLabel.Text = "$" .. HudParts.fmt(math.floor(v + 0.5))
end
function TopBar.setMoney(n: number)
	if n == targetMoney then
		return
	end
	local earned = targetMoney ~= nil and n > targetMoney
	local spent = targetMoney ~= nil and n < targetMoney
	targetMoney = n
	-- count from the currently shown value to the new one (ease-out, 0.45 s)
	local from, start = shownMoney, os.clock()
	if moneyConn then
		moneyConn:Disconnect()
	end
	moneyConn = RunService.RenderStepped:Connect(function()
		local t = math.min((os.clock() - start) / 0.45, 1)
		shownMoney = from + (n - from) * (1 - (1 - t) ^ 3)
		renderMoney(shownMoney)
		if t >= 1 and moneyConn then
			moneyConn:Disconnect()
			moneyConn = nil
		end
	end)
	if earned then
		moneyScale.Scale = moneyBase * 1.12 -- pop!
		TweenService
			:Create(
				moneyScale,
				TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = moneyBase }
			)
			:Play()
	elseif spent then
		moneyScale.Scale = moneyBase * 0.92
		TweenService
			:Create(
				moneyScale,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
				{ Scale = moneyBase }
			)
			:Play()
	end
end

-- BASKET: how full it is + what it's worth. Full = red, pulsing, with a "FULL!" sign on top.
TopBar.BASKET_COLORS = { Color3.fromRGB(255, 195, 95), Color3.fromRGB(215, 115, 35) }
TopBar.FULL_COLORS = { Color3.fromRGB(255, 120, 100), Color3.fromRGB(200, 35, 40) }
local basketPill, basketPop
basketPill, TopBar.basketGrad, basketPop =
	topPill("Basket", 2, BASKET_W, TopBar.BASKET_COLORS[1], TopBar.BASKET_COLORS[2], BASKET_H)
do
	local icon = pillIcon(basketPill, Color3.fromRGB(255, 245, 215), Color3.fromRGB(240, 205, 150), 48)
	local e = pillText(
		icon,
		UDim2.new(1, -10, 1, -10),
		UDim2.fromOffset(5, 5),
		32,
		Color3.new(1, 1, 1),
		Enum.TextXAlignment.Center,
		5
	)
	e.Text = "🧺"
	e:FindFirstChildOfClass("UIStroke").Enabled = false
end
TopBar.basketCount = pillText(
	basketPill,
	UDim2.fromOffset(84, BASKET_H - 8),
	UDim2.fromOffset(32, 4),
	28,
	Color3.new(1, 1, 1),
	Enum.TextXAlignment.Left
)
TopBar.basketValue = pillText(
	basketPill,
	UDim2.new(1, -124, 1, -14),
	UDim2.fromOffset(116, 7),
	22,
	Color3.fromRGB(255, 235, 110),
	Enum.TextXAlignment.Right
)
TopBar.fullSign = Instance.new("Frame") -- like the Gifts bubble's FREE sign
TopBar.fullSign.Name = "FullSign"
TopBar.fullSign.AnchorPoint = Vector2.new(0.5, 0.5)
TopBar.fullSign.Position = UDim2.new(0.5, 14, 0, 0)
TopBar.fullSign.Size = UDim2.fromOffset(76, 24)
TopBar.fullSign.BackgroundColor3 = Color3.fromRGB(235, 45, 45)
TopBar.fullSign.ZIndex = 6
TopBar.fullSign.Visible = false
TopBar.fullSign.Parent = basketPill
HudParts.corner(TopBar.fullSign, 12)
HudParts.stroke(TopBar.fullSign, INK, 2.5)
pillText(
	TopBar.fullSign,
	UDim2.new(1, -8, 1, -4),
	UDim2.fromOffset(4, 2),
	18,
	Color3.new(1, 1, 1),
	Enum.TextXAlignment.Center,
	7
).Text =
	"FULL!"
TopBar.basketFull = false

-- where the line goes: centered at the top of the screen, never under Roblox's own buttons
local function fitTop()
	local vs = camera.ViewportSize
	local freeL, freeR = 0, vs.X
	local ok, inset = pcall(function()
		return TopBar.GuiService.TopbarInset
	end)
	if ok and inset and inset.Width > 0 then
		freeL, freeR = inset.Min.X, inset.Max.X
	end
	local room = math.max(160, freeR - freeL - 24 - 40) -- (the money's coin sticks out ~40 px on the left)
	local s = math.clamp(math.min(room / TOP_W, vs.Y / 620), 0.42, 1)
	TopBar.topScale.Scale = s
	local half = TOP_W * s / 2
	local lo = freeL + 12 + 40 * s + half
	local cx = math.clamp(vs.X / 2, lo, math.max(lo, freeR - 12 - half))
	topBar.Position = UDim2.fromOffset(math.floor(cx), 10)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitTop)
pcall(function()
	TopBar.GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fitTop)
end)
fitTop()
RunService.RenderStepped:Connect(function()
	if TopBar.basketFull then
		basketPop.Scale = 1 + 0.035 * math.sin(os.clock() * 7)
	elseif basketPop.Scale ~= 1 then
		basketPop.Scale = 1
	end
end)

return TopBar
