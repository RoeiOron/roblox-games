--!strict
-- Free gifts for time played.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local HudController = require(script.Parent.Parent.hud.HudController)
local PetUi = require(script.Parent.Parent.pets.PetUi)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local RewardsState = require(script.Parent.RewardsState)
type GiftCell = RewardsState.GiftCell

local Gifts = {}

-- Gifts
-- "ready" | "wait" | "claimed", seconds left
local function giftStatus(index: number): (string, number)
	local claimed = StateController.GetValue("giftsClaimed")
	if type(claimed) == "table" and claimed[tostring(index)] then
		return "claimed", 0
	end
	local start = tonumber(StateController.GetValue("giftsStart"))
	local elapsed = if start then RewardsState.serverNow() - start else 0
	local left = Formulas.Seconds(Config.PlaytimeGifts[index].Minutes * 60) - elapsed
	if start and left <= 0 then
		return "ready", 0
	end
	return "wait", math.max(0, left)
end

function Gifts.refreshGifts()
	if not StateController.IsLoaded() then
		return
	end
	local anyReady = false
	for _, cell in ipairs(RewardsState.giftCells) do
		local status, left = giftStatus(cell.index)
		local icon, text = RewardsState.describe(Config.PlaytimeGifts[cell.index].Reward, false, status == "ready")
		cell.icon.Text = icon
		cell.sub.Text = text
		if status == "ready" then
			anyReady = true
			cell.label.Text = RewardsState.G.Ready
			UiKit.SetGradient(cell.button, RewardsState.G.ReadyColors)
			RewardsState.setHighlight(cell.stroke, RewardsState.G.ReadyStroke)
		elseif status == "claimed" then
			cell.label.Text = RewardsState.G.Claimed
			UiKit.SetGradient(cell.button, RewardsState.G.ClaimedColors)
			RewardsState.setHighlight(cell.stroke, nil)
		else
			cell.label.Text = Format.Time(left)
			UiKit.SetGradient(cell.button, RewardsState.G.WaitColors)
			RewardsState.setHighlight(cell.stroke, nil)
		end
	end
	HudController.SetBadge("Gifts", anyReady)
end

local function onGiftClick(cell: GiftCell)
	local now = os.clock()
	if now - cell.last < RewardsState.G.ClickCooldown then
		return
	end
	cell.last = now
	local status = giftStatus(cell.index)
	if status == "ready" then
		RewardsState.remotes.ClaimGift:FireServer(cell.index)
		PetUi.PlaySound("Wins")
	elseif status == "claimed" then
		PopupController.Toast(Config.Toasts.GiftClaimed, "Error")
	else
		PopupController.Toast(Config.Toasts.GiftNotReady, "Error")
	end
end

function Gifts.buildGifts(root: Frame)
	local content = (root:WaitForChild("Window_Gifts") :: Frame):WaitForChild("Content") :: Frame
	PetUi.Label(content, RewardsState.G.Header, UDim2.new(1, 0, 0, RewardsState.G.HeaderHeight))

	local top = RewardsState.G.HeaderHeight + RewardsState.G.HeaderGap
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Position = UDim2.fromOffset(0, top)
	scroll.Size = UDim2.new(1, 0, 1, -top)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = RewardsState.G.ScrollBar
	scroll.ScrollingDirection = Enum.ScrollingDirection.Y
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(RewardsState.G.CellSize.X, RewardsState.G.CellSize.Y)
	grid.CellPadding = UDim2.fromOffset(RewardsState.G.CellGap, RewardsState.G.CellGap)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.FillDirectionMaxCells = 2
	grid.Parent = scroll
	local padding = Instance.new("UIPadding") -- room for the card strokes
	padding.PaddingTop = UDim.new(0, RewardsState.STYLE.StrokeThickness)
	padding.PaddingBottom = UDim.new(0, RewardsState.STYLE.StrokeThickness)
	padding.PaddingLeft = UDim.new(0, RewardsState.STYLE.StrokeThickness)
	padding.Parent = scroll
	scroll.Parent = content

	local textX = RewardsState.G.Padding * 2 + RewardsState.G.IconWidth
	local textW = -(textX + RewardsState.G.ButtonSize.X + RewardsState.G.Padding * 2)
	for index, gift in ipairs(Config.PlaytimeGifts) do
		local card = PetUi.Card(scroll, RewardsState.RU.CardColors)
		card.Name = "Gift" .. index
		card.LayoutOrder = index

		local icon = PetUi.Label(
			card,
			"",
			UDim2.new(0, RewardsState.G.IconWidth, 1, 0),
			UDim2.fromOffset(RewardsState.G.Padding, 0)
		)
		RewardsState.setMaxText(icon, RewardsState.G.IconTextSize)
		PetUi.Label(
			card,
			UiKit.Fill(RewardsState.G.NameFormat, { minutes = tostring(gift.Minutes) }),
			UDim2.new(1, textW, RewardsState.G.NameFraction, -RewardsState.G.Padding),
			UDim2.new(0, textX, 0, RewardsState.G.Padding),
			Enum.TextXAlignment.Left
		)
		local sub = PetUi.Label(
			card,
			"",
			UDim2.new(1, textW, 1 - RewardsState.G.NameFraction, -RewardsState.G.Padding),
			UDim2.new(0, textX, RewardsState.G.NameFraction, 0),
			Enum.TextXAlignment.Left
		)
		sub.TextColor3 = RewardsState.G.SubColor
		RewardsState.setMaxText(sub, RewardsState.G.SubTextSize)

		local cell: GiftCell
		local button, label = PetUi.Button(
			card,
			"",
			RewardsState.G.WaitColors,
			UDim2.fromOffset(RewardsState.G.ButtonSize.X, RewardsState.G.ButtonSize.Y),
			function()
				onGiftClick(cell)
			end
		)
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -RewardsState.G.Padding, 0.5, 0)
		cell = {
			index = index,
			card = card,
			stroke = RewardsState.strokeOf(card),
			icon = icon,
			sub = sub,
			button = button,
			label = label,
			last = 0,
		}
		table.insert(RewardsState.giftCells, cell)
	end
end

return Gifts
