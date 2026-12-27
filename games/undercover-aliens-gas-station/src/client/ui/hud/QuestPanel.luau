--!strict
-- Day, time, the current quest, ship parts and crew level.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)

local HudParts = require(script.Parent.HudParts)

local QuestPanel: any = {}

-- Top-left: day / time / store state
-- placed just under Roblox's top bar (GuiService.TopbarInset; taller on phones), the quest right under it
QuestPanel.dayBand = HudParts.band(HudParts.root, UDim2.fromOffset(0, 88), UDim2.fromOffset(560, 54))
QuestPanel.dayLabel = HudParts.label(
	{ Position = UDim2.fromOffset(16, 88), Size = UDim2.fromOffset(150, 54), TextSize = 40, Text = "Day 1" },
	HudParts.root
)
QuestPanel.timeLabel = HudParts.label(
	{ Position = UDim2.fromOffset(180, 88), Size = UDim2.fromOffset(130, 54), TextSize = 40, Text = "07:30" },
	HudParts.root
)
QuestPanel.storeLabel = HudParts.label(
	{
		Position = UDim2.fromOffset(330, 88),
		Size = UDim2.fromOffset(260, 54),
		TextSize = 30,
		Text = "STORE CLOSED",
		TextColor3 = Color3.fromRGB(235, 70, 70),
	},
	HudParts.root
)

-- objective block
-- one box holds band + title + tasks, so the whole quest moves together (layoutTop moves only questBox)
QuestPanel.questBox = UI.make(
	"Frame",
	{ Position = UDim2.fromOffset(0, 214), Size = UDim2.fromOffset(800, 420), BackgroundTransparency = 1 },
	HudParts.root
)
local objBand = HudParts.band(QuestPanel.questBox, UDim2.fromOffset(0, 0), UDim2.fromOffset(640, 150))
local objTitle = HudParts.label(
	{ Position = UDim2.fromOffset(16, 6), Size = UDim2.fromOffset(620, 46), TextSize = 38, Text = "" },
	QuestPanel.questBox
)
local taskList = UI.make(
	"Frame",
	{ Position = UDim2.fromOffset(16, 60), Size = UDim2.fromOffset(600, 200), BackgroundTransparency = 1 },
	QuestPanel.questBox
)
UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, taskList)
-- saucer repair progress: always on screen right under the quest (Ship.luau / Config.ShipParts)
local shipRow = UI.make(
	"Frame",
	{ Position = UDim2.fromOffset(0, 160), Size = UDim2.fromOffset(440, 66), BackgroundTransparency = 1 },
	QuestPanel.questBox
)
HudParts.band(shipRow, UDim2.fromOffset(0, 0), UDim2.fromOffset(440, 66))
QuestPanel.shipLabel = HudParts.label(
	{
		Position = UDim2.fromOffset(16, 4),
		Size = UDim2.fromOffset(410, 32),
		TextSize = 26,
		Text = "\u{1F6F8} Ship repair 0/" .. tostring(Config.ShipPartsMax or 5),
	},
	shipRow
)
local shipTrack = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(18, 42),
		Size = UDim2.fromOffset(320, 12),
		BackgroundColor3 = Color3.fromRGB(35, 38, 48),
		BorderSizePixel = 0,
	},
	shipRow
)
UI.corner(shipTrack, 1)
QuestPanel.shipFill = UI.make(
	"Frame",
	{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(90, 230, 255), BorderSizePixel = 0 },
	shipTrack
)
UI.corner(QuestPanel.shipFill, 1)
QuestPanel.lastShipParts = -1
-- crew level XP bar (Server.CrewProgress sets CrewLevel / CrewXp / CrewXpFrom / CrewXpTo on the player), under the ship bar
local xpRow = UI.make(
	"Frame",
	{ Position = UDim2.fromOffset(0, 74), Size = UDim2.fromOffset(440, 66), BackgroundTransparency = 1 },
	shipRow
)
HudParts.band(xpRow, UDim2.fromOffset(0, 0), UDim2.fromOffset(440, 66))
local xpLabel = HudParts.label(
	{ Position = UDim2.fromOffset(16, 4), Size = UDim2.fromOffset(410, 32), TextSize = 26, Text = "\u{2B50} Level 1" },
	xpRow
)
local xpTrack = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(18, 42),
		Size = UDim2.fromOffset(320, 12),
		BackgroundColor3 = Color3.fromRGB(35, 38, 48),
		BorderSizePixel = 0,
	},
	xpRow
)
UI.corner(xpTrack, 1)
local xpFill = UI.make(
	"Frame",
	{ Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(255, 205, 70), BorderSizePixel = 0 },
	xpTrack
)
UI.corner(xpFill, 1)
local function drawXp()
	local lvl = HudParts.player:GetAttribute("CrewLevel")
	if type(lvl) ~= "number" then
		xpRow.Visible = false
		return
	end
	xpRow.Visible = true
	local xp = (HudParts.player:GetAttribute("CrewXp") :: number?) or 0
	local from = (HudParts.player:GetAttribute("CrewXpFrom") :: number?) or 0
	local to = (HudParts.player:GetAttribute("CrewXpTo") :: number?) or 1
	local frac = math.clamp((xp - from) / math.max(1, to - from), 0, 1)
	xpLabel.Text = string.format("\u{2B50} Level %d  \u{00B7}  $%d / $%d", lvl, xp - from, to - from)
	TweenService:Create(xpFill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(frac, 1) }):Play()
end
for _, a in { "CrewLevel", "CrewXp", "CrewXpFrom", "CrewXpTo" } do
	HudParts.player:GetAttributeChangedSignal(a):Connect(drawXp)
end
drawXp()
local lastObjKey = ""
QuestPanel.questY = 214 -- top of the quest block (root units); layoutTop() moves it with the top bar

-- quest band = as wide as its longest line (no huge grey box)
local function fitQuest()
	local w = objTitle.TextBounds.X
	for _, row in taskList:GetChildren() do
		local l = row:IsA("Frame") and row:FindFirstChildWhichIsA("TextLabel")
		if l then
			w = math.max(w, 36 + l.TextBounds.X)
		end
	end
	objBand.Size = UDim2.fromOffset(math.clamp(w + 70, 320, 760), objBand.Size.Y.Offset)
end
objTitle:GetPropertyChangedSignal("TextBounds"):Connect(fitQuest)

-- first quest of a new player: an arrow + bubble pointing at the quest panel ("this is your quest")
local questTip: Frame? = nil
local questTipShown = false
local function hideQuestTip()
	if questTip then
		questTip:Destroy()
		questTip = nil
	end
end
local function showQuestTip()
	questTipShown = true
	local f = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(objBand.Size.X.Offset + 20, QuestPanel.questY + 8),
			Size = UDim2.fromOffset(470, 120),
			BackgroundTransparency = 1,
			ZIndex = 40,
		},
		HudParts.root
	)
	local arrow = HudParts.label(
		{
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.fromOffset(80, 80),
			TextSize = 70,
			Text = "\u{1F448}",
			ZIndex = 41,
		},
		f
	)
	local bubble = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(88, 6),
			Size = UDim2.fromOffset(380, 108),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			ZIndex = 41,
		},
		f
	)
	UI.corner(bubble, 0.2)
	UI.make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(255, 200, 40) }, bubble)
	HudParts.label(
		{
			Position = UDim2.fromOffset(14, 8),
			Size = UDim2.fromOffset(352, 40),
			TextSize = 32,
			Text = "\u{1F4CB} This is your QUEST",
			TextColor3 = Color3.fromRGB(30, 30, 40),
			TextStrokeTransparency = 1,
			ZIndex = 42,
		},
		bubble
	)
	HudParts.label(
		{
			Position = UDim2.fromOffset(14, 50),
			Size = UDim2.fromOffset(352, 50),
			TextSize = 25,
			TextWrapped = true,
			FontFace = HudParts.SEMI,
			Text = "Follow it step by step to progress!",
			TextColor3 = Color3.fromRGB(60, 60, 70),
			TextStrokeTransparency = 1,
			ZIndex = 42,
		},
		bubble
	)
	questTip = f
	task.spawn(function()
		local t0 = os.clock()
		while questTip == f and os.clock() - t0 < 14 do
			arrow.Position = UDim2.fromOffset(math.floor(math.abs(math.sin((os.clock() - t0) * 5)) * -14), 20)
			task.wait()
		end
		if questTip == f then
			hideQuestTip()
		end
	end)
end

function QuestPanel.drawObjective(o: any)
	if not o then
		objTitle.Text = ""
		objBand.Visible = false
		shipRow.Position = UDim2.fromOffset(0, 0)
		for _, c in taskList:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end
		return
	end
	objBand.Visible = true
	local key = o.title
	for _, t in o.tasks do
		key ..= "|" .. t.text .. t.count
	end
	if key == lastObjKey then
		return
	end
	local newQuest = objTitle.Text ~= o.title
	lastObjKey = key
	objTitle.Text = o.title
	if newQuest then
		hideQuestTip() -- the pointer only belongs to the very first quest
		if not questTipShown and o.tutorial and (o.title == "Salvage" or o.title == "Stocking Up") then
			task.delay(1, showQuestTip)
		end
	end
	for _, c in taskList:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local rows = 0
	for i, t in o.tasks do
		local row = UI.make(
			"Frame",
			{
				Size = UDim2.fromOffset(600, 34),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				LayoutOrder = i,
			},
			taskList
		)
		local ring = UI.make(
			"Frame",
			{
				Position = UDim2.fromOffset(2, 7),
				Size = UDim2.fromOffset(20, 20),
				BackgroundColor3 = HudParts.MONEY_GREEN,
				BackgroundTransparency = if t.done then 0 else 1,
			},
			row
		)
		UI.corner(ring, 1)
		UI.make("UIStroke", { Thickness = 2.5, Color = if t.done then HudParts.MONEY_GREEN else HudParts.WHITE }, ring)
		local text = t.text
		if t.progress then
			text ..= ": " .. t.progress
		elseif t.goal > 1 then
			text ..= string.format(": %d/%d", t.count, t.goal)
		end
		local l = HudParts.label({
			Position = UDim2.fromOffset(36, 0),
			Size = UDim2.fromOffset(640, 34),
			AutomaticSize = Enum.AutomaticSize.Y,
			FontFace = HudParts.SEMI,
			TextSize = 27,
			TextWrapped = true,
			Text = text,
			TextColor3 = if t.done then Color3.fromRGB(170, 230, 160) else HudParts.WHITE,
		}, row)
		l:GetPropertyChangedSignal("TextBounds"):Connect(fitQuest)
		rows += 1
	end
	objBand.Size = UDim2.fromOffset(objBand.Size.X.Offset, 70 + rows * 46)
	shipRow.Position = UDim2.fromOffset(0, 70 + rows * 46 + 10)
	task.defer(fitQuest)
	if newQuest then
		-- slide the new quest in
		objTitle.Position = UDim2.fromOffset(-300, 6)
		TweenService
			:Create(objTitle, TweenInfo.new(0.45, Enum.EasingStyle.Back), { Position = UDim2.fromOffset(16, 6) })
			:Play()
	end
end

return QuestPanel
