--!strict
-- Window_Teleport (one big button per place + WORLDS + one row per training pad: GO or the purple Robux unlock) and Window_Worlds (one card per Config.Worlds entry with
-- LOCKED / COMING SOON / GO). Sends Teleport(key); the server decides. Fully data-driven: Config.Teleport, Config.WorldsUi,
-- Config.Worlds. The HUD Shake button (HudController) sends the same remote.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local Training: any = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)

local TravelController = { Priority = 59 }

local T = Config.Teleport
local W = Config.WorldsUi
local TELE = ShopUiConfig.Teleport
local PADS = TELE.Pads -- training pad rows (header, texts, GO / locked colours)
local SKIN = ShopUiConfig.Ui

local function tintFor(index: number): Color3
	return TELE.Tints[(index - 1) % #TELE.Tints + 1]
end
local localPlayer = Players.LocalPlayer

type WorldCard = { id: number, title: TextLabel, sub: TextLabel, button: GuiObject, label: TextLabel }

local remotes: { [string]: RemoteEvent } = {}
local cards: { WorldCard } = {}
local worldIds: { number } = {}

type PadRow = { tier: number, product: string?, button: GuiObject, label: TextLabel }
local padRows: { PadRow } = {}

-- Training pads are owned through the replicated state key trainUnlocked["T<tier>"] (tier 1 costs nothing)
local function padOwned(tier: number): boolean
	local def = Training.Tiers[tier]
	if def.Price <= 0 then
		return true
	end
	local map = StateController.GetValue("trainUnlocked")
	return type(map) == "table" and map["T" .. tostring(tier)] == true
end

local function refreshPads()
	for _, pad in ipairs(padRows) do
		if padOwned(pad.tier) then
			pad.label.Text = TELE.Go
			UiKit.SetGradient(pad.button, PADS.GoColors)
		else
			pad.label.Text = Store.PriceText(false, pad.product :: string)
			UiKit.SetGradient(pad.button, PADS.LockedColors)
		end
	end
end

local function onPad(pad: PadRow)
	if padOwned(pad.tier) then
		FrameManager.CloseAll()
		remotes.Teleport:FireServer("Pad" .. tostring(pad.tier))
	elseif pad.product then
		Store.PromptProduct(pad.product)
	end
end

-- "soon" (not built) | "locked" | "go"
local function worldStatus(state: { [string]: any }, id: number): string
	local world = Config.Worlds[id]
	if not world.Built then
		return "soon"
	end
	local fizz = tonumber(state.fizz) or 0
	local unlocked = (tonumber(state.worldUnlocked) or 1) >= id or Formulas.CanUnlockWorld(id, fizz)
	return if unlocked then "go" else "locked"
end

local function refreshWorlds()
	local state = StateController.Get()
	local current = tonumber(state.currentWorld) or 1
	for _, card in ipairs(cards) do
		local world = Config.Worlds[card.id]
		local status = worldStatus(state, card.id)
		local title = UiKit.Fill(W.Title, { id = tostring(world.Id), name = world.Name })
		if card.id == current and world.Built then
			title ..= W.HereSuffix
		end
		card.title.Text = title
		card.sub.Text = if world.UnlockFizz <= 0
			then W.Starter
			else UiKit.Fill(W.Requires, { fizz = Format.Number(world.UnlockFizz) })
		if status == "go" then
			card.label.Text = W.Go
			UiKit.SetGradient(card.button, W.GoColors)
		elseif status == "locked" then
			card.label.Text = W.Locked
			UiKit.SetGradient(card.button, W.LockedColors)
		else
			card.label.Text = W.Soon
			UiKit.SetGradient(card.button, W.SoonColors)
		end
	end
end

local function onWorld(id: number)
	local world = Config.Worlds[id]
	local status = worldStatus(StateController.Get(), id)
	if status == "soon" then
		PopupController.Toast(Config.Toasts.ComingSoon, "Default")
	elseif status == "locked" then
		PopupController.Toast(
			UiKit.Fill(Config.Toasts.WorldLocked, { fizz = Format.Number(world.UnlockFizz), name = world.Name }),
			"Error"
		)
	else
		FrameManager.CloseAll()
		remotes.Teleport:FireServer(T.WorldKeyPrefix .. tostring(id))
	end
end

local function buildTeleport(root: Frame)
	local window = root:WaitForChild("Window_Teleport") :: Frame
	local content = window:WaitForChild("Content") :: Frame

	-- places + WORLDS + pads are more rows than the window is tall: one scrolling list
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.Parent = content
	local padding = Instance.new("UIPadding")
	padding.PaddingRight = UDim.new(0, 8)
	-- the rows' 3 px outline sits OUTSIDE the row; with no room at the top / left the clipping list cut it
	-- off there. Room for the outline on every side.
	padding.PaddingTop = UDim.new(0, 5)
	padding.PaddingLeft = UDim.new(0, 5)
	padding.PaddingBottom = UDim.new(0, 5)
	padding.Parent = scroll
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, T.ButtonGap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = scroll

	for index, place in ipairs(T.Places) do
		local art = TELE.Places[place.Key]
		ShopSkin.stageRow(
			scroll,
			SKIN,
			{
				Caption = TELE.Caption,
				Name = place.Text,
				Tint = if art then art.Color else tintFor(index),
				Emoji = place.Icon,
				Art = art,
				Go = TELE.Go,
				GoColors = TELE.GoColors,
				Image = TELE.Scenes and TELE.Scenes[place.Key],
			},
			index,
			function()
				FrameManager.CloseAll()
				remotes.Teleport:FireServer(place.Key)
			end
		)
	end
	-- no WORLDS row; the Window_Worlds code stays for later
	local SHOW_WORLDS = false
	if SHOW_WORLDS then
		ShopSkin.stageRow(
			scroll,
			SKIN,
			{
				Caption = TELE.Caption,
				Name = T.WorldsButton.Text,
				Tint = TELE.Worlds.Color,
				Emoji = T.WorldsButton.Icon,
				Art = TELE.Worlds,
				Go = TELE.Go,
				GoColors = TELE.WorldsGoColors,
				Image = TELE.Scenes and TELE.Scenes.Worlds,
			},
			#T.Places + 1,
			function()
				FrameManager.Open("Worlds")
			end
		)
	end

	-- Training pads (the shop sells the same pads; here you can run to the ones you own) off through
	-- ShopUiConfig.Teleport.Pads.Show
	if not PADS.Show then
		return
	end
	local order = #T.Places + 2
	local header = ShopSkin.text(scroll, SKIN, PADS.Header, PADS.HeaderColor, 22)
	header.Name = "PadsHeader"
	header.Size = UDim2.new(1, 0, 0, PADS.HeaderHeight)
	header.LayoutOrder = order
	for tier, def in ipairs(Training.Tiers) do
		order += 1
		local product: string? = if def.Price > 0 then "TrainPad" .. tostring(tier) else nil
		local pad: PadRow
		local row = ShopSkin.stageRow(
			scroll,
			SKIN,
			{
				Caption = TELE.Caption,
				Name = UiKit.Fill(PADS.Name, { color = def.Name }),
				Tint = def.Bottle,
				Chip = UiKit.Fill(PADS.Chip, { mult = tostring(def.Mult) }),
				Emoji = "🥤",
				Art = {
					Kind = PADS.ArtKind,
					Color = def.Bottle,
					Image = ShopUiConfig.Images["TrainPad" .. tostring(tier)],
				}, -- his bottle picture once uploaded (tier 1 has none)
				Go = TELE.Go,
				GoColors = PADS.GoColors,
			},
			order,
			function()
				onPad(pad)
			end
		)
		row.frame.Name = "Pad_" .. tostring(tier)
		pad = { tier = tier, product = product, button = row.pill, label = row.label }
		table.insert(padRows, pad)
	end
end

local function buildWorlds(root: Frame)
	local window = root:WaitForChild("Window_Worlds") :: Frame
	local content = window:WaitForChild("Content") :: Frame

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local padding = Instance.new("UIPadding")
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = scroll
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, W.CardGap)
	list.Parent = scroll
	scroll.Parent = content

	for id in pairs(Config.Worlds) do
		table.insert(worldIds, id)
	end
	table.sort(worldIds)

	for index, id in ipairs(worldIds) do
		local row = ShopSkin.stageRow(
			scroll,
			SKIN,
			{
				Caption = "",
				Name = "",
				Tint = tintFor(index),
				Emoji = "🌍",
				Art = TELE.Worlds,
				Go = W.Go,
				GoColors = W.GoColors,
			},
			index,
			function()
				onWorld(id)
			end
		)
		row.frame.Name = "World_" .. tostring(id)
		table.insert(cards, { id = id, title = row.title, sub = row.sub, button = row.pill, label = row.label })
	end
end

function TravelController:Init()
	remotes.Teleport = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Teleport") :: RemoteEvent
end

function TravelController:Start()
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root") :: Frame
	buildTeleport(root)
	buildWorlds(root)
	FrameManager.SetPlaceholder("Teleport", nil) -- the panels are filled now
	FrameManager.SetPlaceholder("Worlds", nil)

	FrameManager.Opened:Connect(function(name)
		if name == "Worlds" then
			refreshWorlds()
		elseif name == "Teleport" then
			refreshPads()
		end
	end)
	StateController.Changed:Connect(function(changed)
		if (changed.fizz or changed.worldUnlocked or changed.currentWorld) and FrameManager.IsOpen("Worlds") then
			refreshWorlds()
		end
		if changed.trainUnlocked and FrameManager.IsOpen("Teleport") then
			refreshPads()
		end
	end)
	Store.FetchPrices(refreshPads) -- the real Robux prices once Roblox answers
	refreshWorlds()
	refreshPads()
end

return TravelController
