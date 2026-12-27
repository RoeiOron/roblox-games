--!strict
-- Price buttons, with the Robux icon and the owned look.

local UiKit = require(script.Parent.Parent.Parent.ui.UiKit)

local Basics = require(script.Parent.Basics)
local Cards = require(script.Parent.Cards)

local Prices = {}

-- Lime price button; the callback is the shop's purchase prompt (Store.PromptPass / PromptProduct).
function Prices.priceButton(parent: Instance, ui: any, onBuy: () -> ()): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Name = "Buy"
	b.AutoButtonColor = false
	b.Text = ""
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.Parent = parent
	Basics.corner(b, ui.ButtonCorner)
	Basics.outline(b, ui.Ink, 3)
	Basics.gradient(b, ui.BuyColors[1], ui.BuyColors[2], 90)
	local label = Basics.text(b, ui, "", nil, 30)
	label.Name = "Label"
	label.Size = UDim2.new(1, -10, 1, -8)
	label.Position = UDim2.fromOffset(5, 4)
	local icon = Cards.coin(ui) -- our own hex coin, shown by Skin.setPrice for "R$" prices
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 8, 0.5, 0)
	icon.Size = UDim2.fromScale(0.5, 0.8)
	icon.Visible = false
	local ratio = Instance.new("UIAspectRatioConstraint")
	ratio.AspectRatio = 1
	ratio.DominantAxis = Enum.DominantAxis.Height
	ratio.Parent = icon
	icon.Parent = b
	UiKit.Press(b, onBuy)
	return b, label
end

-- Robux prices float with no plate: the button's fill, outline and gradient go off, the coin and the
-- number stay (their own text stroke keeps them readable). Anything else (OWNED, Go...) gets its plate
-- back. a Robux price now sits on a BLUE button (ShopUiConfig.Ui.RobuxPlate): fill, outline and
-- gradient stay on, the gradient turns blue. Anything else (OWNED, Go...) keeps its own colours.
local ROBUX_PLATE = { Color3.fromRGB(110, 205, 255), Color3.fromRGB(28, 118, 236) }
function Prices.flatPrice(plate: GuiObject, flat: boolean)
	plate.BackgroundTransparency = 0
	for _, child in ipairs(plate:GetChildren()) do
		if child:IsA("UIStroke") or child:IsA("UIGradient") then
			(child :: any).Enabled = true
		end
		if flat and child:IsA("UIGradient") then
			child.Color = ColorSequence.new(ROBUX_PLATE[1], ROBUX_PLATE[2])
			child.Rotation = 90
		end
	end
end

-- product of every UIScale from the instance up to the screen (TextSize and offsets are in logical px, AbsoluteSize is not)
local function uiScaleOf(inst: Instance): number
	local s = 1
	local node: Instance? = inst
	while node do
		local u = node:FindFirstChildOfClass("UIScale")
		if u then
			s *= u.Scale
		end
		node = node.Parent
	end
	return if s > 0 then s else 1
end

-- coin + number sized from the plate's height, packed as one centred cluster (the plate's UIListLayout)
local function fitPrice(button: GuiObject, label: TextLabel, coin: GuiObject)
	local h = button.AbsoluteSize.Y / uiScaleOf(button)
	if h <= 0 then
		return
	end
	local px = math.clamp(math.floor(h - 10), 12, 30)
	label.TextScaled = false
	label.TextSize = px
	label.AutomaticSize = Enum.AutomaticSize.X
	label.Size = UDim2.new(0, 0, 1, -8)
	coin.Size = UDim2.fromOffset(math.floor(px * 1.3), math.floor(px * 1.3))
end

-- "R$149" -> Robux icon + "149" (centred together, no plate); anything else (OWNED, ...) stays plain text across the whole button.
function Prices.setPrice(button: GuiObject, label: TextLabel, text: string)
	local icon = button:FindFirstChild("Robux")
	local amount = string.match(text, "^R%$%s*(.+)$")
	local coin: GuiObject? = if icon and icon:IsA("GuiObject") then icon else nil
	Prices.flatPrice(button, coin ~= nil and amount ~= nil)
	if coin and amount then
		if not button:FindFirstChild("PriceList") then
			local list = Instance.new("UIListLayout")
			list.Name = "PriceList"
			list.FillDirection = Enum.FillDirection.Horizontal
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.Padding = UDim.new(0, 5)
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Parent = button
		end
		coin.LayoutOrder = 1
		label.LayoutOrder = 2
		coin.Visible = true
		label.Text = amount
		button:SetAttribute("PriceFit", true)
		if not button:GetAttribute("PriceFitHooked") then
			button:SetAttribute("PriceFitHooked", true)
			button:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
				if button:GetAttribute("PriceFit") then
					fitPrice(button, label, coin)
				end
			end)
		end
		fitPrice(button, label, coin)
	else
		button:SetAttribute("PriceFit", false)
		if coin then
			coin.Visible = false
		end
		label.TextScaled = true
		label.AutomaticSize = Enum.AutomaticSize.None
		label.Text = text
		label.Position = UDim2.fromOffset(5, 4)
		label.Size = UDim2.new(1, -10, 1, -8)
	end
end

return Prices
