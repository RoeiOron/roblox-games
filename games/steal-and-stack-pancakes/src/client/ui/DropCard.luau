--!strict
-- One lucky drop in the shop. The odds of every pancake are always shown on the card.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local ShopSettings = require(Shared.settings.Shop)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local PancakePrices = require(Shared.logic.PancakePrices)

local Client = script.Parent.Parent
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local DropCard = {}

DropCard.SIZE = Vector2.new(236, 466)

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local function mysteryBox(card: Frame, color: Color3)
	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromOffset(190, 190)
	glow.Position = UDim2.new(0.5, -95, 0, 46)
	glow.BackgroundColor3 = color:Lerp(WHITE, 0.45)
	glow.BackgroundTransparency = 0.55
	glow.BorderSizePixel = 0
	glow.ZIndex = 3
	Widgets.corner(glow, 95)
	glow.Parent = card
	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(112, 112)
	box.Position = UDim2.new(0.5, -56, 0, 84)
	box.Rotation = -12
	box.BackgroundColor3 = color:Lerp(WHITE, 0.1)
	box.BorderSizePixel = 0
	box.ZIndex = 4
	Widgets.corner(box, 10)
	Widgets.stroke(box, WHITE, 5)
	box.Parent = card
	local eyes =
		Widgets.label(box, "Eyes", "? ?", UDim2.fromScale(1, 1), UDim2.new(), 50, WHITE, Enum.TextXAlignment.Center)
	eyes.ZIndex = 5
	Widgets.outline(eyes, 3, BLACK)
end

local function odds(card: Frame, items: { ShopSettings.DropItem })
	local strip = Instance.new("Frame")
	strip.Size = UDim2.new(1, 0, 0, 104)
	strip.Position = UDim2.fromOffset(0, 236)
	strip.BackgroundColor3 = BLACK
	strip.BackgroundTransparency = 0.45
	strip.BorderSizePixel = 0
	strip.ZIndex = 4
	strip.Parent = card
	local info = Widgets.label(
		card,
		"Info",
		"tap a pancake to see it",
		UDim2.new(1, -12, 0, 40),
		UDim2.fromOffset(6, 344),
		16,
		WHITE,
		Enum.TextXAlignment.Center
	)
	info.ZIndex = 5
	info.TextWrapped = true
	Widgets.outline(info, 1.5, BLACK)
	local cellW = math.floor(224 / #items)
	for i, item in ipairs(items) do
		local cell = Instance.new("TextButton")
		cell.Text = ""
		cell.AutoButtonColor = false
		cell.BackgroundTransparency = 1
		cell.Size = UDim2.fromOffset(cellW, 100)
		cell.Position = UDim2.fromOffset(6 + (i - 1) * cellW, 2)
		cell.ZIndex = 5
		cell.Parent = strip
		Widgets.kindIcon(cell, item.kind, 50, UDim2.new(0.5, -25, 0, 8), 6)
		local chance = Widgets.label(
			cell,
			"Pct",
			item.chance .. "%",
			UDim2.new(1, 0, 0, 26),
			UDim2.fromOffset(0, 64),
			20,
			WHITE,
			Enum.TextXAlignment.Center
		)
		chance.ZIndex = 6
		Widgets.outline(chance, 2, BLACK)
		local function describe()
			local rarity, rarityColor = PancakePrices.rarity(item.kind)
			info.Text = ("%s\n%s · +$%s/s"):format(
				PancakeKinds.name(item.kind),
				rarity,
				Format.short(PancakePrices.income(item.kind))
			)
			info.TextColor3 = rarityColor:Lerp(WHITE, 0.3)
		end
		cell.MouseEnter:Connect(describe)
		cell.Activated:Connect(describe) -- phones have no hover
	end
end

-- Returns the buy button.
function DropCard.add(page: ScrollingFrame, order: number, product: ShopSettings.ProductDef): TextButton
	local color = product.color or Color3.fromRGB(120, 60, 60)
	local card = Instance.new("Frame")
	card.Name = product.key
	card.LayoutOrder = order
	card.BackgroundColor3 = color
	card.BorderSizePixel = 0
	card.ZIndex = 2
	Widgets.corner(card, 14)
	Widgets.stroke(card, color:Lerp(BLACK, 0.55), 4)
	card.Parent = page
	local title = Widgets.label(
		card,
		"Title",
		product.name,
		UDim2.new(1, -16, 0, 40),
		UDim2.fromOffset(8, 6),
		30,
		WHITE,
		Enum.TextXAlignment.Center
	)
	title.TextScaled = true
	title.ZIndex = 5
	Widgets.outline(title, 3, BLACK)
	mysteryBox(card, color)
	odds(card, product.drop :: { ShopSettings.DropItem })
	local buy = Widgets.button(
		card,
		"Buy",
		("R$ %d"):format(product.price),
		UDim2.new(1, -24, 0, 62),
		UDim2.new(0, 12, 1, -74),
		Theme.ROBUX,
		Theme.CREAM
	)
	buy.TextSize = 36
	buy.ZIndex = 5
	Widgets.outline(buy, 2.5, Theme.BUY_BORDER)
	Widgets.stroke(buy, Theme.BUY_BORDER, 4)
	return buy
end

return DropCard
