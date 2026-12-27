--!strict
-- Tiles, banners and buy buttons of the shop.

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local Art = require(script.Parent.Parent.Parent.ui.Art)

local ShopBasics: any = {}

ShopBasics.WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
ShopBasics.DARK = Color3.fromRGB(45, 50, 65)
ShopBasics.MUTED = Color3.fromRGB(109, 127, 165)
ShopBasics.GREEN = Color3.fromRGB(70, 200, 90)
ShopBasics.BLUE = Color3.fromRGB(79, 143, 240)
local ROBUX = Color3.fromRGB(245, 166, 35)
local OFF = Color3.fromRGB(170, 190, 184)
ShopBasics.CENTER = Vector2.new(0.5, 0.5)

ShopBasics.ctx = nil :: any
ShopBasics.timers = {} :: { any } -- { label, at } countdowns updated every second

function ShopBasics.new(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end
function ShopBasics.corner(o: Instance, r: number)
	ShopBasics.new("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end
function ShopBasics.text(props: { [string]: any }, stroke: Color3?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or ShopBasics.WHITE
	local l = ShopBasics.new("TextLabel", props)
	if stroke then
		ShopBasics.new("UIStroke", { Thickness = 2, Color = stroke, Parent = l })
	end
	return l
end
function ShopBasics.fmtTime(s: number): string
	if s >= 3600 then
		return string.format("%dh %dm", s // 3600, (s % 3600) // 60)
	end
	return string.format("%d:%02d", s // 60, s % 60)
end
function ShopBasics.short(n: number): string
	if n >= 1000 then
		local s = tostring(n)
		return string.sub(s, 1, #s - 3) .. "," .. string.sub(s, -3)
	end
	return tostring(n)
end

-- coloured banner section ribbons
function ShopBasics.banner(order: number, title: string, c1: Color3, c2: Color3, timerAt: number?)
	local f = ShopBasics.ctx.section(order, 46)
	local b = ShopBasics.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = ShopBasics.WHITE, Parent = f })
	ShopBasics.corner(b, 10)
	ShopBasics.new("UIGradient", { Color = ColorSequence.new(c1, c2), Parent = b })
	ShopBasics.text(
		{
			Text = title,
			Size = UDim2.new(0.6, 0, 0.62, 0),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = b,
		},
		c1:Lerp(BLACK, 0.35)
	)
	if timerAt then
		local pill = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.new(0.3, 0, 0.66, 0),
				Position = UDim2.new(1, -10, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = BLACK,
				BackgroundTransparency = 0.8,
				Parent = b,
			}
		)
		ShopBasics.corner(pill, 10)
		local l = ShopBasics.text(
			{
				Text = "",
				Size = UDim2.fromScale(0.9, 0.75),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				Parent = pill,
			},
			nil
		)
		ShopBasics.timers[#ShopBasics.timers + 1] = { l, timerAt, "⏱ " }
	end
end

-- shop tile: picture area on top, an amount line, a buy button
function ShopBasics.tile(parent: Instance, order: number, tag: string?): (Frame, Frame, Frame)
	local t = ShopBasics.new("Frame", { LayoutOrder = order, BackgroundColor3 = ShopBasics.WHITE, Parent = parent })
	ShopBasics.corner(t, 12)
	ShopBasics.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(183, 230, 216), Parent = t })
	local pic = ShopBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, -8, 1, -84),
			Position = UDim2.new(0.5, 0, 0, 4),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			Parent = t,
		}
	)
	local amount = ShopBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, -8, 0, 28),
			Position = UDim2.new(0.5, 0, 1, -50),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			Parent = t,
		}
	)
	if tag then
		local tg = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.new(0.8, 0, 0, 20),
				Position = UDim2.new(0, -4, 0, -6),
				BackgroundColor3 = Color3.fromRGB(232, 69, 60),
				ZIndex = 4,
				Parent = t,
			}
		)
		ShopBasics.corner(tg, 8)
		ShopBasics.text(
			{
				Text = tag,
				Size = UDim2.fromScale(0.92, 0.8),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				ZIndex = 5,
				Parent = tg,
			},
			nil
		)
	end
	return t, pic, amount
end
function ShopBasics.amountLine(f: Frame, kind: string, n: number)
	ShopBasics.new(
		"UIListLayout",
		{
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 6),
			Parent = f,
		}
	)
	local ic = Art.currency(f, kind, 24)
	ic.LayoutOrder = 1
	ShopBasics.text(
		{
			Text = ShopBasics.short(n),
			LayoutOrder = 2,
			Size = UDim2.new(0.6, 0, 0.9, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = ShopBasics.DARK,
			Font = Enum.Font.GothamBlack,
			Parent = f,
		},
		nil
	)
end
-- button: kind "free" | "gems" | "robux"
function ShopBasics.buyButton(t: Frame, kind: string, price: number?, can: boolean, onBuy: () -> ()): TextButton
	local col = if not can
		then OFF
		elseif kind == "free" then ShopBasics.GREEN
		elseif kind == "robux" then ROBUX
		else ShopBasics.BLUE
	local b = ShopBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = can,
			Size = UDim2.new(1, -12, 0, 40),
			Position = UDim2.new(0.5, 0, 1, -6),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundColor3 = col,
			Parent = t,
		}
	)
	ShopBasics.corner(b, 10)
	ShopBasics.new(
		"UIStroke",
		{ Thickness = 2, Color = col:Lerp(BLACK, 0.25), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b }
	)
	if kind == "gems" and price then
		local row = ShopBasics.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = b })
		ShopBasics.new(
			"UIListLayout",
			{
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 5),
				Parent = row,
			}
		)
		Art.currency(row, "gem", 24).LayoutOrder = 1
		ShopBasics.text(
			{
				Text = ShopBasics.short(price),
				LayoutOrder = 2,
				Size = UDim2.new(0, 60, 0.62, 0),
				TextXAlignment = Enum.TextXAlignment.Left,
				Parent = row,
			},
			col:Lerp(BLACK, 0.35)
		)
	else
		local lbl = ShopBasics.text(
			{
				Name = "Label",
				Text = if kind == "free" then "FREE" else ("R$ " .. tostring(price)),
				Size = UDim2.fromScale(0.8, 0.62),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = ShopBasics.CENTER,
				Parent = b,
			},
			col:Lerp(BLACK, 0.35)
		)
		local _ = lbl
	end
	b.Activated:Connect(function()
		if can then
			onBuy()
		end
	end)
	return b
end
function ShopBasics.freeTimer(b: TextButton, at: number)
	local lbl = b:FindFirstChild("Label") :: TextLabel?
	if lbl and at > os.time() then
		ShopBasics.timers[#ShopBasics.timers + 1] = { lbl, at, "", true }
	end
end
function ShopBasics.promptRobux(product: number)
	if product == 0 then
		ShopBasics.ctx.showTip("COMING SOON")
		return
	end
	MarketplaceService:PromptProductPurchase(Players.LocalPlayer, product)
end
-- a little pile of currency icons (bigger pile = bigger offer)
function ShopBasics.pile(pic: Frame, kind: string, tier: number)
	local n = ({ 1, 3, 5, 7, 10 })[tier] or 1
	local size = if n == 1 then 0.62 else 0.42
	for k = 1, n do
		local a = k * 2.399
		local r = if k == 1 then 0 else 0.1 + 0.035 * k
		local holder = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.fromScale(size, size),
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Position = UDim2.fromScale(0.5 + math.cos(a) * r, 0.52 + math.sin(a) * r * 0.8),
				AnchorPoint = ShopBasics.CENTER,
				BackgroundTransparency = 1,
				ZIndex = 20 - k,
				Parent = pic,
			}
		)
		local ic = Art.currency(holder, kind, 10)
		ic.Size = UDim2.fromScale(1, 1)
		ic.ZIndex = 20 - k
	end
end

return ShopBasics
