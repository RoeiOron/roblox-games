--!strict
-- "Finding players" and "Welcome back" popups.

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local MenuFrame = require(script.Parent.MenuFrame)

local WaitingPopups = {}

-- queue overlay
WaitingPopups.queue = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.BLACK,
		BackgroundTransparency = 0.4,
		Parent = MenuFrame.menu,
	}
)
WaitingPopups.queueLbl = Widgets.label({
	Text = "Finding players...",
	Size = UDim2.fromScale(0.8, 0.16),
	Position = UDim2.fromScale(0.5, 0.42),
	AnchorPoint = Widgets.CENTER,
	Parent = WaitingPopups.queue,
})
WaitingPopups.cancelBtn = Widgets.button(
	"CANCEL",
	Theme.GREY,
	{
		Size = UDim2.fromOffset(200, 52),
		Position = UDim2.fromScale(0.5, 0.62),
		AnchorPoint = Widgets.CENTER,
		Parent = WaitingPopups.queue,
	}
)

-- offline earnings popup (kept for old saves)
local offlinePop = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.BLACK,
		BackgroundTransparency = 0.4,
		Parent = Screen.uiRoot,
	}
)
local offPanel = Widgets.panel({
	Size = UDim2.fromScale(0.5, 0.4),
	Position = UDim2.fromScale(0.5, 0.5),
	AnchorPoint = Widgets.CENTER,
	Parent = offlinePop,
})
Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(440, 260), Parent = offPanel })
Widgets.label(
	{
		Text = "WELCOME BACK!",
		Size = UDim2.fromScale(0.9, 0.22),
		Position = UDim2.fromScale(0.5, 0.18),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Theme.DARK,
		Parent = offPanel,
	},
	nil
)
local offLbl = Widgets.label(
	{
		Text = "",
		Size = UDim2.fromScale(0.9, 0.18),
		Position = UDim2.fromScale(0.5, 0.45),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Color3.fromRGB(220, 150, 20),
		Parent = offPanel,
	},
	nil
)
local offBtn = Widgets.button(
	"COLLECT",
	Theme.GREEN,
	{
		Size = UDim2.fromScale(0.5, 0.24),
		Position = UDim2.fromScale(0.5, 0.78),
		AnchorPoint = Widgets.CENTER,
		Parent = offPanel,
	}
)
offBtn.Activated:Connect(function()
	offlinePop.Visible = false
end)
Remotes.Offline.OnClientEvent:Connect(function(coins: number, hours: number)
	offLbl.Text = string.format("Offline earnings: +%d coins (%.1fh)", coins, hours)
	offlinePop.Visible = true
end)

return WaitingPopups
