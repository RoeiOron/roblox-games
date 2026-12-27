--!strict
-- Updates the lists of bottles and wings, and switches tabs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local BottlesState = require(script.Parent.BottlesState)
type Row = BottlesState.Row

local BottlesRefresh = {}

-- Refresh
local function setPriceLook(row: Row, text: string, colors: { Color3 }, textColor: Color3)
	row.priceLabel.Text = text
	row.priceLabel.TextColor3 = textColor
	UiKit.SetGradient(row.price, colors)
end

local function setEquipLook(row: Row, isEquipped: boolean)
	row.equipLabel.Text = if isEquipped then BottlesState.B.Equipped else BottlesState.B.Equip
	UiKit.SetGradient(row.equip, if isEquipped then BottlesState.SKIN.EquippedColors else BottlesState.SKIN.BuyColors)
	row.stroke.Color = if isEquipped then BottlesState.B.EquippedStroke else BottlesState.normalStroke
end

local function refreshHeader()
	BottlesState.header.Visible = BottlesState.currentTab ~= BottlesState.TAB_PETS
	if BottlesState.currentTab == BottlesState.TAB_WINGS then
		local wins = tonumber(StateController.GetValue("wins")) or 0
		BottlesState.header.Text = UiKit.Fill(BottlesState.B.HeaderWings, { wins = Format.Number(wins) })
	else
		local wins = tonumber(StateController.GetValue("wins")) or 0 -- bottles cost Wins
		BottlesState.header.Text = UiKit.Fill(BottlesState.B.Header, { wins = Format.Number(wins) })
	end
end

local function refreshBottles()
	local wins = tonumber(StateController.GetValue("wins")) or 0 -- bottles cost Wins (no Fizz cap / rebirth lock any more)
	local equipped = tonumber(StateController.GetValue("equippedBottle")) or 1
	for _, row in ipairs(BottlesState.tabs[BottlesState.TAB_BOTTLES].rows) do
		local bottle = Config.Bottles[row.index]
		local owned = BottlesState.isBottleOwned(row.index)
		row.frame.Visible = owned or not bottle.Event
		row.equip.Visible = owned
		row.priceBox.Visible = not owned
		if owned then
			setEquipLook(row, equipped == row.index)
		else
			row.stroke.Color = BottlesState.normalStroke
			local canBuy = wins >= bottle.Price
			setPriceLook(
				row,
				UiKit.Fill(BottlesState.B.Buy, { price = Format.Number(bottle.Price) }),
				if canBuy then BottlesState.LOOK.Price.Colors else BottlesState.LOOK.Price.DimColors,
				if canBuy then BottlesState.LOOK.Price.TextColor else BottlesState.LOOK.Price.DimText
			)
		end
	end
end

local function refreshWings()
	local wins = tonumber(StateController.GetValue("wins")) or 0
	local equipped = BottlesState.equippedWing()
	for _, row in ipairs(BottlesState.tabs[BottlesState.TAB_WINGS].rows) do
		local wing = BottlesState.WINGS[row.index]
		local owned = BottlesState.ownsWing(row.index)
		row.frame.Visible = owned or not wing.Event
		row.equip.Visible = owned
		row.priceBox.Visible = not owned
		if owned then
			setEquipLook(row, equipped == row.index)
		else
			row.stroke.Color = BottlesState.normalStroke
			local canBuy = wins >= wing.Price
			setPriceLook(
				row,
				UiKit.Fill(BottlesState.B.BuyWings, { price = Format.Number(wing.Price) }),
				if canBuy then BottlesState.LOOK.Price.Colors else BottlesState.LOOK.Price.DimColors,
				if canBuy then BottlesState.LOOK.Price.TextColor else BottlesState.LOOK.Price.DimText
			)
			row.price.Visible = not wing.RobuxOnly -- Robux-only wings: just the blue Robux button
		end
	end
end

function BottlesRefresh.refresh()
	refreshHeader()
	if BottlesState.currentTab == BottlesState.TAB_WINGS then
		refreshWings()
	elseif BottlesState.currentTab == BottlesState.TAB_BOTTLES then
		refreshBottles()
	end
end

function BottlesRefresh.selectTab(key: string)
	local previous = BottlesState.currentTab
	BottlesState.currentTab = key
	local look = BottlesState.LOOK.Tabs
	for tabKey, tab in pairs(BottlesState.tabs) do
		local selected = tabKey == key
		tab.list.Visible = selected
		UiKit.SetGradient(tab.button, look.Colors[tabKey] or BottlesState.B.TabColors)
		local stroke = tab.button:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = if selected then look.SelectedStroke else BottlesState.normalStroke
			stroke.Thickness = if selected then look.SelectedThickness else BottlesState.STYLE.StrokeThickness
		end
	end
	BottlesRefresh.refresh()
	if previous ~= key then
		BottlesState.notifyTab(previous, false)
	end
	BottlesState.notifyTab(key, BottlesState.windowFrame ~= nil and BottlesState.windowFrame.Visible)
end

return BottlesRefresh
