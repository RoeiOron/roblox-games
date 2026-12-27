--!strict
-- Gamepad support.
--   * ContextActionService actions: X = shake (hold repeats), LB = Shop, RB = Pets, Y = Teleport (Config.Console).
--     LAUNCH (A / E) and "leave the pad" (B) are bound by LaunchController, B also closes a panel (FrameManager).
--   * Panels: when a panel opens with a gamepad, the panel is a SelectionGroup and the first button gets the selection
--     (top-left first); every button shares one selection highlight (yellow outline). Closing the panel clears it.
--   * Button hints: a small line at the bottom of the screen ("A SELECT  B BACK" in a panel, the gamepad buttons otherwise),
--     shown only while a gamepad was the last input. It sits just ABOVE the lowest HUD / LaunchUI elements in the middle of
--     the screen (re-measured on show, on panel changes, on resize and once a second), so it never covers the bottom bar.
--   * Egg panel (PlayerGui.HatchUI, not a FrameManager panel): when its Window shows with a gamepad, it becomes a
--     SelectionGroup and its first button is selected; hiding it clears the selection.
--   ConsoleController.IsGamepad() -> boolean

local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local ShakeController = require(script.Parent.Parent.shaking.ShakeController)

local ConsoleController = { Priority = 66 }

local C = Config.Console
local STYLE = Config.UiStyle
local SHAKE_ACTION = "FizzConsoleShake"
local PANEL_ACTION = "FizzConsolePanels"

local localPlayer = Players.LocalPlayer
local gamepad = false
local highlight: Frame? = nil
local hintGui: ScreenGui? = nil
local hintLabel: TextLabel? = nil
local shakeHeld = false
local hatchGui: ScreenGui? = nil
local hatchWindow: GuiObject? = nil
local hatchConnections: { RBXScriptConnection } = {}

function ConsoleController.IsGamepad(): boolean
	return gamepad
end

local function hatchShown(): boolean
	local gui, window = hatchGui, hatchWindow
	return gui ~= nil
		and window ~= nil
		and gui.Parent ~= nil
		and gui.Enabled
		and window.Visible
		and window:IsDescendantOf(gui)
end

-- Hints
-- true when `object` and every GuiObject above it are visible
local function shown(object: GuiObject, gui: LayerCollector): boolean
	local current: Instance? = object
	while current and current ~= gui do
		if current:IsA("GuiObject") and not current.Visible then
			return false
		end
		current = current.Parent
	end
	return true
end

-- Screen Y (pixels from the very top) of the highest HUD element that sits low in the middle band of the screen.
local function bottomObstacleTop(halfWidth: number): number?
	local playerGui = localPlayer:FindFirstChild("PlayerGui")
	local camera = workspace.CurrentCamera
	if not playerGui or not camera then
		return nil
	end
	local viewport = camera.ViewportSize
	local centerX = viewport.X / 2
	local inset = GuiService:GetGuiInset().Y
	local top: number? = nil
	for _, name in ipairs(C.HintAvoid) do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and gui.Enabled then
			local offsetY = if gui.IgnoreGuiInset then 0 else inset
			for _, object in ipairs(gui:GetDescendants()) do
				if
					object:IsA("GuiObject")
					and object.AbsoluteSize.Y > 0
					and object.AbsoluteSize.Y < viewport.Y * 0.4
				then
					local y = object.AbsolutePosition.Y + offsetY
					local x = object.AbsolutePosition.X
					local bottom = y + object.AbsoluteSize.Y
					local overlapsX = x < centerX + halfWidth and x + object.AbsoluteSize.X > centerX - halfWidth
					if overlapsX and bottom > viewport.Y * 0.75 and shown(object, gui) then
						top = if top then math.min(top, y) else y
					end
				end
			end
		end
	end
	return top
end

local function placeHint()
	local text = hintLabel
	if not text or not gamepad then
		return
	end
	local halfWidth = math.max(text.TextBounds.X, 200) / 2 + 8
	local top = bottomObstacleTop(halfWidth)
	text.Position = if top
		then UDim2.fromOffset(0, top - C.HintGap) + UDim2.fromScale(0.5, 0)
		else UDim2.new(0.5, 0, 1, -C.HintGap)
end

local function refreshHint()
	local gui, text = hintGui, hintLabel
	if not (gui and text) then
		return
	end
	if FrameManager.Current() then
		text.Text = C.PanelHint
	elseif hatchShown() then
		text.Text = C.HatchHint
	else
		text.Text = C.HudHint
	end
	gui.Enabled = gamepad
	placeHint()
end

local function buildHint()
	local gui = Instance.new("ScreenGui")
	gui.Name = "ConsoleHints"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.IgnoreGuiInset = true
	gui.Enabled = false
	local text = Instance.new("TextLabel")
	text.Name = "Hint"
	text.AnchorPoint = Vector2.new(0.5, 1)
	text.Position = UDim2.new(0.5, 0, 1, -6)
	text.Size = UDim2.fromOffset(640, C.HintSize + 8)
	text.BackgroundTransparency = 1
	text.FontFace = Font.new(STYLE.Font)
	text.TextColor3 = C.HintColor
	text.TextSize = C.HintSize
	text.TextXAlignment = Enum.TextXAlignment.Center
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness
	stroke.Parent = text
	text.Parent = gui
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	hintGui, hintLabel = gui, text
end

-- Selection
local function buildHighlight()
	local frame = Instance.new("Frame")
	frame.Name = "ConsoleSelection"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromScale(1, 1)
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.SelectionColor
	stroke.Thickness = C.SelectionThickness
	stroke.Parent = frame
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame
	highlight = frame
end

local function styleButton(instance: Instance)
	if instance:IsA("GuiButton") and highlight then
		instance.SelectionImageObject = highlight
	end
end

-- The frame of a panel (every panel lives in MainHUD.Root as Window_<name>; the egg panel is HatchUI.Window)
local function panelFrame(name: string): GuiObject?
	local playerGui = localPlayer:FindFirstChild("PlayerGui")
	local hud = playerGui and playerGui:FindFirstChild("MainHUD")
	local root = hud and hud:FindFirstChild("Root")
	local frame = root and root:FindFirstChild("Window_" .. name)
	if frame and frame:IsA("GuiObject") then
		return frame
	end
	return nil
end

-- The button that gets the selection first: the visible, top-left-most one that is not the close button.
local function firstButton(frame: GuiObject): GuiButton?
	local best: GuiButton? = nil
	local titleBar = frame:FindFirstChild("TitleBar")
	local closeButton: Instance? = titleBar and titleBar:FindFirstChild("Close")
	for _, descendant in ipairs(frame:GetDescendants()) do
		if
			descendant:IsA("GuiButton")
			and descendant ~= closeButton
			and descendant.Visible
			and descendant.Selectable
		then
			local p = descendant.AbsolutePosition
			if
				not best
				or p.Y < best.AbsolutePosition.Y - 4
				or (math.abs(p.Y - best.AbsolutePosition.Y) <= 4 and p.X < best.AbsolutePosition.X)
			then
				best = descendant
			end
		end
	end
	return best or (closeButton :: GuiButton?)
end

local function onPanelOpened(name: string)
	refreshHint()
	if not gamepad then
		return
	end
	local frame = panelFrame(name)
	if not frame then
		return
	end
	frame.SelectionGroup = true
	task.delay(0.25, function() -- after the open tween, so AbsolutePosition is final
		if FrameManager.Current() == name and gamepad then
			GuiService.SelectedObject = firstButton(frame)
		end
	end)
end

local function onPanelClosed()
	refreshHint()
	if gamepad and not FrameManager.Current() and not hatchShown() then
		GuiService.SelectedObject = nil
	end
end

-- Egg panel (HatchUI)
local function onHatchVisibility()
	refreshHint()
	local window = hatchWindow
	if not gamepad or not window then
		return
	end
	if hatchShown() then
		window.SelectionGroup = true
		task.delay(0.25, function() -- after the open tween, so AbsolutePosition is final
			if gamepad and hatchShown() and hatchWindow == window then
				GuiService.SelectedObject = firstButton(window)
			end
		end)
	else
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(window) then
			GuiService.SelectedObject = nil
		end
	end
end

local function bindHatch(gui: Instance)
	if not gui:IsA("ScreenGui") or gui.Name ~= C.HatchGui then
		return
	end
	for _, connection in ipairs(hatchConnections) do
		connection:Disconnect()
	end
	table.clear(hatchConnections)
	hatchGui, hatchWindow = gui, nil
	local function findWindow()
		local window = gui:FindFirstChild(C.HatchWindow, true)
		if window and window:IsA("GuiObject") and window ~= hatchWindow then
			hatchWindow = window
			table.insert(hatchConnections, window:GetPropertyChangedSignal("Visible"):Connect(onHatchVisibility))
			onHatchVisibility()
		end
	end
	table.insert(hatchConnections, gui:GetPropertyChangedSignal("Enabled"):Connect(onHatchVisibility))
	table.insert(
		hatchConnections,
		gui.DescendantAdded:Connect(function(descendant)
			if descendant.Name == C.HatchWindow then
				findWindow()
			end
		end)
	)
	findWindow()
end

-- Actions
local function onShake(_: string, inputState: Enum.UserInputState): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		if FrameManager.Current() or hatchShown() then
			return Enum.ContextActionResult.Pass
		end
		shakeHeld = true
		task.spawn(function()
			while shakeHeld do
				ShakeController.Shake()
				task.wait(C.RepeatSeconds)
			end
		end)
	else
		shakeHeld = false
	end
	return Enum.ContextActionResult.Sink
end

local function onPanelButton(_: string, inputState: Enum.UserInputState, input: InputObject): Enum.ContextActionResult
	if inputState ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	for _, entry in ipairs(C.PanelButtons) do
		if entry.Key == input.KeyCode then
			FrameManager.Toggle(entry.Panel)
			return Enum.ContextActionResult.Sink
		end
	end
	return Enum.ContextActionResult.Pass
end

local function setGamepad(on: boolean)
	if on == gamepad then
		return
	end
	gamepad = on
	refreshHint()
	if on then
		local current = FrameManager.Current()
		if current then
			onPanelOpened(current)
		elseif hatchShown() then
			onHatchVisibility()
		end
	else
		GuiService.SelectedObject = nil
	end
end

function ConsoleController:Init() end

function ConsoleController:Start()
	buildHighlight()
	buildHint()

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	for _, gui in ipairs(playerGui:GetChildren()) do
		for _, descendant in ipairs(gui:GetDescendants()) do
			styleButton(descendant)
		end
	end
	playerGui.DescendantAdded:Connect(styleButton)
	for _, gui in ipairs(playerGui:GetChildren()) do
		bindHatch(gui)
	end
	playerGui.ChildAdded:Connect(bindHatch)

	local keys = {}
	for _, entry in ipairs(C.PanelButtons) do
		table.insert(keys, entry.Key)
	end
	ContextActionService:BindAction(SHAKE_ACTION, onShake, false, C.ShakeButton)
	ContextActionService:BindAction(PANEL_ACTION, onPanelButton, false, table.unpack(keys))

	FrameManager.Opened:Connect(onPanelOpened)
	FrameManager.Closed:Connect(onPanelClosed)

	local function fromInputType(inputType: Enum.UserInputType)
		setGamepad(string.sub(inputType.Name, 1, 7) == "Gamepad")
	end
	UserInputService.LastInputTypeChanged:Connect(fromInputType)
	fromInputType(UserInputService:GetLastInputType())

	-- keep the hint above the HUD bottom bar (resize, HUD changes)
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(placeHint)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			if gamepad then
				placeHint()
			end
		end
	end)
end

return ConsoleController
