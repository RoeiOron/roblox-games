--!strict
-- The collection book: a page per index tier, with unknown pancakes hidden.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local IndexSettings = require(Shared.settings.Index)
local Format = require(Shared.logic.Format)
local IndexProgress = require(Shared.logic.IndexProgress)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Client = script.Parent.Parent
local Hud = require(Client.ui.Hud)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local GetIndexRemote = Remotes.GetIndex :: RemoteFunction

local IndexWindow = {}

local WHITE = Color3.new(1, 1, 1)
local TAB_ON = Color3.fromRGB(110, 75, 50)
local TAB_OFF = Color3.fromRGB(70, 52, 40)

type Page = { grid: ScrollingFrame, tab: TextButton, count: TextLabel, name: string }
type Cell = { frame: Frame, swatch: Frame, question: TextLabel, name: TextLabel, rarity: TextLabel }

local window: Frame
local tip: TextLabel
local goal: TextLabel
local progressFill: Frame
local progressText: TextLabel
local pages: { [string]: Page } = {}
local cells: { [string]: Cell } = {}
local currentTier = "N"
local discovered: { [string]: boolean } = {}

local function showTip(cell: Frame, kind: string)
	tip.Text = ("💰 +$%s / s"):format(Format.short(PancakePrices.income(kind)))
	local offset = cell.AbsolutePosition - window.AbsolutePosition
	tip.Position = UDim2.fromOffset(offset.X + cell.AbsoluteSize.X / 2, offset.Y - 4)
	tip.Visible = true
end

local function hideTip()
	tip.Visible = false
end

local function selectTier(key: string)
	currentTier = key
	for k, page in pairs(pages) do
		page.grid.Visible = k == key
		page.tab.BackgroundColor3 = if k == key then TAB_ON else TAB_OFF
	end
	local name = pages[key].name
	local n, total = IndexProgress.progress(discovered, key)
	local isDone = n / total >= IndexSettings.BONUS_AT
	goal.Text = if isDone
		then ("✅ %s done: +1 plate slot earned!"):format(name)
		else ("Collect %d%% %s pancakes for +1 plate slot"):format(math.floor(IndexSettings.BONUS_AT * 100), name)
	progressFill.Size = UDim2.fromScale(n / total, 1)
	progressText.Text = ("%d/%d"):format(n, total)
end

local function buildCell(grid: ScrollingFrame, order: number, kind: string)
	local cell = Instance.new("Frame")
	cell.Name = kind
	cell.LayoutOrder = order
	cell.BackgroundColor3 = Color3.fromRGB(240, 226, 205)
	cell.BorderSizePixel = 0
	cell.ZIndex = 3
	Widgets.corner(cell, 8)
	Widgets.stroke(cell, Theme.DARK_BORDER, 2)
	cell.Parent = grid
	local swatch = Instance.new("Frame")
	swatch.Name = "Swatch"
	swatch.Size = UDim2.fromOffset(52, 52)
	swatch.Position = UDim2.new(0.5, -26, 0, 8)
	swatch.BorderSizePixel = 0
	swatch.ZIndex = 4
	Widgets.corner(swatch, 26)
	Widgets.stroke(swatch, Theme.BROWN, 3)
	swatch.Parent = cell
	local q = Widgets.label(swatch, "Q", "?", UDim2.fromScale(1, 1), UDim2.new(), 30, WHITE, Enum.TextXAlignment.Center)
	q.ZIndex = 5
	local name = Widgets.label(
		cell,
		"Name",
		"?",
		UDim2.new(1, -8, 0, 38),
		UDim2.fromOffset(4, 60),
		18,
		Theme.BROWN,
		Enum.TextXAlignment.Center
	)
	name.TextWrapped = true
	name.TextYAlignment = Enum.TextYAlignment.Center
	name.ZIndex = 4
	local v = Widgets.label(
		cell,
		"Val",
		"",
		UDim2.new(1, -8, 0, 22),
		UDim2.fromOffset(4, 98),
		16,
		Theme.MUTED,
		Enum.TextXAlignment.Center
	)
	v.ZIndex = 4
	v.TextStrokeColor3 = Color3.fromRGB(40, 22, 10)
	v.TextStrokeTransparency = 0
	cell.MouseEnter:Connect(function()
		showTip(cell, kind)
	end)
	cell.MouseLeave:Connect(hideTip)
	cell.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then -- phones have no hover
			showTip(cell, kind)
			task.delay(2, hideTip)
		end
	end)
	cells[kind] = { frame = cell, swatch = swatch, question = q, name = name, rarity = v }
end

local function buildTab(column: Frame, order: number, t: any): (TextButton, TextLabel)
	local b = Widgets.button(
		column,
		"Tier" .. t.key,
		"",
		UDim2.fromOffset(200, 74),
		UDim2.new(),
		Color3.fromRGB(70, 52, 40),
		Theme.CREAM
	)
	b.LayoutOrder = order
	b.ZIndex = 3
	Widgets.stroke(b, Color3.fromRGB(30, 20, 12), 3)
	local ic = Widgets.label(
		b,
		"Icon",
		t.icon,
		UDim2.fromOffset(56, 74),
		UDim2.fromOffset(6, 0),
		36,
		WHITE,
		Enum.TextXAlignment.Center
	)
	ic.ZIndex = 4
	local nm = Widgets.label(b, "Name", t.name, UDim2.new(1, -66, 0, 40), UDim2.fromOffset(62, 8), 32, t.color)
	nm.ZIndex = 4
	Widgets.outline(nm, 2.5, Color3.new(0, 0, 0))
	local sub = Widgets.label(
		b,
		"Count",
		"",
		UDim2.new(1, -66, 0, 20),
		UDim2.fromOffset(64, 46),
		16,
		Color3.fromRGB(235, 220, 200)
	)
	sub.ZIndex = 4
	b.MouseButton1Click:Connect(function()
		selectTier(t.key)
	end)
	return b, sub
end

local function buildGrid(t: any): ScrollingFrame
	local g = Instance.new("ScrollingFrame")
	g.Name = "Grid" .. t.key
	g.BackgroundTransparency = 1
	g.BorderSizePixel = 0
	g.ScrollBarThickness = 6
	g.AutomaticCanvasSize = Enum.AutomaticSize.Y
	g.CanvasSize = UDim2.new()
	g.Size = UDim2.new(1, -244, 0, 462)
	g.Position = UDim2.fromOffset(228, 78)
	g.ZIndex = 2
	g.Visible = false
	g.Parent = window
	local gl = Instance.new("UIGridLayout")
	gl.CellSize = UDim2.fromOffset(150, 124)
	gl.CellPadding = UDim2.fromOffset(6, 6)
	gl.SortOrder = Enum.SortOrder.LayoutOrder
	gl.Parent = g
	return g
end

local function refresh(data: { [string]: boolean })
	discovered = data
	for kind, cell in pairs(cells) do
		local isKnown = discovered[kind] == true
		local rarity, rarityColor = PancakePrices.rarity(kind)
		cell.swatch.BackgroundColor3 = if isKnown then (PancakeKinds.style(kind)) else Color3.fromRGB(25, 25, 30)
		cell.question.Visible = not isKnown
		cell.name.Text = if isKnown then PancakeKinds.name(kind) else "???"
		cell.name.TextColor3 = if isKnown then Theme.BROWN else Theme.MUTED
		cell.rarity.Text = if isKnown then rarity else "???"
		cell.rarity.TextColor3 = if isKnown then rarityColor else Theme.MUTED
		cell.frame.BackgroundColor3 = if isKnown then Color3.fromRGB(250, 240, 220) else Color3.fromRGB(236, 226, 210)
	end
	for key, page in pairs(pages) do
		page.count.Text = ("%d/%d"):format(IndexProgress.progress(discovered, key))
	end
	selectTier(currentTier)
end

local function open()
	Windows.show("index")
	local ok, data = pcall(function()
		return GetIndexRemote:InvokeServer()
	end)
	refresh(if ok and type(data) == "table" then data else {})
end

function IndexWindow.init()
	window = Windows.create("index", "📖 PANCAKE INDEX", Vector2.new(900, 640))
	local column = Instance.new("Frame")
	column.BackgroundTransparency = 1
	column.Size = UDim2.fromOffset(200, 470)
	column.Position = UDim2.fromOffset(14, 76)
	column.ZIndex = 2
	column.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 8)
	layout.Parent = column

	tip =
		Widgets.label(window, "Tip", "", UDim2.fromOffset(170, 40), UDim2.new(), 22, WHITE, Enum.TextXAlignment.Center)
	tip.BackgroundTransparency = 0
	tip.BackgroundColor3 = Color3.fromRGB(40, 22, 10)
	tip.AnchorPoint = Vector2.new(0.5, 1)
	tip.ZIndex = 10
	tip.Visible = false
	Widgets.corner(tip, 10)
	Widgets.outline(tip, 2)

	goal = Widgets.label(
		window,
		"Goal",
		"",
		UDim2.new(1, -250, 0, 28),
		UDim2.fromOffset(230, 546),
		22,
		Theme.BROWN,
		Enum.TextXAlignment.Center
	)
	goal.ZIndex = 2
	local progressBar
	progressBar, progressFill, progressText = Widgets.bar(
		window,
		"Progress",
		UDim2.new(1, -260, 0, 30),
		UDim2.new(0, 550, 0, 612),
		Theme.BUTTER,
		Theme.BORDER
	)
	progressBar.Visible = true
	progressBar.ZIndex = 2
	progressFill.ZIndex = 3
	progressText.ZIndex = 4
	progressText.TextSize = 20

	for i, t in ipairs(IndexSettings.Tiers) do
		local tab, count = buildTab(column, i, t)
		local grid = buildGrid(t)
		pages[t.key] = { grid = grid, tab = tab, count = count, name = t.name }
		for order, kind in ipairs(IndexProgress.kindsIn(t.key)) do
			buildCell(grid, order, kind)
		end
	end
	selectTier(currentTier)

	Hud.menuButtons.index.MouseButton1Click:Connect(function()
		if Windows.isOpen("index") then
			Windows.close("index")
		else
			open()
		end
	end)
end

return IndexWindow
