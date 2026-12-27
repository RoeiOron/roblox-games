--!strict
-- The SQUAD tab: your general, troops and base on a stage, with the cards below.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Art = require(script.Parent.Parent.ui.Art)

local SquadBasics = require(script.Parent.squad.SquadBasics)
local CardPopup = require(script.Parent.squad.CardPopup)

local Squad = {}

Squad.tab = "General" -- remembered between renders

-- the stage: troops (left), general (middle), base (right) on platforms squad screen
local function stage(order: number)
	local p = SquadBasics.ctx.profile()
	local f = SquadBasics.ctx.section(order, 250)
	f.ClipsDescendants = true
	local bg =
		SquadBasics.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = SquadBasics.WHITE, Parent = f })
	SquadBasics.corner(bg, 18)
	SquadBasics.new(
		"UIGradient",
		{
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(191, 245, 227), Color3.fromRGB(226, 247, 239)),
			Parent = bg,
		}
	)
	local col = SquadBasics.myColor()
	local function spot(x: number, w: number, c: Color3, kind: string, id: string, lvl: number, big: boolean)
		local plat = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.new(w, 0, 0, if big then 38 else 30),
				Position = UDim2.new(x, 0, 1, -40),
				AnchorPoint = SquadBasics.CENTER,
				BackgroundColor3 = c,
				Parent = f,
			}
		)
		SquadBasics.corner(plat, 100)
		local btn = SquadBasics.new(
			"TextButton",
			{
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.new(w, 0, 0, if big then 200 else 150),
				Position = UDim2.new(x, 0, 1, -48),
				AnchorPoint = Vector2.new(0.5, 1),
				Parent = f,
			}
		)
		if kind == "Unit" then -- a little squad of 5 troops
			for k, o in { { 0.25, 0.22 }, { 0.75, 0.22 }, { 0.5, 0.45 }, { 0.2, 0.7 }, { 0.8, 0.7 } } do
				local t = SquadBasics.new(
					"Frame",
					{
						Size = UDim2.fromScale(0.42, 0.42),
						SizeConstraint = Enum.SizeConstraint.RelativeXX,
						Position = UDim2.fromScale(o[1], o[2] + 0.1),
						AnchorPoint = SquadBasics.CENTER,
						BackgroundTransparency = 1,
						ZIndex = 2 + k,
						Parent = btn,
					}
				)
				Art.item(t, id, { tint = col, z = 2 + k })
			end
		else
			local holder = SquadBasics.new(
				"Frame",
				{
					Size = UDim2.fromScale(1, 1),
					SizeConstraint = Enum.SizeConstraint.RelativeXX,
					Position = UDim2.fromScale(0.5, 1),
					AnchorPoint = Vector2.new(0.5, 1),
					BackgroundTransparency = 1,
					Parent = btn,
				}
			)
			SquadBasics.new(
				"UISizeConstraint",
				{ MaxSize = Vector2.new(if big then 200 else 150, if big then 200 else 150), Parent = holder }
			)
			if id ~= "" then
				Art.item(holder, id, { tint = col })
			end
		end
		local tag = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(62, 22),
				Position = UDim2.new(x, 0, 1, -8),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundColor3 = SquadBasics.WHITE,
				ZIndex = 8,
				Parent = f,
			}
		)
		SquadBasics.corner(tag, 7)
		SquadBasics.text(
			{
				Text = if id == "" then "—" else ("LVL " .. lvl),
				Size = UDim2.fromScale(0.85, 0.75),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = SquadBasics.CENTER,
				TextColor3 = SquadBasics.MUTED,
				Font = Enum.Font.GothamBold,
				ZIndex = 9,
				Parent = tag,
			},
			nil
		)
		btn.Activated:Connect(function()
			Squad.tab = kind
			SquadBasics.ctx.renderPage()
		end)
	end
	local function lv(id: string): number
		local h = (p.Heroes or {})[id]
		return if h then h.lvl else 1
	end
	-- the platform of the open tab is blue, the others pale
	local function platCol(kind: string): Color3
		return if Squad.tab == kind then Color3.fromRGB(79, 143, 240) else Color3.fromRGB(207, 216, 240)
	end
	spot(0.17, 0.3, platCol("Unit"), "Unit", p.Unit or Config.DefaultUnit, lv(p.Unit), false)
	spot(0.5, 0.36, platCol("General"), "General", p.Char or "", lv(p.Char), true)
	spot(0.83, 0.3, platCol("Base"), "Base", p.Base or Config.DefaultBase, lv(p.Base), false)
	-- paint brush: skins (colours, base shapes, troop trails)
	local brush = SquadBasics.new(
		"TextButton",
		{
			Text = "🖌️",
			Font = Enum.Font.BuilderSansBold,
			TextScaled = true,
			Size = UDim2.fromOffset(48, 44),
			Position = UDim2.new(1, -8, 0, 8),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = SquadBasics.WHITE,
			ZIndex = 10,
			Parent = f,
		}
	)
	SquadBasics.corner(brush, 12)
	brush.Activated:Connect(function()
		SquadBasics.ctx.openSkins()
	end)
	if p.Char == "" or p.Char == nil then
		SquadBasics.text(
			{
				Text = "OPEN A SQUAD PACK IN THE SHOP",
				Size = UDim2.new(0.5, 0, 0, 22),
				Position = UDim2.new(0.5, 0, 0, 16),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = SquadBasics.MUTED,
				ZIndex = 10,
				Parent = f,
			},
			nil
		)
	end
end

local function tabs(order: number)
	local f = SquadBasics.ctx.section(order, 44)
	SquadBasics.new(
		"UIListLayout",
		{
			FillDirection = Enum.FillDirection.Horizontal,
			Padding = UDim.new(0, 6),
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Bottom,
			Parent = f,
		}
	)
	for i, k in { "Unit", "General", "Base" } do -- same order as the stage above: troops, general, base
		local on = Squad.tab == k
		local b = SquadBasics.new(
			"TextButton",
			{
				Name = "TutTab_" .. k,
				Text = string.upper(k),
				Font = Enum.Font.FredokaOne,
				TextScaled = true,
				TextColor3 = if on then SquadBasics.TEAL else SquadBasics.WHITE,
				LayoutOrder = i,
				AutoButtonColor = true,
				Size = UDim2.new(1 / 3, -4, 0, if on then 44 else 36),
				BackgroundColor3 = if on then SquadBasics.WHITE else SquadBasics.TAB_OFF,
				Parent = f,
			}
		)
		SquadBasics.corner(b, 12)
		SquadBasics.new("UIPadding", { PaddingTop = UDim.new(0.2, 0), PaddingBottom = UDim.new(0.2, 0), Parent = b })
		b.Activated:Connect(function()
			Squad.tab = k
			SquadBasics.ctx.renderPage()
		end)
	end
end

local function card(parent: Instance, it: any, order: number)
	local h = SquadBasics.owned(it.id)
	local rc = Config.Rarity[it.rarity]
	local cell = SquadBasics.new("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Parent = parent })
	local c = SquadBasics.new(
		"TextButton",
		{
			Text = "",
			AutoButtonColor = true,
			Size = UDim2.new(1, 0, 1, -28),
			BackgroundColor3 = if h then Color3.fromRGB(238, 242, 246) else SquadBasics.LOCK_BG,
			ClipsDescendants = true,
			Parent = cell,
		}
	)
	SquadBasics.corner(c, 12)
	SquadBasics.new(
		"UIStroke",
		{
			Thickness = 3,
			Color = if h then rc else rc:Lerp(SquadBasics.LOCK_BG, 0.35),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = c,
		}
	)
	local pic = SquadBasics.new("Frame", { Size = UDim2.new(1, 0, 1, -24), BackgroundTransparency = 1, Parent = c })
	Art.item(pic, it.id, { tint = SquadBasics.myColor(), locked = h == nil, silColor = Color3.fromRGB(141, 166, 207) })
	local nameBar = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.fromScale(0, 1),
			AnchorPoint = Vector2.new(0, 1),
			BackgroundColor3 = if h then SquadBasics.WHITE else Color3.fromRGB(201, 214, 236),
			BorderSizePixel = 0,
			Parent = c,
		}
	)
	SquadBasics.corner(nameBar, 12) -- round bottom corners like the card (ClipsDescendants ignores UICorner)
	SquadBasics.new(
		"Frame",
		{
			Size = UDim2.new(1, 0, 0.5, 0),
			BackgroundColor3 = nameBar.BackgroundColor3,
			BorderSizePixel = 0,
			ZIndex = 0,
			Parent = nameBar,
		}
	) -- keeps the top edge square
	SquadBasics.text(
		{
			Text = it.name,
			Size = UDim2.new(0.94, 0, 0.66, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = SquadBasics.CENTER,
			TextColor3 = if h then rc:Lerp(SquadBasics.BLACK, 0.15) else SquadBasics.MUTED,
			Parent = nameBar,
		},
		nil
	)
	if it.kind == "Unit" then
		local si = Art.shotIcon(c, it.shot, if h then Color3.fromRGB(224, 69, 69) else SquadBasics.MUTED, 26)
		si.Position = UDim2.new(1, -3, 0, 3)
		si.AnchorPoint = Vector2.new(1, 0)
	end
	if h then
		local lt = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.fromOffset(46, 18),
				Position = UDim2.fromOffset(4, 4),
				BackgroundColor3 = SquadBasics.WHITE,
				Parent = c,
			}
		)
		SquadBasics.corner(lt, 6)
		SquadBasics.text(
			{
				Text = "LVL " .. h.lvl,
				Size = UDim2.fromScale(0.9, 0.8),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = SquadBasics.CENTER,
				TextColor3 = SquadBasics.DARK,
				Font = Enum.Font.GothamBold,
				Parent = lt,
			},
			nil
		)
		if SquadBasics.equippedId(it.kind) == it.id then
			local ck = SquadBasics.new(
				"Frame",
				{
					Size = UDim2.fromOffset(24, 24),
					Position = UDim2.new(1, 4, 0, -4),
					AnchorPoint = Vector2.new(1, 0),
					BackgroundColor3 = SquadBasics.GREEN,
					ZIndex = 4,
					Parent = cell,
				}
			)
			SquadBasics.corner(ck, 12)
			SquadBasics.new("UIStroke", { Thickness = 2, Color = SquadBasics.WHITE, Parent = ck })
			SquadBasics.text(
				{
					Text = "✓",
					Size = UDim2.fromScale(0.8, 0.8),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = SquadBasics.CENTER,
					ZIndex = 5,
					Parent = ck,
				},
				nil
			)
		end
		local under = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.new(1, 0, 0, 24),
				Position = UDim2.fromScale(0, 1),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundTransparency = 1,
				Parent = cell,
			}
		)
		SquadBasics.progress(under, it, h, 24, function()
			SquadBasics.ctx.R.UpgradeHero:FireServer(it.id)
		end)
	else
		SquadBasics.text(
			{
				Text = "PLAY MORE\nTO GET IT!",
				Size = UDim2.new(0.86, 0, 0.3, 0),
				Position = UDim2.fromScale(0.5, 0.32),
				AnchorPoint = SquadBasics.CENTER,
				ZIndex = 3,
				Parent = c,
			},
			SquadBasics.MUTED
		)
		local nf = SquadBasics.new(
			"Frame",
			{
				Size = UDim2.new(1, 0, 0, 22),
				Position = UDim2.fromScale(0, 1),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Color3.fromRGB(238, 242, 246),
				Parent = cell,
			}
		)
		SquadBasics.corner(nf, 7)
		SquadBasics.text(
			{
				Text = "NOT FOUND YET",
				Size = UDim2.fromScale(0.9, 0.62),
				Position = UDim2.fromScale(0.5, 0.5),
				AnchorPoint = SquadBasics.CENTER,
				TextColor3 = Color3.fromRGB(154, 168, 194),
				Parent = nf,
			},
			nil
		)
	end
	c.Activated:Connect(function()
		CardPopup.openPopup(it)
	end)
end

function Squad.render(c: any)
	SquadBasics.ctx = c
	SquadBasics.ctx.pageTitle.Text = "SQUAD"
	stage(1)
	tabs(2)
	local list = (Config :: any)[SquadBasics.KIND_LIST[Squad.tab]]
	local grid = SquadBasics.ctx.gridSection(3, Vector2.new(150, 196), 4)
	local gl = grid:FindFirstChildOfClass("UIGridLayout")
	if gl then -- card height follows the (phone-narrowed) width
		local w = gl.CellSize.X.Offset
		gl.CellSize = UDim2.fromOffset(w, math.floor(w * 1.2) + 28)
		gl.CellPadding = UDim2.fromOffset(10, 14)
	end
	for i, it in list do
		card(grid, it, (if SquadBasics.owned(it.id) then 0 else 100) + i) -- found cards first
	end
end

Squad.statRows = SquadBasics.statRows
Squad.close = CardPopup.close

return Squad
