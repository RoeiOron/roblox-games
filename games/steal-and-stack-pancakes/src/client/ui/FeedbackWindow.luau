--!strict
-- Lets players rate the game and write a note without leaving it.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage.Shared
local FeedbackSettings = require(Shared.settings.Feedback)

local Client = script.Parent.Parent
local SoundEffects = require(Client.audio.SoundEffects)
local PlayerStats = require(Client.ui.PlayerStats)
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Toasts = require(Client.ui.Toasts)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local FeedbackRemote = Remotes.Feedback :: RemoteFunction

local FeedbackWindow = {}

local WHITE = Color3.new(1, 1, 1)
local STAR_OFF = Color3.fromRGB(225, 205, 175)

local rating = 0
local isSending = false
local stars: { TextButton } = {}
local noteBox: TextBox
local status: TextLabel

local function paintStars()
	for i, star in ipairs(stars) do
		star.TextTransparency = if i <= rating then 0 else 0.65
		star.BackgroundColor3 = if i <= rating then Theme.BUTTER else STAR_OFF
	end
end

local function buildStar(window: Frame, i: number)
	local star = Widgets.button(
		window,
		"Star" .. i,
		"⭐",
		UDim2.fromOffset(72, 64),
		UDim2.new(0.5, -192 + (i - 1) * 78, 0, 120),
		Theme.BUTTER
	)
	star.TextSize = 40
	star.ZIndex = 2
	Widgets.stroke(star, Theme.BORDER, 3)
	star.MouseButton1Click:Connect(function()
		rating = i
		paintStars()
		SoundEffects.play("buy")
	end)
	stars[i] = star
end

-- Cuts the note at the limit and shows how much is used.
local function limitNote(counter: TextLabel)
	local max = FeedbackSettings.MAX_CHARS
	local length = utf8.len(noteBox.Text) or #noteBox.Text
	if length > max then
		noteBox.Text = noteBox.Text:sub(1, (utf8.offset(noteBox.Text, max + 1) or (#noteBox.Text + 1)) - 1)
		return -- setting the text runs this again
	end
	counter.Text = ("%d/%d"):format(length, max)
end

local function buildNote(window: Frame)
	noteBox = Instance.new("TextBox")
	noteBox.Name = "Note"
	noteBox.Size = UDim2.new(1, -40, 0, 150)
	noteBox.Position = UDim2.fromOffset(20, 198)
	noteBox.BackgroundColor3 = Color3.fromRGB(255, 252, 245)
	noteBox.BorderSizePixel = 0
	noteBox.ClearTextOnFocus = false
	noteBox.MultiLine = true
	noteBox.TextWrapped = true
	noteBox.TextXAlignment = Enum.TextXAlignment.Left
	noteBox.TextYAlignment = Enum.TextYAlignment.Top
	noteBox.Font = Theme.FONT
	noteBox.TextSize = 20
	noteBox.TextColor3 = Theme.BROWN
	noteBox.PlaceholderText = "What should we add or fix? (optional)"
	noteBox.PlaceholderColor3 = Theme.MUTED
	noteBox.Text = ""
	noteBox.ZIndex = 2
	Widgets.corner(noteBox, 10)
	Widgets.stroke(noteBox, Theme.SYRUP, 2)
	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, 10)
	padding.PaddingRight = UDim.new(0, 10)
	padding.PaddingTop = UDim.new(0, 8)
	padding.Parent = noteBox
	noteBox.Parent = window

	local counter = Widgets.label(
		window,
		"Count",
		"0/" .. FeedbackSettings.MAX_CHARS,
		UDim2.fromOffset(120, 20),
		UDim2.new(1, -140, 0, 350),
		15,
		Theme.MUTED,
		Enum.TextXAlignment.Right
	)
	counter.ZIndex = 2
	noteBox:GetPropertyChangedSignal("Text"):Connect(function()
		limitNote(counter)
	end)
end

-- Sent with the note, so we know which device a problem happened on.
local function deviceKind(): string
	if Screen.isTouch then
		local size = workspace.CurrentCamera.ViewportSize
		return if math.min(size.X, size.Y) >= 600 then "Tablet" else "Phone"
	elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then
		return "Console"
	end
	return "PC"
end

local function setStatus(text: string, color: Color3)
	status.Text = text
	status.TextColor3 = color
end

local function send()
	if isSending then
		return
	elseif rating == 0 then
		setStatus("Tap the stars first ⭐", Theme.BAD)
		return
	end
	isSending = true
	setStatus("Sending...", Theme.MUTED)
	local ok, isSaved, message = pcall(function()
		return FeedbackRemote:InvokeServer(rating, noteBox.Text, deviceKind())
	end)
	isSending = false
	if not ok or not isSaved then
		setStatus(if ok then tostring(message) else "Couldn't send - try again", Theme.BAD)
		return
	end
	setStatus("", Theme.MUTED)
	noteBox.Text = ""
	rating = 0
	paintStars()
	Windows.close("feedback")
	Toasts.show(tostring(message), "good")
	SoundEffects.play("buy")
end

-- Asks once, after a while, and only players who never sent feedback.
local function askToRate()
	if PlayerStats.number("FeedbackAt") ~= 0 then
		return
	end
	local nudge = Widgets.button(
		Screen.gui,
		"FeedbackNudge",
		"Enjoying +1 Pancake?  ⭐ Rate it!",
		UDim2.fromOffset(330, 50),
		UDim2.new(1, -344, 0, 184),
		Color3.fromRGB(255, 120, 90),
		WHITE
	)
	nudge.TextSize = 22
	Widgets.outline(nudge, 2)
	Widgets.stroke(nudge, Color3.fromRGB(120, 40, 25), 3)
	nudge.MouseButton1Click:Connect(function()
		nudge:Destroy()
		setStatus("", Theme.MUTED)
		Windows.show("feedback")
	end)
	task.delay(25, function()
		nudge:Destroy()
	end)
end

function FeedbackWindow.init()
	local openButton = Widgets.button(
		Screen.gui,
		"FeedbackButton",
		"💬 FEEDBACK",
		UDim2.fromOffset(170, 44),
		UDim2.new(1, -184, 0, 132),
		Theme.BUTTER,
		WHITE
	)
	openButton.TextSize = 22
	Widgets.outline(openButton, 2)
	Widgets.stroke(openButton, Theme.BORDER, 3)

	local window = Windows.create("feedback", "💬 FEEDBACK", Vector2.new(560, 470))
	local question = Widgets.label(
		window,
		"Question",
		"How fun is +1 Pancake?",
		UDim2.new(1, -40, 0, 34),
		UDim2.fromOffset(20, 78),
		28,
		Theme.BROWN,
		Enum.TextXAlignment.Center
	)
	question.ZIndex = 2
	for i = 1, 5 do
		buildStar(window, i)
	end
	buildNote(window)
	status = Widgets.label(
		window,
		"Status",
		"",
		UDim2.new(1, -40, 0, 24),
		UDim2.fromOffset(20, 372),
		18,
		Theme.MUTED,
		Enum.TextXAlignment.Center
	)
	status.ZIndex = 2
	local sendButton = Widgets.button(
		window,
		"Send",
		"SEND",
		UDim2.fromOffset(220, 54),
		UDim2.new(0.5, -110, 1, -66),
		Theme.ROBUX,
		Theme.CREAM
	)
	sendButton.TextSize = 28
	sendButton.ZIndex = 2
	Widgets.outline(sendButton, 2)
	Widgets.stroke(sendButton, Theme.BUY_BORDER, 3)
	paintStars()

	sendButton.MouseButton1Click:Connect(send)
	openButton.MouseButton1Click:Connect(function()
		setStatus("", Theme.MUTED)
		Windows.toggle("feedback")
	end)
	task.delay(FeedbackSettings.ASK_AFTER, askToRate)
end

return FeedbackWindow
