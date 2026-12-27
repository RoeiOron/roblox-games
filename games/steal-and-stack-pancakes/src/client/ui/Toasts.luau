--!strict
-- Short messages at the top of the screen. The server sends most of them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Client = script.Parent.Parent
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local Remotes = ReplicatedStorage.Remotes
local Notify = Remotes.Notify :: RemoteEvent

local Toasts = {}

local COLORS =
	{ good = Theme.GOOD, bad = Theme.BAD, event = Color3.fromRGB(230, 150, 40), info = Color3.fromRGB(90, 120, 170) }
local SHOW_TIME = 3.5

local area: Frame
local count = 0

function Toasts.show(text: string, kind: string?)
	count += 1
	local t = Instance.new("TextLabel")
	t.LayoutOrder = count
	t.BackgroundColor3 = COLORS[kind or "info"] or COLORS.info
	t.Text = text
	t.Font = Theme.FONT
	t.TextSize = 21
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextWrapped = true
	t.BorderSizePixel = 0
	Widgets.corner(t, 10)
	Widgets.stroke(t, Color3.new(1, 1, 1), 1)
	t.Parent = area
	t.Size = UDim2.new(0.9, 0, 0, 44)
	TweenService:Create(t, TweenInfo.new(0.15, Enum.EasingStyle.Back), { Size = UDim2.new(1, 0, 0, 44) }):Play()
	task.delay(SHOW_TIME, function()
		local fade = TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
		fade:Play()
		fade.Completed:Wait()
		t:Destroy()
	end)
end

-- Shows the answer of a purchase request.
function Toasts.showResult(ok: boolean, message: string)
	Toasts.show(tostring(message), if ok then "good" else "bad")
end

function Toasts.init()
	area = Instance.new("Frame")
	area.Name = "Toasts"
	area.BackgroundTransparency = 1
	area.Size = UDim2.new(0, 620, 0, 260)
	area.Position = UDim2.new(0.5, -310, 0, 52)
	area.Parent = Screen.gui
	local layout = Instance.new("UIListLayout")
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 6)
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = area
	Notify.OnClientEvent:Connect(Toasts.show)
end

return Toasts
