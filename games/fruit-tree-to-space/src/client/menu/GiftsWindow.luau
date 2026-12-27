--!strict
-- Gifts for time played.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)
local claimPlaytime = remotes:WaitForChild("ClaimPlaytime")
local fmt = Config.Abbrev

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)

local GiftsWindow = {}

-- PLAYTIME REWARDS window
local REWARDS = Config.Playtime.Rewards
local rewardsBody
GiftsWindow.rewardsWin, rewardsBody, GiftsWindow.rewardsScale =
	Windows.window("Rewards", 760, 540, "🎁 Playtime Rewards!", Color3.fromRGB(170, 70, 235))
local rgrid = Instance.new("Frame")
rgrid.BackgroundTransparency = 1
rgrid.Size = UDim2.new(1, 0, 1, -66)
rgrid.Parent = rewardsBody
local rgl = Instance.new("UIGridLayout")
rgl.CellSize = UDim2.new(0.25, -9, 0.333, -9)
rgl.CellPadding = UDim2.fromOffset(12, 12)
rgl.SortOrder = Enum.SortOrder.LayoutOrder
rgl.Parent = rgrid

local function elapsed(): number
	return MenuParts.now() - (MenuParts.attr("PlaytimeStart") or MenuParts.now())
end
local function isClaimed(i: number): boolean
	return ("," .. (MenuParts.attr("PlaytimeClaimed") or "") .. ","):find("," .. i .. ",", 1, true) ~= nil
end
local function allClaimed(): boolean
	for i in REWARDS do
		if not isClaimed(i) then
			return false
		end
	end
	return true
end
function GiftsWindow.resetLeft(): number
	return (MenuParts.attr("PlaytimeResetAt") or MenuParts.now()) - MenuParts.now()
end
local function ownsGolden(): boolean
	return ("," .. (MenuParts.attr("Exclusives") or "") .. ","):find(",Golden Boots,", 1, true) ~= nil
end

-- what a gift looks like right now (cash amounts follow your progress)
local function rewardLook(r): (string, string)
	local tier, level = MenuParts.attr("TreeTier") or 1, MenuParts.attr("TreeLevel") or 1
	if r.Kind == "Cash" then
		return "+$" .. fmt(Config.PlaytimeCash(r.Mult, tier, level)),
			r.Mult <= 1 and "💵" or (r.Mult <= 5 and "💰" or "🏦")
	elseif r.Kind == "Item" then
		local item = Config.Items[r.Item]
		if item then
			return string.format("x2 %s %dm", item.Boost, item.Minutes), item.Icon
		end
		return "Item", "🎁"
	elseif r.Kind == "Basket" then
		-- free next coin size (2->4, 4->8); at 8+ it's cash instead (server does the same)
		local _, size = Config.BagUpgradeCost(MenuParts.attr("BagCapacity") or Config.Bag.StartCapacity)
		if size then
			return "Basket → " .. size, "🧺"
		end
		return "+$" .. fmt(Config.PlaytimeCash(r.Mult or 0.5, tier, level)), "💰"
	elseif r.Kind == "Gear" then
		if ownsGolden() then
			return "+$" .. fmt(Config.PlaytimeCash(r.Mult, tier, level)), "🏦"
		end
		return r.Gear, "👑"
	end
	return "", "🎁"
end

local cells = {}
for i, r in REWARDS do
	local cell = Instance.new("TextButton")
	cell.Text = ""
	cell.AutoButtonColor = false
	cell.LayoutOrder = i
	cell.BackgroundColor3 = Color3.fromRGB(150, 110, 240)
	cell.Parent = rgrid
	MenuParts.corner(cell, 12)
	MenuParts.shine(cell) -- glossy card
	local st = Instance.new("UIStroke")
	st.Color = MenuParts.INK
	st.Thickness = 3
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = cell
	MenuParts.bouncy(cell)
	local amount =
		MenuParts.label(cell, "", UDim2.new(1, -10, 0.24, 0), UDim2.new(0, 5, 0.03, 0), 24, Color3.new(1, 1, 1), 2.5)
	local icon = MenuParts.label(cell, "", UDim2.new(1, 0, 0.42, 0), UDim2.fromScale(0, 0.26), 54, nil, 0)
	local status =
		MenuParts.label(cell, "", UDim2.new(1, -10, 0.26, 0), UDim2.new(0, 5, 0.71, 0), 28, Color3.new(1, 1, 1), 3)
	status.ZIndex = 6
	cell.Activated:Connect(function()
		if not isClaimed(i) and elapsed() >= r.Minutes * 60 then
			claimPlaytime:FireServer(i) -- the server re-checks the time
		end
	end)
	cells[i] = { cell = cell, stroke = st, amount = amount, icon = icon, status = status }
end

local footer = Instance.new("Frame")
footer.BackgroundTransparency = 1
footer.Position = UDim2.new(0, 0, 1, -56)
footer.Size = UDim2.new(1, 0, 0, 56)
footer.Parent = rewardsBody
local warnText = MenuParts.label(
	footer,
	"",
	UDim2.new(0.62, 0, 0, 40),
	UDim2.fromOffset(0, 10),
	28,
	Color3.fromRGB(255, 225, 110),
	3
)
warnText.TextXAlignment = Enum.TextXAlignment.Left
local skip =
	MenuParts.chunkyButton(footer, Color3.fromRGB(60, 200, 80), UDim2.new(0.34, 0, 0, 50), UDim2.new(0.66, 0, 0, 4))
MenuParts.label(
	skip,
	"Skip All  R$ " .. Config.Playtime.SkipRobuxPrice,
	UDim2.new(1, -10, 1, -8),
	UDim2.fromOffset(5, 4),
	28,
	nil,
	3
).ZIndex =
	6
skip.Activated:Connect(function()
	if not allClaimed() then
		buyInfo:Fire("Product", "PlaytimeSkip")
	end
end)

function GiftsWindow.refreshRewards()
	local e = elapsed()
	local done = allClaimed()
	warnText.Text = done and ("All claimed! New gifts in " .. MenuParts.clock(GiftsWindow.resetLeft()))
		or ("12 gifts every day · resets in " .. MenuParts.clock(GiftsWindow.resetLeft()))
	skip.BackgroundColor3 = done and Color3.fromRGB(110, 115, 130) or Color3.fromRGB(60, 200, 80)
	local pulse = 0.5 + 0.5 * math.sin(os.clock() * 6)
	for i, r in REWARDS do
		local c = cells[i]
		local amountText, icon = rewardLook(r)
		c.amount.Text, c.icon.Text = amountText, icon
		-- glossy cards: purple = waiting, pulsing green = ready, grey = claimed
		if isClaimed(i) then
			c.status.Text = "✔ Claimed"
			c.status.TextColor3 = Color3.fromRGB(230, 235, 245)
			c.cell.BackgroundColor3 = Color3.fromRGB(120, 128, 155)
			c.stroke.Color = MenuParts.INK
		elseif e >= r.Minutes * 60 then
			c.status.Text = "CLAIM!"
			c.status.TextColor3 = Color3.fromRGB(255, 255, 160)
			c.cell.BackgroundColor3 = Color3.fromRGB(60, 190, 70):Lerp(Color3.fromRGB(110, 235, 100), pulse)
			c.stroke.Color = Color3.fromRGB(255, 230, 90)
		else
			c.status.Text = MenuParts.clock(r.Minutes * 60 - e)
			c.status.TextColor3 = Color3.new(1, 1, 1)
			c.cell.BackgroundColor3 = Color3.fromRGB(150, 110, 240)
			c.stroke.Color = MenuParts.INK
		end
	end
end

-- next gift for the menu button: ready? / seconds to the next one (nil = all claimed today)
function GiftsWindow.giftState(): (boolean, number?)
	local e = elapsed()
	local nextLeft
	for i, r in REWARDS do
		if not isClaimed(i) then
			if e >= r.Minutes * 60 then
				return true, nil
			end
			local left = r.Minutes * 60 - e
			nextLeft = nextLeft and math.min(nextLeft, left) or left
		end
	end
	return false, nextLeft
end

return GiftsWindow
