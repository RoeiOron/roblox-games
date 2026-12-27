--!strict
-- The two button bars at the bottom: grow and sell on the ground, sell and boosts while climbing.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local purchase = remotes:WaitForChild("Purchase")
local openWindow = ClientEvents.get("OpenWindow")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local HudParts = require(script.Parent.HudParts)
local ClimbFlag = require(script.Parent.ClimbFlag)
local TopBar = require(script.Parent.TopBar)
local BigButtons = require(script.Parent.BigButtons)

local ActionBars = {}

local GREEN, PURPLE_EVOLVE = Color3.fromRGB(70, 195, 70), Color3.fromRGB(175, 80, 230)
local growB = BigButtons.chunky(BigButtons.mainBar, "GrowButton", 1, GREEN, 280, "🌱")
local sellB = BigButtons.chunky(BigButtons.mainBar, "SellButton", 2, Color3.fromRGB(30, 170, 110), 236, "💸")
local fastB =
	BigButtons.chunky(BigButtons.climbBar, "FastClimbButton", 1, Color3.fromRGB(150, 70, 235), 260, "⚡", "x2")
local climbSellB = BigButtons.chunky(BigButtons.climbBar, "SellButton", 2, Color3.fromRGB(30, 170, 110), 240, "💸")
local cashB = BigButtons.chunky(BigButtons.climbBar, "CashButton", 3, Color3.fromRGB(255, 150, 20), 260, "💰", "x2")

-- Can pay = brighter button, thick glowing GOLD outline that breathes, heavier title outline. Can't
-- pay = the dark cover (dim) as before.
local growReady = false
local growStroke = growB.button:FindFirstChildOfClass("UIStroke")
local growGrad = growB.button:FindFirstChildOfClass("UIGradient")
local growTitleStroke = growB.title:FindFirstChildOfClass("UIStroke")
local function setGrowReady(on: boolean)
	if on == growReady then
		return
	end
	growReady = on
	if growStroke then
		growStroke.Color = on and Color3.fromRGB(255, 225, 60) or Color3.fromRGB(15, 15, 20)
		growStroke.Thickness = on and 6 or 4
	end
	if growGrad then -- brighter (less shading at the bottom) when ready
		growGrad.Color = ColorSequence.new(
			Color3.new(1, 1, 1),
			on and Color3.fromRGB(225, 225, 225) or Color3.fromRGB(180, 180, 180)
		)
	end
	if growTitleStroke then
		growTitleStroke.Thickness = on and 4 or 3
	end
end
RunService.RenderStepped:Connect(function()
	if growReady and growStroke and BigButtons.mainBar.Visible then
		growStroke.Thickness = 6 + 1.5 * math.sin(os.clock() * 5) -- the gold outline breathes
	end
end)

function ActionBars.attr(name: string): number
	return player:GetAttribute(name) or 0
end
function ActionBars.hasPass(key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

ActionBars.autoClimb = false

growB.button.Activated:Connect(function()
	if
		(player:GetAttribute("TreeTier") or 0) >= Config.MaxTier
		and (player:GetAttribute("TreeLevel") or 1) >= Config.MaxLevel
	then
		openWindow:Fire("Replant") -- the max tree: the Replant window (Replant) explains it first
	else
		purchase:FireServer("Grow")
	end
end)
-- Sell: with the Sell Anywhere pass it sells right here (QuickSellService checks the pass),
-- without it the button opens the pass offer
local function canSellHere(): boolean -- same rule as QuickSellService (AFK Farm includes Sell Anywhere)
	return player:GetAttribute("Pass_SellAnywhere") == true or player:GetAttribute("Pass_AutoFarm") == true
end
local function sellPressed()
	if canSellHere() then
		remotes:WaitForChild("QuickSell"):FireServer("Sell")
	else
		openWindow:Fire("Offer", "SellAnywhere")
	end
end
sellB.button.Activated:Connect(sellPressed) -- on the ground
climbSellB.button.Activated:Connect(sellPressed) -- while climbing / on your tree
-- Robux buttons only ASK the server to open the purchase window (server validates)
fastB.button.Activated:Connect(function()
	if not ActionBars.hasPass("FastClimb") then
		openWindow:Fire("Offer", "FastClimb")
	else
		remotes:WaitForChild("SetClimb"):FireServer("X2", ActionBars.attr("FastClimbOff") == 1)
	end
end)
cashB.button.Activated:Connect(function()
	if not ActionBars.hasPass("X2Cash") then
		openWindow:Fire("Offer", "X2Cash")
	end
end)

local onMyTree = false -- updated below; the server checks this too

-- Which bar? Climbing (or standing on top of your tree) -> climbing bar
function ActionBars.updateMode()
	local climbMode = ClimbFlag.climbing or onMyTree
	BigButtons.mainBar.Visible = not climbMode
	BigButtons.climbBar.Visible = climbMode
end

-- Fit the HUD to the screen. Phones (short screens, < 600 px tall): the bottom bar shrinks and sits BETWEEN the left column's chips and the touch
-- Jump button (it used to run under both). Same scale rule in Altitude + QuickSell.
local function hudScale(): number
	return math.clamp(camera.ViewportSize.Y / 620, 0.55, 1)
end
local function touchJump(): GuiObject?
	local tg = player.PlayerGui:FindFirstChild("TouchGui")
	local j = tg and tg.Enabled and tg:FindFirstChild("JumpButton", true)
	return (j and j:IsA("GuiObject") and j.Visible) and j or nil
end
local function fitBars()
	local vs = camera.ViewportSize
	local short = vs.Y < 600
	local hs = short and hudScale() or 1
	if HudParts.gui.AbsoluteSize.X < 50 then -- not on screen yet: plain centered bars
		for _, bar in { BigButtons.mainBar, BigButtons.climbBar } do
			local k = bar == BigButtons.mainBar and BigButtons.MAIN_BAR_SCALE or 1
			bar:FindFirstChildOfClass("UIScale").Scale = math.clamp(
				math.min((vs.X - 24) / bar.Size.X.Offset, hs),
				0.4,
				1
			) * k
		end
		return
	end
	-- room for the bottom bar (absolute x): left = past the left column's chips when they reach
	-- down to the bar, right = before the touch Jump button when it's at the bar's height
	local barTop = HudParts.gui.AbsolutePosition.Y + HudParts.gui.AbsoluteSize.Y - 16 - 82 * hs
	local left, right =
		HudParts.gui.AbsolutePosition.X + 12, HudParts.gui.AbsolutePosition.X + HudParts.gui.AbsoluteSize.X - 12
	local menu = player.PlayerGui:FindFirstChild("SkyTreeMenu")
	local chips = menu and menu:FindFirstChild("LeftColumn") and menu.LeftColumn:FindFirstChild("HintChips")
	if chips then
		for _, c in chips:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and c.AbsolutePosition.Y + c.AbsoluteSize.Y > barTop then
				left = math.max(left, c.AbsolutePosition.X + c.AbsoluteSize.X + 18) -- (+ the Rush chip's "!")
			end
		end
	end
	local jump = touchJump()
	if jump and jump.AbsolutePosition.Y + jump.AbsoluteSize.Y > barTop + 10 then
		right = math.min(right, jump.AbsolutePosition.X - 10)
	end
	local room = math.max(200, right - left)
	for _, bar in { BigButtons.mainBar, BigButtons.climbBar } do
		local k = bar == BigButtons.mainBar and BigButtons.MAIN_BAR_SCALE or 1
		bar:FindFirstChildOfClass("UIScale").Scale = math.clamp(math.min(room / bar.Size.X.Offset, hs), 0.4, 1) * k
		bar.Position = UDim2.new(0, (left + right) / 2 - HudParts.gui.AbsolutePosition.X, 1, -16)
	end
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitBars)
fitBars()
task.spawn(function() -- chips and the Jump button come and go: re-fit once a second (cheap)
	while true do
		task.wait(1)
		fitBars()
	end
end)

local function refresh()
	local coins = ActionBars.attr("Coins")
	local hasTree = ActionBars.attr("TreeTier") >= 1
	local tier = math.max(1, ActionBars.attr("TreeTier"))
	local level = math.max(1, ActionBars.attr("TreeLevel"))
	local def = Config.Trees[tier]
	TopBar.setMoney(coins)

	-- Basket (top bar): red + pulsing + "FULL!" when full
	local cap, count = ActionBars.attr("BagCapacity"), ActionBars.attr("FruitCount")
	local full = count >= cap
	TopBar.basketCount.Text = string.format("%d/%d", count, cap)
	TopBar.basketFull = full
	TopBar.fullSign.Visible = full
	TopBar.basketGrad.Color = full and ColorSequence.new(TopBar.FULL_COLORS[1], TopBar.FULL_COLORS[2])
		or ColorSequence.new(TopBar.BASKET_COLORS[1], TopBar.BASKET_COLORS[2])
	-- what the basket sells for: the server's rules (Config.SellMultiplier: x2 Cash pass + drink,
	-- friends here, Replants +50% each)
	local mult = Config.SellMultiplier(player)
	local worth = ActionBars.attr("FruitValue") * mult
	TopBar.basketValue.Text = "$"
		.. HudParts.fmt(worth)
		.. (mult > 1 and (" (x" .. Config.FormatMult(mult) .. ")") or "")

	-- Sell buttons (ground bar: where the Basket upgrade used to be; climbing bar: where Auto Climb was)
	for _, b in { sellB, climbSellB } do
		if canSellHere() then
			b.title.Text = "Sell Harvest"
			b.sub.Text = count > 0 and ("$" .. HudParts.fmt(worth)) or "basket empty"
			b.dim.Visible = count <= 0
		else
			b.title.Text = "Sell Anywhere"
			b.sub.Text = "no more walking!"
			b.dim.Visible = false
		end
	end

	-- Quiet start: until your first Evolve the bottom bars only show the Robux buttons you already own
	local quiet = Config.IsQuietStart(player)
	sellB.button.Visible = canSellHere() or not quiet
	climbSellB.button.Visible = canSellHere() or not quiet
	fastB.button.Visible = ActionBars.hasPass("FastClimb") or not quiet
	cashB.button.Visible = ActionBars.hasPass("X2Cash") or not quiet

	-- Climbing bar (gamepasses)
	fastB.title.Text = "X2 Climb"
	fastB.sub.Text = ActionBars.hasPass("FastClimb")
			and (ActionBars.attr("FastClimbOff") == 1 and "OFF · tap: ON" or "✔ ON · tap: OFF")
		or "climb 2x faster!"
	cashB.title.Text = "X2 Cash"
	cashB.sub.Text = ActionBars.hasPass("X2Cash") and "✔ ACTIVE" or "double sales!"

	if not hasTree then
		growB.title.Text = "Grow your tree!"
		growB.sub.Text = "press E at your sapling"
		growB.button.BackgroundColor3 = GREEN
		growB.dim.Visible = true
		setGrowReady(false)
		return
	end

	local cost
	if level < Config.MaxLevel then
		cost = Config.GrowCost(tier, level)
		local add = Config.TreeHeight(tier, level + 1) - Config.TreeHeight(tier, level)
		growB.title.Text = string.format("Grow  Lv %d → %d", level, level + 1)
		growB.sub.Text = string.format("+%s · $%s", Config.FormatHeight(add, TopBar.imperial()), HudParts.fmt(cost))
		growB.button.BackgroundColor3 = GREEN
	elseif tier < Config.MaxTier then
		cost = Config.EvolveCost(tier)
		growB.title.Text = "Evolve!"
		-- the next tree stays a MYSTERY until you evolve (EvolveReveal shows it then)
		growB.sub.Text = string.format("❓ ??? Tree · $%s", HudParts.fmt(cost))
		growB.button.BackgroundColor3 = PURPLE_EVOLVE
	else
		-- the max tree: REPLANT (start over with more cash forever)
		growB.title.Text = "🔄 Replant!"
		local nextN = (ActionBars.attr("Replants") or 0) + 1
		growB.sub.Text = string.format(
			"cash x%s · climb +%d%%",
			Config.FormatMult(Config.ReplantMultiplier(nextN)),
			math.floor((Config.ReplantClimbMult(nextN) - 1) * 100 + 0.5)
		)
		growB.button.BackgroundColor3 = Color3.fromRGB(255, 165, 30)
	end
	growB.dim.Visible = cost ~= nil and coins < cost
	setGrowReady(cost == nil or coins >= cost) -- ✅ ready: bold + gold glow (Replant counts as ready)
end

-- Am I on (or high up next to) my own tree? Same rule as ShopService on the server.
local function isOnMyTree(): boolean
	local index = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("SkyTreePlots")
	local plot = index and plots and plots:FindFirstChild("Plot" .. index)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (plot and root) then
		return false
	end
	local c, r, b = plot:GetAttribute("Center"), plot:GetAttribute("TrunkRadius"), plot:GetAttribute("TrunkBottomY")
	if not (c and r and b) then
		return false
	end
	local flat = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude
	return flat < r + 10 and root.Position.Y > b + 6
end
task.spawn(function()
	while true do
		task.wait(0.25)
		local now = isOnMyTree()
		if now ~= onMyTree then
			onMyTree = now
			ActionBars.updateMode()
			refresh()
		end
	end
end)
for _, n in
	{
		"Coins",
		"TreeTier",
		"TreeLevel",
		"ClimbLevel",
		"FruitCount",
		"FruitValue",
		"BagCapacity",
		"Pass_FastClimb",
		"Pass_X2Cash",
		"Pass_RainbowTrail",
		"Replants",
		"BoostCashUntil",
		"FriendBoost",
		"FastClimbOff",
		"Pass_SellAnywhere",
		"Pass_AutoFarm",
	}
do
	player:GetAttributeChangedSignal(n):Connect(refresh)
end
player:GetAttributeChangedSignal("Imperial"):Connect(refresh)
refresh()

-- "+$123" pop when coins go up
local lastCoins = ActionBars.attr("Coins")
player:GetAttributeChangedSignal("Coins"):Connect(function()
	local now = ActionBars.attr("Coins")
	if now > lastCoins then
		local pop = Instance.new("TextLabel")
		pop.BackgroundTransparency = 1
		-- "+$123" appears under the money pill and flies up into it (topGui = screen pixels)
		local s = TopBar.topScale.Scale
		local ap, as = TopBar.money.AbsolutePosition, TopBar.money.AbsoluteSize
		ap += TopBar.GuiService:GetGuiInset() -- (AbsolutePosition starts below Roblox's top bar; topGui doesn't)
		local x = ap.X + as.X / 2
		pop.AnchorPoint = Vector2.new(0.5, 0.5)
		pop.Position = UDim2.fromOffset(x + math.random(-40, 40) * s, ap.Y + as.Y + 34 * s)
		pop.Size = UDim2.fromOffset(240, 36)
		pop.FontFace = Config.FONT
		pop.TextSize = math.floor(30 * math.max(s, 0.6))
		pop.TextColor3 = Color3.fromRGB(255, 225, 70)
		pop.TextStrokeTransparency = 0
		pop.TextXAlignment = Enum.TextXAlignment.Center
		pop.Text = "+$" .. HudParts.fmt(now - lastCoins)
		pop.Parent = TopBar.topGui
		TweenService:Create(
			pop,
			TweenInfo.new(1.2),
			{ Position = UDim2.fromOffset(x, ap.Y + as.Y / 2), TextTransparency = 1, TextStrokeTransparency = 1 }
		):Play()
		task.delay(1.3, function()
			pop:Destroy()
		end)
	end
	lastCoins = now
end)

return ActionBars
