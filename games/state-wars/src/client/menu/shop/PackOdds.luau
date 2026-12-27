--!strict
-- The window with the odds of a pack.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local ShopBasics = require(script.Parent.ShopBasics)

local PackOdds = {}

-- PACK ODDS (paid random items must show their odds): tap a pack or its (i) to see
-- cards per pack, the chance of each rarity per card, and the fixed upgrade tokens
local oddsPop: Instance? = nil
function PackOdds.showOdds(pk: any)
	if oddsPop then
		oddsPop:Destroy()
	end
	local shade = ShopBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 30, 40),
			BackgroundTransparency = 0.45,
			ZIndex = 60,
			Parent = ShopBasics.ctx.uiRoot,
		}
	)
	oddsPop = shade
	shade.Activated:Connect(function()
		shade:Destroy()
		oddsPop = nil
	end)
	local rows = {}
	for _, r in Config.RarityOrder do
		if (pk.odds[r] or 0) > 0 then
			rows[#rows + 1] = r
		end
	end
	local box = ShopBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(340, 150 + 40 * #rows),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = ShopBasics.CENTER,
			BackgroundColor3 = ShopBasics.WHITE,
			ZIndex = 61,
			Parent = shade,
		}
	)
	ShopBasics.corner(box, 18)
	ShopBasics.new("UIStroke", { Thickness = 4, Color = pk.color, Parent = box })
	ShopBasics.text(
		{
			Text = pk.name,
			Size = UDim2.new(0.9, 0, 0, 28),
			Position = UDim2.new(0.5, 0, 0, 12),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = pk.color,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
	ShopBasics.text(
		{
			Text = pk.cards .. " CARDS  +  " .. pk.tokens .. " UPGRADE TOKENS",
			Size = UDim2.new(0.9, 0, 0, 18),
			Position = UDim2.new(0.5, 0, 0, 44),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = ShopBasics.DARK,
			Font = Enum.Font.GothamBold,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
	ShopBasics.text(
		{
			Text = "CHANCE FOR EACH CARD",
			Size = UDim2.new(0.9, 0, 0, 14),
			Position = UDim2.new(0.5, 0, 0, 70),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = ShopBasics.MUTED,
			Font = Enum.Font.GothamBold,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
	local total = 0
	for _, r in rows do
		total += pk.odds[r]
	end
	for i, r in rows do
		local n = 0
		for _, it in Config.AllItems() do
			if it.rarity == r then
				n += 1
			end
		end
		local pct = pk.odds[r] / total * 100
		local fmt = function(v: number): string
			return if v >= 1 then string.format("%.1f%%", v):gsub("%.0%%", "%%") else string.format("%.2f%%", v)
		end
		local row = ShopBasics.new(
			"Frame",
			{
				Size = UDim2.new(0.9, 0, 0, 34),
				Position = UDim2.new(0.5, 0, 0, 92 + (i - 1) * 40),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Config.Rarity[r]:Lerp(ShopBasics.WHITE, 0.82),
				ZIndex = 62,
				Parent = box,
			}
		)
		ShopBasics.corner(row, 8)
		ShopBasics.text(
			{
				Text = string.upper(r),
				Size = UDim2.new(0.4, 0, 0.6, 0),
				Position = UDim2.new(0, 10, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Config.Rarity[r],
				ZIndex = 63,
				Parent = row,
			},
			nil
		)
		ShopBasics.text(
			{
				Text = n .. " ITEMS · " .. fmt(pct / n) .. " EACH",
				Size = UDim2.new(0.34, 0, 0.45, 0),
				Position = UDim2.new(0.42, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = ShopBasics.MUTED,
				Font = Enum.Font.GothamBold,
				ZIndex = 63,
				Parent = row,
			},
			nil
		)
		ShopBasics.text(
			{
				Text = fmt(pct),
				Size = UDim2.new(0.22, 0, 0.62, 0),
				Position = UDim2.new(1, -10, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = ShopBasics.DARK,
				Font = Enum.Font.GothamBlack,
				ZIndex = 63,
				Parent = row,
			},
			nil
		)
	end
	ShopBasics.text(
		{
			Text = "TAP ANYWHERE TO CLOSE",
			Size = UDim2.new(0.9, 0, 0, 14),
			Position = UDim2.new(0.5, 0, 1, -12),
			AnchorPoint = Vector2.new(0.5, 1),
			TextColor3 = ShopBasics.MUTED,
			Font = Enum.Font.GothamBold,
			ZIndex = 62,
			Parent = box,
		},
		nil
	)
end
-- small (i) button that opens the odds
function PackOdds.oddsButton(parent: Instance, pk: any)
	local b = ShopBasics.new(
		"TextButton",
		{
			Text = "i",
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = ShopBasics.WHITE,
			Size = UDim2.fromOffset(26, 26),
			Position = UDim2.new(1, -6, 0, 6),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = ShopBasics.BLUE,
			ZIndex = 6,
			Parent = parent,
		}
	)
	ShopBasics.corner(b, 13)
	ShopBasics.new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), Parent = b })
	b.Activated:Connect(function()
		PackOdds.showOdds(pk)
	end)
end

return PackOdds
