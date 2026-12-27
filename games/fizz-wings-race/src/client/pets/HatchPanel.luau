--!strict
-- The egg window: price, odds and the hatch buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Events: any = require(ReplicatedStorage.Shared.settings.features.Events)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local Store: any = require(script.Parent.Parent.state.Store)
local PetUi = require(script.Parent.PetUi)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)

local HatchState = require(script.Parent.HatchState)

local HatchPanel = {}

-- A round egg (rounded frame + spots) in the egg's color.
function HatchPanel.makeEgg(parent: Instance, eggId: string, height: number): Frame
	local color: Color3 = HatchState.H.EggColors[eggId] or HatchState.H.EggColor
	local egg = Instance.new("Frame")
	egg.Name = "Egg"
	egg.AnchorPoint = Vector2.new(0.5, 0.5)
	egg.Size = UDim2.fromOffset(height * 0.78, height)
	egg.BackgroundColor3 = color
	egg.BorderSizePixel = 0
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = egg
	local stroke = Instance.new("UIStroke")
	stroke.Color = HatchState.STYLE.StrokeColor
	stroke.Thickness = HatchState.STYLE.StrokeThickness + 1
	stroke.Parent = egg
	local spotColor = color:Lerp(Color3.new(1, 1, 1), 0.55)
	for _, spot in ipairs(HatchState.H.EggSpots) do
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.Position = UDim2.fromScale(spot.X, spot.Y)
		dot.Size = UDim2.fromScale(spot.Z, spot.Z * 0.78)
		dot.BackgroundColor3 = spotColor
		dot.BorderSizePixel = 0
		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(0.5, 0)
		dotCorner.Parent = dot
		dot.Parent = egg
	end
	egg.Parent = parent
	return egg
end

-- Panel
-- what the egg is paid with: Wins, or the event currency (Config.Eggs[i].Currency = "Pumpkins", Shared.Events)
local function balanceFor(egg: any): number
	if egg.Currency and egg.Event then
		return Events.Balance(StateController.GetValue("events"), egg.Event)
	end
	return tonumber(StateController.GetValue("wins")) or 0
end

function HatchPanel.refreshPanel()
	if not HatchState.currentEgg then
		return
	end
	local pumpkinEgg = HatchState.currentEgg.Currency ~= nil
	local wins = balanceFor(HatchState.currentEgg)
	local price: number = HatchState.currentEgg.Price
	HatchState.priceLabel.Text = UiKit.Fill(
		if pumpkinEgg then HatchState.H.PriceLinePumpkins else HatchState.H.PriceLine,
		{ price = Format.Number(price), wins = Format.Number(wins) }
	)

	HatchState.label1.Text = UiKit.Fill(
		if pumpkinEgg then HatchState.H.HatchOnePumpkins else HatchState.H.HatchOne,
		{ price = Format.Number(price) }
	)
	UiKit.SetGradient(
		HatchState.button1,
		if wins >= price then HatchState.BOTTLES.BuyColors else HatchState.BOTTLES.CantAffordColors
	)

	local count: number = Config.TripleHatchCount
	if HatchState.hasTriple() then
		HatchState.label3.Text = UiKit.Fill(
			if pumpkinEgg then HatchState.H.HatchThreePumpkins else HatchState.H.HatchThree,
			{ count = tostring(count), price = Format.Number(price * count) }
		)
		UiKit.SetGradient(
			HatchState.button3,
			if wins >= price * count then HatchState.BOTTLES.BuyColors else HatchState.BOTTLES.CantAffordColors
		)
	else
		HatchState.label3.Text = HatchState.H.HatchThreeLocked
		UiKit.SetGradient(HatchState.button3, HatchState.H.LockedColors)
	end
end

local function buildOdds(egg: any)
	for _, child in ipairs(HatchState.oddsFrame:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
	local function addRow(
		order: number,
		name: string,
		chance: string,
		bonus: string,
		nameColor: Color3,
		bonusColor: Color3,
		petId: string?
	)
		local row = Instance.new("Frame")
		row.Name = "Row"
		row.LayoutOrder = order
		row.BackgroundTransparency = 1
		row.Size = UDim2.new(1, 0, 0, HatchState.H.RowHeight)
		if order > 0 then
			row.BackgroundTransparency = 0
			row.BackgroundColor3 = Color3.new(1, 1, 1)
			row.BorderSizePixel = 0
			local bar = Instance.new("UIGradient")
			bar.Rotation = 90
			bar.Color = ColorSequence.new(
				nameColor:Lerp(Color3.new(1, 1, 1), HatchState.SKIN.PetRows.Lighten),
				nameColor:Lerp(Color3.new(0, 0, 0), HatchState.SKIN.PetRows.Darken)
			)
			bar.Parent = row
			local barCorner = Instance.new("UICorner")
			barCorner.CornerRadius = UDim.new(0, 6)
			barCorner.Parent = row
			local barStroke = Instance.new("UIStroke")
			barStroke.Color = HatchState.STYLE.StrokeColor
			barStroke.Thickness = 2
			barStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			barStroke.Parent = row
		end
		-- each pet row shows the pet itself at its left (no other icons); the header's PET lines up with the
		-- names
		local nameX = HatchState.H.RowHeight + 22
		if petId then
			local box = Instance.new("Frame")
			box.Name = "PetIcon"
			box.BackgroundTransparency = 1
			box.AnchorPoint = Vector2.new(0, 0.5)
			box.Position = UDim2.new(0, 2, 0.5, 0)
			box.Size = UDim2.fromOffset(HatchState.H.RowHeight + 16, HatchState.H.RowHeight + 16) -- pops a little out of the row
			box.ZIndex = row.ZIndex + 2
			box.Parent = row
			PetUi.Viewport(box, petId)
		end
		local nameLabel = PetUi.Label(
			row,
			name,
			UDim2.new(0.5, -nameX + 4, 1, -4),
			UDim2.fromOffset(nameX, 2),
			Enum.TextXAlignment.Left
		)
		if order == 0 then
			nameLabel.TextColor3 = nameColor
		end
		PetUi.Label(row, chance, UDim2.new(0.25, 0, 1, -4), UDim2.new(0.5, 0, 0, 2), Enum.TextXAlignment.Center)
		local bonusLabel =
			PetUi.Label(row, bonus, UDim2.new(0.25, -4, 1, -4), UDim2.new(0.75, 0, 0, 2), Enum.TextXAlignment.Right)
		bonusLabel.TextColor3 = if order == 0 then bonusColor else HatchState.SKIN.PetRows.InfoColor
		row.Parent = HatchState.oddsFrame
	end
	addRow(
		0,
		HatchState.H.OddsHeader[1],
		HatchState.H.OddsHeader[2],
		HatchState.H.OddsHeader[3],
		HatchState.H.HeaderColor,
		HatchState.H.HeaderColor
	)
	for index, entry in ipairs(egg.Odds) do
		addRow(
			index,
			Config.Pets[entry.Pet].Name,
			Format.Chance(entry.Chance),
			PetUi.BonusText(entry.Pet),
			PetUi.RarityColor(entry.Pet),
			HatchState.H.BonusColor,
			entry.Pet
		)
	end
end

function HatchPanel.buildPanel(root: Frame)
	local source = root:WaitForChild("Window_Pets") :: Frame
	HatchState.window = source:Clone()
	HatchState.window.Name = "Window_Hatch"
	HatchState.window.Visible = false
	local content = HatchState.window:WaitForChild("Content") :: Frame
	content:ClearAllChildren()
	HatchState.window.Size = UDim2.fromOffset(HatchState.H.PanelSize.X, HatchState.H.PanelSize.Y)
	local constraint = HatchState.window:FindFirstChildOfClass("UISizeConstraint")
	if constraint then
		constraint.MinSize = Vector2.zero
		constraint.MaxSize = Vector2.new(math.huge, math.huge)
	end
	HatchState.titleLabel = HatchState.window:WaitForChild("TitleBar"):WaitForChild("Title") :: TextLabel
	HatchState.window.Parent = root

	HatchState.eggBox = Instance.new("Frame")
	HatchState.eggBox.Name = "EggBox"
	HatchState.eggBox.BackgroundTransparency = 1
	HatchState.eggBox.Size = UDim2.new(1, 0, 0, HatchState.H.EggBoxHeight)
	HatchState.eggBox.Parent = content

	HatchState.priceLabel = PetUi.Label(
		content,
		"",
		UDim2.new(1, 0, 0, HatchState.H.PriceHeight),
		UDim2.fromOffset(0, HatchState.H.EggBoxHeight + 2)
	)

	local maxOdds = 1
	for _, egg in ipairs(Config.Eggs) do
		maxOdds = math.max(maxOdds, #egg.Odds)
	end
	HatchState.oddsFrame = Instance.new("Frame")
	HatchState.oddsFrame.Name = "Odds"
	HatchState.oddsFrame.BackgroundTransparency = 1
	HatchState.oddsFrame.Position = UDim2.fromOffset(0, HatchState.H.EggBoxHeight + HatchState.H.PriceHeight + 8)
	HatchState.oddsFrame.Size = UDim2.new(1, 0, 0, (maxOdds + 1) * HatchState.H.RowHeight)
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = HatchState.oddsFrame
	HatchState.oddsFrame.Parent = content

	local buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.AnchorPoint = Vector2.new(0, 1)
	buttons.Position = UDim2.fromScale(0, 1)
	buttons.Size = UDim2.new(1, 0, 0, HatchState.H.ButtonHeight)
	buttons.Parent = content

	local half = HatchState.H.ButtonGap / 2
	HatchState.button1, HatchState.label1 = PetUi.Button(
		buttons,
		"",
		HatchState.BOTTLES.BuyColors,
		UDim2.new(0.5, -half, 1, 0),
		function()
			HatchPanel.Hatch(1)
		end
	)
	HatchState.button3, HatchState.label3 = PetUi.Button(
		buttons,
		"",
		HatchState.H.LockedColors,
		UDim2.new(0.5, -half, 1, 0),
		function()
			HatchPanel.Hatch(Config.TripleHatchCount)
		end
	)
	HatchState.button3.Position = UDim2.new(0.5, half, 0, 0)

	FrameManager.Register("Hatch", HatchState.window)
end

-- Close the panel when the player walks away from the stand.
function HatchPanel.startWatch()
	HatchState.watchToken += 1
	local token = HatchState.watchToken
	task.spawn(function()
		while HatchState.watchToken == token and FrameManager.IsOpen("Hatch") do
			task.wait(0.4)
			local stand = HatchState.currentStand
			local character = HatchState.localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if
				not stand
				or stand.Parent == nil
				or not (root and root:IsA("BasePart"))
				or HatchState.distanceToBox(stand, root.Position) > HatchState.H.CloseDistance
			then
				FrameManager.Close("Hatch")
				return
			end
		end
	end)
end

function HatchPanel.openFor(egg: any, stand: BasePart)
	HatchState.currentEgg = egg
	HatchState.currentStand = stand
	HatchState.titleLabel.Text = egg.Name
	HatchState.eggBox:ClearAllChildren()
	-- the real egg of the stand (ReplicatedStorage.EggModels) in the middle and in the header; the drawn
	-- 3D egg only as a fallback
	local icon: GuiObject = PetUi.EggViewport(HatchState.eggBox, egg.Id)
		or ShopSkin.art(
			HatchState.eggBox,
			HatchState.SKIN,
			{ Kind = "egg", Color = HatchState.H.EggColors[egg.Id] or HatchState.H.EggColor },
			"🥚",
			40
		)
	local bar = HatchState.window:FindFirstChild("TitleBar")
	local head = bar and bar:FindFirstChild("HeaderIcon")
	if bar and head and head:IsA("GuiObject") then
		local old = bar:FindFirstChild("EggHeader")
		if old then
			old:Destroy()
		end
		local holder = Instance.new("Frame")
		holder.Name = "EggHeader"
		holder.BackgroundTransparency = 1
		holder.Size = head.Size
		holder.Position = head.Position
		holder.ZIndex = head.ZIndex
		holder.Parent = bar
		local view = PetUi.EggViewport(holder, egg.Id)
		head.Visible = view == nil
		if not view then
			holder:Destroy()
		end
	end
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(HatchState.H.EggPanelHeight * 1.15, HatchState.H.EggPanelHeight * 1.15)
	buildOdds(egg)
	HatchPanel.refreshPanel()
	FrameManager.Open("Hatch")
	Store.Report("HatchPanelOpened", egg.Id) -- analytics: Hatch 1
end

-- Hatch request
function HatchPanel.Hatch(count: number)
	local egg = HatchState.currentEgg
	if not egg or HatchState.busy or not StateController.IsLoaded() then
		return
	end
	if count == Config.TripleHatchCount and not HatchState.hasTriple() then
		HatchState.promptPass("TripleHatch")
		return
	end
	local wins = balanceFor(egg)
	if wins < egg.Price * count then
		local event = egg.Currency and Events.Get(egg.Event)
		if event then
			PopupController.Toast(UiKit.Fill(event.Ui.NotEnough, { need = Format.Comma(egg.Price * count) }), "Error") -- never sold
		else
			PopupController.Toast(Config.Toasts.NotEnoughWins, "Error")
			HatchState.needWinsRemote:FireServer("Egg", egg.Id, count) -- the server may offer a Wins Pack (smart prompt)
		end
		return
	end
	if HatchState.petCount() + count > Config.PetInventoryCap then
		PopupController.Toast(Config.Toasts.PetsFull, "Error")
		return
	end
	HatchState.busy = true
	HatchState.waitToken += 1
	local token = HatchState.waitToken
	HatchState.hatchRemote:FireServer(egg.Id, count)
	task.delay(HatchState.H.ResultTimeout, function()
		if HatchState.waitToken == token and not HatchState.animating then
			HatchState.busy = false -- the server said no (a toast explained why)
		end
	end)
end

return HatchPanel
