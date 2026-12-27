--!strict
-- What the parts of the STATS tab share.

local Players = game:GetService("Players")
local Art = require(script.Parent.Parent.Parent.ui.Art)

local StatsBasics: any = {}

StatsBasics.view = {
	tab = "You", -- "You" | "Friends"
	sort = "lv", -- "lv" | "ffa" | "team"
} -- .team = { members = { { id, name, pic } }, host } from the server; .data = { list, pending, t }

StatsBasics.me = Players.LocalPlayer
StatsBasics.WHITE = Color3.new(1, 1, 1)
StatsBasics.DARK = Color3.fromRGB(45, 50, 65)
StatsBasics.MUTED = Color3.fromRGB(109, 127, 165)
StatsBasics.TEAL = Color3.fromRGB(20, 112, 90)
StatsBasics.GREEN = Color3.fromRGB(78, 196, 66)
StatsBasics.BLUE = Color3.fromRGB(58, 163, 224)
StatsBasics.ORANGE = Color3.fromRGB(255, 138, 61)
StatsBasics.OFF = Color3.fromRGB(185, 195, 207)
StatsBasics.MINT = Color3.fromRGB(205, 238, 226)
StatsBasics.LINE = Color3.fromRGB(183, 230, 216)
StatsBasics.GOLD = Color3.fromRGB(255, 210, 60)
StatsBasics.CENTER = Vector2.new(0.5, 0.5)

StatsBasics.ctx = nil :: any
StatsBasics.fetching = false
StatsBasics.polling = false
StatsBasics.pickerGui = nil :: ScreenGui?
StatsBasics.askGui = nil :: ScreenGui?
StatsBasics.queueRow = nil :: Frame?

function StatsBasics.new(class: string, props: { [string]: any }): any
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
function StatsBasics.corner(o: Instance, r: number?)
	StatsBasics.new("UICorner", { CornerRadius = if r then UDim.new(0, r) else UDim.new(1, 0), Parent = o })
end
function StatsBasics.text(props: { [string]: any }, stroke: Color3?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or Enum.Font.FredokaOne
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or StatsBasics.WHITE
	local l = StatsBasics.new("TextLabel", props)
	if stroke then
		StatsBasics.new("UIStroke", { Thickness = 2, Color = stroke, Parent = l })
	end
	return l
end
function StatsBasics.btn(label: string, col: Color3, props: { [string]: any }): TextButton
	props.Text = ""
	props.BackgroundColor3 = col
	props.AutoButtonColor = true
	local b = StatsBasics.new("TextButton", props)
	StatsBasics.corner(b, 10)
	StatsBasics.new(
		"UIStroke",
		{
			Thickness = 2,
			Color = col:Lerp(Color3.new(), 0.25),
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Parent = b,
		}
	)
	StatsBasics.text(
		{
			Name = "Label",
			Text = label,
			Size = UDim2.fromScale(0.86, 0.6),
			Position = UDim2.fromScale(0.5, 0.5),
			AnchorPoint = StatsBasics.CENTER,
			Parent = b,
		},
		col:Lerp(Color3.new(), 0.35)
	)
	return b
end
function StatsBasics.tip(t: string)
	if StatsBasics.ctx then
		StatsBasics.ctx.showTip(t)
	end
end

-- a round picture with a white ring
function StatsBasics.bubble(
	parent: Instance,
	size: UDim2,
	pos: UDim2,
	picId: string?,
	userId: number?,
	ring: Color3?
): Frame
	local f = StatsBasics.new(
		"Frame",
		{
			Size = size,
			SizeConstraint = Enum.SizeConstraint.RelativeYY,
			Position = pos,
			AnchorPoint = StatsBasics.CENTER,
			BackgroundColor3 = StatsBasics.WHITE,
			Parent = parent,
		}
	)
	StatsBasics.corner(f)
	StatsBasics.new("UIStroke", { Thickness = 3, Color = ring or StatsBasics.WHITE, Parent = f })
	local img = Art.pic(f, picId, userId)
	img.Size = UDim2.fromScale(0.94, 0.94)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.AnchorPoint = StatsBasics.CENTER
	return f
end

function StatsBasics.myStats(): any
	local p = StatsBasics.ctx.profile()
	return { lv = p.Level or 1, ffa = p.FfaWins or 0, team = p.TeamWins or 0, pic = p.Pic or "" }
end
function StatsBasics.inTeam(uid: number): boolean
	for _, m in (StatsBasics.view.team and StatsBasics.view.team.members or {}) do
		if m.id == uid then
			return true
		end
	end
	return false
end

return StatsBasics
