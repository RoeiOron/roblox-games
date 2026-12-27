--!strict
-- The pieces both shop windows share: tabs, scrolling pages, cards and gear buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)

local Client = script.Parent.Parent
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local ShopCards = {}

local TAB_ON = Color3.fromRGB(60, 170, 80)
local TAB_OFF = Color3.fromRGB(225, 190, 140)

function ShopCards.makeTabs(win: Frame, tabs: { string }): { [string]: ScrollingFrame }
	local pages: { [string]: ScrollingFrame } = {}
	local buttons: { [string]: TextButton } = {}
	local w = math.floor((win.Size.X.Offset - 40) / #tabs) - 10
	for i, key in ipairs(tabs) do
		local b = Widgets.button(
			win,
			"Tab" .. key,
			key,
			UDim2.fromOffset(w, 46),
			UDim2.fromOffset(20 + (i - 1) * (w + 10), 74),
			Theme.PANEL,
			Theme.CREAM
		)
		b.TextSize = 24
		b.ZIndex = 2
		Widgets.outline(b, 2)
		Widgets.stroke(b, Theme.BORDER, 3)
		buttons[key] = b
		local page = Instance.new("ScrollingFrame")
		page.Name = "Page" .. key
		page.Size = UDim2.new(1, -24, 1, -140)
		page.Position = UDim2.fromOffset(12, 130)
		page.ZIndex = 2
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 8
		page.ScrollBarImageColor3 = Theme.SYRUP
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.CanvasSize = UDim2.new()
		page.Visible = i == 1
		page.Parent = win
		pages[key] = page
		b.MouseButton1Click:Connect(function()
			for _, k in ipairs(tabs) do
				pages[k].Visible = k == key
				buttons[k].BackgroundColor3 = if k == key then TAB_ON else TAB_OFF
			end
		end)
		b.BackgroundColor3 = if i == 1 then TAB_ON else TAB_OFF
	end
	return pages
end

function ShopCards.useGrid(page: ScrollingFrame, cell: Vector2, gap: number)
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(cell.X, cell.Y)
	grid.CellPadding = UDim2.fromOffset(gap, gap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = page
	grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.fromOffset(0, grid.AbsoluteContentSize.Y + 12)
	end)
end

function ShopCards.addCard(
	page: ScrollingFrame,
	order: number,
	icon: string,
	name: string,
	stat: string
): (Frame, TextButton)
	local card = Instance.new("Frame")
	card.LayoutOrder = order
	card.BackgroundColor3 = Color3.fromRGB(255, 246, 228)
	card.BorderSizePixel = 0
	card.ZIndex = 2
	Widgets.corner(card, 12)
	Widgets.stroke(card, Color3.fromRGB(200, 150, 95), 3)
	card.Parent = page
	local n = Widgets.label(card, "Name", name, UDim2.new(1, -170, 0, 44), UDim2.fromOffset(24, 8), 36, Theme.BROWN)
	n.ZIndex = 3
	Widgets.outline(n, 2, Color3.fromRGB(255, 250, 240))
	local st = Widgets.label(card, "Stat", stat, UDim2.new(1, -170, 0, 24), UDim2.fromOffset(26, 50), 18, Theme.SYRUP)
	st.ZIndex = 3
	local ic = Widgets.label(
		card,
		"Icon",
		icon,
		UDim2.fromOffset(120, 120),
		UDim2.new(1, -130, 0, 0),
		78,
		Theme.BROWN,
		Enum.TextXAlignment.Center
	)
	ic.ZIndex = 3
	local b =
		Widgets.button(card, "Act", "", UDim2.fromOffset(220, 38), UDim2.new(0, 24, 1, -46), Theme.BUY, Theme.CREAM)
	b.TextSize = 22
	b.ZIndex = 3
	Widgets.outline(b, 2)
	Widgets.stroke(b, Theme.BUY_BORDER, 3)
	return card, b
end

function ShopCards.showRobuxPrice(b: TextButton, price: number)
	b.Text = ("R$ %d"):format(price)
	b.BackgroundColor3 = Theme.ROBUX
	b.TextColor3 = Theme.CREAM
end

function ShopCards.setButton(b: TextButton, text: string, color: Color3)
	b.Text = text
	b.BackgroundColor3 = color
	b.TextColor3 = Theme.CREAM
end

local function gearStats(gear: GearSettings.GearDef): string
	if gear.kind == "pan" then
		return ("knocks %d · down %.1fs"):format(gear.drop, gear.stun)
	elseif gear.kind == "tazer" then
		return ("stunned %ds · nothing falls"):format(gear.stun)
	elseif gear.kind == "freeze" then
		return ("frozen %ds · nothing falls"):format(gear.stun)
	elseif gear.kind == "vortex" then
		return ("pulls in %d studs · knocks %d each"):format(gear.range, gear.drop)
	elseif gear.kind == "fly" then
		return ("fly %ds · Space = up"):format(GearSettings.FLY_TIME)
	elseif gear.kind == "slam" then
		return ("%d studs · knocks %d · smashes traps"):format(gear.range, gear.drop)
	end
	return gear.desc
end

function ShopCards.addGear(page: ScrollingFrame, order: number, gear: GearSettings.GearDef): TextButton
	local _, b = ShopCards.addCard(page, order, gear.icon, gear.name, gearStats(gear))
	return b
end

return ShopCards
