--!strict
-- Your pets: equip, sort and level up.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local helpersRemote = remotes:WaitForChild("Helpers")
local fmt = Config.Abbrev

local PetCards = require(script.Parent.PetCards)
local PetPictures = require(script.Parent.PetPictures)
local PetWindow = require(script.Parent.PetWindow)

local PetsPage = {}

-- MY PETS page (best first). Cards are made the first time you own that pet.
PetsPage.helperPage = Instance.new("Frame")
PetsPage.helperPage.BackgroundTransparency = 1
PetsPage.helperPage.Size = UDim2.fromScale(1, 1)
PetsPage.helperPage.Visible = false
PetsPage.helperPage.Parent = PetWindow.body

-- top row: the info on the left, [Sort] [Equip Best] [Upgrade All] on the right
local helperInfo = PetCards.label(
	PetsPage.helperPage,
	"",
	UDim2.new(1, -524, 0, 46),
	UDim2.fromOffset(12, 4),
	20,
	PetCards.rgb(255, 230, 140)
)
helperInfo.TextXAlignment = Enum.TextXAlignment.Left
helperInfo.TextWrapped = true
local sortBtn, sortText = PetCards.button(
	PetsPage.helperPage,
	"🔃 Sort: Best",
	PetCards.rgb(150, 90, 235),
	UDim2.fromOffset(164, 46),
	UDim2.new(1, -508, 0, 4),
	19
)
sortBtn.Name = "PetSort"
local bestBtn, bestText = PetCards.button(
	PetsPage.helperPage,
	"⚡ Equip Best",
	PetCards.rgb(40, 150, 255),
	UDim2.fromOffset(164, 46),
	UDim2.new(1, -336, 0, 4),
	19
)
bestBtn.Name = "EquipBest"
local upAllBtn, upAllText = PetCards.button(
	PetsPage.helperPage,
	"⭐ Upgrade All",
	PetCards.rgb(255, 170, 30),
	UDim2.fromOffset(164, 46),
	UDim2.new(1, -168, 0, 4),
	19
)
upAllBtn.Name = "UpgradeAll"
local list = Instance.new("ScrollingFrame")
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(10, 58)
list.Size = UDim2.new(1, -20, 1, -68)
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = PetsPage.helperPage
local hgl = Instance.new("UIGridLayout")
hgl.CellSize = UDim2.fromOffset(196, 290)
hgl.CellPadding = UDim2.fromOffset(10, 10)
hgl.SortOrder = Enum.SortOrder.LayoutOrder
hgl.Parent = list
local hpad = Instance.new("UIPadding")
hpad.PaddingLeft = UDim.new(0, 4)
hpad.PaddingTop = UDim.new(0, 4)
hpad.Parent = list
local emptyText = PetCards.label(
	PetsPage.helperPage,
	"No pets yet! Hatch an egg to get your first one.",
	UDim2.new(1, 0, 0, 40),
	UDim2.new(0, 0, 0.4, 0),
	28
)

-- SORT: tap Sort for the list of orders (ties: the strongest first)
local SORTS = {
	{ key = "Best", name = "Best", text = "💪 Best" },
	{ key = "Rarity", name = "Rarity", text = "💎 Rarity" },
	{ key = "Level", name = "Level", text = "⭐ Level" },
	{ key = "Amount", name = "Amount", text = "🔢 Amount" },
	{ key = "Working", name = "Working", text = "🐾 Working" },
}
local sortKey = "Best"
local sortMenu = Instance.new("Frame")
sortMenu.Name = "SortMenu"
sortMenu.Position = UDim2.new(1, -508, 0, 54)
sortMenu.Size = UDim2.fromOffset(164, #SORTS * 44 + 8)
sortMenu.BackgroundColor3 = PetCards.rgb(40, 42, 62)
sortMenu.Visible = false
sortMenu.Parent = PetsPage.helperPage
PetCards.corner(sortMenu, 12)
PetCards.stroke(sortMenu, PetCards.INK, 3)
for i, o in SORTS do
	local b = PetCards.button(
		sortMenu,
		o.text,
		PetCards.rgb(150, 90, 235),
		UDim2.new(1, -12, 0, 38),
		UDim2.fromOffset(6, 4 + (i - 1) * 44),
		19
	)
	b.Name = "Sort" .. o.key
	b.Activated:Connect(function()
		sortKey = o.key
		sortMenu.Visible = false
		PetsPage.helperPage:SetAttribute("Sort", o.key) -- refreshHelpers listens (below)
	end)
end
sortMenu.ZIndex = 20 -- over the pet cards
for _, d in sortMenu:GetDescendants() do
	if d:IsA("GuiObject") then
		d.ZIndex += 20
	end
end
sortBtn.Activated:Connect(function()
	sortMenu.Visible = not sortMenu.Visible
end)

local helperCards = {}
local function helperCard(hk: string)
	if helperCards[hk] then
		return helperCards[hk]
	end
	local h = Config.Helpers[hk]
	local card = Instance.new("Frame")
	card.BackgroundColor3 = Color3.new(1, 1, 1)
	card.Visible = false
	card.Parent = list
	PetCards.corner(card, 14)
	PetCards.stroke(card, h.Golden and Config.GoldenPet.Color or PetCards.INK, h.Golden and 4 or 3)
	PetCards.rarityGradient(card, h.Rarity)
	PetCards.studs(card)
	local lvl =
		PetCards.label(card, "", UDim2.new(1, -10, 0, 26), UDim2.fromOffset(5, 4), 22, PetCards.rgb(255, 245, 140))
	local vf = PetPictures.petViewport(card, hk, UDim2.new(1, -10, 0, 86), UDim2.fromOffset(5, 28), 0.7)
	PetCards.label(card, h.Name, UDim2.new(1, -10, 0, 26), UDim2.fromOffset(5, 114), 24)
	local stats =
		PetCards.label(card, "", UDim2.new(1, -10, 0, 20), UDim2.fromOffset(5, 140), 18, PetCards.rgb(255, 235, 90))
	-- "Owned xN" / "Working N" on two lines: one line had to shrink to ~14 px to fit the card
	local count =
		PetCards.label(card, "", UDim2.new(1, -10, 0, 44), UDim2.fromOffset(5, 161), 24, PetCards.rgb(255, 255, 235))
	local eq, eqText = PetCards.button(
		card,
		"Equip",
		PetCards.rgb(40, 150, 255),
		UDim2.new(1, -16, 0, 36),
		UDim2.new(0, 8, 1, -84),
		22
	)
	local up, upText = PetCards.button(
		card,
		"⭐ Level Up",
		PetCards.rgb(255, 170, 30),
		UDim2.new(1, -16, 0, 36),
		UDim2.new(0, 8, 1, -44),
		20
	)
	-- Not for Robux pets.
	if h.Source ~= "Robux" then
		local gift, giftText = PetCards.button(
			card,
			"🎁",
			PetCards.rgb(90, 210, 120),
			UDim2.fromOffset(46, 38),
			UDim2.new(1, -52, 0, 30),
			26
		)
		gift.Name = "Gift"
		gift.ZIndex = 6
		giftText.ZIndex = 7
		for _, d in gift:GetChildren() do
			if d:IsA("Frame") then
				d.ZIndex = 6
			end
		end
		gift.Activated:Connect(function()
			local gp = ClientEvents.find("GiftPick")
			if gp then
				gp:Fire("Pet", hk)
			end
		end)
	end
	local c = {
		card = card,
		lvl = lvl,
		vf = vf,
		stats = stats,
		count = count,
		eq = eq,
		eqText = eqText,
		up = up,
		upText = upText,
	}
	helperCards[hk] = c
	eq.Activated:Connect(function()
		if c.action then
			helpersRemote:FireServer(c.action, hk)
		end
	end)
	up.Activated:Connect(function()
		if c.canLevel then
			helpersRemote:FireServer("LevelUp", hk)
		end
	end)
	return c
end

local function parseCounts(s: string?): { [string]: number }
	local t = {}
	for key, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		t[key] = tonumber(n)
	end
	return t
end
local function equippedCounts(): ({ [string]: number }, number)
	local t, n = {}, 0
	for key in string.gmatch(PetCards.attr("EquippedHelpers") or "", "[^,]+") do
		t[key] = (t[key] or 0) + 1
		n += 1
	end
	return t, n
end
local function stars(lv: number, max: number): string
	return string.rep("★", lv) .. string.rep("☆", max - lv)
end

function PetsPage.refreshHelpers()
	local owned = parseCounts(PetCards.attr("Helpers"))
	local levels = parseCounts(PetCards.attr("HelperLevels"))
	local eq, nEq = equippedCounts()
	local slots = PetCards.attr("HelperSlots") or Config.HelperSlots
	helperInfo.Text = string.format(
		"🐾 Working %d/%d  ·  $%s / min\n📦 Crate $%s / $%s",
		nEq,
		slots,
		fmt(PetCards.attr("HelperIncome") or 0),
		fmt(PetCards.attr("CrateValue") or 0),
		fmt(PetCards.attr("CrateCap") or 0)
	)
	-- the strongest pets first
	local mine = {}
	for hk, n in owned do
		if n > 0 and Config.Helpers[hk] then
			table.insert(mine, hk)
		end
	end
	-- the order picked in the Sort menu (ties: the strongest first)
	local function sortValue(hk: string): number
		if sortKey == "Rarity" then
			local h = Config.Helpers[hk]
			local r = Config.Rarities[h.Rarity]
			return (r and r.Order or 0) * 2 + (h.Golden and 1 or 0)
		elseif sortKey == "Level" then
			return levels[hk] or 1
		elseif sortKey == "Amount" then
			return owned[hk] or 0
		elseif sortKey == "Working" then
			return eq[hk] or 0
		end
		return 0
	end
	table.sort(mine, function(a, b)
		local va, vb = sortValue(a), sortValue(b)
		if va ~= vb then
			return va > vb
		end
		local pa, pb = Config.HelperPower(a, levels[a] or 1), Config.HelperPower(b, levels[b] or 1)
		if pa ~= pb then
			return pa > pb
		end
		return a < b
	end)
	for i, hk in mine do
		helperCard(hk).card.LayoutOrder = i
	end
	for hk, c in helperCards do
		local n = owned[hk] or 0
		c.card.Visible = n > 0
		local lv, max = levels[hk] or 1, Config.HelperMaxLevel(hk)
		c.lvl.Text = string.format("Lv %d  %s", lv, stars(lv, max))
		c.stats.Text = "💰 x" .. PetWindow.powerText(Config.HelperPower(hk, lv)) .. " power"
		local using = eq[hk] or 0
		c.count.Text = string.format("Owned x%d\nWorking %d", n, using)
		if using < n and nEq < slots then
			c.action, c.eqText.Text, c.eq.BackgroundColor3 = "Equip", "Equip", PetCards.rgb(40, 150, 255)
		elseif using > 0 then
			c.action, c.eqText.Text, c.eq.BackgroundColor3 = "Unequip", "Unequip", PetCards.rgb(220, 80, 70)
		else
			c.action, c.eqText.Text, c.eq.BackgroundColor3 = nil, "Slots full", PetCards.rgb(85, 85, 100)
		end
		local cost = Config.HelperLevelCost(lv)
		if lv >= max then
			c.canLevel, c.upText.Text, c.up.BackgroundColor3 = false, "⭐ MAX LEVEL", PetCards.rgb(120, 110, 70)
		elseif n >= 1 + cost then
			c.canLevel, c.upText.Text, c.up.BackgroundColor3 =
				true, string.format("⭐ Level Up (-%d)", cost), PetCards.rgb(255, 170, 30)
		else
			c.canLevel, c.upText.Text, c.up.BackgroundColor3 =
				false, string.format("⭐ Need %d copies", 1 + cost), PetCards.rgb(110, 100, 80)
		end
	end
	emptyText.Visible = #mine == 0
	-- Equip Best: grey when your strongest pets already work
	local copies = {}
	for _, hk in mine do
		for _ = 1, math.min(owned[hk], slots) do
			table.insert(copies, Config.HelperPower(hk, levels[hk] or 1))
		end
	end
	table.sort(copies, function(a, b)
		return a > b
	end)
	local bestSum, nowSum = 0, 0
	for i = 1, math.min(#copies, slots) do
		bestSum += copies[i]
	end
	for hk, n in eq do
		nowSum += Config.HelperPower(hk, levels[hk] or 1) * math.min(n, owned[hk] or 0)
	end
	local isBest = #mine == 0 or nowSum >= bestSum - 1e-6
	bestText.Text = isBest and "✅ Best Equipped" or "⚡ Equip Best"
	bestBtn.BackgroundColor3 = isBest and PetCards.rgb(85, 85, 100) or PetCards.rgb(40, 150, 255)
	-- Upgrade All: how many level-ups your copies pay for right now
	local ups = 0
	for _, hk in mine do
		local n, lv, max = owned[hk], levels[hk] or 1, Config.HelperMaxLevel(hk)
		while lv < max and n >= 1 + Config.HelperLevelCost(lv) do
			n -= Config.HelperLevelCost(lv)
			lv += 1
			ups += 1
		end
	end
	upAllText.Text = ups > 0 and string.format("⭐ Upgrade All (%d)", ups) or "⭐ Upgrade All"
	upAllBtn.BackgroundColor3 = ups > 0 and PetCards.rgb(255, 170, 30) or PetCards.rgb(110, 100, 80)
	for _, o in SORTS do
		if o.key == sortKey then
			sortText.Text = "🔃 Sort: " .. o.name
		end
	end
end
PetsPage.helperPage:GetAttributeChangedSignal("Sort"):Connect(PetsPage.refreshHelpers)
bestBtn.Activated:Connect(function()
	helpersRemote:FireServer("EquipBest")
end)
upAllBtn.Activated:Connect(function()
	helpersRemote:FireServer("LevelUpAll")
end)

return PetsPage
