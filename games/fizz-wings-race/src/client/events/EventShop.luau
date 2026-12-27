--!strict
-- The event shop: rows, refresh and buying.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local Store: any = require(script.Parent.Parent.state.Store)

type Row = { item: any, button: GuiButton, label: TextLabel, stroke: UIStroke }

local EventState = require(script.Parent.EventState)

local EventShop = {}

-- Window
local function applyRow(row: Row, text: string, colors: { Color3 }, isEquipped: boolean)
	row.label.Text = text
	UiKit.SetGradient(row.button, colors)
	row.stroke.Color = if isEquipped then EventState.B.EquippedStroke else EventState.STYLE.StrokeColor
end

local function refreshShop()
	local have = EventState.pumpkins()
	for _, row in ipairs(EventState.shopRows) do
		local item = row.item
		if item.Robux then -- blue Robux button; once owned: EQUIP / EQUIPPED (wings) or OWNED (the pack)
			local text = Store.PriceText(false, item.Robux)
			if EventState.owns(item) then
				text = if item.Kind == "Wings"
					then (if EventState.equipped(item) then EventState.UI.Equipped else EventState.UI.Equip)
					else "OWNED"
			end
			ShopSkin.setPrice(row.button, row.label, text)
			continue
		end
		if item.Kind == "Egg" then
			applyRow(
				row,
				UiKit.Fill(EventState.UI.Hatch, { cost = Format.Comma(item.Cost) }),
				if EventState.active then EventState.B.BuyColors else EventState.B.LockedColors,
				false
			)
		elseif EventState.owns(item) then
			local on = EventState.equipped(item)
			applyRow(
				row,
				if on then EventState.UI.Equipped else EventState.UI.Equip,
				if on then EventState.B.EquippedColors else EventState.B.EquipColors,
				on
			)
		elseif not EventState.active then
			applyRow(row, EventState.UI.Closed, EventState.B.LockedColors, false)
		else
			applyRow(
				row,
				UiKit.Fill(EventState.UI.Buy, { cost = Format.Comma(item.Cost) }),
				if have >= item.Cost then EventState.B.BuyColors else EventState.B.CantAffordColors,
				false
			)
		end
	end
end

local function refreshHunt()
	local found = EventState.foundToday()
	local total, got = 0, 0
	local per: { [string]: { number } } = {}
	for _, spot in ipairs(EventState.H.Hunt) do
		local entry = per[spot.Area] or { 0, 0 }
		per[spot.Area] = entry
		entry[2] += 1
		total += 1
		if found[spot.Id] then
			entry[1] += 1
			got += 1
		end
	end
	if EventState.huntTotal then
		EventState.huntTotal.Text = UiKit.Fill(
			EventState.UI.HuntTotal,
			{ found = tostring(got), total = tostring(total), each = tostring(EventState.H.Sources.Hunt) }
		)
	end
	for area, label in pairs(EventState.huntLines) do
		local entry = per[area] or { 0, 0 }
		label.Text = UiKit.Fill(
			EventState.UI.HuntArea,
			{ name = EventState.H.HuntAreaNames[area] or area, found = tostring(entry[1]), total = tostring(entry[2]) }
		)
		label.TextColor3 = if entry[1] >= entry[2] then Color3.fromRGB(140, 255, 150) else Color3.fromRGB(255, 255, 255)
	end
end

function EventShop.refreshWindow()
	if EventState.header then
		EventState.header.Text = if Events.IsDoubleDay(EventState.NAME)
			then UiKit.Fill(EventState.UI.HeaderDouble, { n = Format.Comma(EventState.pumpkins()) })
			else UiKit.Fill(
				EventState.UI.Header,
				{
					n = Format.Comma(EventState.pumpkins()),
					time = if EventState.active then Events.FormatLeft(Events.SecondsLeft(EventState.NAME)) else "—",
				}
			)
	end
	if EventState.currentTab == "Shop" then
		refreshShop()
	elseif EventState.currentTab == "Hunt" then
		refreshHunt()
	end
end

function EventShop.selectTab(key: string)
	EventState.currentTab = key
	for k, tab in pairs(EventState.tabs) do
		tab.list.Visible = k == key
		UiKit.SetGradient(tab.button, if k == key then EventState.B.TabSelectedColors else EventState.B.TabColors)
	end
	EventShop.refreshWindow()
end

function EventShop.onShopClick(item: any)
	local now = os.clock()
	if now - EventState.lastClick < EventState.B.ClickCooldown then
		return
	end
	EventState.lastClick = now
	if item.Robux then
		if not EventState.owns(item) then
			Store.SetEntry("EventShop")
			Store.PromptProduct(item.Robux)
		elseif item.Kind == "Wings" and not EventState.equipped(item) then
			EventState.remotes.EquipWings:FireServer(item.Index)
		end
		return
	end
	if item.Kind == "Egg" then
		if EventState.active then
			FrameManager.Close()
			EventState.remotes.Teleport:FireServer("EggShop")
		end
		return
	end
	if EventState.owns(item) then
		if item.Kind == "Bottle" then
			if not EventState.equipped(item) then
				EventState.remotes.EquipBottle:FireServer(item.Index)
			end
		elseif item.Kind == "Wings" then
			if not EventState.equipped(item) then
				EventState.remotes.EquipWings:FireServer(item.Index)
			end
		else
			EventState.remotes.EventAction:FireServer("Equip", item.Id)
		end
		return
	end
	if not EventState.active then
		PopupController.Toast(EventState.UI.Closed, "Error")
		return
	end
	if EventState.pumpkins() < item.Cost then
		PopupController.Toast(UiKit.Fill(EventState.UI.NotEnough, { need = Format.Comma(item.Cost) }), "Error")
		return
	end
	EventState.remotes.EventAction:FireServer("Buy", item.Id)
end

return EventShop
