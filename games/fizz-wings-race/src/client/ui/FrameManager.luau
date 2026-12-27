--!strict
-- Panels: one open at a time, close button, open/close tween, Esc / gamepad B closes.
--   FrameManager.Register(name, frame, options?)   options = { onOpen: (() -> ())?, onClose: (() -> ())?, placeholder: boolean? }
--   FrameManager.Open(name) / Close(name?) / Toggle(name) / CloseAll()
--   FrameManager.IsOpen(name) -> boolean            FrameManager.Current() -> string?
--   FrameManager.SetPlaceholder(name, text?)        text = nil removes the "coming soon" label from an empty panel
--   FrameManager.Opened / Closed  Signal(name)
-- The panel's TitleBar.Close button is wired automatically. Windows are 'Active' so a click on a panel never shakes the bottle.

local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)
local ShopUiConfig: any = require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
local UiKit = require(script.Parent.UiKit)

local HUD = Config.Hud
local STYLE = Config.UiStyle
local BACK_ACTION = "FizzClosePanel"

type Panel = {
	name: string,
	frame: GuiObject,
	scale: UIScale,
	token: number,
	textFactor: number,
	onOpen: (() -> ())?,
	onClose: (() -> ())?,
}

local FrameManager = { Priority = 5 }
FrameManager.Opened = Signal.new()
FrameManager.Closed = Signal.new()

local panels: { [string]: Panel } = {}
local current: string? = nil
local backBound = false

local function setBackBound(wanted: boolean)
	if wanted == backBound then
		return
	end
	backBound = wanted
	if wanted then
		-- above LaunchController's ButtonB ("leave the pad") so B closes the panel first
		ContextActionService:BindActionAtPriority(BACK_ACTION, function(_, inputState)
			if inputState == Enum.UserInputState.Begin then
				FrameManager.Close()
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.ButtonB)
	else
		ContextActionService:UnbindAction(BACK_ACTION)
	end
end

-- Open scale = enough to make the window FitHeight of the screen height (and at most FitWidth of its
-- width), clamped to [Min, Max]. Base size = the window's size at PanelScale 1.
local function fitScale(panel: Panel): number
	local fit = ShopUiConfig.Ui.PanelFit
	local camera = workspace.CurrentCamera
	local s = panel.scale.Scale
	if not fit or not camera or s <= 0 then
		return 1
	end
	local base = panel.frame.AbsoluteSize / s
	if base.X <= 0 or base.Y <= 0 then
		return 1
	end
	local view = camera.ViewportSize
	local want = math.min(view.Y * fit.Height / base.Y, view.X * fit.Width / base.X) -- scale that hits the height target without passing the width cap
	return math.clamp(want, fit.Min, fit.Max)
end

-- UITextSizeConstraint caps are absolute pixels: UIScale (HUD scale x fit scale) does not grow them, so text in a scaled-up window
-- stays small. Each cap keeps its designed value in the BaseMax / BaseMin attributes and is multiplied by the window's total scale.
local function scaleCap(c: UITextSizeConstraint, factor: number)
	local baseMax = c:GetAttribute("BaseMax")
	if type(baseMax) ~= "number" then
		baseMax = c.MaxTextSize
		c:SetAttribute("BaseMax", baseMax)
		c:SetAttribute("BaseMin", c.MinTextSize)
	end
	local baseMin = c:GetAttribute("BaseMin") :: number
	c.MaxTextSize = math.clamp(math.round((baseMax :: number) * factor), 1, 100)
	c.MinTextSize = math.clamp(math.round(baseMin * factor), 1, c.MaxTextSize)
end

local function hudScaleOf(frame: GuiObject): number
	local gui = frame:FindFirstAncestorWhichIsA("ScreenGui")
	local s = gui and gui:FindFirstChildOfClass("UIScale")
	return if s then s.Scale else 1
end

local function applyTextFactor(panel: Panel, fit: number)
	panel.textFactor = fit * hudScaleOf(panel.frame)
	for _, d in panel.frame:GetDescendants() do
		if d:IsA("UITextSizeConstraint") then
			scaleCap(d, panel.textFactor)
		end
	end
end

local function hide(panel: Panel, instant: boolean)
	panel.token += 1
	local token = panel.token
	if panel.onClose then
		task.spawn(panel.onClose)
	end
	FrameManager.Closed:Fire(panel.name)
	if instant then
		panel.frame.Visible = false
		panel.scale.Scale = 1
		return
	end
	local tween = UiKit.Tween(
		panel.scale,
		HUD.PanelCloseSeconds,
		{ Scale = HUD.PanelFromScale * panel.scale.Scale },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	tween.Completed:Once(function()
		if panel.token == token then
			panel.frame.Visible = false
			panel.scale.Scale = 1
		end
	end)
end

function FrameManager.Register(
	name: string,
	frame: GuiObject,
	options: { onOpen: (() -> ())?, onClose: (() -> ())?, placeholder: boolean? }?
)
	if panels[name] then
		return
	end
	local scale = frame:FindFirstChild("PanelScale") :: UIScale?
	if not scale then
		scale = Instance.new("UIScale")
		scale.Name = "PanelScale"
		scale.Parent = frame
	end
	local panel: Panel = {
		name = name,
		frame = frame,
		scale = scale :: UIScale,
		token = 0,
		textFactor = 1,
		onOpen = options and options.onOpen,
		onClose = options and options.onClose,
	}
	panels[name] = panel
	frame.DescendantAdded:Connect(function(d) -- rows built or rebuilt after opening get the same text scale
		if d:IsA("UITextSizeConstraint") and panel.textFactor ~= 1 then
			task.defer(scaleCap, d, panel.textFactor) -- deferred: the builder sets MaxTextSize right after parenting
		end
	end)
	frame.Visible = false
	frame.Active = true -- sinks clicks: tapping a panel must not shake the bottle

	local titleBar = frame:FindFirstChild("TitleBar")
	local close = titleBar and titleBar:FindFirstChild("Close")
	if close and close:IsA("GuiButton") then
		UiKit.Press(close, function()
			FrameManager.Close(name)
		end)
	end
	if options and options.placeholder then
		FrameManager.SetPlaceholder(name, Config.Toasts.ComingSoon)
	end
end

function FrameManager.SetPlaceholder(name: string, text: string?)
	local panel = panels[name]
	local content = panel and panel.frame:FindFirstChild("Content")
	if not content then
		return
	end
	local existing = content:FindFirstChild("Placeholder")
	if text == nil then
		if existing then
			existing:Destroy()
		end
		return
	end
	local label: TextLabel
	if existing and existing:IsA("TextLabel") then
		label = existing
	else
		label = Instance.new("TextLabel")
		label.Name = "Placeholder"
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Position = UDim2.fromScale(0.5, 0.5)
		label.Size = UDim2.new(1, -20, 0, 48)
		label.BackgroundTransparency = 1
		label.FontFace = Font.new(STYLE.Font)
		label.TextColor3 = STYLE.TextColor
		label.TextScaled = true
		local stroke = Instance.new("UIStroke")
		stroke.Color = STYLE.StrokeColor
		stroke.Thickness = STYLE.StrokeThickness
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Parent = label
		label.Parent = content
	end
	label.Text = text
end

function FrameManager.Open(name: string): boolean
	local panel = panels[name]
	if not panel then
		return false
	end
	if current == name then
		return true
	end
	if current then
		local previous = panels[current]
		if previous then
			hide(previous, true)
		end
	end
	current = name
	panel.token += 1
	panel.frame.Visible = true
	local target = fitScale(panel)
	applyTextFactor(panel, target)
	panel.scale.Scale = HUD.PanelFromScale * target
	UiKit.Tween(panel.scale, HUD.PanelOpenSeconds, { Scale = target }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	setBackBound(true)
	if panel.onOpen then
		task.spawn(panel.onOpen)
	end
	FrameManager.Opened:Fire(name)
	return true
end

function FrameManager.Close(name: string?)
	local target = name or current
	if not target or current ~= target then
		return
	end
	local panel = panels[target]
	current = nil
	setBackBound(false)
	if panel then
		hide(panel, false)
	end
end

function FrameManager.CloseAll()
	FrameManager.Close()
end

function FrameManager.Toggle(name: string)
	if current == name then
		FrameManager.Close(name)
	else
		FrameManager.Open(name)
	end
end

function FrameManager.IsOpen(name: string): boolean
	return current == name
end

function FrameManager.Current(): string?
	return current
end

function FrameManager:Init() end

function FrameManager:Start()
	-- Esc closes the open panel (Roblox also opens its own menu; that cannot be suppressed)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.Escape and current and not UserInputService:GetFocusedTextBox() then
			FrameManager.Close()
		end
	end)
end

return FrameManager
