--!strict
-- The victory / defeat screen.

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.Parent.menu.MyProfile)

local ResultScreen = {}

-- every send is 100% of the base (no 50% option)

-- result screen: dark backdrop, ribbon, YOUR REWARD row
ResultScreen.result = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(20, 24, 36),
		BackgroundTransparency = 0.12,
		Parent = Screen.uiRoot,
	}
)
ResultScreen.ribbon = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0.7, 0, 0, 84),
		Position = UDim2.fromScale(0.5, 0.2),
		AnchorPoint = Widgets.CENTER,
		BackgroundColor3 = Theme.GREEN,
		Parent = ResultScreen.result,
	}
)
Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(560, 84), Parent = ResultScreen.ribbon })
Widgets.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = ResultScreen.ribbon })
ResultScreen.resTitle = Widgets.label(
	{
		Text = "",
		Size = UDim2.fromScale(0.9, 0.7),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Widgets.CENTER,
		Parent = ResultScreen.ribbon,
	},
	Theme.BLACK
)
ResultScreen.resNext = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.6, 0, 0, 30),
		Position = UDim2.fromScale(0.5, 0.31),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Color3.fromRGB(255, 205, 60),
		Parent = ResultScreen.result,
	},
	Theme.BLACK
)
Widgets.label(
	{
		Text = "YOUR REWARD",
		Size = UDim2.new(0.5, 0, 0, 28),
		Position = UDim2.fromScale(0.5, 0.4),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Color3.fromRGB(190, 196, 210),
		Parent = ResultScreen.result,
	},
	Theme.BLACK
)
ResultScreen.rewardRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0.9, 0, 0, 120),
		Position = UDim2.fromScale(0.5, 0.54),
		AnchorPoint = Widgets.CENTER,
		BackgroundTransparency = 1,
		Parent = ResultScreen.result,
	}
)
Widgets.new(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 16),
		Parent = ResultScreen.rewardRow,
	}
)
ResultScreen.resSub = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.7, 0, 0, 28),
		Position = UDim2.fromScale(0.5, 0.68),
		AnchorPoint = Widgets.CENTER,
		TextColor3 = Theme.GREEN,
		Parent = ResultScreen.result,
	},
	Theme.BLACK
)
ResultScreen.resMain = Widgets.button(
	"CONTINUE",
	Theme.GREEN,
	{
		Size = UDim2.fromOffset(260, 64),
		Position = UDim2.fromScale(0.5, 0.8),
		AnchorPoint = Widgets.CENTER,
		Parent = ResultScreen.result,
	}
)
ResultScreen.resMenu = Widgets.button(
	"MENU",
	Theme.GREY,
	{
		Size = UDim2.fromOffset(160, 44),
		Position = UDim2.fromScale(0.5, 0.9),
		AnchorPoint = Widgets.CENTER,
		Parent = ResultScreen.result,
	}
)

-- reward tile: the real art (coin / gem / card icon, or the gifted item's picture), not a letter
function ResultScreen.rewardTile(text: string, kind: string, color: Color3, itemId: string?)
	local f = Widgets.panel({
		Size = UDim2.fromOffset(120, 120),
		BackgroundColor3 = Color3.fromRGB(44, 52, 72),
		Parent = ResultScreen.rewardRow,
	});
	(f:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = color
	if itemId and UI.Art.ready() then
		local pic = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(62, 62),
				Position = UDim2.new(0.5, 0, 0, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 1,
				Parent = f,
			}
		)
		UI.Art.item(pic, itemId, { tint = MyProfile.colorById(MyProfile.profile.Color) })
	else
		UI.Art.currency(f, kind, 56, UDim2.new(0.5, 0, 0, 8), Vector2.new(0.5, 0))
	end
	Widgets.label(
		{
			Text = text,
			Size = UDim2.new(0.9, 0, 0, 34),
			Position = UDim2.new(0.5, 0, 1, -10),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = f,
		},
		Theme.BLACK
	)
end

return ResultScreen
