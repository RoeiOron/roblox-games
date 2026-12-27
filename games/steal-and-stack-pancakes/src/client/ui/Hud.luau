--!strict
-- Everything that is always on screen: money, stack, plate, menu, timers and the bars at the bottom.
-- The middle of the screen stays empty, so the game is visible on a phone.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local CarryingSettings = require(Shared.settings.Carrying)
local EventSettings = require(Shared.settings.Events)
local PancakeSettings = require(Shared.settings.Pancakes)
local PlateSettings = require(Shared.settings.Plates)
local Characters = require(Shared.logic.Characters)
local Format = require(Shared.logic.Format)
local MovementMath = require(Shared.logic.MovementMath)

local Client = script.Parent.Parent
local SoundEffects = require(Client.audio.SoundEffects)
local PlayerStats = require(Client.ui.PlayerStats)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)
local PlateFinder = require(Client.world.PlateFinder)

local Remotes = ReplicatedStorage.Remotes
local BuyPassRemote = Remotes.BuyPass :: RemoteEvent

local Hud = {}

local player = Players.LocalPlayer
local gui = Screen.gui
local WHITE = Color3.new(1, 1, 1)

-- money, stack and plate (top left)

local money = Widgets.card(gui, "Money", UDim2.fromOffset(300, 104), UDim2.fromOffset(14, 44))
money.BackgroundColor3 = Theme.BUTTER
Widgets.stroke(money, Theme.BORDER, 4)
local coinsLabel = Widgets.label(money, "Coins", "$0", UDim2.new(1, -20, 0, 56), UDim2.fromOffset(12, 4), 50, WHITE)
Widgets.outline(coinsLabel, 3)
local rateLabel = Widgets.label(
	money,
	"Rate",
	"+0 / s",
	UDim2.new(1, -20, 0, 30),
	UDim2.fromOffset(14, 64),
	24,
	Color3.fromRGB(150, 255, 160)
)
Widgets.outline(rateLabel, 2)
local rebirthBadge = Widgets.label(
	money,
	"Rebirth",
	"",
	UDim2.fromOffset(100, 30),
	UDim2.new(1, -110, 0, 64),
	20,
	Color3.fromRGB(200, 130, 20),
	Enum.TextXAlignment.Right
)

local headChip = Widgets.card(gui, "Head", UDim2.fromOffset(300, 58), UDim2.fromOffset(14, 154))
local stackLabel =
	Widgets.label(headChip, "Stack", "🥞 0 on your head", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(12, 3), 22)
local reachLabel =
	Widgets.label(headChip, "Reach", "", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(12, 32), 15, Theme.MUTED)
local plateChip = Widgets.card(gui, "Plate", UDim2.fromOffset(300, 58), UDim2.fromOffset(14, 218))
local plateLabel =
	Widgets.label(plateChip, "Slots", "🍽 0/5 slots · +0/s", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(12, 3), 22)
local SELL_HINT = if Screen.isTouch then "tap a plate pancake to sell it" else "Q sell 1 · R sell all"
local plateHint =
	Widgets.label(plateChip, "Hint", "", UDim2.new(1, -20, 0, 20), UDim2.fromOffset(12, 32), 14, Theme.MUTED)

-- menu buttons (left)

local MENU = {
	{ key = "shop", icon = "💎", text = "SHOP" },
	{ key = "index", icon = "📖", text = "INDEX" },
	{ key = "quests", icon = "📋", text = "QUESTS" },
	{ key = "rebirth", icon = "✨", text = "REBIRTH" },
}
Hud.menuButtons = {} :: { [string]: TextButton }
Hud.menuCounts = {} :: { [string]: TextLabel } -- the small text under each button
for i, m in ipairs(MENU) do
	local b = Widgets.button(
		gui,
		"Menu_" .. m.key,
		"",
		UDim2.fromOffset(110, 96),
		UDim2.fromOffset(14, 290 + (i - 1) * 104),
		Theme.BUTTER
	)
	Widgets.stroke(b, Theme.BORDER, 4)
	local ic = Widgets.label(
		b,
		"Icon",
		m.icon,
		UDim2.new(1, 0, 0, 50),
		UDim2.fromOffset(0, 4),
		44,
		Theme.BROWN,
		Enum.TextXAlignment.Center
	)
	ic.ZIndex = 2
	local t = Widgets.label(
		b,
		"Text",
		m.text,
		UDim2.new(1, 0, 0, 24),
		UDim2.fromOffset(0, 52),
		22,
		WHITE,
		Enum.TextXAlignment.Center
	)
	t.ZIndex = 2
	Widgets.outline(t, 2)
	local sub = Widgets.label(
		b,
		"Sub",
		"",
		UDim2.new(1, 0, 0, 18),
		UDim2.fromOffset(0, 76),
		15,
		WHITE,
		Enum.TextXAlignment.Center
	)
	sub.ZIndex = 2
	Widgets.outline(sub, 1.5)
	Hud.menuButtons[m.key] = b
	Hud.menuCounts[m.key] = sub
end

-- timers (top right)

local function timerLabel(name: string, y: number, color: Color3): TextLabel
	local l = Widgets.label(
		gui,
		name,
		"",
		UDim2.fromOffset(420, 24),
		UDim2.new(1, -434, 0, y),
		18,
		color,
		Enum.TextXAlignment.Right
	)
	l.TextStrokeColor3 = Theme.BROWN
	l.TextStrokeTransparency = 0.2
	return l
end
local timers = timerLabel("Timers", 48, Theme.CREAM)

type EventTimer = { label: TextLabel, color: Color3, icon: string, name: string, openAttr: string, nextAttr: string }
local EVENT_TIMERS: { EventTimer } = {
	{
		label = timerLabel("Legendary", 74, Color3.fromRGB(255, 200, 60)),
		color = Color3.fromRGB(255, 200, 60),
		icon = "👑",
		name = "Legendary",
		openAttr = "LegendaryOpenUntil",
		nextAttr = "LegendaryAt",
	},
	{
		label = timerLabel("Mythic", 100, Color3.fromRGB(255, 120, 255)),
		color = Color3.fromRGB(255, 120, 255),
		icon = "💜",
		name = "Mythic",
		openAttr = "MythicOpenUntil",
		nextAttr = "MythicAt",
	},
}

-- prompts and bars (bottom)

local prompt = Widgets.label(
	gui,
	"Prompt",
	"",
	UDim2.new(0, 760, 0, 34),
	UDim2.new(0.5, -380, 1, -156),
	24,
	WHITE,
	Enum.TextXAlignment.Center
)
prompt.TextStrokeColor3 = Theme.BROWN
prompt.TextStrokeTransparency = 0.1

-- Next to a rival's locked plate: pay to break the lock.
local unlockButton = Widgets.button(
	gui,
	"UnlockButton",
	"🔓 UNLOCK  R$ 39",
	UDim2.fromOffset(280, 54),
	UDim2.new(0.5, -140, 1, -222),
	Theme.ROBUX,
	Theme.CREAM
)
unlockButton.TextSize = 26
Widgets.outline(unlockButton, 2)
Widgets.stroke(unlockButton, Theme.BUY_BORDER, 3)
unlockButton.Visible = false
unlockButton.MouseButton1Click:Connect(function()
	BuyPassRemote:FireServer("UnlockPlate")
end)

local grabBar, grabFill, grabText =
	Widgets.bar(gui, "GrabBar", UDim2.fromOffset(440, 30), UDim2.new(0.5, 0, 1, -164), Theme.BAD, Theme.CREAM)
local heatBar, heatFill, heatText = Widgets.bar(
	gui,
	"HeatBar",
	UDim2.fromOffset(460, 34),
	UDim2.new(0.5, 0, 1, -204),
	Color3.fromRGB(255, 110, 30),
	Color3.fromRGB(255, 140, 40)
)
heatText.TextSize = 20

-- live updates

-- The smallest stack that jumps high enough for a griddle.
local function stackNeededFor(tier: any, rebirths: number): number?
	local needHeight = tier.height + 2.5
	for stack = 0, CarryingSettings.MAX_STACK do
		local jp = MovementMath.jumpPower(stack, rebirths)
		if jp * jp / (2 * workspace.Gravity) >= needHeight then
			return stack
		end
	end
	return nil
end

local function nextTier(stack: number, rebirths: number): (any, number)
	for _, tier in ipairs(PancakeSettings.Tiers) do
		local need = stackNeededFor(tier, rebirths)
		if rebirths < tier.needRebirth then
			return tier, need or tier.needStack
		end
		if need and stack < need then
			return tier, need
		end
	end
	return nil, 0
end

local function reachText(stack: number, rebirths: number): string
	local tier, needed = nextTier(stack, rebirths)
	if not tier then
		return "You can reach every griddle!"
	elseif tier.needRebirth > rebirths then
		return ("%s griddle needs rebirth %d"):format(tier.name, tier.needRebirth)
	end
	return ("%d more to reach the %s griddle"):format(needed - stack, tier.name)
end

local function stackText(stack: number): string
	local carry, stolen = PlayerStats.number("Carry"), PlayerStats.number("Stolen")
	local text = ("🥞 %d on your head"):format(stack)
	if carry > 0 then
		text ..= ("  🎁 %d"):format(carry)
	end
	if stolen > 0 then
		text ..= ("  🥷 %d stolen 🐢-%d"):format(stolen, math.floor(PlayerStats.number("Weight")))
	end
	return text
end

local function refreshStats()
	local rate, stack, rebirths =
		PlayerStats.number("PassiveRate"), PlayerStats.number("Stack"), PlayerStats.number("Rebirths")
	local multiplier = PlayerStats.number("CoinMult")
	coinsLabel.Text = "$" .. Format.short(PlayerStats.number("Coins"))
	rateLabel.Text = ("+%s / s"):format(Format.short(rate))
		.. (if multiplier > 1.001 then ("  x%.2f"):format(multiplier) else "")
	rebirthBadge.Text = if rebirths > 0 then ("✨ %d"):format(rebirths) else ""
	stackLabel.Text = stackText(stack)
	reachLabel.Text = reachText(stack, rebirths)
	plateLabel.Text = ("🍽 %d/%d slots · +%s/s"):format(
		PlayerStats.number("Banked"),
		PlayerStats.number("PlateCapacity"),
		Format.short(rate)
	)
	Hud.menuCounts.index.Text = ("%d/%d"):format(PlayerStats.number("IndexCount"), PlayerStats.number("IndexTotal"))
end

local lastCoins = player:GetAttribute("Coins") or 0
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local c = player:GetAttribute("Coins") or 0
	if c > lastCoins + 5 then
		coinsLabel.TextSize = 50
		TweenService:Create(coinsLabel, TweenInfo.new(0.25, Enum.EasingStyle.Back), { TextSize = 40 }):Play()
		for _ = 1, 5 do
			local coin = Instance.new("TextLabel")
			coin.BackgroundTransparency = 1
			coin.Text = "💰"
			coin.Font = Theme.FONT
			coin.TextSize = 22
			coin.Size = UDim2.fromOffset(28, 28)
			coin.Position = UDim2.fromOffset(60 + math.random(0, 120), 60)
			coin.ZIndex = 5
			coin.Parent = gui
			TweenService:Create(coin, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = coin.Position + UDim2.fromOffset(math.random(-60, 60), -70 - math.random(0, 40)),
				TextTransparency = 1,
				Rotation = math.random(-90, 90),
			}):Play()
			task.delay(0.75, function()
				coin:Destroy()
			end)
		end
	end
	lastCoins = c
end)

local function attributeTime(name: string): number
	return tonumber(workspace:GetAttribute(name)) or 0
end

local function clock(seconds: number): string
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

local function refreshTimers(now: number)
	local luckLeft = attributeTime("LuckUntil") - now
	if luckLeft > 0 then
		timers.Text = ("✨ LUCK x%d  %ds"):format(EventSettings.LUCK_MULT, luckLeft)
	else
		local batch = math.max(0, attributeTime("BeltResetAt") - now)
		local restock = math.max(0, attributeTime("RestockAt") - now)
		timers.Text = ("🥞 New belt batch %s  ·  Restock %s"):format(clock(batch), clock(restock))
	end
	for _, timer in ipairs(EVENT_TIMERS) do
		local openLeft = attributeTime(timer.openAttr) - now
		if openLeft > 0 then
			timer.label.Text = ("%s %s ON THE BELT  %ds"):format(timer.icon, timer.name:upper(), openLeft)
			timer.label.TextColor3 = Theme.BAD
		else
			timer.label.Text = ("%s %s in %s"):format(
				timer.icon,
				timer.name,
				clock(math.max(0, attributeTime(timer.nextAttr) - now))
			)
			timer.label.TextColor3 = timer.color
		end
	end
end

local function refreshHeat()
	local heat = PlayerStats.number("Heat")
	heatBar.Visible = heat > 0.02
	heatFill.Size = UDim2.fromScale(heat, 1)
	heatText.Text = if heat > 0.7
		then "🔥🔥 BURNING! GET OFF THE GRIDDLE!"
		else ("🔥 HOT GRIDDLE  %d%%"):format(math.floor(heat * 100))
	SoundEffects.setSizzle(if heat > 0.02 then heat else 0)
end

local function refreshStealBar(now: number)
	local left = PlayerStats.number("GrabbingUntil") - now
	grabBar.Visible = left > 0
	grabFill.Size = UDim2.fromScale(math.clamp(1 - left / PlateSettings.STEAL_TIME, 0, 1), 1)
	grabText.Text = "STEALING... stay on it!"
end

local function refreshPlateHints(now: number)
	local root = Characters.root(player)
	local mine = PlateFinder.mine()
	local isHome = mine ~= nil and root ~= nil and (mine.Position - root.Position).Magnitude <= PlateSettings.HINT_RANGE
	plateHint.Text = if isHome then SELL_HINT else ""

	local rival, owner = PlateFinder.nearestRival()
	local lockLeft = if rival then PlateFinder.lockedUntil(rival) - now else 0
	unlockButton.Visible = owner ~= nil and lockLeft > 0
	if not owner then
		prompt.Text = ""
	elseif lockLeft > 0 then
		prompt.Text = ("%s's plate is 🔒 locked (%ds)"):format(owner, lockLeft)
	else
		prompt.Text = ("Touch a pancake on %s's plate to STEAL it!"):format(owner)
	end
end

function Hud.init()
	PlayerStats.watch({
		"Coins",
		"PassiveRate",
		"CoinMult",
		"Stack",
		"Carry",
		"Stolen",
		"Weight",
		"Banked",
		"PlateCapacity",
		"Rebirths",
		"IndexCount",
		"IndexTotal",
	}, refreshStats)
	RunService.Heartbeat:Connect(function()
		local now = os.time()
		refreshTimers(now)
		refreshHeat()
		refreshStealBar(now)
		refreshPlateHints(now)
		-- Blue while nobody can hit you.
		stackLabel.TextColor3 = if PlayerStats.number("ImmuneUntil") > now
			then Color3.fromRGB(80, 150, 220)
			else Theme.BROWN
	end)
end

return Hud
