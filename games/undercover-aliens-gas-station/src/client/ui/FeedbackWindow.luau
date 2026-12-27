--!strict
-- In-game feedback for the station (Game mode only):
--   • Popup ~8 s after the day-1 and day-3 reports (once per day number per session).
--   • Always-there "Feedback" button in the top bar, right of "⌂ Lobby".
-- One panel, three steps: rating (5 emoji) → main reason (6 chips) → optional text + Send → "Thanks! ".
-- ✕ closes it in one tap on every step. Sends { rating, reason, text?, day } on Remotes.Feedback.
--
-- ASSUMES: UI.FACE is a Font (FontFace) or an Enum.Font — both are handled.
-- ASSUMES: UI.button / UI.text / UI.panel need no particular Size/Position/AnchorPoint; this script
--          sets those itself right after creating each element.
-- ASSUMES: Remotes.Report sends a table whose `day` is the day that just ended.
-- ASSUMES: on the text step, ✕ still sends the rating + reason already picked (the text is optional).
--          Set CLOSE_ON_TEXT_STEP_SENDS = false to make ✕ discard everything instead.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local UI = require(script.Parent.UI)

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local reportRemote = remotes:WaitForChild("Report") :: RemoteEvent
local feedbackRemote = remotes:WaitForChild("Feedback") :: RemoteEvent

local POPUP_DAYS: { [number]: boolean } = { [1] = true, [3] = true }
local POPUP_DELAY = 8 -- seconds after the day report arrives (the report panel goes first)
local IDLE_CLOSE = 45 -- an auto popup nobody touched closes itself (AFK / gamepad players)
local THANKS_TIME = 1.5
local SEND_COOLDOWN = 30 -- same as the server; an auto popup inside this window is skipped
local MAX_CHARS = 200
local CLOSE_ON_TEXT_STEP_SENDS = true

-- layout (px)
local MAX_W = 560
local PAD = 14
local GAP = 8
local HEADER_H = 52
local RATING_H = 72
local CHIP_H = 56
local BOX_H = 88
local SEND_H = 56
local COUNTER_W = 84
local BOTTOM_MARGIN = 28
local BUTTON_X = 130 -- fallback: inset.Min.X + 130 ("⌂ Lobby" is at +10, 110 wide)
local BUTTON_W = 44 -- a square icon just LEFT of the radio row (MusicToggle bar)
-- the full "Feedback" pill at +130 sat on top of the radio buttons, and the money panel owns the right side

local TILE = Color3.fromRGB(40, 47, 58) -- a step lighter than UI.PANEL, for tappable tiles
local PANEL_POS = UDim2.new(0.5, 0, 1, -BOTTOM_MARGIN)
local SLIDE = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local RATINGS = {
	{ emoji = "😍", value = 5 },
	{ emoji = "🙂", value = 4 },
	{ emoji = "😐", value = 3 },
	{ emoji = "😕", value = 2 },
	{ emoji = "😡", value = 1 },
}

local REASONS = {
	{ label = "Confusing", key = "Confusing" },
	{ label = "Boring", key = "Boring" },
	{ label = "Too hard", key = "TooHard" },
	{ label = "Bugs", key = "Bugs" },
	{ label = "Too slow", key = "TooSlow" },
	{ label = "Love it", key = "LoveIt" },
}

local TITLES: { [string]: string } = {
	rating = "How's the game so far?",
	reason = "What's the main thing?",
	text = "Anything else? (optional)",
	thanks = "Thanks! 👽",
}

local curStep = "closed" -- "closed" | "rating" | "reason" | "text" | "thanks"
local curDay = 0
local curRating: number? = nil
local curReason: string? = nil
local openToken = 0 -- bumped on every open/close so stale timers do nothing
local lastSentAt = -math.huge
local lastReportDay = 0 -- 0 = no report yet this session
local shownDays: { [number]: boolean } = {}

local FACE: any = UI.FACE
local function setFont(obj: any)
	if typeof(FACE) == "Font" then
		obj.FontFace = FACE
	else
		obj.Font = FACE
	end
end

local function trim(s: string): string
	local first = string.find(s, "%S")
	if not first then
		return ""
	end
	local _, last = string.find(s, ".*%S")
	return string.sub(s, first, last or #s)
end

-- Cuts to MAX_CHARS characters (not bytes, so an emoji counts as one). Returns text, char count.
local function clampText(t: string): (string, number)
	local n = utf8.len(t)
	if n == nil then
		return string.sub(t, 1, MAX_CHARS), math.min(#t, MAX_CHARS)
	end
	if n <= MAX_CHARS then
		return t, n
	end
	local cut = utf8.offset(t, MAX_CHARS + 1) or (#t + 1)
	return string.sub(t, 1, cut - 1), MAX_CHARS
end

-- Places obj in cell (col, row) of a grid with `cols` columns: GAP between cells, flush outer edges.
local function gridCell(obj: GuiObject, col: number, cols: number, row: number, h: number)
	obj.AnchorPoint = Vector2.zero
	obj.Size = UDim2.new(1 / cols, -GAP * (cols - 1) / cols, 0, h)
	obj.Position = UDim2.new(col / cols, col * GAP / cols, 0, row * (h + GAP))
end

local panelGui = UI.screen("FeedbackPanel", 9) :: ScreenGui
local panel = UI.panel(panelGui, UDim2.fromOffset(MAX_W, 200), PANEL_POS, Vector2.new(0.5, 1)) :: Frame
panel.Name = "Panel"
panel.AnchorPoint = Vector2.new(0.5, 1)
panel.Position = PANEL_POS
panel.Visible = false

local panelScale = Instance.new("UIScale")
panelScale.Parent = panel

local body = Instance.new("Frame")
body.Name = "Body"
body.BackgroundTransparency = 1
body.Position = UDim2.fromOffset(PAD, PAD)
body.Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2)
body.Parent = panel

local title = UI.text({ Text = "" }, body, 28) :: TextLabel
title.Name = "Title"
title.AnchorPoint = Vector2.zero
title.Position = UDim2.fromOffset(0, 0)

local closeBtn = UI.button("✕", TILE, body, 26) :: TextButton
closeBtn.Name = "Close"
closeBtn.TextColor3 = UI.WHITE
closeBtn.AnchorPoint = Vector2.new(1, 0)
closeBtn.Position = UDim2.new(1, 0, 0, 0)
closeBtn.Size = UDim2.fromOffset(HEADER_H, HEADER_H)

local content = Instance.new("Frame")
content.Name = "Content"
content.BackgroundTransparency = 1
content.Position = UDim2.fromOffset(0, HEADER_H + GAP)
content.Size = UDim2.new(1, 0, 1, -(HEADER_H + GAP))
content.Parent = body

local function stepFrame(name: string): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromScale(1, 1)
	f.Visible = false
	f.Parent = content
	return f
end

local ratingStep = stepFrame("Rating")
local reasonStep = stepFrame("Reason")
local textStep = stepFrame("Text")

-- step 3: comment box, character counter, Send
local box = Instance.new("TextBox")
box.Name = "Comment"
box.AnchorPoint = Vector2.zero
box.Position = UDim2.fromOffset(0, 0)
box.Size = UDim2.new(1, 0, 0, BOX_H)
box.BackgroundColor3 = TILE
box.BorderSizePixel = 0
box.TextColor3 = UI.WHITE
box.PlaceholderText = "Type here…"
box.PlaceholderColor3 = Color3.fromRGB(150, 160, 175)
box.Text = ""
box.ClearTextOnFocus = false
box.MultiLine = true
box.TextWrapped = true
box.TextScaled = true -- shrinks so all 200 chars stay visible
box.TextXAlignment = Enum.TextXAlignment.Left
box.TextYAlignment = Enum.TextYAlignment.Top
setFont(box)
box.Parent = textStep
UI.corner(box, 0.15)

local boxText = Instance.new("UITextSizeConstraint")
boxText.MaxTextSize = 20
boxText.MinTextSize = 11
boxText.Parent = box

local boxPad = Instance.new("UIPadding")
boxPad.PaddingLeft = UDim.new(0, 10)
boxPad.PaddingRight = UDim.new(0, 10)
boxPad.PaddingTop = UDim.new(0, 8)
boxPad.PaddingBottom = UDim.new(0, 8)
boxPad.Parent = box

local counter = UI.text({ Text = "0/" .. MAX_CHARS }, textStep, 18) :: TextLabel
counter.Name = "Counter"
counter.AnchorPoint = Vector2.zero
counter.Position = UDim2.fromOffset(0, BOX_H + GAP)
counter.Size = UDim2.fromOffset(COUNTER_W, SEND_H)
counter.TextXAlignment = Enum.TextXAlignment.Left
counter.TextTransparency = 0.35

local sendBtn = UI.button("Send", UI.GREEN, textStep, 28) :: TextButton
sendBtn.Name = "Send"
sendBtn.AnchorPoint = Vector2.new(1, 0)
sendBtn.Position = UDim2.new(1, 0, 0, BOX_H + GAP)
sendBtn.Size = UDim2.new(1, -(COUNTER_W + GAP), 0, SEND_H)

local buttonGui = UI.screen("FeedbackButton", 8) :: ScreenGui
local fbButton = UI.button("💬", UI.PANEL, buttonGui, 24) :: TextButton
fbButton.Name = "Feedback"
fbButton.TextColor3 = UI.WHITE
fbButton.AnchorPoint = Vector2.new(0, 0.5)

local function layoutButton()
	local inset = GuiService.TopbarInset
	local h = math.clamp(inset.Height - 12, 32, 44)
	local centreY = if inset.Height > 0 then inset.Min.Y + inset.Height / 2 else 30
	fbButton.Size = UDim2.fromOffset(h, h)
	local x = inset.Min.X + BUTTON_X
	local music = buttonGui.Parent and buttonGui.Parent:FindFirstChild("MusicToggle")
	local bar = music and music:FindFirstChildWhichIsA("Frame")
	if bar and bar.AbsoluteSize.X > 0 then
		-- both ScreenGuis ignore the inset, so their absolute X share one space
		x = math.max(inset.Min.X + 8, bar.AbsolutePosition.X - 8 - h)
	end
	fbButton.Position = UDim2.fromOffset(x, centreY)
end
local _ = BUTTON_W

local function panelHeight(step: string): number
	if step == "thanks" then
		return PAD * 2 + HEADER_H
	end
	local contentH = RATING_H
	if step == "reason" then
		contentH = CHIP_H * 2 + GAP
	elseif step == "text" then
		contentH = BOX_H + GAP + SEND_H
	end
	return PAD * 2 + HEADER_H + GAP + contentH
end

local function layout()
	local screen = panelGui.AbsoluteSize
	local w = if screen.X > 0 then math.min(MAX_W, screen.X - 24) else MAX_W
	local h = panelHeight(curStep)
	panel.Size = UDim2.fromOffset(w, h)
	-- Very short screens: shrink the whole panel so it stays clear of the top bar.
	panelScale.Scale = if screen.Y > 0 then math.clamp((screen.Y - BOTTOM_MARGIN - 70) / h, 0.6, 1) else 1
end

local function show(step: string)
	curStep = step
	ratingStep.Visible = step == "rating"
	reasonStep.Visible = step == "reason"
	textStep.Visible = step == "text"
	local thanks = step == "thanks"
	closeBtn.Visible = not thanks
	title.Text = TITLES[step] or ""
	title.TextXAlignment = if thanks then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	title.Size = if thanks then UDim2.new(1, 0, 0, HEADER_H) else UDim2.new(1, -(HEADER_H + GAP), 0, HEADER_H)
	layout()
end

local function close()
	openToken += 1
	curStep = "closed"
	if box:IsFocused() then
		box:ReleaseFocus()
	end
	panel.Visible = false
end

local function send(includeText: boolean)
	local rating, reason = curRating, curReason
	if rating == nil or reason == nil then
		return
	end
	local text = if includeText then trim(box.Text) else ""
	feedbackRemote:FireServer({
		rating = rating,
		reason = reason,
		day = curDay,
		text = if text ~= "" then text else nil,
	})
	lastSentAt = os.clock()
end

local function open(day: number, auto: boolean)
	openToken += 1
	local token = openToken
	curDay = day
	curRating = nil
	curReason = nil
	box.Text = ""
	show("rating")
	panel.Position = UDim2.new(0.5, 0, 1, panel.Size.Y.Offset) -- start just below the screen
	panel.Visible = true
	TweenService:Create(panel, SLIDE, { Position = PANEL_POS }):Play()
	if auto then
		task.delay(IDLE_CLOSE, function()
			if openToken == token and curStep == "rating" then
				close()
			end
		end)
	end
end

local function dismiss()
	if curStep == "text" and CLOSE_ON_TEXT_STEP_SENDS then
		send(false)
	end
	close()
end

local function currentDay(): number
	return if lastReportDay > 0 then lastReportDay + 1 else 0
end

local function onReport(r: any)
	if typeof(r) ~= "table" or typeof(r.day) ~= "number" then
		return
	end
	local day: number = r.day
	lastReportDay = day
	if not POPUP_DAYS[day] or shownDays[day] then
		return
	end
	shownDays[day] = true -- never twice for the same day, even if they ✕ it
	task.delay(POPUP_DELAY, function()
		if panel.Visible then
			return -- already giving feedback via
		end
		if os.clock() - lastSentAt < SEND_COOLDOWN then
			return -- just sent one; the server would drop another this soon
		end
		open(day, true)
	end)
end

for i, r in RATINGS do
	local b = UI.button(r.emoji, TILE, ratingStep, 44) :: TextButton
	b.Name = "Rate" .. r.value
	gridCell(b, i - 1, #RATINGS, 0, RATING_H)
	b.Activated:Connect(function()
		if curStep == "rating" then
			curRating = r.value
			show("reason")
		end
	end)
end

for i, r in REASONS do
	local c = UI.button(r.label, TILE, reasonStep, 24) :: TextButton
	c.Name = "Reason_" .. r.key
	c.TextColor3 = UI.WHITE
	gridCell(c, (i - 1) % 3, 3, (i - 1) // 3, CHIP_H)
	c.Activated:Connect(function()
		if curStep == "reason" then
			curReason = r.key
			show("text")
		end
	end)
end

box:GetPropertyChangedSignal("Text"):Connect(function()
	local clamped, n = clampText(box.Text)
	if clamped ~= box.Text then
		box.Text = clamped -- re-fires this handler once with the cut text
		return
	end
	counter.Text = string.format("%d/%d", n, MAX_CHARS)
end)

sendBtn.Activated:Connect(function()
	if curStep ~= "text" then
		return
	end
	send(true)
	if box:IsFocused() then
		box:ReleaseFocus()
	end
	show("thanks")
	local token = openToken
	task.delay(THANKS_TIME, function()
		if openToken == token then
			close()
		end
	end)
end)

closeBtn.Activated:Connect(function()
	dismiss()
end)

fbButton.Activated:Connect(function()
	if panel.Visible and curStep ~= "thanks" then
		dismiss()
	else
		open(currentDay(), false)
	end
end)

reportRemote.OnClientEvent:Connect(onReport)

panelGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(layoutButton)
layout()
layoutButton()
-- follow the radio bar once it exists / whenever it moves
task.spawn(function()
	local pg = buttonGui.Parent :: Instance
	local music = pg:WaitForChild("MusicToggle", 20)
	local bar = music and music:FindFirstChildWhichIsA("Frame")
	if bar then
		(bar :: Frame):GetPropertyChangedSignal("AbsolutePosition"):Connect(layoutButton)
		layoutButton()
	end
end)

-- Studio-only test hook: set this script's "TestReportDay" attribute from the client command bar to
-- simulate a day report without firing the real Report remote (which would also open the report panel).
if RunService:IsStudio() then
	script:GetAttributeChangedSignal("TestReportDay"):Connect(function()
		local d = script:GetAttribute("TestReportDay")
		if typeof(d) == "number" then
			onReport({ day = d })
		end
	end)
end

return nil
