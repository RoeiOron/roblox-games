--!strict
-- What the two windows share.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings)

local RewardsBasics: any = {}

local FONT = Enum.Font.FredokaOne
RewardsBasics.WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
RewardsBasics.DARK = Color3.fromRGB(45, 50, 65)
RewardsBasics.GREEN = Color3.fromRGB(78, 196, 66)
RewardsBasics.GOLD = Color3.fromRGB(255, 200, 50)
RewardsBasics.CENTER = Vector2.new(0.5, 0.5)
RewardsBasics.R_PX = 150 -- wheel radius (virtual canvas pixels)

RewardsBasics.ctx = nil :: any
RewardsBasics.player = Players.LocalPlayer
RewardsBasics.btn = nil :: any
RewardsBasics.btnBadge = nil :: any
RewardsBasics.btnSub = nil :: any
RewardsBasics.overlay = nil :: TextButton?
RewardsBasics.disc = nil :: CanvasGroup?
RewardsBasics.statusLbl = nil :: TextLabel?
RewardsBasics.spinBtn = nil :: TextButton?
RewardsBasics.buyBtn = nil :: TextButton?
RewardsBasics.spinning = false
local profAt = os.clock() -- when the current profile table arrived (PlayToday keeps counting locally)
local lastProf: any = nil
RewardsBasics.dailyPop = nil :: Frame?

function RewardsBasics.new(class: string, props: { [string]: any }): any
	local o = Instance.new(class)
	for k, v in props do
		if k ~= "Parent" then
			(o :: any)[k] = v
		end
	end
	if props.Parent then
		o.Parent = props.Parent
	end
	return o
end
function RewardsBasics.corner(o: Instance, r: number)
	RewardsBasics.new("UICorner", { CornerRadius = UDim.new(0, r), Parent = o })
end
function RewardsBasics.text(props: { [string]: any }, stroke: Color3?): TextLabel
	props.BackgroundTransparency = 1
	props.Font = props.Font or FONT
	props.TextScaled = true
	props.TextColor3 = props.TextColor3 or RewardsBasics.WHITE
	local l = RewardsBasics.new("TextLabel", props)
	if stroke then
		RewardsBasics.new("UIStroke", { Thickness = 2, Color = stroke, Parent = l })
	end
	return l
end
function RewardsBasics.bigButton(label: string, color: Color3, props: { [string]: any }): TextButton
	props.Text = label
	props.Font = FONT
	props.TextScaled = true
	props.TextColor3 = RewardsBasics.WHITE
	props.BackgroundColor3 = color
	props.AutoButtonColor = true
	local b = RewardsBasics.new("TextButton", props)
	RewardsBasics.corner(b, 14)
	RewardsBasics.new(
		"UIStroke",
		{ Thickness = 3, Color = color:Lerp(BLACK, 0.3), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b }
	)
	RewardsBasics.new(
		"UIPadding",
		{
			PaddingTop = UDim.new(0.16, 0),
			PaddingBottom = UDim.new(0.16, 0),
			PaddingLeft = UDim.new(0, 8),
			PaddingRight = UDim.new(0, 8),
			Parent = b,
		}
	)
	return b
end

local function today(): number
	return os.time() // 86400
end

-- wheel state from the profile: free spin ready? minutes played today, bought spins
function RewardsBasics.state(): (boolean, number, number, boolean)
	local p = RewardsBasics.ctx.getProfile()
	if p ~= lastProf then
		lastProf, profAt = p, os.clock()
	end
	local played = if p.PlayDay == today() then (p.PlayToday or 0) + (os.clock() - profAt) else (os.clock() - profAt)
	local freeUsed = p.FreeSpinDay == today()
	local free = not freeUsed and played >= Config.Wheel.FreeAfter
	return free, played, p.Spins or 0, freeUsed
end
-- seconds left -> "29:41" (or "1:05:00")
function RewardsBasics.clock(sec: number): string
	sec = math.max(0, math.ceil(sec))
	local h, mm, ss = sec // 3600, (sec % 3600) // 60, sec % 60
	return if h > 0 then string.format("%d:%02d:%02d", h, mm, ss) else string.format("%d:%02d", mm, ss)
end
function RewardsBasics.unlocked(): boolean
	return (RewardsBasics.ctx.getProfile().Level or 1) >= (Config.Unlocks.Wheel or 5)
end
function RewardsBasics.paidAllowed(): boolean
	return RewardsBasics.player:GetAttribute("NoPaidRandom") == false
end

-- reward picture: coin / gem / token art, or a pack / jackpot glyph
function RewardsBasics.rewardIcon(parent: Instance, r: any, size: number): GuiObject
	local kinds = { Coins = "coin", Gems = "gem", Tokens = "token" }
	if kinds[r.kind] then
		local f = RewardsBasics.new(
			"Frame",
			{ Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Parent = parent }
		)
		RewardsBasics.ctx.Art.currency(f, kinds[r.kind], size, UDim2.fromScale(0.5, 0.5), RewardsBasics.CENTER)
		return f
	end
	local pk = Config.Pack(r.id)
	return RewardsBasics.text(
		{
			Text = if r.kind == "Jackpot" then "\u{2605}" else "\u{1F4E6}",
			Size = UDim2.fromOffset(size, size),
			Font = Enum.Font.BuilderSansBold,
			TextColor3 = if r.kind == "Jackpot"
				then RewardsBasics.GOLD
				else (if pk then pk.color else RewardsBasics.WHITE),
			Parent = parent,
		},
		nil
	)
end
function RewardsBasics.shortText(r: any): string
	if r.kind == "Pack" then
		return "PACK"
	end
	if r.kind == "Jackpot" then
		return ""
	end
	return tostring(r.n)
end

-- a big toast in the middle that pops and fades
function RewardsBasics.toast(msg: string, color: Color3)
	local l = RewardsBasics.text(
		{
			Text = msg,
			Size = UDim2.fromOffset(460, 54),
			Position = UDim2.fromScale(0.5, 0.42),
			AnchorPoint = RewardsBasics.CENTER,
			TextColor3 = color,
			ZIndex = 90,
			Parent = RewardsBasics.ctx.uiRoot,
		},
		RewardsBasics.DARK
	)
	local sc = RewardsBasics.new("UIScale", { Scale = 0.3, Parent = l })
	TweenService:Create(sc, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.2, function()
		TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then
			TweenService:Create(st, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
		task.delay(0.6, function()
			l:Destroy()
		end)
	end)
end

return RewardsBasics
