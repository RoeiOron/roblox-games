--!strict
-- Small helpers shared by the HUD controllers. No state, no Init/Start.
--   UiKit.Fill(template, values)            "{name}" placeholders
--   UiKit.Tween(inst, seconds, props, style?, direction?) -> Tween (already playing)
--   UiKit.SetGradient(target, colors)       recolors the first UIGradient (top, bottom) of a HUD button/bar
--   UiKit.Press(button, onActivated?)       hover / press scale on the button's UIScale + Activated callback (+ UI click sound;
--                                           a gamepad selection counts as hovering)
--   UiKit.Activate(button) -> boolean       runs the callback given to Press (keyboard / gamepad shortcuts, tests)

local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)

local HUD = Config.Hud

local UiKit = {}

local handlers: { [GuiButton]: () -> () } = setmetatable({}, { __mode = "k" }) :: any

-- SoundController is loaded on first use (it loads SettingsController, which loads this module)
local soundController: any = nil
local function click()
	if not soundController then
		local ok, module = pcall(require, script.Parent.SoundController)
		if not ok then
			return
		end
		soundController = module
	end
	soundController.Click()
end

function UiKit.Fill(template: string, values: { [string]: string }): string
	return (string.gsub(template, "{(%w+)}", function(key)
		return values[key]
	end))
end

function UiKit.Tween(
	instance: Instance,
	seconds: number,
	properties: { [string]: any },
	style: Enum.EasingStyle?,
	direction: Enum.EasingDirection?
): Tween
	local tween = TweenService:Create(
		instance,
		TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out),
		properties
	)
	tween:Play()
	return tween
end

function UiKit.SetGradient(target: Instance, colors: { Color3 })
	local gradient = target:FindFirstChildOfClass("UIGradient")
	if gradient and colors[1] and colors[2] then
		gradient.Color = ColorSequence.new(colors[1], colors[2])
	end
end

local function isPointer(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

function UiKit.Press(button: GuiButton, onActivated: (() -> ())?): RBXScriptConnection?
	button.AutoButtonColor = false
	local found = button:FindFirstChildOfClass("UIScale")
	local uiScale: UIScale
	if found then
		uiScale = found
	else
		uiScale = Instance.new("UIScale")
		uiScale.Parent = button
	end
	local base = uiScale.Scale
	local hovering = false
	local pressing = false

	local function update()
		local target = base
		if pressing then
			target = base * HUD.PressScale
		elseif hovering then
			target = base * HUD.HoverScale
		end
		UiKit.Tween(uiScale, HUD.ButtonTweenSeconds, { Scale = target })
	end

	button.MouseEnter:Connect(function()
		hovering = true
		update()
	end)
	button.MouseLeave:Connect(function()
		hovering = false
		pressing = false
		update()
	end)
	button.SelectionGained:Connect(function() -- gamepad navigation
		hovering = true
		update()
	end)
	button.SelectionLost:Connect(function()
		hovering = false
		update()
	end)
	button.InputBegan:Connect(function(input)
		if isPointer(input) then
			pressing = true
			update()
		end
	end)
	button.InputEnded:Connect(function(input)
		if isPointer(input) then
			pressing = false
			update()
		end
	end)

	if onActivated then
		handlers[button] = onActivated
		return button.Activated:Connect(function()
			click()
			onActivated()
		end)
	end
	return nil
end

function UiKit.Activate(button: GuiButton): boolean
	local handler = handlers[button]
	if handler then
		handler()
		return true
	end
	return false
end

-- points a viewport camera at a model so the WHOLE model fits: every corner of its bounding box is
-- projected and the camera backs off until all of them are inside the view (+ margin). dir = from the
-- model toward the camera; aspect = viewport width / height (1 = square tile).
function UiKit.FitCamera(camera: Camera, model: Model, dir: Vector3, margin: number?, aspect: number?)
	local box, size = model:GetBoundingBox()
	local center = box.Position
	local back = dir.Unit
	local look = CFrame.lookAt(center + back, center)
	local right, up = look.RightVector, look.UpVector
	local tanV = math.tan(math.rad(camera.FieldOfView / 2))
	local tanH = tanV * (aspect or 1)
	local m = margin or 1.08
	local need = 0
	local h = size / 2
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local corner = box:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz)) - center
				local toward = corner:Dot(back) -- this corner is this much closer to the camera
				need = math.max(
					need,
					toward + math.abs(corner:Dot(right)) * m / tanH,
					toward + math.abs(corner:Dot(up)) * m / tanV
				)
			end
		end
	end
	camera.CFrame = CFrame.lookAt(center + back * need, center)
end

return UiKit
