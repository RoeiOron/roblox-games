--!strict
-- Window_Pets: the pet inventory.
--   Header   "Equipped 2/3 · Total +45%" and "12/50"
--   Toolbar  EQUIP BEST · DELETE (multi-select + confirm, locked and equipped pets protected) · SORT by bonus
--   List one row per pet: rarity-coloured row, pet in a dark tile, name, +bonus %, locked, EQUIP /
--   EQUIPPED button.
--            Tap the row to select it for LOCK (in delete mode: to mark it).
--   HUD      the "!" badge on the Pets button while EQUIP BEST would change something (a free slot with a spare pet, or an
--            unequipped pet with a higher bonus than an equipped one)
-- Cards are built when the panel opens (previews cost nothing while it is closed). Sends EquipPet, UnequipPet,
-- EquipBest, DeletePets, LockPet; the server answers with state.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local BottlesController: any = require(script.Parent.Parent.bottles.BottlesController)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.PetUi)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local PetsController = { Priority = 58 }

local P = Config.PetPanel
local B = Config.Hud.Bottles -- button colors
local STYLE = Config.UiStyle
local ROW = ShopUiConfig.Ui.PetRows
local normalStroke = STYLE.StrokeColor
local localPlayer = Players.LocalPlayer

type Card = {
	button: TextButton,
	stroke: UIStroke,
	equip: GuiButton, -- EQUIP / EQUIPPED button of the row
	equipLabel: TextLabel,
	lockTag: TextLabel,
	mark: Frame,
}

local remotes: { [string]: RemoteEvent } = {}
local cards: { [string]: Card } = {}

local window: Frame
local header: TextLabel
local inventory: TextLabel
local scroll: ScrollingFrame
local emptyLabel: TextLabel
local bestButton: GuiButton
local deleteButton: GuiButton
local deleteLabel: TextLabel
local sortButton: GuiButton
local sortLabel: TextLabel
local cancelButton: GuiButton
local actionInfo: TextLabel
local lockButton: GuiButton
local lockLabel: TextLabel
local confirm: Frame
local confirmText: TextLabel

-- The panel lives in the Backpack's third tab (BottlesController.PetsPage); `active` = that tab is
-- showing and the Backpack is open. Window_Pets itself is never shown any more.
local active = false
local selected: string? = nil
local deleteMode = false
local marked: { [string]: boolean } = {}
local sortDescending = true

-- State helpers
local function petsState(): ({ [string]: any }, { any })
	local state = StateController.Get()
	local pets = if type(state.pets) == "table" then state.pets else {}
	local equipped = if type(state.equippedPets) == "table" then state.equippedPets else {}
	return pets, equipped
end

local function countOf(set: { [any]: any }): number
	local count = 0
	for _ in pairs(set) do
		count += 1
	end
	return count
end

local function slotCount(): number
	return Formulas.PetSlots(StateController.GetValue("passes"))
end

-- True when EQUIP BEST would change the bonus: the best pets for the slot count add up to more than the equipped ones
-- (covers a free slot + spare pet and a better unequipped pet; a swap between equal bonuses does not count).
local function equipBestWouldChange(pets: { [string]: any }, equipped: { any }): boolean
	local items: { any } = {}
	for uid, pet in pairs(pets) do
		if type(pet) == "table" and Config.Pets[pet.id] then
			table.insert(items, { uid = uid, id = pet.id, locked = pet.locked })
		end
	end
	local bestIds: { string } = {}
	for _, uid in ipairs(Formulas.BestPetUids(items, slotCount())) do
		table.insert(bestIds, pets[uid].id)
	end
	local equippedIds: { string } = {}
	for _, uid in ipairs(equipped) do
		local pet = pets[uid]
		if type(pet) == "table" and Config.Pets[pet.id] then
			table.insert(equippedIds, pet.id)
		end
	end
	return Formulas.PetBonusSum(bestIds) > Formulas.PetBonusSum(equippedIds) + P.BadgeEpsilon
end

local function updateBadge()
	local pets, equipped = petsState()
	local show = equipBestWouldChange(pets, equipped)
	HudController.SetBadge("Pets", show)
	HudController.SetBadge("Bottles", show) -- the Pets button is gone: the "!" sits on the Backpack
end

local function exitDeleteMode()
	deleteMode = false
	table.clear(marked)
	confirm.Visible = false
end

-- Toolbar and action bar
local function updateToolbar()
	bestButton.Visible = not deleteMode
	sortButton.Visible = not deleteMode
	cancelButton.Visible = deleteMode
	sortLabel.Text = if sortDescending then P.SortHigh else P.SortLow
	if deleteMode then
		deleteLabel.Text = UiKit.Fill(P.DeleteSelected, { count = tostring(countOf(marked)) })
		UiKit.SetGradient(deleteButton, P.DeleteColors)
	else
		deleteLabel.Text = P.Delete
		UiKit.SetGradient(deleteButton, B.EquipColors)
	end
end

local function updateAction()
	local pets = petsState()
	local pet = if selected then pets[selected] else nil
	if deleteMode or not pet then
		actionInfo.Text = if deleteMode then P.DeleteHint else P.Hint
		lockButton.Visible = false
		return
	end
	local config = Config.Pets[pet.id]
	actionInfo.Text = UiKit.Fill(P.InfoFormat, { name = config.Name, bonus = Format.Times(1 + config.Bonus) })
	lockButton.Visible = true
	lockLabel.Text = if pet.locked == true then P.Unlock else P.Lock
	UiKit.SetGradient(lockButton, B.EquipColors)
end

-- Cards
local refresh: () -> ()

local function onCard(uid: string)
	local pets, equipped = petsState()
	local pet = pets[uid]
	if not pet then
		return
	end
	if deleteMode then
		if pet.locked == true or table.find(equipped, uid) then
			PopupController.Toast(P.Protected, "Error")
			return
		end
		marked[uid] = if marked[uid] then nil else true
	else
		selected = if selected == uid then nil else uid
	end
	refresh()
end

local function tag(parent: Instance, text: string, position: UDim2, background: Color3?): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = "Tag"
	label.AnchorPoint = Vector2.zero
	label.Position = position
	label.Size = UDim2.fromOffset(P.TagSize, P.TagSize)
	label.FontFace = Font.new(STYLE.Font)
	label.TextScaled = true
	label.TextColor3 = STYLE.TextColor
	label.Text = text
	if background then
		label.BackgroundColor3 = background
		label.BorderSizePixel = 0
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = label
	else
		label.BackgroundTransparency = 1
	end
	label.Visible = false
	label.Parent = parent
	return label
end

local function createCard(uid: string, petId: string): Card
	local config = Config.Pets[petId]
	local color = PetUi.RarityColor(petId)

	-- The row itself is a plain button: tap = select (LOCK) or mark (delete mode).
	local button = Instance.new("TextButton")
	button.Name = "Pet_" .. uid
	button.Text = ""
	button.AutoButtonColor = false
	button.BackgroundColor3 = Color3.new(1, 1, 1)
	button.BorderSizePixel = 0
	button.Size = UDim2.new(1, 0, 0, ROW.RowHeight)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color =
		ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), ROW.Lighten), color:Lerp(Color3.new(0, 0, 0), ROW.Darken))
	gradient.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
	corner.Parent = button
	local stroke = Instance.new("UIStroke")
	stroke.Color = normalStroke
	stroke.Thickness = 3
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = button

	local tileSize = ROW.RowHeight - ROW.TilePad * 2
	local tile = Instance.new("Frame")
	tile.Name = "Tile"
	tile.Position = UDim2.fromOffset(ROW.TilePad + 2, ROW.TilePad)
	tile.Size = UDim2.fromOffset(tileSize, tileSize)
	tile.BackgroundColor3 = ROW.TileColor
	tile.BorderSizePixel = 0
	tile.Parent = button
	local tileCorner = Instance.new("UICorner")
	tileCorner.CornerRadius = UDim.new(0, 6)
	tileCorner.Parent = tile
	local tileStroke = Instance.new("UIStroke")
	tileStroke.Color = ROW.TileStroke
	tileStroke.Thickness = 2
	tileStroke.Parent = tile
	local box = Instance.new("Frame")
	box.Name = "PreviewBox"
	box.BackgroundTransparency = 1
	box.Size = UDim2.fromScale(1, 1)
	box.Parent = tile
	if not PetUi.Viewport(box, petId) then
		PetUi.Label(box, "🐾", UDim2.fromScale(1, 1)).TextColor3 = color
	end

	local textX = tileSize + ROW.TilePad * 2 + 10
	local textW = -(textX + ROW.ButtonWidth + 14 + P.TagSize)
	PetUi.Label(button, config.Name, UDim2.new(1, textW, 0.46, 0), UDim2.new(0, textX, 0, 5), Enum.TextXAlignment.Left)
	PetUi.Label(
		button,
		PetUi.BonusText(petId),
		UDim2.new(1, textW, 0.38, 0),
		UDim2.new(0, textX, 0.5, 0),
		Enum.TextXAlignment.Left
	).TextColor3 =
		ROW.InfoColor

	local lockTag = tag(button, P.LockTag, UDim2.new(1, -(ROW.ButtonWidth + 14 + P.TagSize), 0.5, -P.TagSize / 2), nil)

	local equip, equipLabel = PetUi.Button(
		button,
		P.Equip,
		B.BuyColors,
		UDim2.fromOffset(ROW.ButtonWidth, ROW.ButtonHeight),
		function()
			local _, equipped = petsState()
			if table.find(equipped, uid) then
				remotes.UnequipPet:FireServer(uid)
			else
				remotes.EquipPet:FireServer(uid)
			end
		end
	)
	equip.AnchorPoint = Vector2.new(1, 0.5)
	equip.Position = UDim2.new(1, -8, 0.5, 0)

	local mark = Instance.new("Frame")
	mark.Name = "Mark"
	mark.Size = UDim2.fromScale(1, 1)
	mark.BackgroundColor3 = P.MarkColor
	mark.BackgroundTransparency = 0.45
	mark.BorderSizePixel = 0
	mark.Visible = false
	local markCorner = Instance.new("UICorner")
	markCorner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
	markCorner.Parent = mark
	PetUi.Label(mark, P.MarkTag, UDim2.fromScale(0.3, 0.6), UDim2.fromScale(0.35, 0.2))
	mark.Parent = button

	button.Activated:Connect(function()
		onCard(uid)
	end)
	button.Parent = scroll
	return { button = button, stroke = stroke, equip = equip, equipLabel = equipLabel, lockTag = lockTag, mark = mark }
end

refresh = function()
	local pets, equipped = petsState()
	local equippedSet: { [string]: boolean } = {}
	local ids: { string } = {}
	for _, uid in ipairs(equipped) do
		equippedSet[uid] = true
		local pet = pets[uid]
		if pet then
			table.insert(ids, pet.id)
		end
	end

	local total = countOf(pets)
	header.Text = UiKit.Fill(P.Header, {
		equipped = tostring(#equipped),
		slots = tostring(slotCount()),
		bonus = Format.Times(Formulas.PetMult(Formulas.PetBonusSum(ids))),
	})
	inventory.Text = UiKit.Fill(P.Inventory, { count = tostring(total), cap = tostring(Config.PetInventoryCap) })

	-- cards of pets that are gone
	for uid, card in pairs(cards) do
		if not pets[uid] then
			card.button:Destroy()
			cards[uid] = nil
			marked[uid] = nil
			if selected == uid then
				selected = nil
			end
		end
	end

	local list = {}
	for uid, pet in pairs(pets) do
		if type(pet) == "table" and Config.Pets[pet.id] then
			table.insert(list, { uid = uid, pet = pet, bonus = Config.Pets[pet.id].Bonus })
		end
	end
	table.sort(list, function(a, b)
		if a.bonus ~= b.bonus then
			return if sortDescending then a.bonus > b.bonus else a.bonus < b.bonus
		end
		if a.pet.id ~= b.pet.id then
			return a.pet.id < b.pet.id
		end
		return a.uid < b.uid
	end)

	for index, item in ipairs(list) do
		local uid: string = item.uid
		local card = cards[uid]
		if not card then
			card = createCard(uid, item.pet.id)
			cards[uid] = card
		end
		local locked = item.pet.locked == true
		local isEquipped = equippedSet[uid] == true
		if marked[uid] and (locked or isEquipped) then
			marked[uid] = nil
		end
		card.button.LayoutOrder = index
		card.lockTag.Visible = locked
		card.equip.Visible = not deleteMode
		card.equipLabel.Text = if isEquipped then B.Equipped else P.Equip
		UiKit.SetGradient(card.equip, if isEquipped then ShopUiConfig.Ui.EquippedColors else B.BuyColors)
		card.mark.Visible = marked[uid] == true
		if marked[uid] then
			card.stroke.Color = P.MarkedStroke
			card.stroke.Thickness = 5
		elseif selected == uid and not deleteMode then
			card.stroke.Color = P.SelectedStroke
			card.stroke.Thickness = 5
		elseif isEquipped then
			card.stroke.Color = B.EquippedStroke
			card.stroke.Thickness = 4
		else
			card.stroke.Color = normalStroke
			card.stroke.Thickness = 3
		end
	end
	emptyLabel.Visible = #list == 0
	updateToolbar()
	updateAction()
end

-- Build
local function raise(root: Instance, zIndex: number)
	for _, descendant in ipairs(root:GetDescendants()) do
		if descendant:IsA("GuiObject") then
			descendant.ZIndex = zIndex
		end
	end
end

local function buildConfirm()
	confirm = Instance.new("Frame")
	confirm.Name = "Confirm"
	confirm.Size = UDim2.fromScale(1, 1)
	confirm.BackgroundColor3 = Color3.new(0, 0, 0)
	confirm.BackgroundTransparency = P.DimTransparency
	confirm.BorderSizePixel = 0
	confirm.Active = true -- sinks clicks on the panel behind
	confirm.Visible = false
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
	corner.Parent = confirm

	local box = PetUi.Card(confirm)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.fromScale(0.5, 0.5)
	box.Size = UDim2.fromOffset(P.ConfirmSize.X, P.ConfirmSize.Y)
	confirmText = PetUi.Label(box, "", UDim2.new(1, -24, 0.4, 0), UDim2.new(0, 12, 0, 14))

	local half = P.ToolbarGap / 2
	local yes = PetUi.Button(box, P.ConfirmYes, P.DeleteColors, UDim2.new(0.5, -(12 + half), 0, 48), function()
		local list: { string } = {}
		for uid in pairs(marked) do
			table.insert(list, uid)
		end
		if #list > 0 then
			remotes.DeletePets:FireServer(list)
		end
		exitDeleteMode()
		refresh()
	end)
	yes.Position = UDim2.new(0, 12, 1, -(48 + 14))
	local no = PetUi.Button(box, P.ConfirmNo, B.EquipColors, UDim2.new(0.5, -(12 + half), 0, 48), function()
		confirm.Visible = false
	end)
	no.Position = UDim2.new(0.5, half, 1, -(48 + 14))

	confirm.Parent = window:WaitForChild("Content")
	confirm.ZIndex = 20
	raise(confirm, 21)
	confirm.ZIndex = 20
end

local function build(root: Frame)
	window = root:WaitForChild("Window_Pets") :: Frame
	window.Size = UDim2.fromOffset(P.Size.X, P.Size.Y)
	local constraint = window:FindFirstChildOfClass("UISizeConstraint")
	if constraint then
		constraint.MinSize = Vector2.zero
		constraint.MaxSize = Vector2.new(math.huge, math.huge)
	end
	local content = window:WaitForChild("Content") :: Frame

	header = PetUi.Label(content, "", UDim2.new(0.62, 0, 0, P.HeaderHeight), UDim2.new(), Enum.TextXAlignment.Left)
	inventory = PetUi.Label(
		content,
		"",
		UDim2.new(0.38, 0, 0, P.HeaderHeight),
		UDim2.fromScale(0.62, 0),
		Enum.TextXAlignment.Right
	)

	local toolbar = Instance.new("Frame")
	toolbar.Name = "Toolbar"
	toolbar.BackgroundTransparency = 1
	toolbar.Position = UDim2.fromOffset(0, P.HeaderHeight + 4)
	toolbar.Size = UDim2.new(1, 0, 0, P.ToolbarHeight)
	local toolbarLayout = Instance.new("UIListLayout")
	toolbarLayout.FillDirection = Enum.FillDirection.Horizontal
	toolbarLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	toolbarLayout.SortOrder = Enum.SortOrder.LayoutOrder
	toolbarLayout.Padding = UDim.new(0, P.ToolbarGap)
	toolbarLayout.Parent = toolbar
	toolbar.Parent = content

	local buttonSize = UDim2.fromOffset(P.ButtonWidth, P.ToolbarHeight - 4)
	bestButton = PetUi.Button(toolbar, P.EquipBest, B.BuyColors, buttonSize, function()
		remotes.EquipBest:FireServer()
	end)
	bestButton.LayoutOrder = 1
	deleteButton, deleteLabel = PetUi.Button(toolbar, P.Delete, B.EquipColors, buttonSize, function()
		if not deleteMode then
			deleteMode = true
			selected = nil
			refresh()
		elseif countOf(marked) == 0 then
			PopupController.Toast(P.NothingSelected, "Error")
		else
			confirmText.Text = UiKit.Fill(P.ConfirmTitle, { count = tostring(countOf(marked)) })
			confirm.Visible = true
		end
	end)
	deleteButton.LayoutOrder = 2
	sortButton, sortLabel = PetUi.Button(toolbar, P.SortHigh, B.EquipColors, buttonSize, function()
		sortDescending = not sortDescending
		refresh()
	end)
	sortButton.LayoutOrder = 3
	cancelButton = PetUi.Button(toolbar, P.Cancel, B.EquippedColors, buttonSize, function()
		exitDeleteMode()
		refresh()
	end)
	cancelButton.LayoutOrder = 4
	cancelButton.Visible = false

	local listTop = P.HeaderHeight + 4 + P.ToolbarHeight + P.ListGap
	scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.Position = UDim2.fromOffset(0, listTop)
	scroll.Size = UDim2.new(1, 0, 1, -(listTop + P.ActionHeight + P.ListGap))
	scroll.ScrollBarThickness = 6
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 4)
	padding.PaddingBottom = UDim.new(0, 4)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = scroll
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, ROW.RowGap)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = scroll
	scroll.Parent = content

	emptyLabel = PetUi.Label(content, P.Empty, UDim2.new(0.9, 0, 0, 70), UDim2.new(0.05, 0, 0.4, 0))
	emptyLabel.Visible = false

	local action = Instance.new("Frame")
	action.Name = "ActionBar"
	action.BackgroundTransparency = 1
	action.AnchorPoint = Vector2.new(0, 1)
	action.Position = UDim2.fromScale(0, 1)
	action.Size = UDim2.new(1, 0, 0, P.ActionHeight)
	action.Parent = content
	actionInfo = PetUi.Label(action, "", UDim2.new(0.55, 0, 1, -6), UDim2.fromOffset(0, 3), Enum.TextXAlignment.Left)
	lockButton, lockLabel = PetUi.Button(action, P.Lock, B.EquipColors, UDim2.new(0.4, -4, 1, -6), function()
		local uid = selected
		local pets = petsState()
		local pet = if uid then pets[uid] else nil
		if uid and pet then
			remotes.LockPet:FireServer(uid, not (pet.locked == true))
		end
	end)
	lockButton.Position = UDim2.new(0.6, 4, 0, 3)

	buildConfirm()
end

-- Lifecycle
function PetsController:Init()
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in ipairs({ "EquipPet", "UnequipPet", "EquipBest", "DeletePets", "LockPet" }) do
		remotes[name] = folder:WaitForChild(name) :: RemoteEvent
	end
end

function PetsController:Start()
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	build(hud:WaitForChild("Root") :: Frame)
	FrameManager.SetPlaceholder("Pets", nil) -- the panel is filled now

	-- the panel moves into the Backpack's Pets tab
	local content = window:WaitForChild("Content") :: Frame
	content.Parent = BottlesController.PetsPage
	content.Position = UDim2.new()
	content.Size = UDim2.fromScale(1, 1)
	BottlesController.OnTab("Pets", function(on: boolean)
		active = on
		if on then
			refresh()
		else
			exitDeleteMode()
			selected = nil
		end
	end)
	-- anything that still opens the old Pets window (hints, the Hatch window, ...) lands on the Backpack's Pets tab
	FrameManager.Opened:Connect(function(name)
		if name == "Pets" then
			FrameManager.Close("Pets")
			BottlesController.OpenTab("Pets")
		end
	end)
	StateController.Changed:Connect(function(changed)
		if changed.pets or changed.equippedPets or changed.passes then
			updateBadge()
			if active then
				refresh()
			end
		end
	end)
	updateBadge()
end

return PetsController
