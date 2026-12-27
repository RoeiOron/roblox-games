--!strict
-- Draws a card pack.

local TweenService = game:GetService("TweenService")

local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)

local PackArt = {}

-- squad pack art
do
	UI.packArt = function(parent: Instance, pk: any, h: number): Frame
		local tier = pk.stars or 1
		local c: Color3 = pk.color
		local gold = Color3.fromRGB(255, 210, 63)
		local holder =
			Widgets.new("Frame", { Size = UDim2.fromOffset(h * 1.3, h), BackgroundTransparency = 1, Parent = parent })
		if tier >= 2 then -- slowly spinning sunburst behind the bigger packs
			local rays = Widgets.new(
				"Frame",
				{
					Size = UDim2.fromOffset(h * 1.25, h * 1.25),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Widgets.CENTER,
					BackgroundTransparency = 1,
					Parent = holder,
				}
			)
			for i = 0, 11 do
				Widgets.new(
					"Frame",
					{
						Size = UDim2.new(0, math.max(3, h * 0.08), 1, 0),
						Position = UDim2.fromScale(0.5, 0.5),
						AnchorPoint = Widgets.CENTER,
						Rotation = i * 15,
						BackgroundColor3 = if tier >= 3 then gold else c:Lerp(Theme.WHITE, 0.35),
						BackgroundTransparency = 0.7,
						BorderSizePixel = 0,
						Parent = rays,
					}
				)
			end
			TweenService
				:Create(
					rays,
					TweenInfo.new(20, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
					{ Rotation = 360 }
				)
				:Play()
		end
		-- the foil pack, tilted like a card pack on a shelf
		local body = Widgets.new(
			"CanvasGroup",
			{
				Size = UDim2.fromOffset(h * 0.66, h * 0.92),
				Position = UDim2.fromScale(0.5, 0.47),
				AnchorPoint = Widgets.CENTER,
				Rotation = -8,
				BackgroundTransparency = 1,
				Parent = holder,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0, math.floor(h * 0.05)), Parent = body })
		local foil = Widgets.new(
			"Frame",
			{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.WHITE, BorderSizePixel = 0, Parent = body }
		)
		Widgets.new(
			"UIGradient",
			{
				Rotation = 35,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, c:Lerp(Theme.WHITE, 0.4)),
					ColorSequenceKeypoint.new(0.45, c),
					ColorSequenceKeypoint.new(0.55, c:Lerp(Theme.WHITE, 0.45)),
					ColorSequenceKeypoint.new(1, c:Lerp(Theme.BLACK, 0.25)),
				}),
				Parent = foil,
			}
		)
		for _, y in { 0, 1 } do -- crimped ends
			Widgets.new(
				"Frame",
				{
					Size = UDim2.fromScale(1, 0.085),
					Position = UDim2.fromScale(0, y),
					AnchorPoint = Vector2.new(0, y),
					BackgroundColor3 = Theme.WHITE,
					BackgroundTransparency = 0.55,
					BorderSizePixel = 0,
					Parent = body,
				}
			)
			for k = 0, 7 do
				Widgets.new(
					"Frame",
					{
						Size = UDim2.fromOffset(h * 0.05, h * 0.05),
						Position = UDim2.new((k + 0.5) / 8, 0, y, 0),
						AnchorPoint = Widgets.CENTER,
						Rotation = 45,
						BackgroundColor3 = c:Lerp(Theme.BLACK, 0.3),
						BackgroundTransparency = 0.35,
						BorderSizePixel = 0,
						Parent = body,
					}
				)
			end
		end
		local disc = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.62, 0.62),
				SizeConstraint = Enum.SizeConstraint.RelativeXX,
				Position = UDim2.fromScale(0.5, 0.4),
				AnchorPoint = Widgets.CENTER,
				BackgroundColor3 = Theme.WHITE,
				BackgroundTransparency = 0.05,
				Parent = body,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = disc })
		Widgets.new(
			"TextLabel",
			{
				Text = "★",
				Font = Enum.Font.BuilderSansBold,
				TextScaled = true,
				TextColor3 = c,
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1.55, 1.55),
				Position = UDim2.fromScale(0.5, 0.53),
				AnchorPoint = Widgets.CENTER,
				Parent = disc,
			}
		)
		local pill = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.8, 0.15),
				Position = UDim2.fromScale(0.5, 0.76),
				AnchorPoint = Widgets.CENTER,
				BackgroundColor3 = Color3.fromRGB(30, 42, 58),
				Parent = body,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0, math.floor(h * 0.03)), Parent = pill })
		Widgets.label(
			{
				Text = "SQUAD",
				Size = UDim2.fromScale(0.86, 0.72),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				Font = Enum.Font.GothamBlack,
				Parent = pill,
			},
			nil
		)
		-- a shine that sweeps across every couple of seconds
		local shine = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.22, 1.8),
				Position = UDim2.fromScale(-0.4, 0.5),
				AnchorPoint = Widgets.CENTER,
				Rotation = 25,
				BackgroundColor3 = Theme.WHITE,
				BackgroundTransparency = 0.55,
				BorderSizePixel = 0,
				Parent = body,
			}
		)
		TweenService:Create(
			shine,
			TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, -1, false, 1.8),
			{ Position = UDim2.fromScale(1.4, 0.5) }
		):Play()
		Widgets.new("UIStroke", { Thickness = math.max(2, h * 0.022), Color = c:Lerp(Theme.BLACK, 0.4), Parent = body })
		-- tier stars under the pack
		local st = Widgets.label(
			{
				Text = string.rep("★", tier),
				Size = UDim2.new(1, 0, 0.2, 0),
				Position = UDim2.fromScale(0.5, 1.04),
				AnchorPoint = Vector2.new(0.5, 1),
				Font = Enum.Font.BuilderSansBold,
				TextColor3 = gold,
				Parent = holder,
			},
			Color3.fromRGB(150, 95, 0)
		)
		st.ZIndex = 3
		if tier >= 2 then -- twinkling sparkles around the bigger packs
			for k = 1, tier * 2 do
				local a = k * 2.4
				local sp = Widgets.new(
					"TextLabel",
					{
						Text = "★",
						Font = Enum.Font.BuilderSansBold,
						TextScaled = true,
						TextColor3 = if tier >= 3 then Color3.fromRGB(255, 240, 160) else Theme.WHITE,
						BackgroundTransparency = 1,
						Size = UDim2.fromOffset(h * 0.2, h * 0.2),
						Position = UDim2.new(0.5 + math.cos(a) * 0.42, 0, 0.45 + math.sin(a) * 0.42, 0),
						AnchorPoint = Widgets.CENTER,
						ZIndex = 4,
						Parent = holder,
					}
				)
				TweenService:Create(
					sp,
					TweenInfo.new(0.7 + k * 0.13, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
					{ TextTransparency = 0.9 }
				):Play()
			end
		end
		return holder
	end
end

return PackArt
