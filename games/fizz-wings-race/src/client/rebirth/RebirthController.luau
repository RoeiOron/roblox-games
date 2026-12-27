--!strict
-- Window_Rebirth: progress bar (Fizz / requirement), "x1.5 -> x2" multiplier line, "Resets / Keeps"
-- lines and the REBIRTH button (grey until 100%). Sends Rebirth; the server decides and answers with
-- state and a toast. The HUD button's % and "!" badge come from HudController.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)
local Store = require(script.Parent.Parent.state.Store)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)

local RebirthController = { Priority = 57 }

local R = Config.RebirthUi
local SKIN = ShopUiConfig.Ui
local RB = SKIN.Rebirth
local SK = RB.Skip -- SKIP REBIRTH button (product Config.Products.RebirthSkip)
local STYLE = Config.UiStyle
local localPlayer = Players.LocalPlayer

local remotes: { [string]: RemoteEvent } = {}

local requirement: TextLabel
local barFill: Frame
local barLabel: TextLabel
local multPanel: ShopSkin.Panel
local rebirthButton: GuiButton
local rebirthLabel: TextLabel
local skipBadge: Frame
local skipPrice: TextLabel

local ready = false
local blockedLevel: number? = nil -- set when the bar is full but the level is too low
local lastClick = 0

local function refreshSkipPrice()
	if skipBadge then
		ShopSkin.setPrice(skipBadge, skipPrice, Store.PriceText(false, SK.Product))
	end
end

local function refresh()
	refreshSkipPrice()
	local state = StateController.Get()
	local fizz = tonumber(state.fizz) or 0
	local rebirths = tonumber(state.rebirths) or 0
	local level = tonumber(state.level) or 1
	local needLevel = Formulas.RebirthLevel(rebirths)
	local need = Formulas.RebirthCost(rebirths)
	local progress = Formulas.RebirthProgress(fizz, rebirths)
	ready = Formulas.CanRebirth(fizz, rebirths, level)
	blockedLevel = if not ready and fizz >= need then needLevel else nil

	requirement.Text = UiKit.Fill(
		if needLevel > 1 then R.RequirementLevel else R.Requirement,
		{ need = Format.Number(need), level = tostring(needLevel) }
	)
	barLabel.Text = UiKit.Fill(R.Progress, {
		fizz = Format.Number(fizz),
		need = Format.Number(need),
		pct = Format.Percent(progress),
	})
	UiKit.Tween(barFill, R.TweenSeconds, { Size = UDim2.fromScale(progress, 1) })
	UiKit.SetGradient(barFill, if ready then RB.BarReady else RB.BarFill)
	multPanel.from.Text = Format.Mult(Formulas.RebirthMult(rebirths))
	multPanel.to.Text = Format.Mult(Formulas.RebirthMult(rebirths + 1))
	if ready then
		rebirthLabel.Text = R.Button
		UiKit.SetGradient(rebirthButton, R.ReadyColors)
	else
		rebirthLabel.Text = if blockedLevel
			then UiKit.Fill(R.ButtonLevel, { level = tostring(blockedLevel) })
			else R.Button
		UiKit.SetGradient(rebirthButton, R.LockedColors)
	end
end

local function onRebirth()
	local now = os.clock()
	if now - lastClick < R.ClickCooldown then
		return
	end
	lastClick = now
	if not ready then
		if blockedLevel then
			PopupController.Toast(
				UiKit.Fill(Config.Toasts.RebirthNeedsLevel, { level = tostring(blockedLevel) }),
				"Error"
			)
		else
			PopupController.Toast(Config.Toasts.RebirthNotReady, "Error")
		end
		return
	end
	remotes.Rebirth:FireServer()
end

local function rounded(instance: Instance)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
	corner.Parent = instance
end

local function build(root: Frame)
	local window = root:WaitForChild("Window_Rebirth") :: Frame
	local content = window:WaitForChild("Content") :: Frame

	window.Size = UDim2.fromOffset(RB.Window.Width, RB.Window.Height) -- taller than the stored 460 x 330: room for the reward panels
	local limit = window:FindFirstChildOfClass("UISizeConstraint")
	if limit then
		limit.MaxSize = Vector2.new(RB.Window.Width, RB.Window.Height)
	end

	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, R.Gap)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = content

	requirement = ShopSkin.text(content, SKIN, "", nil, 22)
	requirement.Size = UDim2.new(1, 0, 0, R.LabelHeight)
	requirement.LayoutOrder = 1

	local bar = ShopSkin.bar(content, SKIN, RB.BarHeight, 2)
	barFill = bar.fill
	barLabel = bar.label

	local title = ShopSkin.text(content, SKIN, RB.Title, nil, 26)
	title.Size = UDim2.new(1, 0, 0, R.LabelHeight)
	title.LayoutOrder = 3

	local panels = Instance.new("Frame")
	panels.Name = "Panels"
	panels.BackgroundTransparency = 1
	panels.Size = UDim2.new(1, 0, 0, RB.PanelHeight)
	panels.LayoutOrder = 4
	panels.Parent = content
	local row = Instance.new("UIListLayout")
	row.FillDirection = Enum.FillDirection.Horizontal
	row.SortOrder = Enum.SortOrder.LayoutOrder
	row.Padding = UDim.new(0, 10)
	row.Parent = panels
	multPanel = ShopSkin.rewardPanel(panels, SKIN, RB.MultTitle, UDim2.new(1, 0, 1, 0), 1)

	local resets = ShopSkin.text(content, SKIN, RB.ResetsText, R.ResetsColor, 22)
	resets.Size = UDim2.new(1, 0, 0, R.LineHeight)
	resets.LayoutOrder = 5

	local buttons = Instance.new("Frame")
	buttons.Name = "Buttons"
	buttons.BackgroundTransparency = 1
	buttons.Size = UDim2.new(1, 0, 0, math.max(R.ButtonHeight, SK.Height) + 14)
	buttons.LayoutOrder = 7
	buttons.Parent = content
	local buttonsPad = Instance.new("UIPadding") -- room above the buttons for the price badge that sticks out of the SKIP corner
	buttonsPad.PaddingTop = UDim.new(0, 14)
	buttonsPad.Parent = buttons
	local buttonRow = Instance.new("UIListLayout")
	buttonRow.FillDirection = Enum.FillDirection.Horizontal
	buttonRow.SortOrder = Enum.SortOrder.LayoutOrder
	buttonRow.Padding = UDim.new(0, 10)
	buttonRow.Parent = buttons
	rebirthButton, rebirthLabel =
		ShopSkin.bigButton(buttons, SKIN, R.Button, R.LockedColors, UDim2.new(0.5, -5, 1, 0), onRebirth)
	rebirthButton.LayoutOrder = 1

	-- SKIP REBIRTH: purple button, price badge on its top-left corner, "KEEP YOUR FIZZ" under it (the product grants one rebirth, Fizz kept)
	local skip = ShopSkin.bigButton(buttons, SKIN, SK.Text, SK.Colors, UDim2.new(0.5, -5, 1, 0), function()
		Store.PromptProduct(SK.Product)
	end)
	skip.LayoutOrder = 2
	skip.Name = "Skip"
	skipBadge = Instance.new("Frame")
	skipBadge.Name = "Badge"
	skipBadge.AnchorPoint = Vector2.new(0, 0.5)
	skipBadge.Position = UDim2.fromOffset(-6, 2)
	skipBadge.Size = UDim2.fromOffset(SK.Badge.Width, SK.Badge.Height)
	skipBadge.BackgroundColor3 = Color3.new(1, 1, 1)
	skipBadge.BorderSizePixel = 0
	skipBadge.ZIndex = 3
	skipBadge.Rotation = -4
	skipBadge.Parent = skip
	rounded(skipBadge)
	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = SKIN.Ink
	badgeStroke.Thickness = 2
	badgeStroke.Parent = skipBadge
	local badgeGradient = Instance.new("UIGradient")
	badgeGradient.Rotation = 90
	badgeGradient.Color = ColorSequence.new(SKIN.BuyColors[1], SKIN.BuyColors[2])
	badgeGradient.Parent = skipBadge
	local coin = ShopSkin.coin(SKIN)
	coin.AnchorPoint = Vector2.new(0, 0.5)
	coin.Position = UDim2.new(0, 6, 0.5, 0)
	coin.Size = UDim2.fromScale(0.5, 0.8)
	coin.Visible = false
	coin.ZIndex = 4
	local coinRatio = Instance.new("UIAspectRatioConstraint")
	coinRatio.AspectRatio = 1
	coinRatio.DominantAxis = Enum.DominantAxis.Height
	coinRatio.Parent = coin
	coin.Parent = skipBadge
	skipPrice = ShopSkin.text(skipBadge, SKIN, "", nil, 20)
	skipPrice.ZIndex = 4
	refreshSkipPrice()

	local captionRow = Instance.new("Frame")
	captionRow.Name = "CaptionRow"
	captionRow.BackgroundTransparency = 1
	captionRow.Size = UDim2.new(1, 0, 0, SK.CaptionHeight)
	captionRow.LayoutOrder = 9
	captionRow.Parent = content
	local caption = ShopSkin.text(captionRow, SKIN, SK.Caption, SK.CaptionColor, 18)
	caption.AnchorPoint = Vector2.new(1, 0)
	caption.Position = UDim2.fromScale(1, 0)
	caption.Size = UDim2.new(0.5, -5, 1, 0)
end

function RebirthController:Init()
	remotes.Rebirth = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Rebirth") :: RemoteEvent
end

function RebirthController:Start()
	local hud = localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD")
	build(hud:WaitForChild("Root") :: Frame)
	FrameManager.SetPlaceholder("Rebirth", nil) -- the panel is filled now

	Store.FetchPrices(refreshSkipPrice) -- the real Robux price once Roblox answers

	FrameManager.Opened:Connect(function(name)
		if name == "Rebirth" then
			refresh()
		end
	end)
	-- the pressure lets out, then a rising coin arpeggio and a pop
	local lastRebirths: number? = nil
	local function onRebirthCount()
		local now = tonumber(StateController.GetValue("rebirths"))
		if now == nil then
			return
		end
		if lastRebirths ~= nil and now > lastRebirths then
			SoundController.Play("BottleDeflate", { volume = 0.9 })
			for i, pitch in ipairs({ 1, 1.26, 1.5, 2 }) do
				task.delay(0.35 + (i - 1) * 0.11, function()
					SoundController.Play("Ring", { pitch = pitch, volume = 1 })
				end)
			end
			task.delay(0.95, function()
				SoundController.Play("BottlePop", { volume = 0.9 })
				SoundController.Play("Wins", { pitch = 1.2 })
			end)
		end
		lastRebirths = now
	end
	StateController.Changed:Connect(function(changed)
		if changed.rebirths then
			onRebirthCount()
		end
		if (changed.fizz or changed.rebirths or changed.level) and FrameManager.IsOpen("Rebirth") then
			refresh()
		end
	end)
	if StateController.IsLoaded() then
		onRebirthCount()
	end
	refresh()
end

return RebirthController
