--!strict
-- The column of buttons on the right.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Store = require(script.Parent.Parent.Parent.state.Store)
local StateController = require(script.Parent.Parent.Parent.state.StateController)
local TweenService = game:GetService("TweenService")

local SkinBasics = require(script.Parent.SkinBasics)
local OfferButton = require(script.Parent.OfferButton)
local CornerButtons = require(script.Parent.CornerButtons)

local RightColumn = {}

function RightColumn.skinRight(right: Frame)
	local R = SkinBasics.S.Right
	-- very small offer column on phones / tablets (HudController.blockRect / rightContentHeight read this
	-- scale)
	local UIS = game:GetService("UserInputService")
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		local ms = right:FindFirstChild("MobileScale") or Instance.new("UIScale")
		ms.Name = "MobileScale"
		(ms :: UIScale).Scale = R.TouchScale or 0.5
		ms.Parent = right
	end
	right.Size = UDim2.fromOffset(R.Width, R.Card * 3 + R.Tile + R.Gap * 4) -- 3 offer cards (2X FIZZ, 2x Wins, AUTO REBIRTH / AUTO SHAKE) + one row of tiles
	local list = right:FindFirstChildOfClass("UIListLayout")
	if list then
		list.Padding = UDim.new(0, R.Gap)
		list.SortOrder = Enum.SortOrder.LayoutOrder
	end

	local quick = right:WaitForChild("QuickBoost") :: TextButton
	local quickPrice = quick:WaitForChild("PriceLine") :: TextLabel
	local quickName = quick:WaitForChild("NameLine") :: TextLabel
	local _, qPrice, qName = OfferButton.offerCard(right, quick, R.Quick, function()
		Store.SetEntry("HudOffer2xFizz")
		Store.Report("OfferTapped", "QuickBoost2xFizz")
		Store.PromptProduct("DoubleFizz") -- doubles your current Fizz
	end)
	local function syncQuick()
		OfferButton.renderPrice(qPrice, quickPrice.Text)
		qName.Text = quickName.Text
	end
	quickPrice:GetPropertyChangedSignal("Text"):Connect(syncQuick)
	quickName:GetPropertyChangedSignal("Text"):Connect(syncQuick)
	syncQuick()
	if R.NameRainbow then
		CornerButtons.rainbow(qName)
	end

	local pass = right:WaitForChild("PassAd") :: TextButton
	local passLabel = pass:WaitForChild("Label") :: TextLabel
	local _, pPrice, pName = OfferButton.offerCard(right, pass, R.Pass, function()
		Store.SetEntry("HudOffer2xWins")
		Store.Report("OfferTapped", "PassAd2xWins")
		Store.PromptPass(R.Pass.Pass)
	end)
	local function syncPass()
		pName.Text = passLabel.Text
		local price = Config.Passes[R.Pass.Pass].Price
		OfferButton.renderPrice(pPrice, if price and price > 0 then Store.PriceText(true, R.Pass.Pass) else "")
	end
	passLabel:GetPropertyChangedSignal("Text"):Connect(syncPass)
	syncPass()
	Store.FetchPrices(syncPass)

	-- AUTO REBIRTH and AUTO SHAKE are ONE offer card that swaps every R.AutoOffer.Interval seconds.
	local AO = R.AutoOffer
	local remotes = ReplicatedStorage:WaitForChild("Remotes")
	local autoOriginal = right:WaitForChild("Auto") :: TextButton
	local autoRebirthOriginal = right:WaitForChild("AutoRebirth") :: TextButton
	local slideIndex = 1
	local slides = { AO.Rebirth, AO.Shake }
	local autoCard: TextButton
	local aPrice: TextLabel
	local aName: TextLabel
	local function slideText(): string
		if slideIndex == 1 then
			if not Store.Owns("AutoRebirth") then
				return "ONLY " .. Store.PriceText(true, "AutoRebirth")
			end
			return if StateController.GetValue("autoRebirth") == true then AO.OnText else AO.OffText
		end
		return if StateController.GetValue("autoShake") == true then AO.OnText else AO.OffText
	end
	local function showSlide()
		local def = slides[slideIndex]
		autoCard:SetAttribute("C1", def.Colors[1])
		autoCard:SetAttribute("C2", def.Colors[2])
		OfferButton.putArt(autoCard, def.Art)
		aName.Text = def.Caption
		OfferButton.renderPrice(aPrice, slideText())
	end
	autoCard, aPrice, aName = OfferButton.offerCard(right, autoOriginal, slides[1], function()
		if slideIndex == 1 then
			if not Store.Owns("AutoRebirth") then
				Store.SetEntry("HudAutoOffer")
				Store.Report("OfferTapped", "AutoRebirth")
				Store.PromptPass("AutoRebirth") -- Id 0 -> COMING SOON
				return
			end
			remotes.ToggleAutoRebirth:FireServer(StateController.GetValue("autoRebirth") ~= true)
		else
			remotes.ToggleAuto:FireServer(StateController.GetValue("autoShake") ~= true)
		end
	end)
	autoCard.Name = "SkinAutoOffer"
	autoCard.LayoutOrder = 30
	autoCard.Visible = true
	autoOriginal:GetPropertyChangedSignal("Visible"):Connect(function()
		autoCard.Visible = true -- the card follows nothing: it is always there
	end)
	autoRebirthOriginal.Visible = false
	autoRebirthOriginal:GetPropertyChangedSignal("Visible"):Connect(function()
		if autoRebirthOriginal.Visible then
			autoRebirthOriginal.Visible = false
		end
	end)
	if R.NameRainbow then
		CornerButtons.rainbow(aName)
	end
	showSlide()
	StateController.Changed:Connect(showSlide)
	Store.FetchPrices(showSlide)
	task.spawn(function()
		while autoCard.Parent do
			task.wait(AO.Interval)
			slideIndex = slideIndex % #slides + 1
			showSlide()
			local pop = autoCard:FindFirstChild("SwapPop") or Instance.new("UIScale")
			pop.Name = "SwapPop"
			pop.Parent = autoCard
			pop.Scale = 0.88
			TweenService
				:Create(pop, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
				:Play()
		end
	end)

	-- the small buttons: SHAKE / AUTO / AUTO REBIRTH / EVENT become square tiles; anything else keeps the same frame at full column width
	local holder = CornerButtons.tileHolder(right)
	local function small(button: Instance)
		if
			not button:IsA("GuiButton")
			or button.Name:sub(1, 4) == "Skin"
			or button == quick
			or button == pass
			or button == autoOriginal
			or button == autoRebirthOriginal
		then
			return
		end
		local b = button :: GuiButton
		if b.Name == "ShakeNow" then -- no SHAKE button on the right side: shaking = the free AUTO shake / the training pads
			b.Visible = false
			b:GetPropertyChangedSignal("Visible"):Connect(function()
				if b.Visible then
					b.Visible = false
				end
			end)
			return
		end
		local look = R.Tiles[b.Name]
		if look and b.Name == "EventButton" then -- the EVENT tile sits alone in the top-right corner of the screen, away from the offers
			CornerButtons.skinTile(b, look, CornerButtons.topRightHolder(right))
			return
		end
		if look then
			CornerButtons.skinTile(b, look, holder)
			return
		end
		if b.Name == "Offer" then
			b.Size = UDim2.fromOffset(R.Width, R.Card + 30)
		else
			b.Size = UDim2.fromOffset(R.Width, math.max(b.Size.Y.Offset, R.Small))
		end
		local stroke = b:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Color = SkinBasics.S.FrameColor
			stroke.Thickness = SkinBasics.S.FrameThickness - 1
			stroke.LineJoinMode = Enum.LineJoinMode.Round
		end
		local corner = b:FindFirstChildOfClass("UICorner")
		if corner then
			corner.CornerRadius = UDim.new(0, SkinBasics.S.Corner - 2)
		end
	end
	for _, c in ipairs(right:GetChildren()) do
		small(c)
	end
	right.ChildAdded:Connect(function(c)
		task.defer(small, c)
	end)
end

return RightColumn
