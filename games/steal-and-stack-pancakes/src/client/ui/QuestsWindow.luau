--!strict
-- The three daily quests and their progress.

local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local QuestSettings = require(Shared.settings.Quests)

local Client = script.Parent.Parent
local Hud = require(Client.ui.Hud)
local PlayerStats = require(Client.ui.PlayerStats)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local QuestsWindow = {}

type Row = { name: TextLabel, fill: Frame, reward: TextLabel }
type QuestInfo = { name: string, goal: number, progress: number, done: boolean, reward: number }

local rows: { Row } = {}

local function buildRow(window: Frame, i: number): Row
	local y = 80 + (i - 1) * 74
	local name = Widgets.label(window, "Q" .. i, "", UDim2.new(1, -40, 0, 26), UDim2.fromOffset(20, y), 20, Theme.BROWN)
	name.ZIndex = 2
	local b = Instance.new("Frame")
	b.Size = UDim2.new(1, -40, 0, 12)
	b.Position = UDim2.fromOffset(20, y + 30)
	b.BackgroundColor3 = Color3.fromRGB(225, 200, 165)
	b.BorderSizePixel = 0
	b.ZIndex = 2
	Widgets.corner(b, 6)
	b.Parent = window
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Theme.GOOD
	fill.BorderSizePixel = 0
	fill.ZIndex = 3
	Widgets.corner(fill, 6)
	fill.Parent = b
	local reward = Widgets.label(
		window,
		"R" .. i,
		"",
		UDim2.new(1, -40, 0, 20),
		UDim2.fromOffset(20, y + 46),
		16,
		Theme.SYRUP,
		Enum.TextXAlignment.Right
	)
	reward.ZIndex = 2
	return { name = name, fill = fill, reward = reward }
end

local function readQuests(): { QuestInfo }
	local ok, list = pcall(function()
		return HttpService:JSONDecode(PlayerStats.text("QuestsData"))
	end)
	return if ok and type(list) == "table" then list else {}
end

local function refresh()
	local quests = readQuests()
	local done = 0
	for i, row in ipairs(rows) do
		local q = quests[i]
		if not q then
			row.name.Text = ""
			row.fill.Size = UDim2.fromScale(0, 1)
			row.reward.Text = ""
			continue
		end
		if q.done then
			done += 1
		end
		row.name.Text = (if q.done then "✅ " else "• ") .. q.name
		row.name.TextColor3 = if q.done then Theme.GOOD else Theme.BROWN
		row.fill.Size = UDim2.fromScale(math.clamp(q.progress / math.max(1, q.goal), 0, 1), 1)
		row.reward.Text = ("%d/%d · $%d"):format(q.progress, q.goal, q.reward)
	end
	Hud.menuCounts.quests.Text = ("%d/%d"):format(done, #quests)
end

function QuestsWindow.init()
	local window = Windows.create("quests", "📋 DAILY QUESTS", Vector2.new(520, 320))
	for i = 1, QuestSettings.PER_DAY do
		rows[i] = buildRow(window, i)
	end
	Hud.menuButtons.quests.MouseButton1Click:Connect(function()
		Windows.toggle("quests")
	end)
	PlayerStats.watch({ "QuestsData" }, refresh)
end

return QuestsWindow
