--!strict
-- A card up close: its numbers now and at the next level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Art = require(script.Parent.Parent.Parent.ui.Art)

local SquadBasics = require(script.Parent.SquadBasics)

local CardPopup = {}

-- the popup for one card (tap a card)
function CardPopup.openPopup(it: any)
	SquadBasics.closePopup()
	local h = SquadBasics.owned(it.id)
	local rc = Config.Rarity[it.rarity]
	local p = SquadBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(20, 30, 40),
			BackgroundTransparency = 0.45,
			ZIndex = 50,
			Parent = SquadBasics.ctx.uiRoot,
		}
	)
	SquadBasics.popup = p
	p.Activated:Connect(SquadBasics.closePopup)
	local box = SquadBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.fromOffset(400, 470),
			Position = UDim2.fromScale(0.5, 0.48),
			AnchorPoint = SquadBasics.CENTER,
			BackgroundColor3 = SquadBasics.WHITE,
			ZIndex = 51,
			ClipsDescendants = true,
			Parent = p,
		}
	)
	SquadBasics.corner(box, 20)
	SquadBasics.new("UISizeConstraint", { MaxSize = Vector2.new(400, 470), Parent = box })
	SquadBasics.new("UIAspectRatioConstraint", { AspectRatio = 400 / 470, Parent = box })
	-- header in the rarity colour
	local head = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.fromScale(1, 0.46),
			BackgroundColor3 = SquadBasics.WHITE,
			BorderSizePixel = 0,
			ZIndex = 52,
			Parent = box,
		}
	)
	SquadBasics.new(
		"UIGradient",
		{
			Rotation = 90,
			Color = ColorSequence.new(rc:Lerp(SquadBasics.WHITE, 0.15), rc:Lerp(SquadBasics.WHITE, 0.55)),
			Parent = head,
		}
	)
	SquadBasics.text(
		{
			Text = it.name,
			Size = UDim2.fromScale(0.62, 0.15),
			Position = UDim2.fromScale(0.5, 0.04),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 54,
			Parent = head,
		},
		rc:Lerp(SquadBasics.BLACK, 0.45)
	)
	SquadBasics.text(
		{
			Text = string.upper(it.rarity),
			Size = UDim2.fromScale(0.5, 0.09),
			Position = UDim2.fromScale(0.5, 0.2),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 54,
			TextColor3 = rc:Lerp(SquadBasics.WHITE, 0.7),
			Parent = head,
		},
		nil
	)
	local big = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.fromScale(0.5, 0.78),
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Position = UDim2.fromScale(0.5, 1),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = head,
		}
	)
	Art.item(
		big,
		it.id,
		{ tint = SquadBasics.myColor(), locked = h == nil, silColor = rc:Lerp(SquadBasics.WHITE, 0.45), z = 53 }
	)
	-- corner badge: bullet shape for units, rarity colour dot otherwise
	local badge = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.fromOffset(70, 62),
			Position = UDim2.fromScale(1, 0),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = SquadBasics.WHITE,
			ZIndex = 54,
			Parent = head,
		}
	)
	SquadBasics.corner(badge, 16)
	if it.kind == "Unit" then
		local si = Art.shotIcon(badge, it.shot, rc, 46)
		si.Position = UDim2.fromScale(0.5, 0.5)
		si.AnchorPoint = SquadBasics.CENTER
		si.ZIndex = 55
	else
		local th = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(52, 52),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = SquadBasics.CENTER,
				BackgroundTransparency = 1,
				ZIndex = 55,
				Parent = badge,
			}
		)
		Art.item(th, it.id, { tint = SquadBasics.myColor(), locked = h == nil, z = 55 })
	end
	if h then
		SquadBasics.text(
			{
				Text = "LVL " .. h.lvl,
				Size = UDim2.fromScale(0.3, 0.14),
				Position = UDim2.new(1, -12, 1, -8),
				AnchorPoint = Vector2.new(1, 1),
				TextXAlignment = Enum.TextXAlignment.Right,
				ZIndex = 55,
				Parent = head,
			},
			rc:Lerp(SquadBasics.BLACK, 0.5)
		)
	end
	-- ability / perk + stat rows
	local body = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, -24, 0.54, -12),
			Position = UDim2.new(0.5, 0, 0.46, 8),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundTransparency = 1,
			ZIndex = 52,
			Parent = box,
		}
	)
	SquadBasics.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	local desc = if it.kind == "General" then (it.ability .. ": " .. it.abilityDesc) else it.desc
	SquadBasics.text(
		{
			Text = string.upper(desc),
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, 34),
			TextColor3 = SquadBasics.DARK,
			TextWrapped = true,
			ZIndex = 53,
			Parent = body,
		},
		nil
	)
	local lvl = if h then h.lvl else 1
	for i, row in SquadBasics.statRows(it, lvl) do
		local r = SquadBasics.new(
			"Frame",
			{
				LayoutOrder = 1 + i,
				Size = UDim2.new(1, 0, 0, 30),
				BackgroundColor3 = Color3.fromRGB(240, 244, 248),
				ZIndex = 53,
				Parent = body,
			}
		)
		SquadBasics.corner(r, 8)
		SquadBasics.text(
			{
				Text = row[1],
				Size = UDim2.new(0.52, 0, 0.62, 0),
				Position = UDim2.new(0, 10, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = SquadBasics.MUTED,
				ZIndex = 54,
				Parent = r,
			},
			nil
		)
		local maxed = h and h.lvl >= Config.HeroMaxLevel
		SquadBasics.text(
			{
				Text = if h
						and not maxed
						and row[2] ~= row[3]
					then string.format(
						'%s <font color="#9AA8C2">&gt;</font> <font color="#3D7FE0">%s</font>',
						row[2],
						row[3]
					)
					else row[2],
				RichText = true,
				Size = UDim2.new(0.44, 0, 0.7, 0),
				Position = UDim2.new(1, -10, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				TextXAlignment = Enum.TextXAlignment.Right,
				TextColor3 = SquadBasics.DARK,
				Font = Enum.Font.GothamBold,
				ZIndex = 54,
				Parent = r,
			},
			nil
		)
	end
	local foot = SquadBasics.new(
		"Frame",
		{ LayoutOrder = 20, Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1, ZIndex = 53, Parent = body }
	)
	if not h then
		SquadBasics.text(
			{
				Text = "NOT FOUND YET",
				Size = UDim2.fromScale(0.8, 0.7),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = SquadBasics.CENTER,
				TextColor3 = SquadBasics.LOCK_BG,
				ZIndex = 54,
				Parent = foot,
			},
			nil
		)
		if it.rarity == "Limited" then
			local go = SquadBasics.new(
				"TextButton",
				{
					Text = "GET IN SHOP",
					Font = Enum.Font.FredokaOne,
					TextScaled = true,
					TextColor3 = SquadBasics.WHITE,
					Size = UDim2.new(0.6, 0, 0, 34),
					Position = UDim2.new(0.5, 0, 1, 40),
					AnchorPoint = Vector2.new(0.5, 1),
					BackgroundColor3 = Color3.fromRGB(245, 166, 35),
					ZIndex = 55,
					Parent = foot,
				}
			)
			SquadBasics.corner(go, 10)
			go.Activated:Connect(function()
				SquadBasics.closePopup()
				SquadBasics.ctx.setTab("Shop")
			end)
		end
		return
	end
	local isEq = SquadBasics.equippedId(it.kind) == it.id
	local eb = SquadBasics.new(
		"TextButton",
		{
			Text = if isEq then "✓ EQUIPPED" else "EQUIP",
			Font = Enum.Font.FredokaOne,
			TextScaled = true,
			TextColor3 = SquadBasics.WHITE,
			AutoButtonColor = true,
			Size = UDim2.new(0.44, 0, 1, 0),
			BackgroundColor3 = if isEq then Color3.fromRGB(159, 179, 214) else Color3.fromRGB(79, 143, 240),
			ZIndex = 54,
			Parent = foot,
		}
	)
	SquadBasics.corner(eb, 12)
	SquadBasics.new("UIPadding", { PaddingTop = UDim.new(0.18, 0), PaddingBottom = UDim.new(0.18, 0), Parent = eb })
	eb.Activated:Connect(function()
		if not isEq then
			SquadBasics.ctx.R.Equip:FireServer(it.id)
		end
		SquadBasics.closePopup()
	end)
	local right = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.new(0.54, 0, 0.8, 0),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundTransparency = 1,
			ZIndex = 54,
			Parent = foot,
		}
	)
	local bar = SquadBasics.new(
		"Frame",
		{ Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, ZIndex = 54, Parent = right }
	)
	SquadBasics.progress(bar, it, h, 36, function()
		SquadBasics.ctx.R.UpgradeHero:FireServer(it.id)
		SquadBasics.closePopup()
	end)
	local plus = SquadBasics.new(
		"TextButton",
		{
			Text = "+",
			Font = Enum.Font.GothamBlack,
			TextScaled = true,
			TextColor3 = SquadBasics.WHITE,
			Size = UDim2.fromOffset(34, 34),
			Position = UDim2.new(1, 0, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = SquadBasics.GREEN,
			ZIndex = 55,
			Parent = right,
		}
	)
	SquadBasics.corner(plus, 9)
	plus.Activated:Connect(function() -- more cards: the shop (daily offers, packs)
		SquadBasics.closePopup()
		SquadBasics.ctx.setTab("Shop")
	end)
end
CardPopup.close = SquadBasics.closePopup

return CardPopup
