--!strict
-- What the SQUAD tab shares, and the numbers of a card.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings)
local Art = require(script.Parent.Parent.Parent.ui.Art)

local SquadBasics: any = {}

SquadBasics.WHITE = Color3.new(1, 1, 1)
SquadBasics.BLACK = Color3.new(0, 0, 0)
SquadBasics.DARK = Color3.fromRGB(45, 50, 65)
SquadBasics.MUTED = Color3.fromRGB(109, 127, 165)
SquadBasics.GREEN = Color3.fromRGB(70, 200, 90)
local GREEN_DARK = Color3.fromRGB(47, 154, 63)
SquadBasics.TEAL = Color3.fromRGB(20, 163, 127)
SquadBasics.TAB_OFF = Color3.fromRGB(159, 216, 200)
SquadBasics.LOCK_BG = Color3.fromRGB(169, 191, 224)
SquadBasics.CENTER = Vector2.new(0.5, 0.5)
SquadBasics.KIND_LIST = { General = "Characters", Unit = "Units", Base = "Bases" }

SquadBasics.ctx = nil :: any
SquadBasics.popup = nil :: Frame?

function SquadBasics.new(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end
function SquadBasics.corner(o: Instance, r: number)
	SquadBasics.new("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end
function SquadBasics.text(props: { [string]: any }, stroke: Color3?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or SquadBasics.WHITE
	local l = SquadBasics.new("TextLabel", props)
	if stroke then
		SquadBasics.new("UIStroke", { Thickness = 2, Color = stroke, Parent = l })
	end
	return l
end

local function pct(v: number): string
	local x = v * 100
	return if math.abs(x - math.floor(x + 0.5)) < 0.05
		then tostring(math.floor(x + 0.5)) .. "%"
		else string.format("%.1f%%", x)
end
local function num(v: number): string
	return if math.abs(v - math.floor(v + 0.5)) < 0.05 then tostring(math.floor(v + 0.5)) else string.format("%.1f", v)
end

-- stat rows of an item at a level: { { label, now, next } }
function SquadBasics.statRows(it: any, lvl: number): { any }
	local rows = {}
	local nxt = math.min(lvl + 1, Config.HeroMaxLevel)
	if it.kind == "General" then
		local a, b = Config.HeroPower(it, lvl), Config.HeroPower(it, nxt)
		for _, st in it.stats do
			local f = st[2]
			local va, vb
			if f == "pct" then
				va, vb = pct(a), pct(b)
			elseif f == "+pct" then
				va, vb = "+" .. pct(a), "+" .. pct(b)
			elseif f == "-pct" then
				va, vb = "-" .. pct(a), "-" .. pct(b)
			elseif f == "-halfpct" then
				va, vb = "-" .. pct(a * 0.5), "-" .. pct(b * 0.5)
			elseif f == "dur" then
				va, vb = tostring(it.duration) .. "s", tostring(it.duration) .. "s"
			elseif f == "cd" then
				va, vb = tostring(it.cooldown) .. "s", tostring(it.cooldown) .. "s"
			elseif f == "secs" then
				va, vb = string.format("%.1fs", a), string.format("%.1fs", b)
			elseif f == "num" then
				va, vb = num(a), num(b)
			else
				va, vb = f, f
			end
			rows[#rows + 1] = { st[1], va, vb }
		end
	elseif it.stat ~= "" then
		local a, b = Config.ItemValue(it, lvl), Config.ItemValue(it, nxt)
		local f = it.fmt
		local va, vb
		if f == "+pct" then
			va, vb = "+" .. pct(a), "+" .. pct(b)
		elseif f == "-pct" then
			va, vb = "-" .. pct(a), "-" .. pct(b)
		elseif f == "pct" then
			va, vb = pct(a), pct(b)
		elseif f == "+int" then
			va, vb = "+" .. math.floor(a), "+" .. math.floor(b)
		elseif f == "sec" then
			va, vb = string.format("%.2fs", a), string.format("%.2fs", b)
		else
			va, vb = num(a), num(b)
		end
		rows[#rows + 1] = { it.stat, va, vb }
	end
	return rows
end

function SquadBasics.owned(id: string): any
	return (SquadBasics.ctx.profile().Heroes or {})[id]
end
function SquadBasics.equippedId(kind: string): string
	local p = SquadBasics.ctx.profile()
	return if kind == "General" then p.Char elseif kind == "Unit" then p.Unit else p.Base
end
function SquadBasics.myColor(): Color3
	return SquadBasics.ctx.colorById(SquadBasics.ctx.profile().Color)
end

function SquadBasics.closePopup()
	if SquadBasics.popup then
		SquadBasics.popup:Destroy()
	end
	SquadBasics.popup = nil
end

-- card progress bar (cards / needed) or the UPGRADE button with the token price: green when you can
-- pay, grey with "have/need" tokens when you can't
function SquadBasics.progress(parent: Instance, it: any, h: any, height: number, onUpgrade: () -> ())
	local needC, needT = Config.HeroUpgradeCost(h.lvl)
	local maxed = h.lvl >= Config.HeroMaxLevel
	if not maxed and h.cards >= needC then
		local have = SquadBasics.ctx.profile().Tokens or 0
		local can = have >= needT
		local fill = if can then SquadBasics.GREEN else Color3.fromRGB(176, 186, 204)
		local edge = if can then GREEN_DARK else Color3.fromRGB(128, 140, 165)
		local b = SquadBasics.new(
			"TextButton",
			{
				Name = "TutUp_" .. it.id,
				Text = "",
				AutoButtonColor = can,
				Size = UDim2.new(1, 0, 0, height),
				BackgroundColor3 = fill,
				Parent = parent,
			}
		) -- name: the tutorial points here
		SquadBasics.corner(b, 8)
		SquadBasics.new(
			"UIStroke",
			{ Thickness = 2, Color = edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b }
		)
		Art.currency(b, "token", height * 0.7, UDim2.new(0, 4, 0.5, 0), Vector2.new(0, 0.5))
		SquadBasics.text(
			{
				Text = if can then (needT .. "  UPGRADE") else (have .. "/" .. needT),
				Size = UDim2.new(1, -height * 0.8, 0.7, 0),
				Position = UDim2.new(1, -3, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				TextXAlignment = Enum.TextXAlignment.Right,
				Parent = b,
			},
			edge
		)
		b.Activated:Connect(function()
			if can then
				onUpgrade()
			else
				SquadBasics.closePopup()
				SquadBasics.ctx.setTab("Shop")
			end -- not enough tokens: the shop sells them
		end)
		return
	end
	local bar = SquadBasics.new(
		"Frame",
		{ Size = UDim2.new(1, 0, 0, height), BackgroundColor3 = SquadBasics.LOCK_BG, Parent = parent }
	)
	SquadBasics.corner(bar, 7)
	local fill = SquadBasics.new(
		"Frame",
		{
			Size = UDim2.fromScale(if maxed then 1 else math.clamp(h.cards / needC, 0, 1), 1),
			BackgroundColor3 = SquadBasics.GREEN,
			BorderSizePixel = 0,
			Parent = bar,
		}
	)
	SquadBasics.corner(fill, 7)
	Art.currency(bar, "card", height * 1.05, UDim2.new(0, -2, 0.5, 0), Vector2.new(0, 0.5))
	SquadBasics.text(
		{
			Text = if maxed then "MAX" else (h.cards .. "/" .. needC),
			Size = UDim2.new(1, -height, 0.72, 0),
			Position = UDim2.new(0.5, height * 0.45, 0.5, 0),
			AnchorPoint = SquadBasics.CENTER,
			Font = Enum.Font.GothamBold,
			Parent = bar,
		},
		SquadBasics.DARK
	)
end

return SquadBasics
