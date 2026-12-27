--!strict
-- Fuel bar, boost button and result card.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas = require(ReplicatedStorage.Shared.logic.Formulas)
local StateController = require(script.Parent.Parent.state.StateController)
local ShopSkin = require(script.Parent.Parent.shop.ShopSkin)
local ShopUiConfig = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local UiKit = require(script.Parent.Parent.ui.UiKit)
local F = Config.Flight
local UI = F.Ui

local FlightState = require(script.Parent.FlightState)
type Flight = FlightState.Flight

local FlightHud = {}

-- UI (built in code, HUD style: FredokaOne, Ink stroke, rounded corners, gradients)
local function stroke(parent: Instance, thickness: number?)
	local s = Instance.new("UIStroke")
	s.Color = Config.UiStyle.StrokeColor
	s.Thickness = thickness or Config.UiStyle.StrokeThickness
	s.Parent = parent
	return s
end

local function corner(parent: Instance, radius: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or Config.UiStyle.CornerRadius)
	c.Parent = parent
end

local function label(
	parent: Instance,
	name: string,
	text: string,
	size: UDim2,
	position: UDim2,
	textSize: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.Text = text
	l.TextColor3 = Config.UiStyle.TextColor
	l.Size = size
	l.Position = position
	if textSize then
		l.TextSize = textSize
	else
		l.TextScaled = true
	end
	stroke(l, 2)
	l.Parent = parent
	return l
end

local function button(parent: Instance, name: string, text: string, size: UDim2, colors: { Color3 }): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Size = size
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.Text = ""
	b.AutoButtonColor = false
	corner(b)
	local s = Instance.new("UIStroke")
	s.Color = Config.UiStyle.StrokeColor
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(colors[1], colors[2])
	g.Parent = b
	label(b, "Caption", text, UDim2.fromScale(0.9, 0.8), UDim2.fromScale(0.05, 0.1))
	b.Parent = parent
	return b
end

-- Button caption + price: the text on the left, the Robux hexagon + the number on the right. amount
-- nil = plain centred caption.
function FlightHud.setCaptionPrice(caption: TextLabel, amount: string?)
	local holder = caption.Parent :: GuiObject
	local tag = holder:FindFirstChild("PriceTag") :: Frame?
	if not amount then
		if tag then
			tag.Visible = false
		end
		caption.Size = UDim2.fromScale(0.9, 0.8)
		caption.Position = UDim2.fromScale(0.05, 0.1)
		caption.TextXAlignment = Enum.TextXAlignment.Center
		return
	end
	if not tag then
		tag = Instance.new("Frame")
		tag.Name = "PriceTag"
		tag.BackgroundTransparency = 1
		tag.Size = UDim2.fromScale(0.3, 0.8)
		tag.Position = UDim2.fromScale(0.67, 0.1)
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.Padding = UDim.new(0, 6)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = tag
		local coin = ShopSkin.coin(ShopUiConfig.Ui)
		coin.LayoutOrder = 1
		coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
		coin.Size = UDim2.fromScale(0.9, 0.9)
		coin.Parent = tag
		local amountLabel = label(tag, "Amount", amount, UDim2.new(0, 78, 0.9, 0), UDim2.new())
		amountLabel.LayoutOrder = 2
		amountLabel.TextXAlignment = Enum.TextXAlignment.Left
		tag.Parent = holder
	end
	(tag :: Frame).Visible = true
	((tag :: Frame):FindFirstChild("Amount") :: TextLabel).Text = amount
	caption.Size = UDim2.fromScale(0.62, 0.8)
	caption.Position = UDim2.fromScale(0.03, 0.1)
	caption.TextXAlignment = Enum.TextXAlignment.Right
end

function FlightHud.buildUi()
	FlightState.gui = Instance.new("ScreenGui")
	FlightState.gui.Name = "FlightUI"
	FlightState.gui.ResetOnSpawn = false
	FlightState.gui.DisplayOrder = UI.DisplayOrder
	FlightState.gui.Enabled = true
	FlightState.factor = Instance.new("UIScale")
	FlightState.factor.Parent = FlightState.gui

	FlightState.linesLayer = Instance.new("Frame")
	FlightState.linesLayer.Name = "SpeedLines"
	FlightState.linesLayer.BackgroundTransparency = 1
	FlightState.linesLayer.Size = UDim2.fromScale(1, 1)
	FlightState.linesLayer.ZIndex = 0
	FlightState.linesLayer.Parent = FlightState.gui
	for i = 1, F.SpeedLines.Count do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundTransparency = 1
		f.Parent = FlightState.linesLayer
		table.insert(FlightState.lines, { frame = f, angle = math.random() * math.pi * 2, r = math.random() })
	end

	FlightState.boostButton = button(
		FlightState.gui,
		"Boost",
		UI.BoostIcon .. " " .. UI.BoostText,
		UDim2.fromOffset(UI.BoostSize, UI.BoostSize),
		UI.BoostColors
	)
	FlightState.boostButton.AnchorPoint = Vector2.new(1, 1)
	FlightState.boostButton.Position = UDim2.new(1, -UI.BoostMargin.X, 1, -UI.BoostMargin.Y)

	FlightState.fuelBar = Instance.new("Frame")
	FlightState.fuelBar.Name = "Fuel"
	FlightState.fuelBar.AnchorPoint = Vector2.new(1, 1)
	FlightState.fuelBar.Size = UDim2.fromOffset(UI.FuelSize.X, UI.FuelSize.Y)
	FlightState.fuelBar.Position = UDim2.new(1, -(UI.BoostMargin.X + UI.BoostSize + UI.FuelGap), 1, -UI.BoostMargin.Y)
	FlightState.fuelBar.BackgroundColor3 = Color3.fromRGB(45, 40, 70)
	corner(FlightState.fuelBar, 10)
	stroke(FlightState.fuelBar, 3)
	FlightState.fuelFill = Instance.new("Frame")
	FlightState.fuelFill.Name = "Fill"
	FlightState.fuelFill.AnchorPoint = Vector2.new(0, 1)
	FlightState.fuelFill.Position = UDim2.fromScale(0, 1)
	FlightState.fuelFill.Size = UDim2.fromScale(1, 1)
	FlightState.fuelFill.BackgroundColor3 = UI.FuelColor
	corner(FlightState.fuelFill, 10)
	FlightState.fuelFill.Parent = FlightState.fuelBar
	label(FlightState.fuelBar, "Icon", UI.FuelIcon or "⛽", UDim2.fromOffset(34, 34), UDim2.new(0, 0, 0, -38)) -- : the fuel is Fizz
	do -- fizz-green gradient + your Fizz level under the bar
		local g = Instance.new("UIGradient")
		g.Rotation = 0
		g.Color = ColorSequence.new(Color3.fromRGB(150, 255, 170), Color3.new(1, 1, 1))
		g.Parent = FlightState.fuelFill
		local lv = label(FlightState.fuelBar, "Level", "", UDim2.fromOffset(70, 22), UDim2.new(0.5, -35, 1, 4))
		lv.TextScaled = true
		local function setLevel()
			local lvl = Formulas.LevelOf(
				tonumber(StateController.GetValue("fizz")) or 0,
				tonumber(StateController.GetValue("rebirths")) or 0
			)
			lv.Text = UiKit.Fill(UI.FuelLevel or "Lv {level}", { level = tostring(lvl) })
		end
		setLevel()
		task.spawn(function()
			while true do -- the bar lives as long as the client (FlightUI is never rebuilt)
				task.wait(1)
				setLevel()
			end
		end)
	end
	FlightState.fuelBar.Parent = FlightState.gui

	FlightState.retryButton = button(
		FlightState.gui,
		"Retry",
		UI.RetryText,
		UDim2.fromOffset(UI.RetrySize.X, UI.RetrySize.Y),
		{ Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }
	)
	FlightState.retryButton.AnchorPoint = Vector2.new(1, 1)
	-- above the fuel icon (it sits 38 px over the bar) with a clear gap: nothing in this corner may touch
	-- another thing
	FlightState.retryButton.Position =
		UDim2.new(1, -UI.BoostMargin.X, 1, -(UI.BoostMargin.Y + math.max(UI.BoostSize, UI.FuelSize.Y) + 38 + 34 + 16))

	-- touch flight stick (bottom left, mobile only)
	FlightState.stickBase = Instance.new("Frame")
	FlightState.stickBase.Name = "Stick"
	FlightState.stickBase.AnchorPoint = Vector2.new(0, 1)
	FlightState.stickBase.Position = UDim2.new(0, 30, 1, -124)
	FlightState.stickBase.Size = UDim2.fromOffset(170, 170)
	FlightState.stickBase.BackgroundColor3 = Color3.fromRGB(45, 40, 70)
	FlightState.stickBase.BackgroundTransparency = 0.45
	FlightState.stickBase.Visible = false
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0.5, 0)
	sc.Parent = FlightState.stickBase
	stroke(FlightState.stickBase, 3)
	FlightState.stickKnob = Instance.new("Frame")
	FlightState.stickKnob.Name = "Knob"
	FlightState.stickKnob.AnchorPoint = Vector2.new(0.5, 0.5)
	FlightState.stickKnob.Position = UDim2.fromScale(0.5, 0.5)
	FlightState.stickKnob.Size = UDim2.fromOffset(70, 70)
	FlightState.stickKnob.BackgroundColor3 = Color3.fromRGB(255, 246, 225)
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(0.5, 0)
	kc.Parent = FlightState.stickKnob
	stroke(FlightState.stickKnob, 3)
	FlightState.stickKnob.Parent = FlightState.stickBase
	FlightState.stickBase.Parent = FlightState.gui

	FlightState.statsLabel = label(FlightState.gui, "Stats", "", UDim2.fromOffset(420, 40), UDim2.fromOffset(20, 64))
	FlightState.statsLabel.TextXAlignment = Enum.TextXAlignment.Left
	FlightState.hintLabel = label(FlightState.gui, "Hint", "", UDim2.fromOffset(520, 26), UDim2.new(0, 20, 1, -46))
	FlightState.hintLabel.TextXAlignment = Enum.TextXAlignment.Left
	FlightState.hintLabel.TextColor3 = Color3.fromRGB(230, 230, 240)

	FlightState.card = Instance.new("Frame")
	FlightState.card.Name = "ResultCard"
	FlightState.card.AnchorPoint = Vector2.new(0.5, 0.5)
	FlightState.card.Position = UDim2.fromScale(0.5, 0.42)
	FlightState.card.Size = UDim2.fromOffset(UI.CardSize.X, UI.CardSize.Y)
	FlightState.card.BackgroundColor3 = Color3.new(1, 1, 1)
	FlightState.card.Visible = false
	corner(FlightState.card, 18)
	local cs = Instance.new("UIStroke")
	cs.Color = Config.UiStyle.StrokeColor
	cs.Thickness = 4
	cs.Parent = FlightState.card
	local cg = Instance.new("UIGradient")
	cg.Rotation = 90
	cg.Color = ColorSequence.new(Color3.fromRGB(90, 80, 140), Color3.fromRGB(55, 48, 92))
	cg.Parent = FlightState.card
	FlightState.cardScale = Instance.new("UIScale")
	FlightState.cardScale.Parent = FlightState.card
	FlightState.cardTitle = label(FlightState.card, "Title", "", UDim2.new(1, -40, 0, 64), UDim2.fromOffset(20, 12))
	FlightState.cardLine = label(FlightState.card, "Line", "", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 84))
	FlightState.cardMedals = label(FlightState.card, "Medals", "", UDim2.new(1, -40, 0, 28), UDim2.fromOffset(20, 124))
	FlightState.cardMedals.TextColor3 = Color3.fromRGB(230, 225, 255)
	FlightState.cardTag = label(FlightState.card, "Tag", "", UDim2.new(1, -40, 0, 30), UDim2.fromOffset(20, 156))
	FlightState.cardTag.TextColor3 = Color3.fromRGB(255, 220, 70)
	FlightState.cardRetry = button(
		FlightState.card,
		"Retry",
		UI.RetryText,
		UDim2.fromOffset(220, 54),
		{ Color3.fromRGB(127, 189, 255), Color3.fromRGB(72, 160, 255) }
	)
	FlightState.cardRetry.Position = UDim2.new(0.5, -230, 1, -70)
	FlightState.cardRetryPaid = button(
		FlightState.card,
		"RetryPaid",
		"",
		UDim2.fromOffset(450, 54),
		{ Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }
	)
	FlightState.cardRetryPaid.Position = UDim2.new(0.5, -225, 1, -134)
	FlightState.cardRetryPaid.Visible = false
	FlightState.cardRetryPaidCaption = FlightState.cardRetryPaid:WaitForChild("Caption") :: TextLabel
	FlightState.cardHub = button(
		FlightState.card,
		"Hub",
		"🏠 HUB",
		UDim2.fromOffset(220, 54),
		{ Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }
	)
	FlightState.cardHub.Position = UDim2.new(0.5, 10, 1, -70)
	FlightState.cardRewards =
		label(FlightState.card, "Rewards", "", UDim2.new(1, -40, 0, 36), UDim2.fromOffset(20, UI.RewardsTop))
	FlightState.cardRewards.TextColor3 = Color3.fromRGB(255, 255, 255)
	FlightState.cardRewards.Visible = false
	FlightState.cardTriple = button(FlightState.card, "Triple", "", UDim2.fromOffset(480, 54), UI.TripleColors)
	FlightState.cardTriple.Position = UDim2.new(0.5, -240, 0, UI.TripleTop)
	FlightState.cardTriple.Visible = false
	FlightState.cardTripleCaption = FlightState.cardTriple:WaitForChild("Caption") :: TextLabel
	FlightState.card.Parent = FlightState.gui

	-- Custom Speed box: "Custom Speed [52] · MAX 52" with - / +
	FlightState.speedBox = Instance.new("Frame")
	FlightState.speedBox.Name = "CustomSpeed"
	FlightState.speedBox.AnchorPoint = Vector2.new(0, 1)
	FlightState.speedBox.Position = UDim2.new(0, 20, 1, -60)
	FlightState.speedBox.Size = UDim2.fromOffset(420, 48)
	FlightState.speedBox.BackgroundColor3 = Color3.fromRGB(45, 40, 70)
	FlightState.speedBox.BackgroundTransparency = 0.15
	FlightState.speedBox.Visible = false
	corner(FlightState.speedBox, 12)
	stroke(FlightState.speedBox, 3)
	FlightState.speedMinus = button(
		FlightState.speedBox,
		"Minus",
		"-",
		UDim2.fromOffset(40, 40),
		{ Color3.fromRGB(248, 127, 127), Color3.fromRGB(245, 72, 72) }
	)
	FlightState.speedMinus.Position = UDim2.fromOffset(4, 4)
	local title =
		label(FlightState.speedBox, "Title", FlightState.CS.Label, UDim2.fromOffset(150, 30), UDim2.fromOffset(50, 9))
	title.TextXAlignment = Enum.TextXAlignment.Left
	FlightState.speedInput = Instance.new("TextBox")
	FlightState.speedInput.Name = "Value"
	FlightState.speedInput.Size = UDim2.fromOffset(64, 36)
	FlightState.speedInput.Position = UDim2.fromOffset(200, 6)
	FlightState.speedInput.BackgroundColor3 = Color3.fromRGB(255, 246, 225)
	FlightState.speedInput.Font = Enum.Font.FredokaOne
	FlightState.speedInput.TextScaled = true
	FlightState.speedInput.TextColor3 = Config.UiStyle.StrokeColor
	FlightState.speedInput.ClearTextOnFocus = true
	FlightState.speedInput.Text = ""
	corner(FlightState.speedInput, 8)
	FlightState.speedInput.Parent = FlightState.speedBox
	FlightState.speedMaxLabel =
		label(FlightState.speedBox, "Max", "", UDim2.fromOffset(100, 30), UDim2.fromOffset(270, 9))
	FlightState.speedMaxLabel.TextXAlignment = Enum.TextXAlignment.Left
	FlightState.speedPlus = button(
		FlightState.speedBox,
		"Plus",
		"+",
		UDim2.fromOffset(40, 40),
		{ Color3.fromRGB(134, 226, 144), Color3.fromRGB(82, 214, 96) }
	)
	FlightState.speedPlus.Position = UDim2.new(1, -44, 0, 4)
	FlightState.speedBox.Parent = FlightState.gui

	FlightState.gui.Parent = FlightState.localPlayer:WaitForChild("PlayerGui")

	local function layout()
		local view = FlightState.gui.AbsoluteSize
		if view.Y > 0 then
			FlightState.factor.Scale = math.clamp(view.Y / Config.Hud.HeightRef, UI.MinFactor, UI.MaxFactor)
		end
	end
	FlightState.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
end

function FlightHud.setBoostLook(on: boolean)
	UiKit.SetGradient(FlightState.boostButton, if on then UI.BoostOnColors else UI.BoostColors)
end

function FlightHud.showFlightUi(on: boolean)
	FlightState.gui.Enabled = true
	FlightState.boostButton.Visible = on
	FlightState.fuelBar.Visible = on
	FlightState.retryButton.Visible = on
	FlightState.statsLabel.Visible = on
	FlightState.hintLabel.Visible = on
	FlightState.stickBase.Visible = on and UserInputService.TouchEnabled
	if not on then
		FlightState.stickTouch = nil
		FlightState.stickVector = Vector2.zero
		FlightState.stickKnob.Position = UDim2.fromScale(0.5, 0.5)
	end
	if on then
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		FlightState.hintLabel.Text = if touch
			then "Stick = steer · hold BOOST"
			else "WASD / mouse = steer · SPACE = boost · R = restart"
	end
end

return FlightHud
