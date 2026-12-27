--!strict
-- The goal list: what to do next, and the arrow to it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local HudParts = require(script.Parent.HudParts)
local TopBar = require(script.Parent.TopBar)
local Messages = require(script.Parent.Messages)

local GoalTracker: any = {}

-- Fruit tracker (right side) — replaced by the Fruit Meter in the next step
-- FRUIT PANEL (right side): a chunky card like the rest of the HUD. Each fruit is a
-- colored pill (fruit-colored ball, name, weight, height); Golden / Rainbow fruit get a
-- shiny background so they stand out. Tap a pill = your character goes and picks it.
local FP = Config.FruitPanel
local small = false -- phone-sized screen: fewer rows and no hint line
local collapsed = false -- tap the title tab to fold the panel away (more room on phones)
local onScreenChanged: () -> () = function() end -- set once the panel is built (below)
local tracker = Instance.new("Frame")
tracker.Name = "FruitTracker"
tracker.AnchorPoint = Vector2.new(1, 0.5)
tracker.Position = UDim2.new(1, -10, 0.47, 0)
tracker.Size = UDim2.fromOffset(FP.Width, 0)
tracker.AutomaticSize = Enum.AutomaticSize.Y
tracker.BackgroundColor3 = Color3.new(1, 1, 1)
tracker.Parent = HudParts.gui
HudParts.corner(tracker, 16)
HudParts.stroke(tracker, Color3.fromRGB(15, 15, 22), 3)
do
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.fromRGB(70, 175, 70), Color3.fromRGB(30, 105, 45))
	g.Parent = tracker
	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = tracker
	local trackerScale = Instance.new("UIScale")
	trackerScale.Parent = tracker
	local function fitTracker()
		-- shrink with the SMALLER side, so narrow and short screens both get a small panel
		local vs = camera.ViewportSize
		trackerScale.Scale = math.clamp(math.min(vs.Y / FP.RefY, vs.X / FP.RefX), FP.MinScale, FP.MaxScale)
		-- phones: a bit lower, so its title tab clears the boost-ad labels (x2 Luck / Vault).
		-- Right of it: the altitude meter hugs the screen edge; Altitude sets PanelRight = how far from
		-- the right edge this panel has to stay.
		local alt = player.PlayerGui:FindFirstChild("SkyTreeAltitude")
		local meter = alt and alt:FindFirstChild("AltitudeMeter")
		local pr = (meter and meter:GetAttribute("PanelRight")) or 10
		if vs.Y < 600 then
			-- phones: up in the top-right corner, right under the boost ads (x2 Luck / Gold Rush / Vault), next to
			-- the meter
			local menuGui = player.PlayerGui:FindFirstChild("SkyTreeMenu")
			local ads = menuGui and menuGui:FindFirstChild("BoostAds")
			local top = (ads and ads.Visible and ads.AbsoluteSize.Y > 0)
					and (ads.AbsolutePosition.Y + ads.AbsoluteSize.Y - HudParts.gui.AbsolutePosition.Y + 20)
				or math.floor(vs.Y * 0.2)
			tracker.AnchorPoint = Vector2.new(1, 0)
			tracker.Position = UDim2.new(1, -pr, 0, top)
		else
			tracker.AnchorPoint = Vector2.new(1, 0.5)
			tracker.Position = UDim2.new(1, -pr, 0.47, 0)
		end
		local nowSmall = vs.Y < FP.SmallScreenY
		if nowSmall ~= small then
			small = nowSmall
			onScreenChanged()
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitTracker)
	fitTracker()
	task.spawn(function() -- the boost ads (phones: the panel sits under them) come and go: re-fit now and then
		while true do
			task.wait(2)
			fitTracker()
		end
	end)
	task.spawn(function()
		local alt = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeAltitude", 30)
		local meter = alt and alt:WaitForChild("AltitudeMeter", 10)
		if meter then
			meter:GetAttributeChangedSignal("PanelRight"):Connect(fitTracker)
			fitTracker()
		end
	end)
end
-- header tab sticking out of the top
local titleTab = Instance.new("Frame")
titleTab.AnchorPoint = Vector2.new(0.5, 0.5)
titleTab.Position = UDim2.new(0.5, 0, 0, 2)
titleTab.Size = UDim2.fromOffset(176, 32)
titleTab.BackgroundColor3 = Color3.new(1, 1, 1)
titleTab.ZIndex = 3
titleTab.Parent = tracker
HudParts.corner(titleTab, 12)
HudParts.stroke(titleTab, Color3.fromRGB(15, 15, 22), 3)
do
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.fromRGB(255, 120, 90), Color3.fromRGB(220, 40, 60))
	g.Parent = titleTab
end
local title = Instance.new("TextButton") -- a button: tap = fold / unfold the panel
title.Name = "Title"
title.AutoButtonColor = false
title.BackgroundTransparency = 1
title.Size = UDim2.fromScale(1, 1)
title.FontFace = Config.FONT
title.TextSize = 20
title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "🍎 Your Fruit"
title.ZIndex = 4
title.Parent = titleTab
do
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(15, 15, 22)
	s.Thickness = 2.5
	s.Parent = title
end
local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.Position = UDim2.fromOffset(0, 19)
hint.Size = UDim2.new(1, 0, 0, 16)
hint.FontFace = Config.FONT
hint.TextSize = 13
hint.TextColor3 = Color3.fromRGB(230, 255, 210)
hint.Text = "Tap one = auto pick!"
hint.Parent = tracker
local list = Instance.new("Frame")
list.Name = "List"
list.BackgroundTransparency = 1
list.Position = UDim2.fromOffset(8, 38)
list.Size = UDim2.new(1, -16, 0, 0)
list.AutomaticSize = Enum.AutomaticSize.Y
list.Parent = tracker
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 5)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list
-- (AutomaticSize: the panel grows with the list)

-- folded = only the red title tab stays; phones also drop the hint line to save room
local trackerStroke = tracker:FindFirstChildOfClass("UIStroke")
local function applyLayout()
	hint.Visible = not collapsed and not small
	list.Visible = not collapsed
	list.Position = UDim2.fromOffset(8, small and 24 or 38)
	tracker.BackgroundTransparency = collapsed and 1 or 0
	if trackerStroke then
		trackerStroke.Enabled = not collapsed
	end
	title.Text = collapsed and "🍎 Your Fruit ▼" or "🍎 Your Fruit ▲"
end
title.Activated:Connect(function()
	collapsed = not collapsed
	applyLayout()
end)
applyLayout()
task.delay(2, function() -- phones start with the panel folded (tap the red tab to open it)
	local vs = camera.ViewportSize -- (read it a moment later: at the very start it can still be 1x1)
	if vs.Y > 100 and vs.Y < FP.SmallScreenY and not collapsed then
		collapsed = true
		applyLayout()
	end
end)

local mutationColor = {}
for _, m in Config.Mutations do
	mutationColor[m.Name] = m.Color
end

-- AUTO FETCH: tap a fruit in this list -> your character walks to the trunk, climbs to it
-- and picks it up by itself (functions are filled in by the climbing code below)
GoalTracker.fetchTarget = nil :: BasePart?
GoalTracker.afkPauseUntil = 0 -- tapping your target again stops the fetch; AFK Farm waits a moment before the next one
GoalTracker.startFetch = function() end
GoalTracker.stopFetch = function() end

local beam, beamTarget
function GoalTracker.clearBeam()
	if beam then
		beam:Destroy()
		beam = nil
	end
	beamTarget = nil
end
local function guideTo(fruit: BasePart)
	GoalTracker.clearBeam()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local a0 = root:FindFirstChild("GuideAttachment") or Instance.new("Attachment")
	a0.Name = "GuideAttachment"
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Parent = fruit
	local b = Instance.new("Beam")
	b.Attachment0 = a0
	b.Attachment1 = a1
	b.Width0 = 0.6
	b.Width1 = 0.6
	b.FaceCamera = true
	b.Color = ColorSequence.new(fruit.Color)
	b.LightEmission = 1
	b.Parent = fruit
	beam, beamTarget = b, fruit
	fruit.AncestryChanged:Once(GoalTracker.clearBeam)
end

function GoalTracker.getPlot(): Model?
	local index = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("SkyTreePlots")
	return index and plots and plots:FindFirstChild("Plot" .. index) or nil
end

-- tutorial: the first tap on a fruit row ends the "tap a fruit = auto pick" lesson (Guide)
local autoPickTaught = false
local function markAutoPickTaught()
	if autoPickTaught then
		return
	end
	autoPickTaught = true
	local hs = remotes:FindFirstChild("HintSeen")
	if hs then
		hs:FireServer("AutoPick")
	end
end

-- A rebuild while a finger is still on a row destroys that row and the tap is lost (fruit grows / is
-- picked all the time), so rebuilds wait until the press is over.
local rowPressedAt, rebuildQueued = 0, false
function GoalTracker.rebuildTracker()
	if os.clock() - rowPressedAt < 0.6 then
		if not rebuildQueued then
			rebuildQueued = true
			task.delay(0.65, function()
				rebuildQueued = false
				GoalTracker.rebuildTracker()
			end)
		end
		return
	end
	for _, child in list:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local plot = GoalTracker.getPlot()
	local fruits = plot and plot.TreeFruit:GetChildren() or {}
	table.sort(fruits, function(a, b)
		return (a:GetAttribute("Height") or 0) > (b:GetAttribute("Height") or 0)
	end)
	local INKC = Color3.fromRGB(15, 15, 22)
	local function txt(
		parent: Instance,
		s: string,
		size: UDim2,
		pos: UDim2,
		ts: number,
		color: Color3,
		align: Enum.TextXAlignment?
	): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = size
		l.Position = pos
		l.FontFace = Config.FONT
		l.TextSize = ts
		l.TextColor3 = color
		l.TextXAlignment = align or Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = s
		l.ZIndex = 3
		l.Parent = parent
		local st = Instance.new("UIStroke")
		st.Color = INKC
		st.Thickness = 2
		st.Parent = l
		return l
	end
	if #fruits == 0 then
		local empty = txt(
			list,
			"Nothing yet... fruit grows on your tree every few seconds!",
			UDim2.new(1, 0, 0, 36),
			UDim2.new(),
			14,
			Color3.fromRGB(230, 255, 220),
			Enum.TextXAlignment.Center
		)
		empty.TextWrapped = true
		return
	end
	local maxRows = small and FP.RowsSmall or FP.Rows -- the highest (= best) fruit only
	for i, fruit in fruits do
		if i > maxRows then
			break
		end
		local mut = fruit:GetAttribute("Mutation") or ""
		local mystery = fruit:GetAttribute("Mystery") == true -- the rare "?" fruit near the top
		-- the Mystery Fruit is a Model (its ball is the part you walk to and pick)
		local fruitPart = fruit:IsA("Model") and (fruit.PrimaryPart or fruit:FindFirstChildWhichIsA("BasePart"))
			or fruit
		if not fruitPart then
			continue
		end
		local going = fruitPart == GoalTracker.fetchTarget
		local row = Instance.new("TextButton")
		row.Name = "FruitRow" .. i
		row.LayoutOrder = i
		row.Size = UDim2.new(1, 0, 0, FP.RowHeight)
		row.Text = ""
		row.AutoButtonColor = true
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		row.Parent = list
		HudParts.corner(row, 12)
		HudParts.stroke(row, going and Color3.fromRGB(255, 255, 120) or INKC, going and 3 or 2)
		-- background: plain / golden / rainbow
		local g = Instance.new("UIGradient")
		if mystery then
			g.Rotation = 0
			g.Color = ColorSequence.new(Color3.fromRGB(190, 90, 255), Color3.fromRGB(255, 110, 200))
		elseif mut == "Rainbow" then
			g.Rotation = 0
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 110, 110)),
				ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 210, 90)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 230, 120)),
				ColorSequenceKeypoint.new(0.75, Color3.fromRGB(100, 180, 255)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 120, 255)),
			})
		elseif mut ~= "" then
			local c = mutationColor[mut] or Color3.fromRGB(255, 210, 60)
			g.Rotation = 90
			g.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.35), c:Lerp(Color3.new(0, 0, 0), 0.15))
		elseif going then
			g.Rotation = 90
			g.Color = ColorSequence.new(Color3.fromRGB(120, 230, 110), Color3.fromRGB(50, 160, 60))
		else
			g.Rotation = 90
			g.Color = ColorSequence.new(Color3.fromRGB(60, 70, 95), Color3.fromRGB(35, 40, 60))
		end
		g.Parent = row
		-- fruit ball in its real color, with a shine
		local ball = Instance.new("Frame")
		ball.AnchorPoint = Vector2.new(0, 0.5)
		ball.Position = UDim2.new(0, 4, 0.5, 0)
		ball.Size = UDim2.fromOffset(28, 28)
		ball.BackgroundColor3 = fruitPart.Color
		ball.ZIndex = 2
		ball.Parent = row
		HudParts.corner(ball, 14)
		HudParts.stroke(ball, INKC, 2)
		local shine = Instance.new("Frame")
		shine.Position = UDim2.fromOffset(6, 4)
		shine.Size = UDim2.fromOffset(8, 6)
		shine.BackgroundColor3 = Color3.new(1, 1, 1)
		shine.BackgroundTransparency = 0.3
		shine.ZIndex = 3
		shine.Parent = ball
		HudParts.corner(shine, 4)
		if mystery then
			txt(
				ball,
				"?",
				UDim2.fromScale(1, 1),
				UDim2.new(),
				20,
				Color3.fromRGB(255, 225, 60),
				Enum.TextXAlignment.Center
			)
		elseif mut ~= "" then
			txt(
				ball,
				mut == "Rainbow" and "🌈" or "✨",
				UDim2.fromOffset(14, 14),
				UDim2.fromOffset(15, -5),
				12,
				Color3.new(1, 1, 1)
			)
		end
		local name = (mut ~= "" and fruit.Name:find(mut, 1, true) == nil) and (mut .. " " .. fruit.Name) or fruit.Name
		txt(
			row,
			(going and "👉 " or "") .. name,
			UDim2.new(1, -96, 0, 19),
			UDim2.fromOffset(36, 1),
			16,
			Color3.new(1, 1, 1)
		)
		txt(
			row,
			mystery and "Open it!" or Config.FormatWeight(fruit:GetAttribute("Kg") or 0, TopBar.imperial()),
			UDim2.new(1, -96, 0, 15),
			UDim2.fromOffset(36, 19),
			13,
			Color3.fromRGB(255, 240, 170)
		)
		-- height badge on the right
		local badge = Instance.new("Frame")
		badge.AnchorPoint = Vector2.new(1, 0.5)
		badge.Position = UDim2.new(1, -5, 0.5, 0)
		badge.Size = UDim2.fromOffset(56, 24)
		badge.BackgroundColor3 = Color3.fromRGB(20, 25, 40)
		badge.BackgroundTransparency = 0.25
		badge.ZIndex = 2
		badge.Parent = row
		HudParts.corner(badge, 10)
		txt(
			badge,
			"▲ " .. Config.FormatHeight(fruit:GetAttribute("Height") or 0, TopBar.imperial()),
			UDim2.fromScale(1, 1),
			UDim2.new(),
			13,
			Color3.fromRGB(170, 230, 255),
			Enum.TextXAlignment.Center
		)
		row.InputBegan:Connect(function(input)
			if
				input.UserInputType == Enum.UserInputType.MouseButton1
				or input.UserInputType == Enum.UserInputType.Touch
			then
				rowPressedAt = os.clock()
			end
		end)
		row.Activated:Connect(function()
			rowPressedAt = 0
			markAutoPickTaught()
			-- tap the fruit you're going for (or still have the line to) again = STOP: the line goes
			-- away and the climb to it stops (you keep holding the trunk where you are)
			if GoalTracker.fetchTarget == fruitPart or (GoalTracker.fetchTarget == nil and beamTarget == fruitPart) then
				GoalTracker.stopFetch()
				GoalTracker.clearBeam()
				GoalTracker.afkPauseUntil = os.clock() + 8
				Messages.banner("✋ Stopped going to that fruit", Color3.fromRGB(255, 235, 150), 28)
			else
				guideTo(fruitPart)
				GoalTracker.startFetch(fruitPart)
			end
			GoalTracker.rebuildTracker()
		end)
	end
end

local trackedPlot
local function watchPlot()
	local plot = GoalTracker.getPlot()
	if not plot or plot == trackedPlot then
		return
	end
	trackedPlot = plot
	plot.TreeFruit.ChildAdded:Connect(GoalTracker.rebuildTracker)
	plot.TreeFruit.ChildRemoved:Connect(GoalTracker.rebuildTracker)
	GoalTracker.rebuildTracker()
end
player:GetAttributeChangedSignal("PlotIndex"):Connect(watchPlot)
-- phone <-> big screen (e.g. rotating a tablet): re-pick the row count and hint line
onScreenChanged = function()
	applyLayout()
	GoalTracker.rebuildTracker()
end
onScreenChanged()
task.spawn(function()
	while not GoalTracker.getPlot() do
		task.wait(0.5)
	end
	watchPlot()
end)

return GoalTracker
