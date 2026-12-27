--!strict
-- The offer button on the right, with its picture and price.

local ShopSkin = require(script.Parent.Parent.Parent.shop.ShopSkin)
local UiKit = require(script.Parent.Parent.Parent.ui.UiKit)
local TweenService = game:GetService("TweenService")

local SkinBasics = require(script.Parent.SkinBasics)

local OfferButton = {}

-- Right column
function OfferButton.putArt(card: GuiObject, def: any)
	local old = card:FindFirstChild("SkinArt")
	if old then
		old:Destroy()
	end
	local art = ShopSkin.art(card, SkinBasics.UI, def, "", 50)
	art.Name = "SkinArt"
	art.AnchorPoint = Vector2.new(0.5, 0.5)
	art.Position = UDim2.fromScale(0.4, 0.46)
	art.Size = UDim2.fromScale(1.18, 1.18)
	SkinBasics.setZ(art, 2)
end

-- Colour waves: a brighter band travels over the card's two-colour gradient (colours are the card's C1 / C2 attributes, so a card can change them),
-- plus a white shine that sweeps across every few seconds. One ~12 Hz loop per card, idle while the card is hidden.
local function animateOffer(card: GuiObject)
	local R = SkinBasics.S.Right.Wave
	local gradient = card:FindFirstChildOfClass("UIGradient")
	if gradient then
		task.spawn(function()
			while card.Parent do
				if card.Visible then
					local c1 = card:GetAttribute("C1")
					local c2 = card:GetAttribute("C2")
					if typeof(c1) == "Color3" and typeof(c2) == "Color3" then
						local points: { ColorSequenceKeypoint } = {}
						local t = os.clock() * R.Speed
						for i = 0, R.Bands do
							local k = i / R.Bands
							local base = c1:Lerp(c2, k)
							local glow = math.max(0, math.sin((k * R.Waves - t) * math.pi * 2)) * R.Lighten
							table.insert(points, ColorSequenceKeypoint.new(k, base:Lerp(SkinBasics.WHITE, glow)))
						end
						gradient.Color = ColorSequence.new(points)
					end
				end
				task.wait(1 / 12)
			end
		end)
	end
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = SkinBasics.WHITE
	shine.BorderSizePixel = 0
	shine.Size = UDim2.fromScale(1, 1)
	shine.Active = false
	shine.ZIndex = 5
	local corner = card:FindFirstChildOfClass("UICorner")
	if corner then
		local c = Instance.new("UICorner")
		c.CornerRadius = corner.CornerRadius
		c.Parent = shine
	end
	local g = Instance.new("UIGradient")
	g.Rotation = 25
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.4, 1),
		NumberSequenceKeypoint.new(0.5, 0.55),
		NumberSequenceKeypoint.new(0.6, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Offset = Vector2.new(-1, 0)
	g.Parent = shine
	shine.Parent = card
	task.spawn(function()
		task.wait(math.random() * R.ShineEvery)
		while card.Parent do
			if card.Visible then
				g.Offset = Vector2.new(-1, 0)
				local tween = TweenService:Create(
					g,
					TweenInfo.new(R.ShineSeconds, Enum.EasingStyle.Sine),
					{ Offset = Vector2.new(1, 0) }
				)
				tween:Play()
			end
			task.wait(R.ShineEvery)
		end
	end)
end

function OfferButton.offerCard(
	right: Frame,
	original: GuiButton,
	look: any,
	onPress: () -> ()
): (TextButton, TextLabel, TextLabel)
	local R = SkinBasics.S.Right
	local card = Instance.new("TextButton")
	card.Name = "Skin" .. original.Name
	card.Text = ""
	card.AutoButtonColor = false
	card.LayoutOrder = original.LayoutOrder
	card.Size = UDim2.fromOffset(R.Width, R.Card)
	card.ClipsDescendants = false
	SkinBasics.setGradient(card, look.Colors, 90)
	card.Parent = right
	SkinBasics.frameTile(card, look.Colors[1])

	card:SetAttribute("C1", look.Colors[1])
	card:SetAttribute("C2", look.Colors[2])
	OfferButton.putArt(card, look.Art)

	-- price row: "ONLY" + coin + "3"; Text is written through the Price attribute (see renderPrice)
	local price = Instance.new("Frame")
	price.Name = "Price"
	price.BackgroundTransparency = 1
	price.Position = UDim2.fromScale(0.04, 0.03)
	price.Size = UDim2.fromScale(0.92, 0.36)
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.HorizontalAlignment = Enum.HorizontalAlignment.Center
	row.VerticalAlignment = Enum.VerticalAlignment.Center
	row.Padding = UDim.new(0, 3)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = price
	price:SetAttribute("Color", look.PriceColor)
	price.ZIndex = 3 -- above the art (siblings sort by ZIndex)
	price.Parent = card

	local name = SkinBasics.bigText(card, "", 44, 4.5)
	name.Name = "Name"
	name.Position = UDim2.fromScale(0.03, 0.4)
	name.Size = UDim2.fromScale(0.94, 0.56)
	SkinBasics.setZ(name, 3)

	UiKit.Press(card, onPress)
	animateOffer(card)

	-- Property signals are deferred, so our own hide comes back later as an event: selfHides counts those
	-- to skip them.
	local selfHides = 0
	local function hideOriginal()
		if original.Visible then
			selfHides += 1
			original.Visible = false
		end
	end
	original:GetPropertyChangedSignal("Visible"):Connect(function()
		if original.Visible then
			card.Visible = true
			hideOriginal()
		elseif selfHides > 0 then
			selfHides -= 1
		else
			card.Visible = false -- HudController hid it (pass owned)
		end
	end)
	card.Visible = original.Visible
	hideOriginal()
	return card, price :: any, name
end

-- "ONLY R$3" / "R$149" -> [ONLY] [coin] [3]; any other text is shown as it is.
function OfferButton.renderPrice(holder: Frame, text: string, height: number?, strokeThickness: number?)
	for _, c in ipairs(holder:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local color = holder:GetAttribute("Color") :: Color3
	local h = height or (SkinBasics.S.Right.Card * 0.36) -- logical px (the HUD UIScale scales TextSize too)
	local function word(s: string, order: number)
		local t = SkinBasics.bigText(holder, s, 30, strokeThickness or 3.5)
		t.TextColor3 = color
		t.LayoutOrder = order
		t.AutomaticSize = Enum.AutomaticSize.X
		t.TextScaled = false
		t.TextSize = math.floor(h * 0.9)
		t.Size = UDim2.fromScale(0, 1)
		SkinBasics.setZ(t, 3)
	end
	local prefix, amount = string.match(text, "^(.-)%s*R%$%s*([%d,%.KkMm]+)$")
	if not amount then
		if text ~= "" then
			word(text, 1)
		end
		return
	end
	if prefix and prefix ~= "" then
		word(prefix, 1)
	end
	local coin = ShopSkin.coin(SkinBasics.UI)
	coin.LayoutOrder = 2
	coin.Size = UDim2.fromOffset(h * 0.85, h * 0.85)
	coin.Parent = holder
	SkinBasics.setZ(coin, 3)
	word(amount, 3)
end

return OfferButton
