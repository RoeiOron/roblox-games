--!strict
-- Ordering stock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local ComputerRemote = Remotes:WaitForChild("Computer") :: RemoteEvent

type Card =
	{ key: string, card: Frame, qty: TextLabel, lock: Frame?, productId: string?, kind: string, plus: TextButton }

local Desktop = require(script.Parent.Desktop)
local StationNow = require(script.Parent.StationNow)
local Windows = require(script.Parent.Windows)

local ShopApp: any = {}

-- SHOP
ShopApp.SHOP_BLUE = Color3.fromRGB(36, 150, 210)
local shopWin = Windows.makeWindow("Shop", "Shop", "🛒", ShopApp.SHOP_BLUE, Color3.fromRGB(40, 70, 110), false)
local cart: { [string]: number } = {}
local filter = "All"

local tabsRow = UI.make(
	"Frame",
	{ Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = Color3.fromRGB(28, 50, 84), BorderSizePixel = 0, ZIndex = 12 },
	shopWin.body
)
local tabButtons: { [string]: TextButton } = {}
for i, name in { "All", "Fuel", "Dry" } do
	local b = Desktop.button(
		{
			Position = UDim2.fromScale((i - 1) / 3, 0),
			Size = UDim2.fromScale(1 / 3, 1),
			BackgroundTransparency = 1,
			Text = name,
			TextSize = 22,
			ZIndex = 13,
		},
		tabsRow
	)
	tabButtons[name] = b
end
local grid = UI.make(
	"ScrollingFrame",
	{
		Position = UDim2.fromOffset(0, 52),
		Size = UDim2.new(1, 0, 1, -52),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 10,
		ZIndex = 12,
	},
	shopWin.body
)
UI.make(
	"UIGridLayout",
	{
		CellSize = UDim2.fromOffset(170, 246),
		CellPadding = UDim2.fromOffset(12, 12),
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	grid
)

-- cart total + order button (top right of the shop, next to the pill)
local cartPill = Desktop.text(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -404, 0, 72),
		Size = UDim2.fromOffset(170, 46),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(240, 240, 236),
		TextColor3 = Desktop.INK,
		Text = "$0.00",
		TextSize = 28,
		FontFace = Desktop.HEAVY,
		ZIndex = 12,
	},
	shopWin.frame
)
local orderBtn = Desktop.button(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -340, 0, 72),
		Size = UDim2.fromOffset(62, 46),
		BackgroundColor3 = Color3.fromRGB(70, 180, 60),
		Text = "🛒",
		TextSize = 28,
		ZIndex = 12,
	},
	shopWin.frame
)
local shopInfo = Windows.infoPanel(shopWin, "Order 🛸", Color3.fromRGB(70, 180, 60))

-- The guided first order (server Tutorial sets GuideShop = "Box:Cereal=1;Can:87=1" on your Player): only those
-- cards can be added, a bouncing arrow shows the next one, and Order only works once the cart matches.
function ShopApp.guidedOrder(): { { key: string, qty: number } }?
	local s = Desktop.player:GetAttribute("GuideShop")
	if type(s) ~= "string" or s == "" then
		return nil
	end
	local out = {}
	for k, q in s:gmatch("([^=;]+)=(%d+)") do
		table.insert(out, { key = k, qty = tonumber(q) :: number })
	end
	return out
end
ShopApp.guideArrow = nil :: TextLabel?
ShopApp.shopIconTile = nil :: Frame?
ShopApp.shopIconArrow = nil :: TextLabel?
local cards: { Card } = {}

local function unlocked(productId: string): boolean
	local p = Config.Products[productId]
	return p.unlock == nil or ((StationNow.snap.upgrades or {})[p.unlock] or 0) >= (p.unlockLevel or 1)
end
local function priceOf(key: string): number
	local kind, id = key:match("^(%a+):(.+)$")
	if kind == "Box" then
		return Config.Products[id].boxCost
	end
	return Config.FuelInfo[id].canCost
end
local function cartTotal(): (number, number)
	local total, n = 0, 0
	for key, q in cart do
		total += priceOf(key) * q
		n += q
	end
	return total, n
end

function ShopApp.drawShop()
	local total, n = cartTotal()
	cartPill.Text = Config.fmt(total)
	shopWin.pill.Text = Config.fmt(StationNow.snap.cash or 0)
	shopInfo.price.Text = Config.fmt(total)
	shopInfo.title.Text = if n > 0 then string.format("Cart (%d)", n) else "Cart"
	local lines = {}
	for _, c in cards do
		local q = cart[c.key] or 0
		c.qty.Text = tostring(q)
		local badge = c.qty.Parent :: GuiObject
		badge.Visible = q > 0 -- the amount badge only shows once something is in the cart
		c.card.Visible = filter == "All"
			or (filter == "Fuel" and c.kind == "Can")
			or (filter == "Dry" and c.kind == "Box")
		if c.lock and c.productId then
			c.lock.Visible = not unlocked(c.productId)
		end
		if q > 0 then
			local nm = if c.kind == "Box"
				then Config.Products[c.productId].name
				else Config.FuelInfo[c.key:sub(5)].name .. " can"
			table.insert(lines, string.format("%d × %s", q, nm))
		end
	end
	shopInfo.desc.Text = if #lines > 0
		then table.concat(lines, "\n")
		else "Tap + on a product to add it. The van drops orders at the back door."
	-- guided first order
	local guide = ShopApp.guidedOrder()
	local want: { [string]: number } = {}
	local nextKey: string? = nil
	if guide then
		filter = "All"
		for _, g in guide do
			want[g.key] = g.qty
			if not nextKey and (cart[g.key] or 0) < g.qty then
				nextKey = g.key
			end
		end
		shopInfo.desc.Text = (
			if nextKey
				then "👇 Follow the arrow: add each product it shows."
				else "✅ That's everything — press Order!"
		) .. (if #lines > 0 then "\n\n" .. table.concat(lines, "\n") else "")
	end
	local arrowParent: Instance? = nil
	for _, c in cards do
		local dimmed = guide ~= nil and want[c.key] == nil
		c.card.BackgroundTransparency = if dimmed then 0.7 else 0
		local st = c.card:FindFirstChild("GuideStroke") :: UIStroke?
		if guide and c.key == nextKey then
			if not st then
				st = UI.make(
					"UIStroke",
					{
						Name = "GuideStroke",
						Thickness = 5,
						Color = Color3.fromRGB(90, 255, 110),
						ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
					},
					c.card
				)
			end
			arrowParent = c.plus
		elseif st then
			st:Destroy()
		end
	end
	if guide and nextKey == nil then
		arrowParent = shopInfo.action -- cart complete: point at ORDER
	end
	if arrowParent then
		if not ShopApp.guideArrow then
			ShopApp.guideArrow = Desktop.text(
				{
					AnchorPoint = Vector2.new(0.5, 1),
					Size = UDim2.fromOffset(120, 44),
					Text = "👇 ADD",
					TextSize = 30,
					FontFace = Desktop.HEAVY,
					TextColor3 = Color3.fromRGB(90, 255, 110),
					TextStrokeTransparency = 0,
					BackgroundTransparency = 0.15,
					BackgroundColor3 = Color3.fromRGB(15, 25, 15),
					ZIndex = 30,
				},
				arrowParent
			)
			UI.corner(ShopApp.guideArrow :: any, 0.4)
		end
		(ShopApp.guideArrow :: TextLabel).Parent = arrowParent;
		(ShopApp.guideArrow :: TextLabel).Text = if arrowParent == shopInfo.action then "👇 ORDER" else "👇 ADD"
	elseif ShopApp.guideArrow then
		ShopApp.guideArrow:Destroy()
		ShopApp.guideArrow = nil
	end
	local ready = guide == nil or nextKey == nil
	orderBtn.BackgroundColor3 = if ready then Color3.fromRGB(70, 180, 60) else Color3.fromRGB(110, 110, 110)
	shopInfo.action.BackgroundColor3 = orderBtn.BackgroundColor3
	-- the Shop icon on the desktop points the way while the order is due
	if ShopApp.shopIconTile then
		if guide and not ShopApp.shopIconArrow then
			ShopApp.shopIconArrow = Desktop.text(
				{
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(1, 10, 0.5, 0),
					Size = UDim2.fromOffset(150, 40),
					Text = "◀ CLICK",
					TextXAlignment = Enum.TextXAlignment.Left,
					TextSize = 26,
					FontFace = Desktop.HEAVY,
					TextColor3 = Color3.fromRGB(90, 255, 110),
					TextStrokeTransparency = 0,
					ZIndex = 30,
				},
				ShopApp.shopIconTile
			)
		elseif not guide and ShopApp.shopIconArrow then
			ShopApp.shopIconArrow:Destroy()
			ShopApp.shopIconArrow = nil
		end
	end
	for name, b in tabButtons do
		b.BackgroundTransparency = if name == filter then 0.2 else 1
		b.BackgroundColor3 = ShopApp.SHOP_BLUE
	end
end

for name, b in tabButtons do
	b.Activated:Connect(function()
		filter = name
		ShopApp.drawShop()
	end)
end

local EMOJI = {
	Cereal = "🥣",
	BlackTea = "🍵",
	Canned = "🥫",
	Chips = "🍟",
	Bread = "🍞",
	Produce = "🍎",
	Camping = "🔥",
	MotorOil = "🛢",
	Cleaner = "🧴",
	Soda = "🥤",
	Juice = "🧃",
}

local function shopCard(
	order: number,
	key: string,
	kind: string,
	title: string,
	color: Color3,
	art: string,
	perText: string,
	productId: string?
)
	local card = UI.make(
		"Frame",
		{ BackgroundColor3 = Color3.fromRGB(56, 92, 140), BorderSizePixel = 0, LayoutOrder = order, ZIndex = 13 },
		grid
	)
	local strip = Desktop.text(
		{
			Size = UDim2.new(1, 0, 0, 32),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(245, 245, 242),
			TextColor3 = Desktop.INK,
			Text = title,
			TextSize = 19,
			ZIndex = 14,
			TextScaled = false,
			TextWrapped = true,
		},
		card
	)
	local _s = strip
	local pic = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 40),
			Size = UDim2.fromOffset(110, 96),
			BackgroundColor3 = color,
			ZIndex = 14,
		},
		card
	)
	UI.corner(pic, 0.14)
	Desktop.text(
		{
			Size = UDim2.fromScale(1, 1),
			Text = art,
			TextSize = if #art <= 2 then 44 else 52,
			FontFace = Desktop.HEAVY,
			TextColor3 = Desktop.WHITE,
			TextStrokeTransparency = 0.4,
			ZIndex = 15,
		},
		pic
	)
	Desktop.text(
		{
			Position = UDim2.fromOffset(6, 138),
			Size = UDim2.new(1, -12, 0, 20),
			Text = perText,
			TextSize = 15,
			TextColor3 = Color3.fromRGB(210, 225, 245),
			ZIndex = 14,
		},
		card
	)
	-- big finger-sized − / +: together they fill the whole row; the amount sits on the picture
	local qtyRow = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 160),
			Size = UDim2.new(1, -10, 0, 44),
			BackgroundTransparency = 1,
			ZIndex = 14,
		},
		card
	)
	local minus = Desktop.button(
		{
			Size = UDim2.new(0.5, -3, 1, 0),
			BackgroundColor3 = Color3.fromRGB(235, 235, 232),
			TextColor3 = Desktop.INK,
			Text = "−",
			TextSize = 34,
			ZIndex = 15,
		},
		qtyRow
	)
	UI.corner(minus, 0.18)
	local plus = Desktop.button(
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0.5, -3, 1, 0),
			BackgroundColor3 = Color3.fromRGB(120, 220, 120),
			TextColor3 = Desktop.INK,
			Text = "+",
			TextSize = 34,
			ZIndex = 15,
		},
		qtyRow
	)
	UI.corner(plus, 0.18)
	local badge = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(1, -4, 0, 4),
			Size = UDim2.fromOffset(40, 40),
			BackgroundColor3 = Color3.fromRGB(30, 34, 44),
			ZIndex = 16,
		},
		pic
	)
	UI.corner(badge, 1)
	UI.make("UIStroke", { Thickness = 2, Color = Desktop.WHITE }, badge)
	local qty = Desktop.text({ Size = UDim2.fromScale(1, 1), Text = "0", TextSize = 22, ZIndex = 17 }, badge)
	Desktop.text(
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -4),
			Size = UDim2.new(1, 0, 0, 34),
			Text = Config.fmt(priceOf(key)),
			TextSize = 28,
			FontFace = Desktop.HEAVY,
			ZIndex = 14,
		},
		card
	)
	local lock: Frame? = nil
	if productId then
		local l = UI.make(
			"Frame",
			{
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(0, 0, 0),
				BackgroundTransparency = 0.35,
				Visible = false,
				ZIndex = 20,
			},
			card
		)
		local by = Config.Upgrades[Config.Products[productId].unlock or ""]
		local app = if by and by.tab == "Alien" then "Alien" else "Upgrade"
		Desktop.text({ Size = UDim2.fromScale(1, 1), Text = "🔒\nUnlock in\n" .. app, TextSize = 22, ZIndex = 21 }, l)
		lock = l
	end
	plus.Activated:Connect(function()
		if productId and not unlocked(productId) then
			return
		end
		local guide = ShopApp.guidedOrder()
		if guide then
			-- only the guided products, and not more than asked
			local ok = false
			for _, g in guide do
				if g.key == key and (cart[key] or 0) < g.qty then
					ok = true
				end
			end
			if not ok then
				return
			end
		end
		local _, n = cartTotal()
		if (cart[key] or 0) < Config.MaxOrderQty and n < 12 then
			cart[key] = (cart[key] or 0) + 1
			ShopApp.drawShop()
		end
	end)
	minus.Activated:Connect(function()
		if (cart[key] or 0) > 0 then
			cart[key] -= 1
			if cart[key] == 0 then
				cart[key] = nil
			end
			ShopApp.drawShop()
		end
	end)
	table.insert(
		cards,
		{ key = key, card = card, qty = qty, lock = lock, productId = productId, kind = kind, plus = plus }
	)
end

local prods = {}
for _, p in Config.Products do
	table.insert(prods, p)
end
table.sort(prods, function(a, b)
	return a.order < b.order
end)
for _, p in prods do
	-- products whose unlock upgrade is hidden (Config: Pacing) aren't offered at all
	local by = p.unlock and Config.Upgrades[p.unlock]
	if by and by.hidden then
		continue
	end
	shopCard(
		p.order,
		"Box:" .. p.id,
		"Box",
		p.name,
		p.color,
		EMOJI[p.id] or "📦",
		string.format("box of %d · sells %s", p.perBox, Config.fmt(p.price)),
		p.id
	)
end
for i, ft in Config.FuelTypes do
	local info = Config.FuelInfo[ft]
	shopCard(
		50 + i,
		"Can:" .. ft,
		"Can",
		ft .. " - Jerry Can",
		info.color,
		ft,
		string.format("%d L · sells %s/L", Config.CanLitres, Config.fmt(info.price)),
		nil
	)
end

local function placeOrder()
	local items = {}
	for key, q in cart do
		local kind, id = key:match("^(%a+):(.+)$")
		if kind == "Box" then
			table.insert(items, { kind = "Box", product = id, qty = q })
		else
			table.insert(items, { kind = "Can", fuel = id, qty = q })
		end
	end
	if #items == 0 then
		return
	end
	local guide = ShopApp.guidedOrder()
	if guide then
		for _, g in guide do
			if (cart[g.key] or 0) < g.qty then
				return -- not everything the arrows asked for yet
			end
		end
	end
	ComputerRemote:FireServer({ op = "order", items = items })
	cart = {}
	ShopApp.drawShop()
end
orderBtn.Activated:Connect(placeOrder)
shopInfo.action.Activated:Connect(placeOrder)

return ShopApp
