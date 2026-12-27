--!strict
-- Home screen: currencies, PLAY, side buttons and the first colour choice.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)

local Remotes = require(script.Parent.Parent.Remotes)
local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MyProfile = require(script.Parent.MyProfile)
local MenuFrame = require(script.Parent.MenuFrame)

local Lobby = {}

-- Lobby
-- top: settings button (left), gem + coin pills (right); middle: world map with a pin on every state;
-- row: [COMING SOON] [PLAY / LEVEL N] [PvP]; grey band: upgrade cards (or CHOOSE YOUR COLOR on first launch);
-- bottom: light tab bar SHOP | SQUAD | PLAY | CARDS | (locked), locks until their level.

local LOBBY_BLUE = Color3.fromRGB(64, 132, 230)
local LOBBY_ORANGE = Color3.fromRGB(240, 120, 40)
local SLATE = Color3.fromRGB(20, 163, 127)
local BAND = Color3.fromRGB(200, 240, 227)
local NAV_SEL = Color3.fromRGB(255, 138, 61) -- selected tab: orange with white text
Lobby.NAV_TXT = Color3.fromRGB(20, 112, 90)
local ORANGE_DARK = Color3.fromRGB(222, 104, 30)
Lobby.NAV_LINE = Color3.fromRGB(183, 230, 216)
local PLAY_GREEN = Color3.fromRGB(78, 196, 66)
local PLAY_DARK = Color3.fromRGB(56, 160, 48)
Lobby.BAND_H = 190

local hiddenBin = Widgets.new("Frame", { Visible = false, Size = UDim2.fromOffset(1, 1), Parent = MenuFrame.menu }) -- legacy widgets live here, unseen
-- little blue soldier (+ flag or + plus sign) for the upgrade cards
local function unitIcon(parent: Instance, kind: string)
	local cell = Widgets.new(
		"Frame",
		{
			Size = UDim2.new(0, 70, 1, 0),
			BackgroundColor3 = Color3.fromRGB(232, 234, 248),
			BorderSizePixel = 0,
			Parent = parent,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = cell })
	if UI.heroViewport and UI.heroViewport({ id = "Up_" .. kind }, cell) then
		return cell
	end -- 3D avatar when built
	local function guy(x: number, y: number, s: number)
		local head = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(s * 0.5, s * 0.5),
				Position = UDim2.fromOffset(x, y),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = LOBBY_BLUE,
				Parent = cell,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = head })
		local body = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(s * 0.8, s * 0.55),
				Position = UDim2.fromOffset(x, y + s * 0.55),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = LOBBY_BLUE,
				Parent = cell,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0.45, 0), Parent = body })
	end
	if kind == "StartUnits" then
		guy(33, 14, 34)
		local pole = Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(3, 22),
				Position = UDim2.fromOffset(44, 40),
				BackgroundColor3 = Color3.fromRGB(60, 60, 80),
				BorderSizePixel = 0,
				Parent = cell,
			}
		)
		local _ = pole
		Widgets.new(
			"Frame",
			{
				Size = UDim2.fromOffset(13, 10),
				Position = UDim2.fromOffset(47, 40),
				BackgroundColor3 = LOBBY_ORANGE,
				BorderSizePixel = 0,
				Parent = cell,
			}
		)
	else
		guy(24, 16, 26)
		guy(44, 12, 30)
		local plus = Widgets.label(
			{
				Text = "+",
				Size = UDim2.fromOffset(26, 26),
				Position = UDim2.fromOffset(52, 42),
				AnchorPoint = Widgets.CENTER,
				TextColor3 = Color3.fromRGB(60, 190, 70),
				Font = Theme.NUMFONT,
			},
			Theme.WHITE
		)
		plus.Parent = cell
	end
	return cell
end

-- top bar: settings + currencies
local gearBtn = Widgets.new(
	"TextButton",
	{
		Text = "",
		AutoButtonColor = true,
		Size = UDim2.fromOffset(48, 48),
		Position = UDim2.new(0, 16, 0, 10),
		BackgroundColor3 = Theme.WHITE,
		Visible = false,
		Parent = MenuFrame.menu,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = gearBtn })
do
	local ring = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromScale(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = Widgets.CENTER,
			BackgroundTransparency = 1,
			Parent = gearBtn,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = ring })
	Widgets.new("UIStroke", { Thickness = 5, Color = Color3.fromRGB(70, 76, 96), Parent = ring })
	for k = 0, 3 do
		Widgets.new(
			"Frame",
			{
				Size = UDim2.fromScale(0.16, 0.78),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = Widgets.CENTER,
				Rotation = k * 45,
				BackgroundColor3 = Color3.fromRGB(70, 76, 96),
				BorderSizePixel = 0,
				ZIndex = 0,
				Parent = gearBtn,
			}
		)
	end
end
local curRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(0, 300, 0, 40),
		Position = UDim2.new(1, -16, 0, 14),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		Parent = MenuFrame.menu,
	}
)
Widgets.new(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = curRow,
	}
)
local function pill(kind: string, order: number, parent: Instance?): TextLabel
	local f = Widgets.roundBox(
		{
			Name = "Pill_" .. kind,
			Size = UDim2.fromOffset(130, 40),
			LayoutOrder = order,
			BackgroundColor3 = Theme.WHITE,
			Parent = parent or curRow,
		},
		20
	)
	UI.Art.currency(f, kind, 34, UDim2.new(0, 4, 0.5, 0), Vector2.new(0, 0.5))
	return Widgets.label(
		{
			Text = "0",
			Size = UDim2.new(1, -50, 0.7, 0),
			Position = UDim2.new(1, -10, 0.15, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Theme.DARK,
			Font = Theme.NUMFONT,
			Parent = f,
		},
		nil
	)
end
Lobby.gemsLbl = pill("gem", 1)
Lobby.coinsLbl = pill("coin", 2)
Lobby.tokensLbl = pill("token", 3) -- tokens: SQUAD and SHOP only (UI.showPills)
UI.showPills = function(tab: string?) -- coins on the home/upgrades screens, tokens on the squad screen
	local gemP, coinP, tokP =
		Lobby.gemsLbl.Parent :: GuiObject, Lobby.coinsLbl.Parent :: GuiObject, Lobby.tokensLbl.Parent :: GuiObject
	gemP.Visible = true
	coinP.Visible = tab ~= "Squad"
	tokP.Visible = tab == "Squad" or tab == "Shop"
	curRow.Size = UDim2.new(0, if tokP.Visible and coinP.Visible then 420 else 300, 0, 40)
end
UI.showPills(nil)
Lobby.areaLbl = Widgets.label({ Text = "", Size = UDim2.new(0.5, 0, 0, 30), Parent = hiddenBin }, nil)

-- home: button row + grey band
Lobby.home = Widgets.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = MenuFrame.menu })
Lobby.band = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(1, 0, 0, Lobby.BAND_H),
		Position = UDim2.new(0, 0, 1, -Theme.NAV_H),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = BAND,
		BorderSizePixel = 0,
		Parent = Lobby.home,
	}
)
Lobby.btnRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.fromOffset(600, 100),
		Position = UDim2.new(0.5, 0, 1, -(Theme.NAV_H + 22)),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Parent = Lobby.home,
	}
)
-- level progress above PLAY
Lobby.stageRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.fromOffset(520, 40),
		Position = UDim2.new(0.5, 0, 0, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Parent = Lobby.btnRow,
	}
)
Widgets.new(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 30),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = Lobby.stageRow,
	}
)
do -- LEAGUE / PLAY / GAME MODE shrink together on a narrow (upright phone) screen
	local fit = Widgets.new("UIScale", { Parent = Lobby.btnRow })
	local function fitRow()
		local w = Lobby.home.AbsoluteSize.X / math.max(UI.scale, 0.01)
		fit.Scale = math.clamp((w - 20) / 620, 0.5, 1)
	end
	Lobby.home:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitRow)
	fitRow()
end

Lobby.playBtn = Widgets.new(
	"TextButton",
	{
		Text = "",
		AutoButtonColor = true,
		Size = UDim2.fromOffset(300, 100),
		Position = UDim2.fromScale(0.5, 0.5),
		AnchorPoint = Widgets.CENTER,
		BackgroundColor3 = PLAY_GREEN,
		Parent = Lobby.btnRow,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = Lobby.playBtn })
Widgets.new(
	"UIStroke",
	{ Thickness = 2, Color = PLAY_DARK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = Lobby.playBtn }
)
local playLow = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(1, 0, 0.36, 0),
		Position = UDim2.fromScale(0, 1),
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = PLAY_DARK,
		BorderSizePixel = 0,
		Parent = Lobby.playBtn,
	}
)
Widgets.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = playLow })
Widgets.new(
	"Frame",
	{ Size = UDim2.new(1, 0, 0.4, 0), BackgroundColor3 = PLAY_DARK, BorderSizePixel = 0, Parent = playLow }
) -- square off its top corners
Widgets.label(
	{
		Text = "PLAY",
		Size = UDim2.fromScale(0.8, 0.5),
		Position = UDim2.fromScale(0.5, 0.05),
		AnchorPoint = Vector2.new(0.5, 0),
		Parent = Lobby.playBtn,
	},
	PLAY_DARK
)
Lobby.playLevelLbl = Widgets.label(
	{
		Text = "LEVEL 1",
		Size = UDim2.fromScale(0.6, 0.27),
		Position = UDim2.fromScale(0.5, 0.95),
		AnchorPoint = Vector2.new(0.5, 1),
		Parent = Lobby.playBtn,
	},
	PLAY_DARK
)

-- side buttons next to PLAY (LEAGUE left, GAME MODE right). Locked ones are just a lighter teal;
-- tapping them shows a short tip instead of a lock icon.
Lobby.SIDE_ON = Color3.fromRGB(20, 163, 127)
Lobby.SIDE_OFF = Color3.fromRGB(136, 210, 186)
local function sideButton(x: number, title: string, icon: string): (TextButton, TextLabel, TextLabel)
	local b = Widgets.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = true,
			Size = UDim2.fromOffset(112, 100),
			Position = UDim2.new(x, 0, 0.5, 0),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = Lobby.SIDE_OFF,
			Parent = Lobby.btnRow,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 14), Parent = b })
	Widgets.new(
		"UIStroke",
		{
			Thickness = 2,
			Color = Lobby.SIDE_ON,
			Transparency = 0.4,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = b,
		}
	)
	local ic = Widgets.new(
		"TextLabel",
		{
			Text = icon,
			BackgroundTransparency = 1,
			TextScaled = true,
			Font = Enum.Font.BuilderSansBold,
			Size = UDim2.fromScale(0.6, 0.56),
			Position = UDim2.fromScale(0.5, 0.06),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = b,
		}
	)
	local t = Widgets.label(
		{
			Text = title,
			Size = UDim2.fromScale(0.9, 0.22),
			Position = UDim2.fromScale(0.5, 0.93),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = b,
		},
		Lobby.SIDE_ON:Lerp(Theme.BLACK, 0.35)
	)
	return b, t, ic
end
local _, soonIc
Lobby.soonBtn, _, soonIc = sideButton(0.1, "LEAGUE", "🏆")
soonIc.TextTransparency = 0.35
Lobby.pvpBtn, _, Lobby.pvpIc = sideButton(0.9, "GAME MODE", "⚔️")
UI.pvpBtn = Lobby.pvpBtn -- the tutorial points here

-- upgrade cards in the band (START UNITS, PRODUCTION SPEED)
Lobby.cardsRow = Widgets.new(
	"Frame",
	{
		Size = UDim2.new(1, -40, 0, 92),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Widgets.CENTER,
		BackgroundTransparency = 1,
		Parent = Lobby.band,
	}
)
Widgets.new(
	"UIListLayout",
	{
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 18),
		Parent = Lobby.cardsRow,
	}
)
local HOME_UPGRADES = {
	{ id = "StartUnits", title = "START UNITS", color = LOBBY_BLUE },
	{ id = "Production", title = "PRODUCTION SPEED", color = LOBBY_ORANGE },
}
local function upgradeValueShort(id: string, lvl: number): (string, string?)
	if id == "StartUnits" then
		return tostring(Config.StartTroops + lvl), nil
	end
	local v = math.floor(Config.ProduceRate * (1 + lvl * Config.Upgrades[2].perLevel) * 100 + 0.5) / 100 -- [2] = Production
	return string.format("%g", v), "/SEC"
end
function Lobby.renderHomeUpgrades()
	for _, c in Lobby.cardsRow:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local unlocked = (MyProfile.profile.Level or 1) >= (Config.Unlocks.Upgrades or 1)
	for i, u in HOME_UPGRADES do
		local def
		for _, d in Config.Upgrades do
			if d.id == u.id then
				def = d
			end
		end
		local lvl = (MyProfile.profile.Upgrades or {})[u.id] or 0
		local maxed = def and lvl >= def.maxLevel
		local cost = Config.UpgradeCost(lvl)
		local can = unlocked and not maxed and (MyProfile.profile.Coins or 0) >= cost
		local card = Widgets.roundBox(
			{
				LayoutOrder = i,
				Size = UDim2.fromOffset(470, 88),
				BackgroundColor3 = Theme.WHITE,
				Parent = Lobby.cardsRow,
			},
			10
		)
		unitIcon(card, u.id)
		Widgets.label(
			{
				Text = u.title,
				Size = UDim2.new(0, 230, 0, 26),
				Position = UDim2.fromOffset(84, 12),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = u.color,
				Parent = card,
			},
			nil
		)
		local a, unit = upgradeValueShort(u.id, lvl)
		local b = upgradeValueShort(u.id, lvl + 1)
		local vals = Widgets.label(
			{
				Text = string.format(
					'<font color="#3C4150">%s</font><font size="14">%s</font>  <font color="#9AA0B4">&gt;</font>  <font color="#4084E6">%s</font><font size="14" color="#4084E6">%s</font>',
					a,
					unit or "",
					b,
					unit or ""
				),
				RichText = true,
				Size = UDim2.new(0, 230, 0, 34),
				Position = UDim2.fromOffset(84, 44),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = Theme.DARK,
				Font = Theme.NUMFONT,
				Parent = card,
			},
			nil
		)
		local _ = vals
		local up = Widgets.new(
			"TextButton",
			{
				Text = "",
				AutoButtonColor = true,
				Size = UDim2.fromOffset(138, 70),
				Position = UDim2.new(1, -9, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = if can then NAV_SEL else Color3.fromRGB(170, 190, 184),
				Parent = card,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = up })
		local low = Widgets.new(
			"Frame",
			{
				Size = UDim2.new(1, 0, 0.42, 0),
				Position = UDim2.fromScale(0, 1),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = if can then ORANGE_DARK else Color3.fromRGB(150, 172, 165),
				BorderSizePixel = 0,
				Parent = up,
			}
		)
		Widgets.new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = low })
		Widgets.new(
			"Frame",
			{
				Size = UDim2.new(1, 0, 0.4, 0),
				BackgroundColor3 = low.BackgroundColor3,
				BorderSizePixel = 0,
				Parent = low,
			}
		)
		if maxed then
			Widgets.label(
				{
					Text = "MAX",
					Size = UDim2.fromScale(0.8, 0.45),
					Position = UDim2.fromScale(0.5, 0.05),
					AnchorPoint = Vector2.new(0.5, 0),
					Parent = up,
				},
				ORANGE_DARK
			)
		else
			Widgets.coinIcon(up, 22, UDim2.new(0.2, -6, 0.29, 0))
			Widgets.label(
				{
					Text = tostring(cost),
					Size = UDim2.new(0.6, 0, 0.42, 0),
					Position = UDim2.new(0.36, 0, 0.08, 0),
					TextXAlignment = Enum.TextXAlignment.Left,
					Font = Theme.NUMFONT,
					Parent = up,
				},
				ORANGE_DARK
			)
		end
		Widgets.label(
			{
				Text = "UPGRADE",
				Size = UDim2.fromScale(0.8, 0.3),
				Position = UDim2.fromScale(0.5, 0.94),
				AnchorPoint = Vector2.new(0.5, 1),
				Parent = up,
			},
			ORANGE_DARK
		)
		up.Activated:Connect(function()
			if can then
				Remotes.BuyUpgrade:FireServer(u.id)
			end
		end)
		if not unlocked then
			local veil = Widgets.roundBox(
				{
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = Color3.fromRGB(240, 242, 248),
					BackgroundTransparency = 0,
					ZIndex = 3,
					Parent = card,
				},
				10
			)
			Widgets.lockIcon(veil, 26, SLATE, UDim2.new(0.5, -150, 0.5, 0))
			Widgets.label(
				{
					Text = "UNLOCKS AT LEVEL " .. (Config.Unlocks.Upgrades or 1),
					Size = UDim2.new(0, 270, 0, 26),
					Position = UDim2.new(0.5, 10, 0.5, 0),
					AnchorPoint = Widgets.CENTER,
					TextColor3 = SLATE:Lerp(Theme.BLACK, 0.3),
					ZIndex = 4,
					Parent = veil,
				},
				nil
			)
		end
	end
end

-- first launch: CHOOSE YOUR COLOR in the band (replaces the cards)
Lobby.colorPick = Widgets.new(
	"Frame",
	{ Visible = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = Lobby.band }
)
Widgets.label(
	{
		Text = "CHOOSE YOUR COLOR",
		Size = UDim2.new(0.6, 0, 0, 30),
		Position = UDim2.new(0.5, 0, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = Theme.DARK,
		Parent = Lobby.colorPick,
	},
	nil
)
Widgets.label(
	{
		Text = "YOU CAN ALSO CHANGE IT LATER",
		Size = UDim2.new(0.6, 0, 0, 18),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		TextColor3 = Theme.GREY,
		Parent = Lobby.colorPick,
	},
	nil
)
Lobby.brushes = {}
for i, id in { "Blue", "Red" } do
	local b = Widgets.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = true,
			Size = UDim2.fromOffset(96, 96),
			Position = UDim2.new(0.5, if i == 1 then -64 else 64, 0.5, 6),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = Theme.WHITE,
			Parent = Lobby.colorPick,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(0, 12), Parent = b })
	Lobby.brushes[id] = Widgets.new(
		"UIStroke",
		{ Thickness = 0, Color = PLAY_GREEN, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b }
	)
	-- paint bucket: tilted body + drip in the colour
	local bucket = Widgets.roundBox(
		{
			Size = UDim2.fromOffset(34, 40),
			Position = UDim2.fromScale(0.42, 0.42),
			AnchorPoint = Widgets.CENTER,
			Rotation = -25,
			BackgroundColor3 = MyProfile.colorById(id),
			Parent = b,
		},
		6
	)
	local _ = bucket
	local drip = Widgets.new(
		"Frame",
		{
			Size = UDim2.fromOffset(16, 22),
			Position = UDim2.fromScale(0.7, 0.68),
			AnchorPoint = Widgets.CENTER,
			BackgroundColor3 = MyProfile.colorById(id),
			Parent = b,
		}
	)
	Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = drip })
	b.Activated:Connect(function()
		Remotes.BuyCosmetic:FireServer("Color", id)
	end)
end

return Lobby
