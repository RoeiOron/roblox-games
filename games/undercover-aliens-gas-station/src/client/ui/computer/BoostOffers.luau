--!strict
-- Robux boosts.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)

local Desktop = require(script.Parent.Desktop)

local BoostOffers = {}

-- desktop icons
-- Robux boosts on the desktop's right side (server: Boosts). Shiny gold-edged tiles; owned passes show ACTIVE.
do
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")
	local me = Players.LocalPlayer
	local col = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -20, 0.5, 0),
			Size = UDim2.fromOffset(330, 600),
			BackgroundTransparency = 1,
			ZIndex = 5,
		},
		Desktop.screen
	)
	UI.make(
		"UIListLayout",
		{
			Padding = UDim.new(0, 14),
			VerticalAlignment = Enum.VerticalAlignment.Center,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		},
		col
	)
	Desktop.text(
		{
			Size = UDim2.fromOffset(330, 40),
			Text = "⭐ BOOSTS ⭐",
			TextSize = 34,
			FontFace = Desktop.HEAVY,
			TextColor3 = Color3.fromRGB(255, 225, 90),
			TextStrokeTransparency = 0.2,
			ZIndex = 6,
			LayoutOrder = 0,
		},
		col
	)
	local P = Config.BoostPrices or {}
	local shines = {}
	local function tile(
		order: number,
		kind: string,
		icon: string,
		title: string,
		sub: string,
		price: number,
		c1: Color3,
		c2: Color3
	)
		local b = Desktop.button(
			{ Size = UDim2.fromOffset(320, 150), BackgroundColor3 = c1, Text = "", LayoutOrder = order, ZIndex = 6 },
			col
		)
		UI.corner(b, 0.12)
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(c1, c2) }, b)
		local stroke = UI.make(
			"UIStroke",
			{ Thickness = 5, Color = Color3.fromRGB(255, 255, 255), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
			b
		)
		local sg = UI.make(
			"UIGradient",
			{
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 200, 40)),
					ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 255, 220)),
					ColorSequenceKeypoint.new(0.55, Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 200, 40)),
				}),
			},
			stroke
		)
		table.insert(shines, sg)
		Desktop.text(
			{
				Position = UDim2.fromOffset(10, 10),
				Size = UDim2.fromOffset(90, 90),
				Text = icon,
				TextSize = 70,
				ZIndex = 7,
			},
			b
		)
		Desktop.text(
			{
				Position = UDim2.fromOffset(104, 12),
				Size = UDim2.fromOffset(206, 44),
				Text = title,
				TextSize = 34,
				FontFace = Desktop.HEAVY,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextStrokeTransparency = 0.3,
				ZIndex = 7,
			},
			b
		)
		Desktop.text(
			{
				Position = UDim2.fromOffset(104, 56),
				Size = UDim2.fromOffset(206, 44),
				Text = sub,
				TextSize = 19,
				TextWrapped = true,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				ZIndex = 7,
			},
			b
		)
		local tag = Desktop.text(
			{
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.new(0.5, 0, 1, -8),
				Size = UDim2.new(1, -20, 0, 38),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(30, 170, 70),
				Text = "\u{E002} " .. tostring(price),
				TextSize = 28,
				FontFace = Desktop.HEAVY,
				ZIndex = 7,
			},
			b
		)
		UI.corner(tag, 0.3)
		b.Activated:Connect(function()
			local r = ReplicatedStorage:FindFirstChild("Remotes")
				and ReplicatedStorage.Remotes:FindFirstChild("BoostShop")
			if r then
				(r :: RemoteEvent):FireServer({ buy = kind })
			end
		end)
		return tag
	end
	local cashTag = tile(
		1,
		"cash",
		"💰",
		"2× MONEY",
		"Every sale & fill-up pays double — for the whole crew!",
		P.cash or 199,
		Color3.fromRGB(40, 150, 60),
		Color3.fromRGB(20, 90, 35)
	)
	local apTag = tile(
		2,
		"ap",
		"👽",
		"2× ALIEN PTS",
		"Double Alien Points for the whole crew!",
		P.ap or 149,
		Color3.fromRGB(110, 60, 200),
		Color3.fromRGB(60, 30, 120)
	)
	tile(
		3,
		"pack",
		"🛠",
		"REPAIR KIT",
		string.format("%s + %d 👽 for this station", Config.fmt(Config.PackCash or 40000), Config.PackAP or 150),
		P.pack or 79,
		Color3.fromRGB(220, 120, 30),
		Color3.fromRGB(150, 70, 20)
	)
	local function owned()
		local c = me:GetAttribute("OwnsBoostCash") == true
		local a = me:GetAttribute("OwnsBoostAP") == true
		cashTag.Text = if c
			then "✔ OWNED"
			elseif workspace:GetAttribute("BoostCash") then "✔ ACTIVE (crew)"
			else "\u{E002} " .. tostring(P.cash or 199)
		apTag.Text = if a
			then "✔ OWNED"
			elseif workspace:GetAttribute("BoostAP") then "✔ ACTIVE (crew)"
			else "\u{E002} " .. tostring(P.ap or 149)
	end
	for _, at in { "OwnsBoostCash", "OwnsBoostAP" } do
		me:GetAttributeChangedSignal(at):Connect(owned)
	end
	workspace:GetAttributeChangedSignal("BoostCash"):Connect(owned)
	workspace:GetAttributeChangedSignal("BoostAP"):Connect(owned)
	owned()
	-- the shine sweeps around the edges
	RunService.RenderStepped:Connect(function()
		if not Desktop.dim.Visible then
			return
		end
		local r = (os.clock() * 120) % 360
		for _, g in shines do
			g.Rotation = r
		end
	end)
end

return BoostOffers
