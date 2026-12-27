--!strict
-- The UPGRADES tab.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Campaign = require(ReplicatedStorage.Shared.Campaign)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.MyProfile)
local MenuFrame = require(script.Parent.MenuFrame)

local UpgradesPage = {}

function UpgradesPage.clearPage()
	for _, c in MenuFrame.pageBody:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end
function UpgradesPage.section(order: number, h: number): Frame
	local f = Widgets.new(
		"Frame",
		{ LayoutOrder = order, Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Parent = MenuFrame.pageBody }
	)
	Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(900, math.huge), Parent = f })
	return f
end
function UpgradesPage.gridSection(order: number, cell: Vector2, minCols: number?): Frame
	if minCols then
		local avail = math.min(
			900,
			(
				if MenuFrame.pageBody.AbsoluteSize.X > 10
					then MenuFrame.pageBody.AbsoluteSize.X
					else Screen.uiRoot.AbsoluteSize.X - 24
			) / math.max(UI.scale, 0.01)
		)
		cell = Vector2.new(math.min(cell.X, math.floor((avail - 12 * (minCols - 1)) / minCols)), cell.Y)
	end
	local f = Widgets.new(
		"Frame",
		{
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Parent = MenuFrame.pageBody,
		}
	)
	Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(900, math.huge), Parent = f })
	Widgets.new(
		"UIGridLayout",
		{
			CellSize = UDim2.fromOffset(cell.X, cell.Y),
			CellPadding = UDim2.fromOffset(12, 12),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = f,
		}
	)
	return f
end

-- upgrade values as shown in "YOUR UPGRADES"
local function upgradeValue(id: string, lvl: number): string
	if id == "StartUnits" then
		return tostring(Config.StartTroops + lvl)
	end
	if id == "Production" then
		return string.format("%.2f/SEC", Config.ProduceRate * (1 + lvl * Config.Upgrades[2].perLevel))
	end
	return tostring(math.floor(50 * (1 + lvl * Config.Upgrades[3].perLevel) + 0.5)) -- [3] = Capacity
end
local function upgradeDelta(id: string, lvl: number): string
	if id == "StartUnits" then
		return "+1"
	end
	if id == "Production" then
		return string.format("+%g/SEC", Config.ProduceRate * Config.Upgrades[2].perLevel)
	end
	local pc = Config.Upgrades[3].perLevel
	return "+" .. tostring(math.floor(50 * (1 + (lvl + 1) * pc) + 0.5) - math.floor(50 * (1 + lvl * pc) + 0.5))
end
local UP_ICON = {
	StartUnits = Color3.fromRGB(70, 150, 240),
	Production = Color3.fromRGB(70, 200, 90),
	Capacity = Color3.fromRGB(245, 150, 40),
}
local UP_EMOJI = { StartUnits = "🚩", Production = "⏩", Capacity = "🏰" }
local UNLOCK_EMOJI = { Shop = "🛒", Squad = "👥", Upgrades = "⬆️", Battle = "⚔️" }
local TEAL = Color3.fromRGB(20, 163, 127)
local function rbox(props: { [string]: any }, r: number): Frame
	local f = Widgets.new("Frame", props)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, r), Parent = f })
	return f
end

-- UPGRADES tab: YOUR UPGRADES table, a rewards meter for the next levels, and the three upgrade cards
-- (GARRISON, PRODUCTION, CAPACITY)
function UpgradesPage.renderUpgradesPage()
	MenuFrame.pageTitle.Text = "UPGRADES"
	local ups = MyProfile.profile.Upgrades or {}
	-- YOUR UPGRADES
	local stats = UpgradesPage.section(1, 112)
	Widgets.label(
		{
			Text = "YOUR UPGRADES",
			Size = UDim2.new(1, 0, 0, 28),
			TextColor3 = Color3.fromRGB(40, 170, 70),
			Parent = stats,
		},
		nil
	)
	for i, u in Config.Upgrades do
		local col = Widgets.new(
			"Frame",
			{
				Size = UDim2.new(1 / #Config.Upgrades, -12, 0, 76),
				Position = UDim2.new((i - 1) / #Config.Upgrades, 6, 0, 34),
				BackgroundTransparency = 1,
				Parent = stats,
			}
		)
		local head = rbox({ Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = TEAL, Parent = col }, 8)
		Widgets.label(
			{
				Text = u.name,
				Size = UDim2.fromScale(0.9, 0.7),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				Parent = head,
			},
			TEAL:Lerp(Theme.BLACK, 0.35)
		)
		local val = rbox(
			{
				Size = UDim2.new(1, 0, 0, 36),
				Position = UDim2.fromOffset(0, 38),
				BackgroundColor3 = Theme.WHITE,
				Parent = col,
			},
			8
		)
		Widgets.label(
			{
				Text = upgradeValue(u.id, ups[u.id] or 0),
				Size = UDim2.fromScale(0.9, 0.72),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				TextColor3 = Theme.DARK,
				Font = Theme.NUMFONT,
				Parent = val,
			},
			nil
		)
	end
	-- rewards meter: the next levels and what beating them gives (region clear gems, new features)
	local cur = MyProfile.profile.Level or 1
	local meter = UpgradesPage.section(2, 132)
	local N = 6
	local track = rbox(
		{
			Size = UDim2.new(1, -60, 0, 14),
			Position = UDim2.new(0.5, 0, 0, 100),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(184, 222, 210),
			Parent = meter,
		},
		7
	)
	rbox({ Size = UDim2.new(0.04, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(64, 150, 240), Parent = track }, 7)
	for k = 0, N do
		local L = cur + k
		local x = UDim2.new(k / N, 0, 0.5, 0)
		local node = rbox(
			{
				Size = UDim2.fromOffset(if k == 0 then 38 else 30, if k == 0 then 38 else 30),
				Position = x,
				AnchorPoint = Widgets.CENTER,
				BackgroundColor3 = if k == 0 then Color3.fromRGB(64, 150, 240) else Theme.WHITE,
				ZIndex = 2,
				Parent = track,
			},
			19
		)
		Widgets.new(
			"UIStroke",
			{
				Thickness = 3,
				Color = if k == 0 then Color3.fromRGB(30, 90, 190) else Color3.fromRGB(150, 200, 186),
				Parent = node,
			}
		)
		Widgets.label(
			{
				Text = tostring(L),
				Size = UDim2.fromScale(0.7, 0.62),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				TextColor3 = if k == 0 then Theme.WHITE else Theme.DARK,
				Font = Theme.NUMFONT,
				ZIndex = 3,
				Parent = node,
			},
			if k == 0 then Color3.fromRGB(30, 90, 190) else nil
		)
		-- what beating level L gives
		local icon, cap
		local c1, c2 = Campaign.chunkForLevel(L), Campaign.chunkForLevel(L + 1)
		if c1.area ~= c2.area then
			icon, cap = "💎", "x" .. Config.RegionClearGems
		end
		for key, lv in Config.Unlocks do
			if lv == L + 1 and UNLOCK_EMOJI[key] then
				icon, cap = UNLOCK_EMOJI[key], "NEW"
			end
		end
		if icon then
			local card = rbox(
				{
					Size = UDim2.fromOffset(70, 70),
					Position = UDim2.new(k / N, 0, 0, 0),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundColor3 = Theme.WHITE,
					Parent = meter,
				},
				10
			)
			Widgets.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(150, 200, 186), Parent = card })
			Widgets.new(
				"TextLabel",
				{
					Text = icon,
					BackgroundTransparency = 1,
					TextScaled = true,
					Font = Enum.Font.BuilderSansBold,
					Size = UDim2.fromScale(0.6, 0.55),
					Position = UDim2.fromScale(0.5, 0.06),
					AnchorPoint = Vector2.new(0.5, 0),
					Parent = card,
				}
			)
			Widgets.label(
				{
					Text = cap,
					Size = UDim2.fromScale(0.8, 0.28),
					Position = UDim2.fromScale(0.5, 0.95),
					AnchorPoint = Vector2.new(0.5, 1),
					TextColor3 = Theme.DARK,
					Font = Theme.NUMFONT,
					Parent = card,
				},
				nil
			)
		end
	end
	-- the three upgrade cards
	local grid = UpgradesPage.gridSection(3, Vector2.new(240, 290), 3)
	for i, u in Config.Upgrades do
		local lvl = ups[u.id] or 0
		local maxed = lvl >= u.maxLevel
		local cost = Config.UpgradeCost(lvl)
		local can = not maxed and (MyProfile.profile.Coins or 0) >= cost
		local card = Widgets.panel({ LayoutOrder = i, Parent = grid })
		Widgets.label(
			{
				Text = "LEVEL " .. lvl,
				Size = UDim2.new(0.8, 0, 0, 30),
				Position = UDim2.new(0.5, 0, 0, 10),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = Theme.DARK,
				Parent = card,
			},
			nil
		)
		local tile = rbox(
			{
				Size = UDim2.fromOffset(104, 92),
				Position = UDim2.new(0.5, 0, 0, 46),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(226, 247, 239),
				Parent = card,
			},
			12
		)
		Widgets.new(
			"TextLabel",
			{
				Text = UP_EMOJI[u.id] or "⬆️",
				BackgroundTransparency = 1,
				TextScaled = true,
				Font = Enum.Font.BuilderSansBold,
				Size = UDim2.fromScale(0.7, 0.75),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				Parent = tile,
			}
		)
		Widgets.label(
			{
				Text = if maxed then "MAX" else upgradeDelta(u.id, lvl),
				Size = UDim2.new(0.8, 0, 0, 32),
				Position = UDim2.new(0.5, 0, 0, 146),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = Color3.fromRGB(40, 170, 70),
				Font = Theme.NUMFONT,
				Parent = card,
			},
			nil
		)
		Widgets.label(
			{
				Text = u.name,
				Size = UDim2.new(0.86, 0, 0, 26),
				Position = UDim2.new(0.5, 0, 0, 182),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = UP_ICON[u.id] or TEAL,
				Parent = card,
			},
			nil
		)
		local buy = Widgets.new(
			"TextButton",
			{
				Name = "TutBuy_" .. u.id,
				Text = "",
				AutoButtonColor = true,
				Size = UDim2.new(1, -16, 0, 56),
				Position = UDim2.new(0.5, 0, 1, -8),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundColor3 = if can then Color3.fromRGB(78, 196, 66) else Color3.fromRGB(170, 190, 184),
				Parent = card,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = buy })
		Widgets.new(
			"UIStroke",
			{
				Thickness = 2,
				Color = if can then Color3.fromRGB(56, 160, 48) else Color3.fromRGB(140, 160, 154),
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Parent = buy,
			}
		)
		if maxed then
			Widgets.label(
				{
					Text = "MAX",
					Size = UDim2.fromScale(0.6, 0.6),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Widgets.CENTER,
					Parent = buy,
				},
				nil
			)
		else
			local coin = rbox(
				{
					Size = UDim2.fromOffset(30, 30),
					Position = UDim2.new(0.5, -46, 0.5, 0),
					AnchorPoint = Widgets.CENTER,
					BackgroundColor3 = Color3.fromRGB(250, 196, 40),
					Parent = buy,
				},
				15
			)
			Widgets.new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(214, 140, 20), Parent = coin })
			Widgets.label(
				{
					Text = tostring(cost),
					Size = UDim2.new(0.5, 0, 0.6, 0),
					Position = UDim2.new(0.5, 14, 0.5, 0),
					AnchorPoint = Widgets.CENTER,
					Font = Theme.NUMFONT,
					Parent = buy,
				},
				Color3.fromRGB(40, 110, 30)
			)
		end
		buy.Activated:Connect(function()
			if can then
				Remotes.BuyUpgrade:FireServer(u.id)
			end
		end)
	end
end

return UpgradesPage
