--!strict
-- The red "!" marks and the "new boots" hint.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local MenuParts = require(script.Parent.MenuParts)
local OfferCards = require(script.Parent.OfferCards)
local MenuButton = require(script.Parent.MenuButton)
local MenuTiles = require(script.Parent.MenuTiles)

local Badges: any = {}

-- GIFTS: a round FREE bubble on the top-right shelf now (see BOOST ADS below).

-- UPGRADE HINT: "New boots!" chip under the Menu button + a "!" over YOUR Boots stall.
-- Tapping the chip asks Guide (PlayerScripts.GuideTo) for floor arrows to the stall.
Badges.bootsChip = MenuParts.chunkyButton(
	OfferCards.column,
	Color3.fromRGB(40, 150, 255),
	UDim2.fromOffset(176, 42),
	UDim2.fromOffset(4, MenuButton.MENU_Y + 100)
)
Badges.bootsChip.Name = "BootsChip"
Badges.bootsChip.Visible = false
local bootsChipText =
	MenuParts.label(Badges.bootsChip, "👟 New boots!", UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 24, nil, 2.5)
bootsChipText.ZIndex = 6

local function myBootsStall(): Model?
	local index = MenuParts.attr("PlotIndex")
	local world = workspace:FindFirstChild("World")
	local plots = world and world:FindFirstChild("Plots")
	local plot = index and plots and plots:FindFirstChild("Plot" .. index)
	return plot and plot:FindFirstChild("BootsStall") or nil
end

Badges.bootsChip.Activated:Connect(function()
	local stall = myBootsStall()
	local guide = ClientEvents.find("GuideTo")
	if stall and guide then
		guide:Fire(stall:GetPivot().Position, bootsChipText.Text .. " Go to your Upgrade Gear stall", 25)
	end
end)

-- floating "!" over your own Boots stall (a local BillboardGui: only you see it)
local stallBubble = Instance.new("BillboardGui")
stallBubble.Name = "BootsReadyBubble"
stallBubble.Size = UDim2.fromOffset(54, 54)
stallBubble.StudsOffsetWorldSpace = Vector3.new(0, 15, 0)
stallBubble.AlwaysOnTop = true
stallBubble.MaxDistance = 300
stallBubble.Enabled = false
stallBubble.Parent = player.PlayerGui
do
	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromScale(1, 1)
	dot.BackgroundColor3 = Color3.fromRGB(235, 40, 40)
	dot.Parent = stallBubble
	MenuParts.corner(dot, 27)
	MenuParts.border(dot, Color3.new(1, 1, 1), 3)
	MenuParts.label(dot, "!", UDim2.fromScale(1, 1), UDim2.new(), 44, nil, 0)
end

-- the Boots stall GLOWS (a local Highlight) only while new boots are affordable (first 5 minutes:
-- it gets noticed exactly when it matters, not before)
local bootsGlow = Instance.new("Highlight")
bootsGlow.Name = "BootsReadyGlow"
bootsGlow.FillColor = Color3.fromRGB(255, 230, 90)
bootsGlow.FillTransparency = 0.82
bootsGlow.OutlineColor = Color3.fromRGB(255, 240, 120)
bootsGlow.OutlineTransparency = 0
bootsGlow.DepthMode = Enum.HighlightDepthMode.Occluded
bootsGlow.Enabled = false

local function nextBoots()
	local k = 0
	for _, g in Config.Gear do
		if Config.IsLadderGear(g) then
			k += 1
			if k == (MenuParts.attr("ClimbLevel") or 0) + 1 then
				return g
			end
		end
	end
	return nil
end

-- "!" on the Items tile only for NEW drinks (not for ones you already saw and kept)
Badges.itemsSeenTotal = MenuParts.itemTotal()
Badges.giftReady = false

function Badges.refreshBadges()
	local g = nextBoots()
	local bootsReady = g ~= nil and (MenuParts.attr("Coins") or 0) >= g.Price and (MenuParts.attr("TreeTier") or 0) >= 1
	-- the basket upgrade lives at the same stall now: same chip + "!" + glow
	local bagCost = Config.BagUpgradeCost(MenuParts.attr("BagCapacity") or Config.Bag.StartCapacity)
	local bagReady = bagCost ~= nil
		and (MenuParts.attr("Coins") or 0) >= bagCost
		and (MenuParts.attr("TreeTier") or 0) >= 1
	bootsChipText.Text = bagReady and not bootsReady and "🧺 Bigger basket!" or "👟 New boots!"
	bootsReady = bootsReady or bagReady
	-- no "New boots!" chip in the left column (too full on phones): the "!" over your Upgrade Gear stall +
	-- its glow + the tutorial floor arrows show it instead
	Badges.bootsChip.Visible = false
	local stall = myBootsStall()
	local anchor = stall and (stall:FindFirstChild("Floor") or stall:FindFirstChildWhichIsA("BasePart", true))
	stallBubble.Adornee = anchor
	stallBubble.Enabled = bootsReady and anchor ~= nil
	if stall and bootsReady then
		bootsGlow.Adornee = stall
		bootsGlow.Parent = stall -- a Highlight only draws inside the workspace
		bootsGlow.Enabled = true
	else
		bootsGlow.Enabled = false
	end

	local total = MenuParts.itemTotal()
	Badges.itemsSeenTotal = math.min(Badges.itemsSeenTotal, total) -- drank some: nothing new
	MenuTiles.badges.Items.Visible = total > Badges.itemsSeenTotal
	MenuTiles.badges.Gifts.Visible = Badges.giftReady
	MenuButton.menuBadge.Visible = MenuTiles.badges.Items.Visible -- (gifts have their own button now)
end

return Badges
