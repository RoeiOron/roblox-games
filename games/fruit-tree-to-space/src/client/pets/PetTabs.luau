--!strict
-- The tabs of the pet window.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local PetCards = require(script.Parent.PetCards)
local PetWindow = require(script.Parent.PetWindow)
local GoldenEggEvent = require(script.Parent.GoldenEggEvent)
local EggPage = require(script.Parent.EggPage)
local PetsPage = require(script.Parent.PetsPage)
local IndexPage = require(script.Parent.IndexPage)

local PetTabs = {}

-- Tabs:  [GOLDEN 4:59] [Egg 1] [Egg 2] [Egg 3] [My Pets] [Index]
-- + in the header (look at another floor's eggs; = never been there)
local function refreshEggTabs()
	-- the 3 egg tabs show the eggs of the floor you're looking at (golden ones in gold mode)
	local keys = Config.FloorEggs(PetWindow.viewFloor)
	local gold = PetWindow.goldMode
		and (Config.EggShop.AnyStall and PetWindow.stallFloor ~= nil or PetWindow.viewFloor == PetWindow.stallFloor)
		and GoldenEggEvent.goldenLeft() > 0
	for i, t in PetWindow.slotTabs do
		local egg = Config.Eggs[keys[i]]
		t.key = keys[i]
		t.color = gold and Config.GoldenEgg.Color or egg.Color
		t.label.Text = (gold and "✨ " or (egg.Icon .. " ")) .. egg.Name
	end
	for f, fb in PetWindow.floorButtons do
		local on = f == PetWindow.viewFloor
		local c = Config.EggFloors[f].Color
		fb.button.BackgroundColor3 = on and c or c:Lerp(PetCards.rgb(40, 40, 55), 0.55)
		fb.button.Size = on and UDim2.fromOffset(54, 54) or UDim2.fromOffset(48, 48)
		fb.lock.Visible = not PetWindow.floorVisited(f)
	end
end
local function layoutTabs()
	local goldOn = PetWindow.tabs.Golden.button.Visible -- narrower tabs make room for it
	local onEggs = Config.Eggs[PetWindow.selected] ~= nil
	for key, t in PetWindow.tabs do
		local on
		if key == "Golden" then
			on = PetWindow.goldMode and onEggs
		elseif t.slot then
			on = onEggs and Config.Eggs[PetWindow.selected].Slot == t.slot
		else
			on = key == PetWindow.selected
		end
		local w = goldOn and (t.wn or t.w) or t.w
		t.button.Size = on and UDim2.fromOffset(w, 52) or UDim2.fromOffset(w, 46)
		t.button.BackgroundColor3 = on and t.color or t.color:Lerp(PetCards.rgb(40, 40, 55), 0.55)
	end
end

PetWindow.selectTab = function(which: string)
	PetWindow.selected = which
	local helpers = which == "Helpers"
	local index = which == "Index"
	EggPage.eggPage.Visible = not helpers and not index
	PetsPage.helperPage.Visible = helpers
	IndexPage.indexPage.Visible = index
	refreshEggTabs()
	layoutTabs()
	if helpers then
		PetWindow.title.Text = "🐾 My Pets"
		PetWindow.bodyStroke.Color = PetCards.rgb(90, 170, 255)
		PetsPage.refreshHelpers()
	elseif index then
		PetWindow.title.Text = PetWindow.indexGolden and "✨ Golden Index" or "📖 Index"
		PetWindow.bodyStroke.Color = PetCards.rgb(255, 200, 60)
		IndexPage.rebuildIndex()
	else
		local egg = Config.Eggs[GoldenEggEvent.shownEgg() or which]
		PetWindow.title.Text = egg.Icon .. " " .. egg.Name
		EggPage.buildEggCards()
		EggPage.refreshEggPage()
	end
end

for i = 1, 3 do
	local first = Config.Eggs[Config.FloorEggs(1)[i]]
	local b, l = PetCards.button(
		PetWindow.tabBar,
		first.Icon .. " " .. first.Name,
		first.Color,
		UDim2.fromOffset(160, 46),
		UDim2.new(),
		22
	)
	b.Name = "EggTab" .. i
	b.LayoutOrder = i
	local t = { button = b, label = l, color = first.Color, w = 160, wn = 128, slot = i, key = Config.FloorEggs(1)[i] }
	PetWindow.tabs["Slot" .. i] = t
	PetWindow.slotTabs[i] = t
	b.Activated:Connect(function()
		if t.key then
			PetWindow.selectTab(t.key)
		end
	end)
end
do
	-- the GOLDEN switch: only while a Golden Egg event is on (the other tabs get narrower).
	-- On = the egg tabs sell the golden versions of your stall's eggs.
	local gb, goldLabel = PetCards.button(
		PetWindow.tabBar,
		"✨ GOLDEN",
		Config.GoldenEgg.Color,
		UDim2.fromOffset(150, 46),
		UDim2.new(),
		22
	)
	gb.Name = "GoldenTab"
	gb.LayoutOrder = 0
	gb.Visible = false
	PetWindow.tabs.Golden = { button = gb, color = Config.GoldenEgg.Color, w = 150, wn = 150, label = goldLabel }
	gb.Activated:Connect(function()
		local wasOnEggs = Config.Eggs[PetWindow.selected] ~= nil
			and (Config.EggShop.AnyStall or PetWindow.viewFloor == PetWindow.stallFloor)
		PetWindow.goldMode = not (PetWindow.goldMode and wasOnEggs)
		if not Config.EggShop.AnyStall then
			PetWindow.viewFloor = PetWindow.stallFloor or PetWindow.viewFloor
		end
		local cur = Config.Eggs[PetWindow.selected]
		if not cur or cur.Floor ~= PetWindow.viewFloor then
			PetWindow.selected = Config.FloorEggs(PetWindow.viewFloor)[cur and cur.Slot or 1]
		end
		PetWindow.selectTab(PetWindow.selected)
	end)

	local b = PetCards.button(
		PetWindow.tabBar,
		"🐾 My Pets",
		PetCards.rgb(60, 140, 255),
		UDim2.fromOffset(176, 46),
		UDim2.new(),
		22
	)
	b.LayoutOrder = 10
	PetWindow.tabs.Helpers = { button = b, color = PetCards.rgb(60, 140, 255), w = 176, wn = 150 }
	b.Activated:Connect(function()
		PetWindow.selectTab("Helpers")
	end)
	local ib = PetCards.button(
		PetWindow.tabBar,
		"📖 Index",
		PetCards.rgb(255, 170, 30),
		UDim2.fromOffset(146, 46),
		UDim2.new(),
		22
	)
	ib.Name = "IndexTab"
	ib.LayoutOrder = 11
	PetWindow.tabs.Index = { button = ib, color = PetCards.rgb(255, 170, 30), w = 146, wn = 124 }
	ib.Activated:Connect(function()
		PetWindow.selectTab("Index")
	end)
end
-- floor buttons (header, left of the X)
for f, fl in Config.EggFloors do
	local b = PetCards.button(
		PetWindow.header,
		fl.Icon,
		fl.Color,
		UDim2.fromOffset(48, 48),
		UDim2.new(1, -72 - (4 - f) * 58, 0, 11),
		28
	)
	b.Name = "Floor" .. f
	local lock = PetCards.label(b, "🔒", UDim2.fromOffset(24, 24), UDim2.new(1, -18, 1, -20), 20)
	lock.ZIndex = 7
	PetWindow.floorButtons[f] = { button = b, lock = lock }
	b.Activated:Connect(function()
		PetWindow.viewFloor = f
		local cur = Config.Eggs[PetWindow.selected]
		PetWindow.selectTab(Config.FloorEggs(f)[cur and cur.Slot or 1])
	end)
end

return PetTabs
