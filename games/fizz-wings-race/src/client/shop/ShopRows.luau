--!strict
-- The rows of the shop: refresh, buy and tabs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.Parent.pets.PetUi)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopSkin = require(script.Parent.ShopSkin)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local ShopState = require(script.Parent.ShopState)
type Row = ShopState.Row

local ShopRows = {}

-- Shop rows
local function refreshRow(row: Row, ctx: any, fizz: number)
	local owned = false
	local visible = true
	local text = ""
	if row.isPass then
		owned = Store.Owns(row.key)
		text = Config.Passes[row.key].Description
	else
		local product = Config.Products[row.key]
		local kind = product.Kind
		if kind == "Fizz" then
			text = UiKit.Fill(
				ShopState.S.FizzLine,
				{ amount = Format.Number(Formulas.FizzPackAmount(ctx, product.CapFraction or 1, product.LevelShare)) }
			)
		elseif kind == "Wins" then
			text = UiKit.Fill(
				ShopState.S.WinsLine,
				{
					amount = Format.Number(
						Formulas.WinsPackAmount(ctx, fizz, product.Size, product.Cover, product.Times)
					),
				}
			)
		elseif kind == "Boost" then
			local left = Store.BoostLeft(product.Boost)
			local what = ShopState.S.BoostWhat[product.Boost] or ""
			if row.compact then
				text = if left > 0
					then UiKit.Fill(ShopState.UI_TEXT.BoostCardActive, { time = Format.Time(left) })
					else UiKit.Fill(
						ShopState.UI_TEXT.BoostCard,
						{ what = what, time = Format.Time(product.Seconds) }
					)
			else
				text = if left > 0
					then UiKit.Fill(ShopState.S.BoostActiveLine, { time = Format.Time(left) })
					else UiKit.Fill(ShopState.S.BoostLine, { what = what, time = Format.Time(product.Seconds) })
			end
		elseif kind == "Ultra" then
			local left = ShopState.ultraLeft()
			visible = row.skinned or left > 0 -- The skinned shop always lists the ULTRA PACK
			text = UiKit.Fill(
				if row.skinned then ShopState.UI_TEXT.UltraCard else ShopState.S.UltraLine,
				{ time = Format.Time(left) }
			)
		elseif kind == "Bundle" then
			text = ShopState.UI_TEXT.ProLine
		elseif kind == "ServerBoost" then
			local left = ShopState.serverBoostLeft()
			text = if left > 0
				then UiKit.Fill(ShopState.UI_TEXT.ServerCardActive, { time = Format.Time(left) })
				else UiKit.Fill(ShopState.UI_TEXT.ServerCard, { min = tostring(math.floor(product.Seconds / 60)) })
		elseif kind == "TrainPad" then
			owned = ShopState.padOwned(product.Tier)
		end
	end
	if row.sub then
		row.sub.Text = row.fixedSub or text
	end
	row.frame.Visible = visible
	local priceText = if owned then ShopState.S.Owned else Store.PriceText(row.isPass, row.key)
	if row.skinned then
		ShopSkin.setPrice(row.button, row.label, priceText)
	else
		row.label.Text = priceText
	end
	local robux = string.match(priceText, "^R%$") ~= nil -- Robux prices sit on the blue button
	local colors = if row.skinned
		then (if owned
			then ShopState.UI.OwnedColors
			elseif robux and ShopState.UI.RobuxPlate then ShopState.UI.RobuxPlate
			else ShopState.UI.BuyColors)
		else (if owned then ShopState.S.OwnedColors else ShopState.S.BuyColors)
	UiKit.SetGradient(row.button, colors)
end

function ShopRows.refresh()
	if not StateController.IsLoaded() then
		return
	end
	local ctx = HudController.Context()
	local fizz = tonumber(StateController.GetValue("fizz")) or 0
	for _, row in ipairs(ShopState.allRows) do
		refreshRow(row, ctx, fizz)
	end
	for _, tab in ipairs(ShopState.tabs) do -- old tab list (fallback only)
		if tab.key == ShopState.current then
			for _, row in ipairs(tab.rows) do
				refreshRow(row, ctx, fizz)
			end
		end
	end
end

function ShopRows.scheduleRefresh()
	if ShopState.refreshQueued then
		return
	end
	ShopState.refreshQueued = true
	task.defer(function()
		ShopState.refreshQueued = false
		ShopRows.refresh()
	end)
end

function ShopRows.onBuy(row: Row)
	if row.isPass then
		Store.PromptPass(row.key)
	elseif Config.Products[row.key].Kind == "TrainPad" then
		if not ShopState.padOwned(Config.Products[row.key].Tier) then -- an owned pad is just the grey OWNED button
			Store.PromptProduct(row.key)
		end
	elseif Config.Products[row.key].Kind ~= "Ultra" or row.skinned or ShopState.ultraLeft() > 0 then
		Store.PromptProduct(row.key)
	end
end

function ShopRows.selectTab(key: string)
	ShopState.current = key
	for _, tab in ipairs(ShopState.tabs) do
		local on = tab.key == key
		tab.list.Visible = on
		UiKit.SetGradient(tab.button, if on then ShopState.S.TabSelectedColors else ShopState.S.TabColors)
	end
	ShopRows.refresh()
end

local function buildRow(list: ScrollingFrame, order: number, key: string, isPass: boolean): Row
	local entry = if isPass then Config.Passes[key] else Config.Products[key]
	local card = PetUi.Card(list, ShopState.S.CardColors)
	card.Name = key
	card.LayoutOrder = order
	card.Size = UDim2.new(1, -(ShopState.S.ScrollBar + ShopState.S.Padding), 0, ShopState.S.RowHeight)

	local icon = PetUi.Label(
		card,
		ShopState.S.Icons[key] or "",
		UDim2.new(0, ShopState.S.IconWidth, 1, 0),
		UDim2.fromOffset(ShopState.S.Padding, 0)
	)
	ShopState.setMaxText(icon, ShopState.S.IconTextSize)
	local textX = ShopState.S.Padding * 2 + ShopState.S.IconWidth
	local textW = -(textX + ShopState.S.ButtonSize.X + ShopState.S.Padding * 2)
	PetUi.Label(
		card,
		entry.Name,
		UDim2.new(1, textW, ShopState.S.NameFraction, -ShopState.S.Padding),
		UDim2.new(0, textX, 0, ShopState.S.Padding),
		Enum.TextXAlignment.Left
	)
	local sub = PetUi.Label(
		card,
		"",
		UDim2.new(1, textW, 1 - ShopState.S.NameFraction, -ShopState.S.Padding),
		UDim2.new(0, textX, ShopState.S.NameFraction, 0),
		Enum.TextXAlignment.Left
	)
	sub.TextColor3 = ShopState.S.SubColor
	ShopState.setMaxText(sub, ShopState.S.SubTextSize)

	local row: Row
	local button, label = PetUi.Button(
		card,
		"",
		ShopState.S.BuyColors,
		UDim2.fromOffset(ShopState.S.ButtonSize.X, ShopState.S.ButtonSize.Y),
		function()
			ShopRows.onBuy(row)
		end
	)
	button.AnchorPoint = Vector2.new(1, 0.5)
	button.Position = UDim2.new(1, -ShopState.S.Padding, 0.5, 0)
	row = {
		key = key,
		isPass = isPass,
		frame = card,
		sub = sub,
		button = button,
		label = label,
		skinned = false,
		compact = false,
		fixedSub = nil,
	}
	return row
end

function ShopRows.build(root: Frame)
	local window = root:WaitForChild("Window_Shop") :: Frame
	local content = window:WaitForChild("Content") :: Frame

	local bar = Instance.new("Frame")
	bar.Name = "Tabs"
	bar.BackgroundTransparency = 1
	bar.Size = UDim2.new(1, 0, 0, ShopState.S.TabHeight)
	local barLayout = Instance.new("UIListLayout")
	barLayout.FillDirection = Enum.FillDirection.Horizontal
	barLayout.SortOrder = Enum.SortOrder.LayoutOrder
	barLayout.Padding = UDim.new(0, ShopState.S.TabGap)
	barLayout.Parent = bar
	bar.Parent = content

	local count = #ShopState.S.Tabs
	for i, def in ipairs(ShopState.S.Tabs) do
		local width = UDim2.new(1 / count, -ShopState.S.TabGap * (count - 1) / count, 1, 0)
		local button = PetUi.Button(bar, def.Text, ShopState.S.TabColors, width, function()
			ShopRows.selectTab(def.Key)
		end)
		button.Name = "Tab_" .. def.Key
		button.LayoutOrder = i

		local list = Instance.new("ScrollingFrame")
		list.Name = "List_" .. def.Key
		list.Position = UDim2.new(0, 0, 0, ShopState.S.ListTop)
		list.Size = UDim2.new(1, 0, 1, -ShopState.S.ListTop)
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.ScrollBarThickness = ShopState.S.ScrollBar
		list.ScrollingDirection = Enum.ScrollingDirection.Y
		list.CanvasSize = UDim2.new()
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.Visible = false
		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, ShopState.S.RowGap)
		layout.Parent = list
		local padding = Instance.new("UIPadding") -- room for the row strokes
		padding.PaddingTop = UDim.new(0, Config.UiStyle.StrokeThickness)
		padding.PaddingBottom = UDim.new(0, Config.UiStyle.StrokeThickness)
		padding.PaddingLeft = UDim.new(0, Config.UiStyle.StrokeThickness)
		padding.Parent = list
		list.Parent = content

		local rows: { Row } = {}
		local isPass = def.Key == "Passes"
		for order, key in ipairs(ShopState.S[def.Key]) do
			local exists = if isPass then Config.Passes[key] else Config.Products[key]
			if exists then
				table.insert(rows, buildRow(list, order, key, isPass))
			else
				warn(`[ShopController] Config.Shop.{def.Key}: unknown key {key}`)
			end
		end
		table.insert(ShopState.tabs, { key = def.Key, button = button, list = list, rows = rows })
	end
end

return ShopRows
