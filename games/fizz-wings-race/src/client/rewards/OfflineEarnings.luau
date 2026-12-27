--!strict
-- What you earned while you were away, and the offer to get more.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local HudController = require(script.Parent.Parent.hud.HudController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local RewardsState = require(script.Parent.RewardsState)

local OfflineEarnings = {}

-- Offline popup and HUD line
function OfflineEarnings.refreshOfferPrice()
	if RewardsState.offlineOfferBadge then
		ShopSkin.setPrice(
			RewardsState.offlineOfferBadge,
			RewardsState.offlineOfferPrice,
			Store.PriceText(false, RewardsState.OFF.Offer.Product)
		)
	end
end

local function offlineStuds(button: GuiObject, width: number)
	local old = button:FindFirstChild("Studs")
	if old then
		old:Destroy()
	end
	local look = RewardsState.OFF.ButtonStuds
	if look then
		ShopSkin.studs(button :: any, RewardsState.SKIN, width, RewardsState.OFF.ButtonHeight, look)
	end
end

function OfflineEarnings.buildOffline(root: Frame)
	local content = (root:WaitForChild("Window_Offline") :: Frame):WaitForChild("Content") :: Frame
	local title = ShopSkin.text(content, RewardsState.SKIN, RewardsState.OFF.Title, nil, 30)
	title.Name = "Title"
	title.Size = UDim2.new(1, 0, 0, RewardsState.OFF.TitleHeight)

	if RewardsState.OFF.Plate then -- the old light plate with the Fizz bottle
		local pill = ShopSkin.pill(content, RewardsState.SKIN, RewardsState.OFF.PillColors, RewardsState.OFF.PillStroke)
		pill.Name = "AmountPill"
		pill.AnchorPoint = Vector2.new(0.5, 0)
		pill.Position = UDim2.new(0.5, 0, 0, RewardsState.OFF.TitleHeight + RewardsState.OFF.Gap)
		pill.Size = UDim2.new(RewardsState.OFF.PillWidth, 0, 0, RewardsState.OFF.PillHeight)
		local iconSize = RewardsState.OFF.PillHeight - 12
		local icon = ShopSkin.art(pill, RewardsState.SKIN, RewardsState.OFF.Art, "🥤", 36)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, 10, 0.5, 0)
		icon.Size = UDim2.fromOffset(iconSize, iconSize)
		RewardsState.offlineAmount = ShopSkin.text(pill, RewardsState.SKIN, "", nil, 36)
		RewardsState.offlineAmount.Name = "Amount"
		RewardsState.offlineAmount.Position = UDim2.new(0, iconSize + 16, 0, 4)
		RewardsState.offlineAmount.Size = UDim2.new(1, -(iconSize + 24), 1, -8)
	else -- just the amount, big white text on the window body
		RewardsState.offlineAmount = ShopSkin.text(content, RewardsState.SKIN, "", nil, RewardsState.OFF.AmountMax)
		RewardsState.offlineAmount.Name = "Amount"
		RewardsState.offlineAmount.AnchorPoint = Vector2.new(0.5, 0)
		RewardsState.offlineAmount.Position = UDim2.new(0.5, 0, 0, RewardsState.OFF.TitleHeight + RewardsState.OFF.Gap)
		RewardsState.offlineAmount.Size = UDim2.new(1, 0, 0, RewardsState.OFF.AmountHeight)
	end

	local buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.AnchorPoint = Vector2.new(0, 1)
	buttons.Position = UDim2.fromScale(0, 1)
	buttons.Size = UDim2.new(1, 0, 0, RewardsState.OFF.ButtonHeight)
	buttons.Parent = content
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.Padding = UDim.new(0, 10)
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Parent = buttons

	local claim = ShopSkin.bigButton(
		buttons,
		RewardsState.SKIN,
		RewardsState.OFF.Claim,
		RewardsState.SKIN.BuyColors,
		UDim2.new(0.5, -5, 1, 0),
		function()
			FrameManager.Close("Offline")
		end
	)
	claim.Name = "Claim"
	claim.LayoutOrder = 1
	RewardsState.offlineClaim = claim
	if RewardsState.OFF.ButtonStuds then
		offlineStuds(claim, RewardsState.OFF.ButtonStuds.Width)
	end

	local times = tonumber((Config.Products[RewardsState.OFF.Offer.Product] or {}).Times) or 10
	local offer, offerLabel = ShopSkin.bigButton(
		buttons,
		RewardsState.SKIN,
		UiKit.Fill(RewardsState.OFF.Offer.Text, { times = tostring(times) }),
		RewardsState.SKIN.BuyColors,
		UDim2.new(0.5, -5, 1, 0),
		function()
			Store.PromptProduct(RewardsState.OFF.Offer.Product)
		end
	)
	offer.Name = "Offer"
	offer.LayoutOrder = 2
	if RewardsState.OFF.ButtonStuds then
		offlineStuds(offer, RewardsState.OFF.ButtonStuds.Width)
	end
	local gradient = offer:FindFirstChildOfClass("UIGradient")
	if gradient then
		local keys: { ColorSequenceKeypoint } = {}
		for i, color in ipairs(RewardsState.OFF.Offer.Rainbow) do
			table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#RewardsState.OFF.Offer.Rainbow - 1), color))
		end
		gradient.Color = ColorSequence.new(keys)
	end
	offerLabel.Position = UDim2.fromOffset(6, 3)
	offerLabel.Size = UDim2.new(1, -12, 0.56, 0)
	RewardsState.offlineOfferSub = ShopSkin.text(offer, RewardsState.SKIN, "", RewardsState.OFF.Offer.SubColor, 20)
	RewardsState.offlineOfferSub.Name = "Sub"
	RewardsState.offlineOfferSub.Position = UDim2.new(0, 6, 0.54, 0)
	RewardsState.offlineOfferSub.Size = UDim2.new(1, -12, 0.4, 0)
	RewardsState.offlineOffer = offer
	local badge, price = ShopSkin.priceBadge(
		offer,
		RewardsState.SKIN,
		RewardsState.OFF.Offer.Badge.Width,
		RewardsState.OFF.Offer.Badge.Height
	)
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(1, 4, 0, 0)
	badge.Rotation = 6
	RewardsState.offlineOfferBadge = badge
	RewardsState.offlineOfferPrice = price
	OfflineEarnings.refreshOfferPrice()
end

-- Fills the popup from the session `offlineWelcome` ({amount, seconds, id, boosted}). Before the purchase the offer shows what the 10x would really add
-- (clamped to the Fizz bar, like the server does); after it (`boosted`) the amount is the new total and the offer is gone.
local function applyOffline(data: { [string]: any })
	local base = tonumber(data.amount) or 0
	local boosted = data.boosted == true
	if not boosted then
		local times = tonumber((Config.Products[RewardsState.OFF.Offer.Product] or {}).Times) or 10
		local state = StateController.Get()
		local fizz = tonumber(state.fizz) or 0
		local extra = Formulas.ClampFizz(fizz, base * (times - 1), tonumber(state.rebirths) or 0) - fizz
		RewardsState.offlineOfferSub.Text =
			UiKit.Fill(RewardsState.OFF.Offer.Sub, { fizz = Format.Number(base + math.max(0, extra)) })
	end
	RewardsState.offlineAmount.Text = UiKit.Fill(RewardsState.OFF.Amount, { fizz = Format.Number(base) })
	RewardsState.offlineOffer.Visible = not boosted
	RewardsState.offlineClaim.Size = if boosted then UDim2.new(1, 0, 1, 0) else UDim2.new(0.5, -5, 1, 0)
	if RewardsState.OFF.ButtonStuds then
		offlineStuds(
			RewardsState.offlineClaim,
			if boosted then RewardsState.OFF.ButtonStuds.FullWidth else RewardsState.OFF.ButtonStuds.Width
		)
	end
end

function OfflineEarnings.checkOffline()
	local data = StateController.GetValue("offlineWelcome")
	if type(data) ~= "table" then
		return
	end
	local id = tonumber(data.id)
	if not id then
		return
	end
	if id == RewardsState.shownOfflineId then
		if data.boosted == true then
			applyOffline(data) -- the 10X was bought while the popup is open
		end
		return
	end
	RewardsState.shownOfflineId = id
	applyOffline(data)
	task.delay(RewardsState.O.OpenDelaySeconds, function()
		FrameManager.Open("Offline")
	end)
end

-- "YOU EARN X FIZZ/DAY OFFLINE": a copy of RankLine (same font / stroke), listed after the boost lines
function OfflineEarnings.buildOfflineLine(root: Frame)
	local counters = root:WaitForChild("Left"):WaitForChild("Counters")
	local existing = counters:FindFirstChild("OfflineLine")
	if existing and existing:IsA("TextLabel") then
		RewardsState.offlineLine = existing
		return
	end
	local rankLine = counters:WaitForChild("RankLine") :: TextLabel
	RewardsState.offlineLine = rankLine:Clone()
	RewardsState.offlineLine.Name = "OfflineLine"
	RewardsState.offlineLine.Text = ""
	RewardsState.offlineLine.TextColor3 = Config.Offline.HudColor
	RewardsState.offlineLine.Size = UDim2.new(1, 0, 0, Config.Offline.HudLineHeight)
	RewardsState.offlineLine.TextWrapped = true
	RewardsState.offlineLine.LayoutOrder = rankLine.LayoutOrder + #Config.Hud.BoostLines + 1
	RewardsState.offlineLine.Parent = counters
	-- Moved out of the counter stack when ShopUiConfig.Ui.OfflineHud is set (Size = px at HUD scale 1,
	-- Margin = px from the right / bottom screen edge).
	local look = (require(ReplicatedStorage.Shared.settings.features.ShopUiConfig) :: any).Ui.OfflineHud
	if look then
		RewardsState.offlineLine.AnchorPoint = Vector2.new(1, 1)
		RewardsState.offlineLine.Position = UDim2.new(1, -look.Margin.X, 1, -look.Margin.Y)
		RewardsState.offlineLine.Size = UDim2.fromOffset(look.Size.X, look.Size.Y)
		RewardsState.offlineLine.TextXAlignment = Enum.TextXAlignment.Right
		RewardsState.offlineLine.TextWrapped = false
		RewardsState.offlineLine.TextColor3 = look.Color
		RewardsState.offlineLine.TextScaled = true
		local cap = RewardsState.offlineLine:FindFirstChildOfClass("UITextSizeConstraint")
		if cap then
			cap.MaxTextSize = look.TextSize
		end
		RewardsState.offlineLine.Parent = root
	end
end

function OfflineEarnings.refreshOfflineLine()
	if not StateController.IsLoaded() then
		return
	end
	local perDay = Formulas.OfflineFizzPerDay(HudController.Context())
	local text = UiKit.Fill(Config.Offline.HudLine, { fizz = Format.Number(perDay) })
	if RewardsState.offlineLine.Text ~= text then
		RewardsState.offlineLine.Text = text
	end
end

return OfflineEarnings
