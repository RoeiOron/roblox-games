--!strict
-- Small timers for the boosts that are running.

local camera = workspace.CurrentCamera

local MenuParts = require(script.Parent.MenuParts)
local OfferCards = require(script.Parent.OfferCards)
local MenuButton = require(script.Parent.MenuButton)
local Badges = require(script.Parent.Badges)

local ActiveBoosts = {}

-- ACTIVE BOOST chips (top-left, next to the tree panel)
-- They live in the left column under the Menu button, in one list with the
-- "New boots!" chip (a list = no gaps when one of them is hidden).
local chips = Instance.new("Frame")
chips.Name = "HintChips"
chips.BackgroundTransparency = 1
chips.Position = UDim2.fromOffset(4, MenuButton.MENU_Y + 100)
chips.Size = UDim2.fromOffset(200, 150)
chips.Parent = OfferCards.column
-- phones: the whole column shrinks to 0.6 and the chips got too small to tap (24 px);
-- they stay at least 0.75 of their size
local chipsScale = Instance.new("UIScale")
chipsScale.Parent = chips
local function fitChips()
	chipsScale.Scale = math.clamp(0.66 / OfferCards.columnScale.Scale, 1, 1.4)
end
OfferCards.columnScale:GetPropertyChangedSignal("Scale"):Connect(fitChips)
fitChips()
local cl = Instance.new("UIListLayout")
cl.FillDirection = Enum.FillDirection.Vertical
cl.Padding = UDim.new(0, 8)
cl.SortOrder = Enum.SortOrder.LayoutOrder
cl.Parent = chips
Badges.bootsChip.LayoutOrder = 0
Badges.bootsChip.Parent = chips
local function placeChips()
	local tiles = 0
	for _, c in MenuButton.strip:GetChildren() do
		if c:IsA("GuiButton") then
			tiles += 1
		end
	end
	local dropdownH = math.ceil(tiles / 2) * (MenuButton.TILE + 8) -- 2 tiles per row
	chips.Position = UDim2.fromOffset(
		4,
		MenuButton.strip.Visible and (MenuButton.MENU_Y + 100 + dropdownH + 4) or (MenuButton.MENU_Y + 100)
	)
	-- phones: while the menu box is open the chips would run off the bottom -> hide them until it closes
	chips.Visible = not (MenuButton.strip.Visible and camera.ViewportSize.Y < 500)
end
MenuButton.strip:GetPropertyChangedSignal("Visible"):Connect(placeChips)
placeChips()
local function chip(icon: string, color: Color3): (Frame, TextLabel)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(176, 40)
	f.LayoutOrder = 1
	f.BackgroundColor3 = color
	f.Visible = false
	f.Parent = chips
	MenuParts.corner(f, 12)
	MenuParts.border(f, MenuParts.INK, 3)
	MenuParts.shine(f)
	local t = MenuParts.label(f, icon, UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4), 24, nil, 2.5)
	return f, t
end
local cashChip, cashChipText = chip("", Color3.fromRGB(255, 150, 30))
local climbChip, climbChipText = chip("", Color3.fromRGB(150, 70, 235))
function ActiveBoosts.refreshChips()
	local t = MenuParts.now()
	local cashLeft = (MenuParts.attr("BoostCashUntil") or 0) - t
	local climbLeft = (MenuParts.attr("BoostClimbUntil") or 0) - t
	cashChip.Visible = cashLeft > 0
	climbChip.Visible = climbLeft > 0
	if cashLeft > 0 then
		cashChipText.Text = "🔥 x2 Cash " .. MenuParts.clock(cashLeft)
	end
	if climbLeft > 0 then
		climbChipText.Text = "⚡ x2 Climb " .. MenuParts.clock(climbLeft)
	end
end

return ActiveBoosts
