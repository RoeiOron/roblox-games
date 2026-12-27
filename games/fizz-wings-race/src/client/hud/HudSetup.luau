--!strict
-- Finds the parts of the screen in Studio and connects the buttons.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config: any = require(ReplicatedStorage.Shared.settings)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local ShakeController = require(script.Parent.Parent.shaking.ShakeController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local TrainingController = require(script.Parent.Parent.shaking.TrainingController)
local TrainingConfig = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HudState = require(script.Parent.HudState)

local HudSetup = {}

-- Binding
function HudSetup.bindInstances()
	local hud = HudState.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD") :: ScreenGui
	HudState.gui = hud
	HudState.root = HudState.child(hud, "Root") :: Frame
	HudState.uiScale = HudState.child(hud, "UIScale") :: UIScale

	-- NextGoal = a copy of HintLine (same font / stroke) right under it
	HudState.hintLine = HudState.child(HudState.root, "HintLine") :: TextLabel
	local existingGoal = HudState.root:FindFirstChild("NextGoal")
	if existingGoal and existingGoal:IsA("TextLabel") then
		HudState.nextGoal = existingGoal
	else
		HudState.nextGoal = HudState.hintLine:Clone()
		HudState.nextGoal.Name = "NextGoal"
		HudState.nextGoal.Text = ""
		HudState.nextGoal.TextColor3 = HudState.HUD.NextGoal.Color
		HudState.nextGoal.Position = HudState.hintLine.Position
			+ UDim2.new(
				0,
				0,
				HudState.hintLine.Size.Y.Scale,
				HudState.hintLine.Size.Y.Offset + HudState.HUD.NextGoal.Gap
			)
		HudState.nextGoal.Parent = HudState.root
	end

	for _, name in ipairs(HudState.SIDE_BLOCKS) do
		HudState.blocks[name] = HudState.child(HudState.root, name) :: GuiObject
	end
	for _, name in ipairs(HudState.FLOATING) do
		HudState.blocks[name] = HudState.child(HudState.root, name) :: GuiObject
	end
	for _, name in ipairs(Config.LaunchUi.ClipHides) do
		HudState.clipSet[name] = true
	end

	local grid = HudState.child(HudState.root, "Left", "Grid")
	for name in pairs(HudState.GRID_PANELS) do
		HudState.gridButtons[name] = HudState.child(grid, name) :: GuiObject
	end
	HudState.gridButtons.Shake = HudState.child(grid, "Shake") :: GuiObject
	HudState.rebirthPct = HudState.child(grid, "Rebirth", "Pct") :: TextLabel

	local counters = HudState.child(HudState.root, "Left", "Counters")
	for _, name in ipairs({ "WinsCount", "RebirthCount", "RankLine" }) do
		HudState.labels[name] = HudState.child(counters, name) :: TextLabel
	end
	-- timed boost lines: copies of RankLine (same font / stroke), listed after it
	for i, line in ipairs(HudState.HUD.BoostLines) do
		local name = "Boost_" .. line.Key
		local existing = counters:FindFirstChild(name)
		local label: TextLabel
		if existing and existing:IsA("TextLabel") then
			label = existing
		else
			label = HudState.labels.RankLine:Clone()
			label.Name = name
			label.Text = ""
			label.TextColor3 = HudState.HUD.BoostLineColor
			label.Size = UDim2.new(1, 0, 0, HudState.HUD.BoostLineHeight)
			label.LayoutOrder = HudState.labels.RankLine.LayoutOrder + i
			label.Visible = false
			label.Parent = counters
		end
		HudState.boostLabels[line.Key] = label
	end

	local bottom = HudState.child(HudState.root, "Bottom")
	for _, name in ipairs({ "FizzLabel", "PowerLabel", "MultLabel" }) do
		HudState.labels[name] = HudState.child(bottom, name) :: TextLabel
	end
	local levelBar = HudState.child(bottom, "LevelBar")
	HudState.labels.LevelText = HudState.child(levelBar, "LevelText") :: TextLabel
	HudState.labels.XpText = HudState.child(levelBar, "XpText") :: TextLabel
	HudState.levelFill = HudState.child(levelBar, "Fill") :: Frame
	HudState.levelBarFrame = levelBar :: Frame
	HudState.levelFillBase = HudState.levelFill.Size
	local packRow = HudState.child(bottom, "Frame")
	for _, pack in ipairs(HudState.PACKS) do
		HudState.packButtons[pack.button] = HudState.child(packRow, pack.button) :: GuiObject
		HudState.packAmounts[pack.button] = HudState.child(packRow, pack.button, "Amount") :: TextLabel
		HudState.packPrices[pack.button] = HudState.child(packRow, pack.button, "Price") :: TextLabel
	end

	local right = HudState.child(HudState.root, "Right")
	HudState.offerButton = HudState.child(right, "Offer") :: TextButton
	HudState.offerTitle = HudState.child(HudState.offerButton, "Title") :: TextLabel
	HudState.offerTimer = HudState.child(HudState.offerButton, "Timer") :: TextLabel
	HudState.quickBoost = HudState.child(right, "QuickBoost") :: TextButton
	HudState.quickPrice = HudState.child(HudState.quickBoost, "PriceLine") :: TextLabel
	HudState.quickName = HudState.child(HudState.quickBoost, "NameLine") :: TextLabel
	HudState.passAd = HudState.child(right, "PassAd") :: TextButton
	HudState.passAdLabel = HudState.child(HudState.passAd, "Label") :: TextLabel
	HudState.autoButton = HudState.child(right, "Auto") :: TextButton
	HudState.autoLabel = HudState.child(HudState.autoButton, "Label") :: TextLabel
	-- SHAKE button: the only on-screen way to shake (clicking the world does not). A copy of AUTO listed
	-- right above it; ShakeController.BindButton: press = 1 shake, hold = repeat.
	local existingShake = right:FindFirstChild("ShakeNow")
	if existingShake and existingShake:IsA("TextButton") then
		HudState.shakeButton = existingShake
	else
		HudState.shakeButton = HudState.autoButton:Clone()
		HudState.shakeButton.Name = "ShakeNow"
		HudState.shakeButton.Parent = right
	end
	HudState.shakeButton.LayoutOrder = HudState.autoButton.LayoutOrder
	HudState.autoButton.LayoutOrder += 1
	HudState.shakeButton.Size =
		UDim2.new(HudState.shakeButton.Size.X.Scale, HudState.shakeButton.Size.X.Offset, 0, Config.ShakeFx.ButtonHeight)
	HudState.shakeLabel = HudState.child(HudState.shakeButton, "Label") :: TextLabel
	HudState.shakeLabel.Text = Config.ShakeFx.ButtonText
	UiKit.SetGradient(HudState.shakeButton, Config.ShakeFx.ButtonColors)
	UiKit.Press(HudState.shakeButton, nil)
	ShakeController.BindButton(HudState.shakeButton)
	-- Auto Rebirth toggle (gamepass): a copy of AUTO, listed right under it
	local existingAutoRebirth = right:FindFirstChild("AutoRebirth")
	if existingAutoRebirth and existingAutoRebirth:IsA("TextButton") then
		HudState.autoRebirthButton = existingAutoRebirth
	else
		HudState.autoRebirthButton = HudState.autoButton:Clone()
		HudState.autoRebirthButton.Name = "AutoRebirth"
		HudState.autoRebirthButton.LayoutOrder = HudState.autoButton.LayoutOrder + 1 -- (after the SHAKE button took AUTO's old slot)
		HudState.autoRebirthButton.Parent = right
	end
	HudState.autoRebirthLabel = HudState.child(HudState.autoRebirthButton, "Label") :: TextLabel

	HudState.banner = HudState.child(HudState.root, "Banner") :: TextLabel
	HudState.card = HudState.child(HudState.root, "StageCard") :: Frame
	HudState.cardBig = HudState.child(HudState.card, "Big") :: TextLabel
	HudState.cardSub = HudState.child(HudState.card, "Sub") :: TextLabel
	HudState.cardRec = HudState.child(HudState.card, "Rec") :: TextLabel
	HudState.cardRest = HudState.card.Position
end

function HudSetup.wireInput()
	for name, panel in pairs(HudState.GRID_PANELS) do
		UiKit.Press(HudState.gridButtons[name] :: GuiButton, function()
			FrameManager.Toggle(panel)
		end)
	end
	-- SHAKE = bicep-curl your shake right where you stand, x1 like the green training pad (no more
	-- teleport to the Shake Zone)
	UiKit.Press(HudState.gridButtons.Shake :: GuiButton, function()
		FrameManager.CloseAll()
		TrainingController.ToggleManual()
	end)
	local shakeCaption = HudState.gridButtons.Shake:FindFirstChild("Caption")
	TrainingController.ManualChanged:Connect(function(on: boolean)
		if shakeCaption and shakeCaption:IsA("TextLabel") then
			shakeCaption.Text = if on then TrainingConfig.Manual.OnCaption else TrainingConfig.Manual.OffCaption
		end
	end)
	UiKit.Press(HudState.child(HudState.root, "SettingsButton") :: GuiButton, function()
		FrameManager.Toggle("Settings")
	end)

	for _, pack in ipairs(HudState.PACKS) do
		UiKit.Press(HudState.packButtons[pack.button] :: GuiButton, function()
			HudState.promptProduct(pack.product)
		end)
	end

	UiKit.Press(HudState.offerButton, function()
		HudState.promptProduct("UltraPack")
	end)
	UiKit.Press(HudState.quickBoost, function()
		HudState.promptProduct("DoubleFizz")
	end)
	UiKit.Press(HudState.passAd, function()
		HudState.promptPass("TwoXWins")
	end)
	UiKit.Press(HudState.autoButton, function()
		HudState.remotes.ToggleAuto:FireServer(StateController.GetValue("autoShake") ~= true)
	end)
	UiKit.Press(HudState.autoRebirthButton, function()
		if not Store.Owns("AutoRebirth") then
			HudState.promptPass("AutoRebirth") -- Id 0 -> COMING SOON
			return
		end
		HudState.remotes.ToggleAutoRebirth:FireServer(StateController.GetValue("autoRebirth") ~= true)
	end)
end

function HudSetup.setStaticTexts()
	HudState.quickName.Text = HudState.HUD.QuickBoostName
	local product = Config.Products.DoubleFizz
	if product and product.Price > 0 then -- Price 0 = not set yet: keep the text authored in Studio
		HudState.quickPrice.Text =
			UiKit.Fill(HudState.HUD.QuickBoostPrice, { price = Store.PriceText(false, "DoubleFizz") })
	end
	HudState.passAdLabel.Text = HudState.HUD.WinsPassName
	HudState.offerButton.Visible = false
end

function HudSetup.registerPanels()
	for name, windowName in pairs(HudState.WINDOWS) do
		FrameManager.Register(
			name,
			HudState.child(HudState.root, windowName) :: GuiObject,
			{ placeholder = not HudState.FILLED_PANELS[name] }
		)
	end
end

return HudSetup
