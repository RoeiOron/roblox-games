--!strict
-- Territory bar, level and ability button.

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)

local BattleHud: any = {}

BattleHud.hud = Widgets.new(
	"Frame",
	{ Name = "HUD", Visible = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Screen.uiRoot }
)
BattleHud.backBtn = Widgets.button(
	"II",
	Theme.WHITE,
	{ Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0, 14, 0, 10), Parent = BattleHud.hud }
)
BattleHud.backBtn.TextColor3 = Theme.DARK;
(BattleHud.backBtn:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(1, 0)
-- territory meter: ONE rounded white-rimmed pill coloured by a hard-stop UIGradient (so the colours follow the
-- round ends); the per-slot frames in g.segs are invisible and only carry the share + colour + order
BattleHud.bar = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0.62, 0, 0, 24),
		Position = UDim2.new(0.5, 0, 0, 16),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = Theme.WHITE,
		Parent = BattleHud.hud,
	}
)
Widgets.new("UISizeConstraint", { MaxSize = Vector2.new(620, 24), Parent = BattleHud.bar })
Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = BattleHud.bar })
Widgets.new("UIStroke", { Thickness = 3, Color = Theme.WHITE, Parent = BattleHud.bar })
Widgets.new(
	"UIGradient",
	{ Name = "Fill", Color = ColorSequence.new(Color3.fromRGB(190, 194, 202)), Parent = BattleHud.bar }
)
Widgets.new(
	"UIListLayout",
	{ FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder, Parent = BattleHud.bar }
)
BattleHud.levelLbl = Widgets.label(
	{
		Text = "",
		Size = UDim2.new(0.5, 0, 0, 30),
		Position = UDim2.new(0.5, 0, 0, 46),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = Theme.DARK,
		Parent = BattleHud.hud,
	},
	nil
)
-- hero portrait = ability button; dark overlay drains as the cooldown recovers
BattleHud.abilityBtn = Widgets.new(
	"TextButton",
	{
		Text = "",
		AutoButtonColor = true,
		Size = UDim2.fromOffset(96, 96),
		Position = UDim2.new(0.5, 0, 1, -40),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Theme.GREEN,
		ClipsDescendants = true,
		Parent = BattleHud.hud,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = BattleHud.abilityBtn })
BattleHud.abilityStroke = Widgets.new(
	"UIStroke",
	{ Thickness = 4, Color = Theme.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = BattleHud.abilityBtn }
)
BattleHud.abilityFace = Widgets.label(
	{
		Text = "",
		Size = UDim2.fromScale(0.55, 0.55),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Widgets.CENTER,
		Parent = BattleHud.abilityBtn,
	},
	Theme.BLACK
)
BattleHud.abilityShade = Widgets.new(
	"Frame",
	{
		Visible = false,
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Theme.BLACK,
		BackgroundTransparency = 0.45,
		BorderSizePixel = 0,
		Parent = BattleHud.abilityBtn,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = BattleHud.abilityShade })
BattleHud.abilityName = Widgets.label(
	{
		Text = "",
		Size = UDim2.fromOffset(200, 24),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		Parent = BattleHud.hud,
	},
	Theme.DARK
)
BattleHud.abilityCd = Widgets.label(
	{
		Text = "",
		Size = UDim2.fromScale(0.5, 0.36),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Widgets.CENTER,
		Parent = BattleHud.abilityBtn,
	},
	Theme.BLACK
)
BattleHud.abilityTotal = 1
BattleHud.hint = Widgets.label(
	{
		Text = "Drag from your base to a grey state!",
		Visible = false,
		Size = UDim2.new(0.5, 0, 0, 28),
		Position = UDim2.new(0.5, 0, 1, -150),
		AnchorPoint = Vector2.new(0.5, 1),
		TextColor3 = Theme.DARK,
		Parent = BattleHud.hud,
	},
	nil
)

return BattleHud
