--!strict
-- Drinks and items you own.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local useItem = remotes:WaitForChild("UseItem")
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)

local DrinksWindow = {}

-- ITEMS window: your bag of drinks. Tap DRINK -> UseItem (the server checks you own one
-- and that the same boost isn't already running, then starts it).
local itemsBody
DrinksWindow.itemsWin, itemsBody, DrinksWindow.itemsScale =
	Windows.window("Items", 660, 380, "🎒 Items", Color3.fromRGB(40, 150, 255))
local igrid = Instance.new("Frame")
igrid.BackgroundTransparency = 1
igrid.Size = UDim2.new(1, 0, 1, -36)
igrid.Parent = itemsBody
local igl = Instance.new("UIGridLayout")
igl.CellSize = UDim2.new(0.25, -9, 1, 0)
igl.CellPadding = UDim2.fromOffset(12, 0)
igl.SortOrder = Enum.SortOrder.LayoutOrder
igl.Parent = igrid
local itemsHint = MenuParts.label(
	itemsBody,
	"",
	UDim2.new(1, -196, 0, 28),
	UDim2.new(0, 0, 1, -28),
	22,
	Color3.fromRGB(255, 230, 150),
	2
)
-- your tree looks from the Items window too -> Replant's Tree Looks tab
local looksBtn = MenuParts.chunkyButton(
	itemsBody,
	Color3.fromRGB(190, 120, 255),
	UDim2.fromOffset(186, 34),
	UDim2.new(1, -186, 1, -34)
)
looksBtn.Name = "TreeLooks"
local looksBtnT =
	MenuParts.label(looksBtn, "🎨 Tree Looks", UDim2.new(1, -8, 1, -6), UDim2.fromOffset(4, 3), 22, nil, 2.5)
looksBtnT.ZIndex = looksBtn.ZIndex + 1
looksBtn.Activated:Connect(function()
	openWindow:Fire("TreeLooks")
end)

local itemCards = {}
for i, key in Config.ItemOrder do
	local item = Config.Items[key]
	local c = Instance.new("Frame")
	c.LayoutOrder = i
	c.BackgroundColor3 = item.Color
	c.Parent = igrid
	MenuParts.corner(c, 12)
	MenuParts.border(c, MenuParts.INK, 3)
	MenuParts.shine(c)
	MenuParts.studs(c, 150, 260)
	local ic = MenuParts.label(c, item.Icon, UDim2.new(1, 0, 0, 62), UDim2.fromOffset(0, 10), 58, nil, 0)
	ic.ZIndex = 5
	local count = MenuParts.label(c, "", UDim2.fromOffset(54, 28), UDim2.new(1, -58, 0, 6), 26, Color3.new(1, 1, 1), 3)
	count.ZIndex = 6
	local name = MenuParts.label(c, item.Name, UDim2.new(1, -10, 0, 46), UDim2.fromOffset(5, 76), 24, nil, 3)
	name.TextWrapped = true
	MenuParts.label(
		c,
		string.format("x2 %s · %d min", item.Boost, item.Minutes),
		UDim2.new(1, -10, 0, 22),
		UDim2.fromOffset(5, 124),
		19,
		Color3.fromRGB(255, 250, 220),
		2
	)
	local b = MenuParts.chunkyButton(c, Color3.fromRGB(60, 200, 80), UDim2.new(1, -20, 0, 44), UDim2.new(0, 10, 1, -54))
	b.ZIndex = 6
	local bt = MenuParts.label(b, "DRINK", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 24, nil, 2.5)
	bt.ZIndex = 7
	b.Activated:Connect(function()
		if (MenuParts.parseItems()[key] or 0) > 0 and MenuParts.boostLeft(item.Boost) <= 0 then
			useItem:FireServer(key) -- the server checks everything again
		end
	end)
	local gift =
		MenuParts.chunkyButton(c, Color3.fromRGB(90, 210, 120), UDim2.fromOffset(46, 36), UDim2.fromOffset(6, 6))
	gift.Name = "Gift"
	gift.ZIndex = 6
	local gt = MenuParts.label(gift, "🎁", UDim2.new(1, -6, 1, -6), UDim2.fromOffset(3, 3), 24, nil, 0)
	gt.ZIndex = 7
	gift.Activated:Connect(function()
		local gp = ClientEvents.find("GiftPick")
		if gp and (MenuParts.parseItems()[key] or 0) > 0 then
			gp:Fire("Item", key)
		end
	end)
	itemCards[key] = { card = c, count = count, button = b, text = bt, gift = gift }
end

function DrinksWindow.refreshItems()
	local bag = MenuParts.parseItems()
	local total = 0
	for key, c in itemCards do
		local item = Config.Items[key]
		local n = bag[key] or 0
		total += n
		c.count.Text = "x" .. n
		local left = MenuParts.boostLeft(item.Boost)
		if n <= 0 then
			c.text.Text = "None"
			c.button.BackgroundColor3 = Color3.fromRGB(90, 95, 115)
		elseif left > 0 then
			c.text.Text = "Active " .. MenuParts.clock(left)
			c.button.BackgroundColor3 = Color3.fromRGB(90, 95, 115)
		else
			c.text.Text = "DRINK"
			c.button.BackgroundColor3 = Color3.fromRGB(60, 200, 80)
		end
		c.card.BackgroundTransparency = n > 0 and 0 or 0.4
		c.gift.Visible = n > 0
	end
	itemsHint.Text = total == 0 and "Your bag is empty! Get drinks from 🎁 Gifts."
		or "Drink one for a short x2 boost. One boost of each kind at a time."
end

return DrinksWindow
