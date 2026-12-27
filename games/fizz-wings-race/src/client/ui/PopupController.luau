--!strict
-- Toasts and number popups.
--   * Notify(text, kind) from the server -> a toast in MainHUD.Root.Toasts (pooled labels, newest on top)
--   * "+N Fizz" popups above the character: BillboardGui pool, batched to Config.Shake.PopupsPerSecond
--   PopupController.Toast(text, kind?)     kind = key of Config.Toast.Colors ("Default", "Good", "Error", "LevelUp", "Admin")
--   PopupController.QueueFizz(amount)      amount = Fizz the server really added

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local UiKit = require(script.Parent.UiKit)

local PopupController = { Priority = 10 }

local FX = Config.ShakeFx
local TOAST = Config.Toast
local STYLE = Config.UiStyle
local FONT = Font.new(STYLE.Font)

local localPlayer = Players.LocalPlayer

type ToastSlot = { label: TextLabel, stroke: UIStroke, token: number }
local toastSlots: { ToastSlot } = {}
local toastOrder = 0

type PopupSlot = { gui: BillboardGui, label: TextLabel, stroke: UIStroke, busy: boolean, icon: TextLabel, pop: UIScale }
local popupSlots: { PopupSlot } = {}
local pendingFizz = 0
local popupScheduled = false
local lastPopupAt = -math.huge

-- Toasts
local function buildToasts(container: Frame)
	local layout = container:FindFirstChildOfClass("UIListLayout")
	if layout then
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	end
	for _ = 1, TOAST.Slots do
		local label = Instance.new("TextLabel")
		label.Name = "Toast"
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, TOAST.Height)
		label.FontFace = FONT
		label.TextColor3 = STYLE.TextColor
		label.TextScaled = true
		label.Text = ""
		label.Visible = false
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = TOAST.Height - 12
		limit.Parent = label
		local stroke = Instance.new("UIStroke")
		stroke.Color = STYLE.StrokeColor
		stroke.Thickness = STYLE.StrokeThickness
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		stroke.Parent = label
		label.Parent = container
		table.insert(toastSlots, { label = label, stroke = stroke, token = 0 })
	end
end

function PopupController.Toast(text: string, kind: string?)
	-- first free slot, otherwise the one that has been on screen the longest (lowest LayoutOrder is newest)
	local chosen: ToastSlot? = nil
	for _, slot in ipairs(toastSlots) do
		if not slot.label.Visible then
			chosen = slot
			break
		end
	end
	if not chosen then
		for _, slot in ipairs(toastSlots) do
			if not chosen or slot.label.LayoutOrder > chosen.label.LayoutOrder then
				chosen = slot
			end
		end
	end
	local toast = chosen
	if not toast then
		return
	end
	toast.token += 1
	local token = toast.token
	toastOrder += 1
	local colors: { [string]: Color3 } = TOAST.Colors
	toast.label.LayoutOrder = -toastOrder
	toast.label.Text = text
	toast.label.TextColor3 = colors[kind or "Default"] or colors.Default
	toast.label.TextTransparency = 0
	toast.stroke.Transparency = 0
	toast.label.Visible = true
	task.delay(TOAST.Seconds, function()
		if toast.token ~= token then
			return
		end
		UiKit.Tween(toast.label, TOAST.FadeSeconds, { TextTransparency = 1 })
		local fade = UiKit.Tween(toast.stroke, TOAST.FadeSeconds, { Transparency = 1 })
		fade.Completed:Once(function()
			if toast.token == token then
				toast.label.Visible = false
			end
		end)
	end)
end

-- Number popups ("+N Fizz", pooled, batched)
local function rootPart(): BasePart?
	local character = localPlayer.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function buildPopupPool()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	for _ = 1, FX.PopupPool do
		local gui = Instance.new("BillboardGui")
		gui.Name = "FizzPopup"
		gui.Size = UDim2.fromOffset(FX.PopupSize.X, FX.PopupSize.Y)
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.ResetOnSpawn = false
		gui.Enabled = false
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(1, 0.5)
		label.Position = UDim2.fromScale(0.64, 0.5)
		label.Size = UDim2.fromScale(0.64, 1)
		label.TextXAlignment = Enum.TextXAlignment.Right
		label.FontFace = FONT
		label.TextSize = FX.PopupSize.Y - 12
		label.TextColor3 = FX.PopupTextColor
		label.Text = ""
		local pop = Instance.new("UIScale")
		pop.Parent = gui
		local icon = Instance.new("TextLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.fromScale(0.66, 0.5)
		icon.Size = UDim2.fromScale(0.3, 1)
		icon.TextSize = FX.PopupSize.Y - 8
		icon.Text = FX.PopupIcon
		icon.Parent = gui
		local stroke = Instance.new("UIStroke")
		stroke.Color = STYLE.StrokeColor
		stroke.Thickness = STYLE.StrokeThickness
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = playerGui
		table.insert(popupSlots, { gui = gui, label = label, stroke = stroke, busy = false, icon = icon, pop = pop })
	end
end

local function showPopup(text: string)
	local root = rootPart()
	if not root then
		return
	end
	local slot: PopupSlot? = nil
	for _, candidate in ipairs(popupSlots) do
		if not candidate.busy then
			slot = candidate
			break
		end
	end
	if not slot then
		return -- every label is in use: the amount is already in the next popup
	end
	local popup = slot
	popup.busy = true
	local start = FX.PopupHeadOffset + Vector3.new((math.random() * 2 - 1) * FX.PopupJitter, 0, 0)
	popup.gui.Adornee = root
	popup.gui.StudsOffsetWorldSpace = start
	popup.label.Text = text
	popup.label.TextTransparency = 0
	popup.stroke.Transparency = 0
	popup.gui.Enabled = true
	-- every press: the number pops and the soda icon jumps (tilts + hops)
	local J = FX.PopupJump
	popup.pop.Scale = 0.5
	TweenService
		:Create(
			popup.pop,
			TweenInfo.new(J.UpSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Scale = J.Scale }
		)
		:Play()
	task.delay(J.UpSeconds, function()
		TweenService:Create(
			popup.pop,
			TweenInfo.new(J.SettleSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Scale = 1 }
		):Play()
	end)
	popup.icon.Rotation = -J.IconTilt
	popup.icon.Position = UDim2.fromScale(0.66, 0.8)
	popup.icon.TextTransparency = 0
	TweenService:Create(
		popup.icon,
		TweenInfo.new(J.UpSeconds + J.SettleSeconds, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out),
		{ Rotation = J.IconTilt * 0.4, Position = UDim2.fromScale(0.66, 0.5) }
	):Play()

	local rise = TweenService:Create(
		popup.gui,
		TweenInfo.new(FX.PopupSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ StudsOffsetWorldSpace = start + Vector3.new(0, FX.PopupRise, 0) }
	)
	local fadeInfo = TweenInfo.new(
		FX.PopupSeconds / 2,
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In,
		0,
		false,
		FX.PopupSeconds / 2
	)
	TweenService:Create(popup.label, fadeInfo, { TextTransparency = 1 }):Play()
	TweenService:Create(popup.icon, fadeInfo, { TextTransparency = 1 }):Play()
	TweenService:Create(popup.stroke, fadeInfo, { Transparency = 1 }):Play()
	rise.Completed:Once(function()
		popup.gui.Enabled = false
		popup.busy = false
	end)
	rise:Play()
end

local function flushPopup()
	popupScheduled = false
	if pendingFizz <= 0 then
		return
	end
	local amount = pendingFizz
	pendingFizz = 0
	lastPopupAt = os.clock()
	showPopup(UiKit.Fill(FX.PopupFormat, { amount = Format.Number(math.max(1, math.floor(amount + 0.5))) })) -- rounded, like the bar's step (2.86 showed +2)
end

-- One popup with a fixed text (e.g. "BAR FULL!"), at most Config.Shake.PopupsPerSecond.
function PopupController.ShowText(text: string)
	local now = os.clock()
	if now - lastPopupAt < 1 / Config.Shake.PopupsPerSecond then
		return
	end
	lastPopupAt = now
	showPopup(text)
end

function PopupController.QueueFizz(amount: number)
	pendingFizz += amount
	if popupScheduled then
		return
	end
	popupScheduled = true
	local delaySeconds = math.max(0, lastPopupAt + 1 / Config.Shake.PopupsPerSecond - os.clock())
	task.delay(delaySeconds, flushPopup)
end

-- Bursts `count` emojis from the middle of the screen, then each one flies to
-- MainHUD.Root.Bottom.FizzLabel. onLand(index, total) runs as each arrives.
function PopupController.FizzBurst(count: number?, onLand: ((number, number) -> ())?, emoji: string?)
	local hud = localPlayer:FindFirstChild("PlayerGui") and localPlayer.PlayerGui:FindFirstChild("MainHUD")
	if not hud or not hud:IsA("ScreenGui") then
		return
	end
	local total = math.clamp(math.floor(count or 28), 1, 60)
	local layer = Instance.new("Frame")
	layer.Name = "FizzBurst"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 200
	layer.Active = false
	layer.Parent = hud
	local bottom = hud:FindFirstChild("Root") and hud.Root:FindFirstChild("Bottom")
	local target = bottom and bottom:FindFirstChild("FizzLabel")
	local layerSize = layer.AbsoluteSize
	local targetPos = Vector2.new(layerSize.X / 2, layerSize.Y - 60)
	if target and target:IsA("GuiObject") and target.AbsoluteSize.X > 0 then
		targetPos = target.AbsolutePosition + target.AbsoluteSize / 2 - layer.AbsolutePosition
	end
	local center = layerSize / 2
	local px = math.clamp(layerSize.Y * 0.06, 28, 56)
	local rng = Random.new()
	local landed = 0
	for i = 1, total do
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.Size = UDim2.fromOffset(px, px)
		label.Text = emoji or "🥤"
		label.TextScaled = true
		label.Rotation = rng:NextNumber(-25, 25)
		label.Position = UDim2.fromOffset(center.X, center.Y)
		label.ZIndex = 201
		label.Parent = layer
		local angle = rng:NextNumber(0, math.pi * 2)
		local radius = rng:NextNumber(layerSize.Y * 0.08, layerSize.Y * 0.3)
		local burst = center + Vector2.new(math.cos(angle) * radius * 1.4, math.sin(angle) * radius)
		local scale = Instance.new("UIScale")
		scale.Scale = 0.2
		scale.Parent = label
		task.delay((i - 1) * 0.015, function()
			TweenService:Create(
				label,
				TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Position = UDim2.fromOffset(burst.X, burst.Y) }
			):Play()
			TweenService:Create(
				scale,
				TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
				{ Scale = rng:NextNumber(0.9, 1.4) }
			):Play()
			task.wait(0.45 + (i - 1) * 0.03)
			local fly = TweenService:Create(
				label,
				TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromOffset(targetPos.X, targetPos.Y), Rotation = 0 }
			)
			TweenService
				:Create(scale, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.35 })
				:Play()
			fly:Play()
			fly.Completed:Wait()
			label:Destroy()
			landed += 1
			if onLand then
				onLand(landed, total)
			end
			if landed >= total then
				layer:Destroy()
			end
		end)
	end
	task.delay(6, function() -- safety
		if layer.Parent then
			layer:Destroy()
		end
	end)
end

-- Lifecycle
function PopupController:Init() end

function PopupController:Start()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local hud = playerGui:WaitForChild("MainHUD")
	local root = hud:WaitForChild("Root")
	local container = root:WaitForChild("Toasts") :: Frame
	buildToasts(container)
	buildPopupPool()

	local notify = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Notify") :: RemoteEvent
	notify.OnClientEvent:Connect(function(text: any, kind: any)
		if type(text) == "string" then
			PopupController.Toast(text, if type(kind) == "string" then kind else "Default")
		end
	end)
end

return PopupController
