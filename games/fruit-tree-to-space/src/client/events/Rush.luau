--!strict
--[[
	the FRUIT RUSH on screen (RushService).

	• NO chip in the left column any more (the column got too full on phones). Instead: server
	heads-ups at 5 min + 1 min (RushService), a big 10-second countdown under the banner for
	everyone, and floor arrows to the World Tree when it starts. The rules card opens by tapping the
	live panel.
	• Live panel (top right): time left + top 3 + your score.
	• "+1" / "+2" pop + ping when you grab a fruit, results card when it ends.
	• Star Fruit gently bob (client only).
	Everything here only DISPLAYS: the server decides pickups, scores and prizes.
]]

local HttpService = game:GetService("HttpService")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local rushRemote = remotes:WaitForChild("Rush")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)
local GOLD = Color3.fromRGB(255, 214, 60)
local SHOW_BEFORE = 5 * 60 -- the countdown chip appears 5 minutes before

local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, max: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2
	s.Parent = l
	return l
end
local function round(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end
local function border(p: Instance, t: number)
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
end

local function state(): string
	return workspace:GetAttribute("RushState") or "Idle"
end
local function top(): { any }
	local ok, t = pcall(HttpService.JSONDecode, HttpService, workspace:GetAttribute("RushTop") or "[]")
	return ok and t or {}
end

-- Chip (left column, made by Menu)
local chip = Instance.new("TextButton")
chip.Name = "RushChip"
chip.Text = ""
chip.Size = UDim2.fromOffset(176, 40)
chip.LayoutOrder = 1
chip.Visible = false
chip.BackgroundColor3 = Color3.fromRGB(255, 170, 30)
round(chip, 12)
border(chip, 3)
local g = Instance.new("UIGradient")
g.Rotation = 90
g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
g.Parent = chip
local chipText = label(chip, "", UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4), 22)
-- the chip is no longer put in the left column: it stays unparented (never shown)
local function guideToTree()
	local guide = ClientEvents.find("GuideTo")
	local tree = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local c = tree and tree:GetAttribute("Center") or Vector3.zero
	if guide then
		guide:Fire(c + Vector3.new(0, 0, 32), "🌟 Fruit Rush", 20)
	end
end
chip.Activated:Connect(guideToTree)

-- "!" on the chip = INFO: what a Fruit Rush is, in a few lines (+ when the next one is)
local infoBtn = Instance.new("TextButton")
infoBtn.Name = "RushInfoButton"
infoBtn.Text = ""
infoBtn.AutoButtonColor = false
infoBtn.AnchorPoint = Vector2.new(0.5, 0.5)
infoBtn.Position = UDim2.new(1, -2, 0, 2) -- on the chip's top-right corner, like the Seed Shop chip's "!"
infoBtn.Size = UDim2.fromOffset(40, 40) -- easy to tap; the red dot inside is smaller
infoBtn.BackgroundTransparency = 1
infoBtn.ZIndex = 3
infoBtn.Parent = chip
do -- the same small red "!" as the Seed Shop chip
	local dot = Instance.new("Frame")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.Position = UDim2.fromScale(0.5, 0.5)
	dot.Size = UDim2.fromOffset(24, 24)
	dot.BackgroundColor3 = Color3.fromRGB(235, 50, 50)
	dot.ZIndex = 3
	dot.Parent = infoBtn
	round(dot, 12)
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(15, 15, 22)
	s.Thickness = 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = dot
	label(dot, "!", UDim2.fromScale(1, 1), UDim2.new(), 20).ZIndex = 4
end

local infoGui = Instance.new("ScreenGui")
infoGui.Name = "SkyTreeRushInfo"
infoGui.ResetOnSpawn = false
infoGui.DisplayOrder = 22 -- above the HUD and the other windows
infoGui.Enabled = false
infoGui.Parent = player:WaitForChild("PlayerGui")
local infoDim = Instance.new("TextButton") -- tap outside the card = close
infoDim.Text = ""
infoDim.AutoButtonColor = false
infoDim.BackgroundColor3 = Color3.new(0, 0, 0)
infoDim.BackgroundTransparency = 0.45
infoDim.Size = UDim2.fromScale(1, 1)
infoDim.Parent = infoGui
local card = Instance.new("Frame")
card.Name = "Card"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.5)
card.Size = UDim2.fromOffset(560, 430)
card.BackgroundColor3 = Color3.fromRGB(40, 32, 70)
card.Parent = infoGui
round(card, 18)
border(card, 4)
local infoScale = Instance.new("UIScale")
infoScale.Parent = card
local head = Instance.new("Frame")
head.Size = UDim2.new(1, 0, 0, 66)
head.BackgroundColor3 = Color3.fromRGB(255, 170, 30)
head.Parent = card
round(head, 18)
do
	local hg = Instance.new("UIGradient")
	hg.Rotation = 90
	hg.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	hg.Parent = head
end
label(head, "🌟 FRUIT RUSH", UDim2.new(1, -96, 1, -16), UDim2.fromOffset(18, 8), 40)
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "Close"
closeBtn.Text = ""
closeBtn.AutoButtonColor = false
closeBtn.AnchorPoint = Vector2.new(1, 0.5)
closeBtn.Position = UDim2.new(1, -12, 0.5, 0)
closeBtn.Size = UDim2.fromOffset(48, 48)
closeBtn.BackgroundColor3 = Color3.fromRGB(230, 60, 60)
closeBtn.Parent = head
round(closeBtn, 12)
border(closeBtn, 3)
label(closeBtn, "X", UDim2.fromScale(1, 1), UDim2.new(), 30)
local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(20, 78)
body.Size = UDim2.new(1, -40, 0, 270)
body.Parent = card
do
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 6)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = body
end
local R = Config.Rush
for i, line in
	{
		string.format("A %s race on the World Tree for everyone in the server!", clock(R.Duration)),
		"⭐ Climb it and grab Star Fruit: +1. Pink Super Stars up high: +2!",
		"🌱 Some stars also land on the ground by the roots.",
		"⚖️ Everyone climbs at the same speed there: no boots, no passes.",
		"💰 Cash for every star. 🏆 The top 3 win extra cash + drinks!",
	}
do
	local l = label(body, line, UDim2.new(1, 0, 0, 0), UDim2.new(), 24)
	l.LayoutOrder = i
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextScaled = false -- the same size on every line; long lines wrap
	l.TextSize = 23 -- (the card shrinks on phones, so this stays readable there)
	l.TextWrapped = true
	l.AutomaticSize = Enum.AutomaticSize.Y
end
local whenText = label(card, "", UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, 352), 22, GOLD)
local goBtn = Instance.new("TextButton")
goBtn.Name = "TakeMeThere"
goBtn.Text = ""
goBtn.AutoButtonColor = false
goBtn.AnchorPoint = Vector2.new(0.5, 1)
goBtn.Position = UDim2.new(0.5, 0, 1, -12)
goBtn.Size = UDim2.fromOffset(260, 46)
goBtn.BackgroundColor3 = Color3.fromRGB(60, 200, 90)
goBtn.Parent = card
round(goBtn, 12)
border(goBtn, 3)
label(goBtn, "🧭 Show me the tree", UDim2.new(1, -16, 1, -10), UDim2.fromOffset(8, 5), 26)

local function whenLine(): string
	local t = workspace:GetServerTimeNow()
	local st = state()
	if st == "Live" then
		return "🔴 LIVE now! " .. clock((workspace:GetAttribute("RushEnds") or t) - t) .. " left"
	end
	local at = workspace:GetAttribute("RushAt") or 0
	if at > t then
		return "Next Fruit Rush in " .. clock(at - t) .. " (one every ~" .. math.floor(R.Interval / 60) .. " min)"
	end
	return "One every ~" .. math.floor(R.Interval / 60) .. " minutes"
end
local function closeInfo()
	infoGui.Enabled = false
end
local function openInfo()
	local vs = camera.ViewportSize
	local fit = math.clamp(
		math.min((vs.X - 20) / 560, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / 430),
		0.45,
		1
	)
	whenText.Text = whenLine()
	infoGui.Enabled = true
	infoScale.Scale = fit * 0.6
	TweenService:Create(infoScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	task.spawn(function()
		while infoGui.Enabled do
			whenText.Text = whenLine()
			task.wait(0.5)
		end
	end)
end
infoBtn.Activated:Connect(openInfo)
closeBtn.Activated:Connect(closeInfo)
infoDim.Activated:Connect(closeInfo)
goBtn.Activated:Connect(function()
	closeInfo()
	guideToTree()
end)

-- Live panel (top right)
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeRush"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 0)
panel.Position = UDim2.new(1, -14, 0, 56)
panel.Size = UDim2.fromOffset(250, 150)
panel.BackgroundColor3 = Color3.fromRGB(40, 32, 70)
panel.BackgroundTransparency = 0.1
panel.Visible = false
panel.Parent = gui
round(panel, 14)
border(panel, 3)
local title = label(panel, "🌟 FRUIT RUSH", UDim2.new(1, -16, 0, 30), UDim2.fromOffset(8, 4), 26, GOLD)
local rows = {}
for i = 1, 3 do
	local r = label(panel, "", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 6 + i * 27), 20)
	r.TextXAlignment = Enum.TextXAlignment.Left
	rows[i] = r
end
local mine = label(panel, "", UDim2.new(1, -20, 0, 24), UDim2.fromOffset(10, 118), 20, Color3.fromRGB(150, 255, 170))
mine.TextXAlignment = Enum.TextXAlignment.Left
-- tap the live panel = the rules card (it used to open from the chip's "!")
panel.Active = true
panel.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		openInfo()
	end
end)

-- ⏱The last 10 seconds: a big countdown for everyone, then "GO!" + floor arrows to the tree
local countGui = Instance.new("ScreenGui")
countGui.Name = "SkyTreeRushCountdown"
countGui.ResetOnSpawn = false
countGui.IgnoreGuiInset = true
countGui.DisplayOrder = 29
countGui.Parent = player:WaitForChild("PlayerGui")
local countLabel = Instance.new("TextLabel")
countLabel.AnchorPoint = Vector2.new(0.5, 0.5)
countLabel.BackgroundTransparency = 1
countLabel.Size = UDim2.fromOffset(640, 70)
countLabel.FontFace = Config.FONT
countLabel.TextScaled = true
countLabel.TextColor3 = GOLD
countLabel.Visible = false
countLabel.Parent = countGui
do
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.Parent = countLabel
end
local countScale = Instance.new("UIScale")
countScale.Parent = countLabel
local countSound = Instance.new("Sound")
countSound.SoundId = "rbxasset://sounds/electronicpingshort.wav"
countSound.Volume = 0.3
countSound.Parent = countGui
local lastShown = -1
local goUntil = 0
local guidedFor = 0
RunService.Heartbeat:Connect(function()
	local t = workspace:GetServerTimeNow()
	local vs = camera.ViewportSize
	local s = math.clamp(math.min((vs.X - 20) / 660, vs.Y / 900), 0.45, 1)
	-- just under where the banners stop (~22% of the screen): the middle stays clear
	countLabel.Position = UDim2.new(0.5, 0, 0, math.floor(math.clamp(vs.Y * 0.22, 56, 240) + 90 * s))
	local at = workspace:GetAttribute("RushAt") or 0
	local left = at - t
	local st = state()
	if st ~= "Live" and left > 0 and left <= 10 then
		local n = math.ceil(left)
		countLabel.Text = "🌟 FRUIT RUSH IN " .. n
		countLabel.TextColor3 = n <= 3 and Color3.fromRGB(255, 110, 90) or GOLD
		countLabel.Visible = true
		if n ~= lastShown then -- pop on every new second
			lastShown = n
			countScale.Scale = s * 1.35
			TweenService:Create(countScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = s }):Play()
			if player:GetAttribute("SfxOff") ~= 1 then
				countSound.PlaybackSpeed = n <= 3 and 1.25 or 1
				countSound:Play()
			end
		end
		goUntil = 0
	elseif st == "Live" and goUntil == 0 and left > -3 then
		goUntil = os.clock() + 1.8
		countLabel.Text = "🌟 GO! Climb the World Tree!"
		countLabel.TextColor3 = Color3.fromRGB(120, 255, 140)
		countLabel.Visible = true
		countScale.Scale = s * 1.35
		TweenService:Create(countScale, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = s }):Play()
	elseif goUntil > 0 and os.clock() < goUntil then
		-- keep "GO!" up for a moment
	else
		countLabel.Visible = false
		lastShown = -1
		if st ~= "Live" then
			goUntil = 0
		end
	end
	-- the rush started: floor arrows to the World Tree (once per rush, if you're not there yet)
	if st == "Live" and guidedFor ~= at then
		guidedFor = at
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local tree = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
		local c = tree and tree:GetAttribute("Center")
		if
			root
			and typeof(c) == "Vector3"
			and Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude > 60
		then
			guideToTree()
		end
	end
end)
-- smaller on short (phone) screens
local panelScale = Instance.new("UIScale")
panelScale.Parent = panel
local function fitPanel()
	panelScale.Scale = math.clamp(camera.ViewportSize.Y / 760, 0.55, 1)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fitPanel)
fitPanel()
local MEDALS = { "🥇", "🥈", "🥉" }

local function refreshPanel()
	local t = top()
	local myRank
	for i = 1, 3 do
		local row = t[i]
		rows[i].Text = row and string.format("%s %s · %d", MEDALS[i], row.n, row.s) or (MEDALS[i] .. " —")
		rows[i].TextColor3 = row and row.id == player.UserId and Color3.fromRGB(150, 255, 170) or Color3.new(1, 1, 1)
		if row and row.id == player.UserId then
			myRank = i
		end
	end
	local score = player:GetAttribute("RushScore") or 0
	mine.Text = string.format("You: %d ⭐%s", score, myRank and ("  (#" .. myRank .. ")") or "")
end
workspace:GetAttributeChangedSignal("RushTop"):Connect(refreshPanel)
player:GetAttributeChangedSignal("RushScore"):Connect(refreshPanel)

-- Every half second: chip text, panel title, visibility
task.spawn(function()
	while true do
		local t = workspace:GetServerTimeNow()
		local s = state()
		if s == "Live" then
			local left = (workspace:GetAttribute("RushEnds") or t) - t
			chip.Visible = true
			chipText.Text = string.format("🌟 RUSH %s · You %d", clock(left), player:GetAttribute("RushScore") or 0)
			title.Text = "🌟 FRUIT RUSH " .. clock(left)
			if not panel.Visible then
				panel.Visible = true
				refreshPanel()
			end
		else
			panel.Visible = false
			local left = (workspace:GetAttribute("RushAt") or 0) - t
			chip.Visible = left > 0 and left <= SHOW_BEFORE
			chipText.Text = "🌟 Fruit Rush in " .. clock(left)
		end
		task.wait(0.5)
	end
end)

-- Grab feedback: "+1" floating up where the fruit was, and a ping
local ping = Instance.new("Sound")
ping.SoundId = "rbxasset://sounds/electronicpingshort.wav"
ping.Volume = 0.35
ping.Parent = gui

local function popText(pos: Vector3, points: number)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = pos
	anchor.Parent = workspace
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 50)
	bb.AlwaysOnTop = true
	bb.Parent = anchor
	local l = label(
		bb,
		"+" .. points .. " ⭐",
		UDim2.fromScale(1, 1),
		UDim2.new(),
		40,
		points >= 2 and Color3.fromRGB(255, 130, 230) or GOLD
	)
	TweenService:Create(anchor, TweenInfo.new(0.9), { Position = pos + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.9), { TextTransparency = 1 }):Play()
	task.delay(1, function()
		anchor:Destroy()
	end)
end

-- Results card
-- not in the middle any more: the lower part of the screen, just above the bottom buttons, scaled to
-- the screen, gone after 6 s (tap it to close sooner)
local card = Instance.new("Frame")
card.AnchorPoint = Vector2.new(0.5, 1)
card.Position = UDim2.new(0.5, 0, 1, -110)
card.Size = UDim2.fromOffset(420, 290)
card.BackgroundColor3 = Color3.fromRGB(40, 32, 70)
card.Visible = false
card.Parent = gui
round(card, 18)
border(card, 4)
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local head = label(card, "", UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 10), 36, GOLD)
local sub = label(card, "", UDim2.new(1, -20, 0, 28), UDim2.fromOffset(10, 56), 24)
local prizeL = label(card, "", UDim2.new(1, -20, 0, 26), UDim2.fromOffset(10, 88), 22, Color3.fromRGB(150, 255, 170))
local topRows = {}
for i = 1, 3 do
	topRows[i] = label(card, "", UDim2.new(1, -60, 0, 24), UDim2.fromOffset(30, 120 + i * 26), 20)
	topRows[i].TextXAlignment = Enum.TextXAlignment.Left
end
local nextL = label(card, "", UDim2.new(1, -20, 0, 22), UDim2.fromOffset(10, 230), 18, Color3.fromRGB(210, 205, 230))
local ok = Instance.new("TextButton")
ok.AnchorPoint = Vector2.new(0.5, 1)
ok.Position = UDim2.new(0.5, 0, 1, 26)
ok.Size = UDim2.fromOffset(140, 44)
ok.BackgroundColor3 = Color3.fromRGB(60, 200, 80)
ok.Text = ""
ok.Parent = card
round(ok, 12)
border(ok, 3)
label(ok, "OK", UDim2.fromScale(1, 1), UDim2.new(), 26)
local shownAt = 0
ok.Activated:Connect(function()
	card.Visible = false
end)
card.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		card.Visible = false -- tap anywhere on it = close
	end
end)

local function showResult(info)
	if info.rank then
		if info.podium and info.rank <= 3 then
			head.Text = MEDALS[info.rank] .. " You placed #" .. info.rank .. "!"
		else
			head.Text = "🌟 Fruit Rush over!"
		end
		sub.Text = string.format(
			"You grabbed %d Star Fruit (%d player%s)",
			info.score,
			info.players,
			info.players == 1 and "" or "s"
		)
		prizeL.Text = info.prize and info.prize ~= "" and ("🎁 " .. info.prize) or ""
	else
		head.Text = "🌟 Fruit Rush over!"
		sub.Text = "Join the next one at the World Tree!"
		prizeL.Text = ""
	end
	for i = 1, 3 do
		local row = info.top and info.top[i]
		topRows[i].Text = row and string.format("%s %s · %d", MEDALS[i], row.n, row.s) or ""
	end
	nextL.Text = "Next Fruit Rush in " .. clock(Config.Rush.Interval)
	local vs = camera.ViewportSize
	local fit = math.clamp(math.min((vs.X - 20) / 900, vs.Y / 900), 0.45, 1)
	card.Position = UDim2.new(0.5, 0, 1, -math.floor(110 * math.max(fit, 0.6)))
	card.Visible = true
	cardScale.Scale = fit * 0.6
	TweenService:Create(cardScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	shownAt = os.clock()
	local mark = shownAt
	task.delay(6, function()
		if shownAt == mark then
			card.Visible = false
		end
	end)
end

rushRemote.OnClientEvent:Connect(function(kind, a, b)
	if kind == "Pick" then
		if Players.LocalPlayer:GetAttribute("SfxOff") ~= 1 then -- the button (Sounds)
			ping:Play()
		end
		if typeof(b) == "Vector3" then
			popText(b, a)
		end
	elseif kind == "Result" and typeof(a) == "table" then
		showResult(a)
	end
end)

-- Star Fruit bob up and down (client only, only near the camera)
local base: { [BasePart]: Vector3 } = {}
task.spawn(function()
	local folder = workspace:WaitForChild("RushFruit", 60)
	if not folder then
		return
	end
	local function add(p)
		if p:IsA("BasePart") then
			base[p] = p.Position
		end
	end
	for _, p in folder:GetChildren() do
		add(p)
	end
	folder.ChildAdded:Connect(add)
	folder.ChildRemoved:Connect(function(p)
		base[p] = nil
	end)
end)
RunService.RenderStepped:Connect(function()
	if next(base) == nil then
		return
	end
	local t = os.clock()
	local cam = camera.CFrame.Position
	for p, pos in base do
		if (pos - cam).Magnitude < 300 then
			p.Position = pos + Vector3.new(0, math.sin(t * 3 + pos.X) * 0.5, 0)
		end
	end
end)

return nil
