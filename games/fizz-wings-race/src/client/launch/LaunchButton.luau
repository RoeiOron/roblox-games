--!strict
-- The LAUNCH button and the power meter.

local HudController = require(script.Parent.Parent.hud.HudController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local LaunchView = require(script.Parent.LaunchView)

local LaunchButton = {}

-- Layout (sizes come from Config.LaunchUi, the factor follows the screen height)
-- LAUNCH button + meter + OVERPRESSURE label, in LaunchUI space (same origin as MainHUD)
local function launchArea(): Rect
	local view = LaunchView.gui.AbsoluteSize
	local f = LaunchView.factor.Scale
	local right = view.X - LaunchView.UI.ButtonMargin.X * f
	local bottom = view.Y - LaunchView.UI.ButtonMargin.Y * f
	local left = right - (LaunchView.UI.ButtonSize + LaunchView.UI.MeterGap + LaunchView.UI.MeterSize.X) * f
	local top = bottom
		- (math.max(LaunchView.UI.ButtonSize, LaunchView.UI.MeterSize.Y) + 6 + LaunchView.overLabel.Size.Y.Offset)
			* f
	return Rect.new(left, top, right, bottom)
end

function LaunchButton.refreshVisibility()
	local onPad = LaunchView.launchState == "pad" or LaunchView.launchState == "charging"
	LaunchView.button.Visible = onPad
	LaunchView.meter.Visible = onPad
	if not onPad then
		LaunchView.overLabel.Visible = false
	end
	HudController.SetKeepClear(LaunchView.KEEP_CLEAR, if onPad then launchArea() else nil)
end

function LaunchButton.applyLayout()
	local view = LaunchView.gui.AbsoluteSize
	if view.X <= 0 or view.Y <= 0 then
		return
	end
	LaunchView.factor.Scale =
		math.clamp(view.Y / LaunchView.HUD.HeightRef, LaunchView.UI.MinFactor, LaunchView.UI.MaxFactor)

	LaunchView.button.AnchorPoint = Vector2.new(1, 1)
	LaunchView.button.Size = UDim2.fromOffset(LaunchView.UI.ButtonSize, LaunchView.UI.ButtonSize)
	LaunchView.button.Position = UDim2.new(1, -LaunchView.UI.ButtonMargin.X, 1, -LaunchView.UI.ButtonMargin.Y)

	LaunchView.meterHome = UDim2.new(
		1,
		-(LaunchView.UI.ButtonMargin.X + LaunchView.UI.ButtonSize + LaunchView.UI.MeterGap),
		1,
		-LaunchView.UI.ButtonMargin.Y
	)
	LaunchView.meter.AnchorPoint = Vector2.new(1, 1)
	LaunchView.meter.Size = UDim2.fromOffset(LaunchView.UI.MeterSize.X, LaunchView.UI.MeterSize.Y)
	LaunchView.meter.Position = LaunchView.meterHome

	LaunchView.overLabel.AnchorPoint = Vector2.new(1, 1)
	LaunchView.overLabel.Position = LaunchView.meterHome - UDim2.fromOffset(0, LaunchView.UI.MeterSize.Y + 6)

	LaunchView.counter.Size = UDim2.fromOffset(LaunchView.UI.CounterSize.X, LaunchView.UI.CounterSize.Y)
	LaunchButton.refreshVisibility()
end

function LaunchButton.bindInstances()
	LaunchView.gui = LaunchView.localPlayer:WaitForChild("PlayerGui"):WaitForChild("LaunchUI") :: ScreenGui
	LaunchView.gui.DisplayOrder = LaunchView.UI.DisplayOrder
	local existing = LaunchView.gui:FindFirstChild("FactorScale")
	if existing and existing:IsA("UIScale") then
		LaunchView.factor = existing
	else
		LaunchView.factor = Instance.new("UIScale")
		LaunchView.factor.Name = "FactorScale"
		LaunchView.factor.Parent = LaunchView.gui
	end

	LaunchView.button = LaunchView.need(LaunchView.gui, "LaunchButton") :: TextButton
	local icon = LaunchView.need(LaunchView.button, "Icon") :: TextLabel
	icon.Text = LaunchView.UI.ButtonIcon
	local caption = LaunchView.need(LaunchView.button, "Caption") :: TextLabel
	caption.Text = LaunchView.UI.ButtonText
	UiKit.SetGradient(LaunchView.button, LaunchView.UI.ButtonColors)

	LaunchView.meter = LaunchView.need(LaunchView.gui, "Meter") :: Frame
	local inner = LaunchView.need(LaunchView.meter, "Inner")
	LaunchView.meterFill = LaunchView.need(inner, "Fill") :: Frame
	local okLine = 1 / LaunchView.L.MaxCharge -- the 100% mark, measured from the bottom
	local overZone = LaunchView.need(inner, "OverZone") :: Frame
	overZone.Size = UDim2.fromScale(1, 1 - okLine)
	local fullMark = LaunchView.need(inner, "FullMark") :: Frame
	fullMark.Position = UDim2.fromScale(0, 1 - okLine)

	LaunchView.overLabel = LaunchView.need(LaunchView.gui, "OverLabel") :: TextLabel
	LaunchView.overLabel.Text = LaunchView.UI.OverpressureText
	LaunchView.overLabel.TextColor3 = LaunchView.UI.MeterRed
	LaunchView.counter = LaunchView.need(LaunchView.gui, "Counter") :: TextLabel

	LaunchView.confettiLayer = Instance.new("Frame")
	LaunchView.confettiLayer.Name = "Confetti"
	LaunchView.confettiLayer.BackgroundTransparency = 1
	LaunchView.confettiLayer.Size = UDim2.fromScale(1, 1)
	LaunchView.confettiLayer.ZIndex = 10
	LaunchView.confettiLayer.Parent = LaunchView.gui

	local root = LaunchView.localPlayer:WaitForChild("PlayerGui"):WaitForChild("MainHUD"):WaitForChild("Root")
	LaunchView.card = LaunchView.need(root, "BigCard") :: Frame
	LaunchView.card.Active = true
	LaunchView.cardScale = Instance.new("UIScale")
	LaunchView.cardScale.Parent = LaunchView.card
	LaunchView.cardTitle = LaunchView.need(LaunchView.card, "Title") :: TextLabel
	LaunchView.cardTags = LaunchView.need(LaunchView.card, "Sub") :: TextLabel
	LaunchView.cardTags.RichText = true
	LaunchView.titleHome = {
		anchor = LaunchView.cardTitle.AnchorPoint,
		position = LaunchView.cardTitle.Position,
		size = LaunchView.cardTitle.Size,
	}
	LaunchView.againButton = LaunchView.need(LaunchView.card, "AgainButton") :: TextButton
	local againLabel = LaunchView.need(LaunchView.againButton, "Label") :: TextLabel
	againLabel.Text = LaunchView.UI.AgainText
end

-- Meter
function LaunchButton.setMeter(charge: number)
	local fraction = math.clamp(charge / LaunchView.L.MaxCharge, 0, 1)
	LaunchView.meterFill.Size = UDim2.fromScale(1, fraction)
	local inRed = charge > 1
	if inRed then
		LaunchView.meterFill.BackgroundColor3 = LaunchView.UI.MeterRed
		local p = LaunchView.UI.ShakePixels
		LaunchView.meter.Position = LaunchView.meterHome + UDim2.fromOffset(math.random(-p, p), math.random(-p, p))
	else
		LaunchView.meterFill.BackgroundColor3 = LaunchView.UI.MeterGreen:Lerp(LaunchView.UI.MeterYellow, charge)
		LaunchView.meter.Position = LaunchView.meterHome
	end
	LaunchView.overLabel.Visible = inRed
	local sound = LaunchView.chargeSound
	if sound then
		sound.PlaybackSpeed = LaunchView.FX.ChargePitch.Min
			+ (LaunchView.FX.ChargePitch.Max - LaunchView.FX.ChargePitch.Min) * fraction
	end
end

function LaunchButton.stopMeter()
	if LaunchView.meterConnection then
		LaunchView.meterConnection:Disconnect()
		LaunchView.meterConnection = nil
	end
	if LaunchView.chargeSound then
		LaunchView.chargeSound:Destroy()
		LaunchView.chargeSound = nil
	end
	LaunchButton.setMeter(0)
	UiKit.SetGradient(LaunchView.button, LaunchView.UI.ButtonColors)
end

return LaunchButton
