--!strict
-- The frame that holds the lobby and the pages.

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)

local MenuFrame: any = {}

MenuFrame.playMode = function(_m: string) end -- set in the flow section

MenuFrame.menu = Widgets.new(
	"Frame",
	{ Name = "Menu", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Screen.uiRoot }
)

-- tab page (covers the map when a tab is open)
MenuFrame.page = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.new(1, 0, 1, -Theme.NAV_H),
		BackgroundColor3 = Color3.fromRGB(226, 247, 239),
		BorderSizePixel = 0,
		Parent = MenuFrame.menu,
	}
)
MenuFrame.pageTitle = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.5, 0, 0, 40),
		Position = UDim2.new(0, 20, 0, 12),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Theme.DARK,
		Parent = MenuFrame.page,
	},
	nil
)
MenuFrame.pageBody = Widgets.new(
	"ScrollingFrame",
	{
		Size = UDim2.new(1, -24, 1, -72),
		Position = UDim2.new(0.5, 0, 0, 62),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Parent = MenuFrame.page,
	}
)
Widgets.new(
	"UIListLayout",
	{
		Padding = UDim.new(0, 12),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = MenuFrame.pageBody,
	}
)
Widgets.new("UIPadding", { PaddingBottom = UDim.new(0, 16), Parent = MenuFrame.pageBody })
do -- upright phone: page title sits under the currency pills
	local function layoutPageHeader()
		local top = if UI.portrait then 58 else 0
		MenuFrame.pageTitle.Position = UDim2.new(0, 20, 0, 12 + top)
		MenuFrame.pageBody.Position = UDim2.new(0.5, 0, 0, 62 + top)
		MenuFrame.pageBody.Size = UDim2.new(1, -24, 1, -72 - top)
	end
	-- deferred: the UI-scale handler (which sets UI.portrait) must run first, and signal order is not guaranteed
	Screen.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		task.defer(layoutPageHeader)
	end)
	task.defer(layoutPageHeader)
end

return MenuFrame
