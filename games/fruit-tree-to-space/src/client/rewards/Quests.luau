--!strict
--[[
	DAILY QUESTS window + chip. The server (QuestService) picks, tracks and pays everything; this
	only SHOWS the player attributes Quests / QuestDay / QuestBonusDay. Chip "Quests 1/3" in the
	left column (HintChips) once the tutorial's first Grow is done; window = OpenWindow "Quests".
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rgb = Color3.fromRGB
local INK = UIKit.INK
local Z = UIKit.Z

local function attr(name: string, default: any): any
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end

local openWindow = ClientEvents.get("OpenWindow")

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeQuests"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local win = UIKit.window(gui, {
	name = "Quests",
	title = "📋 DAILY QUESTS",
	theme = "banner",
	headerColor = rgb(70, 185, 110),
	w = 620,
	h = 470,
})
local page = win.page("Main")
win.select("Main")
local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 10)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = page

local rows = {}
for i = 1, Config.Quests.PerDay do
	local r = UIKit.frame(page, rgb(30, 60, 120), UDim2.new(1, -12, 0, 84), nil, Z.Card)
	r.LayoutOrder = i
	UIKit.corner(r, 14)
	UIKit.stroke(r, INK, 3)
	local icon = UIKit.label(r, "", UDim2.fromOffset(64, 64), UDim2.fromOffset(10, 10), 48, Z.CardText, nil, 0)
	local text = UIKit.label(r, "", UDim2.new(1, -230, 0, 34), UDim2.fromOffset(84, 8), 26, Z.CardText, nil, 2.5)
	text.TextXAlignment = Enum.TextXAlignment.Left
	local barBack = UIKit.frame(r, rgb(15, 30, 60), UDim2.new(1, -230, 0, 22), UDim2.fromOffset(84, 50), Z.CardText)
	UIKit.corner(barBack, 11)
	local bar = UIKit.frame(barBack, rgb(255, 205, 60), UDim2.fromScale(0, 1), nil, Z.CardText)
	UIKit.corner(bar, 11)
	local count = UIKit.label(barBack, "", UDim2.fromScale(1, 1), UDim2.new(), 18, Z.CardText + 1, nil, 2)
	local reward = UIKit.label(
		r,
		"",
		UDim2.fromOffset(130, 60),
		UDim2.new(1, -140, 0, 12),
		24,
		Z.CardText,
		rgb(140, 255, 140),
		2.5
	)
	rows[i] = { frame = r, icon = icon, text = text, bar = bar, count = count, reward = reward }
end
local footer = UIKit.label(page, "", UDim2.new(1, -12, 0, 60), UDim2.new(), 22, Z.CardText, rgb(255, 235, 150), 2.5)
footer.LayoutOrder = 99
footer.TextWrapped = true

local function clock(s: number): string
	s = math.max(0, math.floor(s))
	return string.format("%d:%02d", s // 3600, (s % 3600) // 60)
end

local function cash(mult: number): string
	return "$" .. Config.Abbrev(Config.PlaytimeCash(mult, math.max(1, attr("TreeTier", 1)), attr("TreeLevel", 1)))
end

local function quests()
	return Config.ParseQuests(attr("Quests", ""))
end

local function refresh()
	local qs = quests()
	for i, row in rows do
		local q = qs[i]
		row.frame.Visible = q ~= nil
		if q then
			local def = Config.QuestByKey(q.key)
			local goal = def and def.Goal or 1
			row.icon.Text = q.done and "✅" or (def and def.Icon or "")
			row.text.Text = def and string.format(def.Text, goal) or q.key
			row.bar.Size = UDim2.fromScale(math.clamp(q.prog / goal, 0, 1), 1)
			row.bar.BackgroundColor3 = q.done and rgb(90, 220, 110) or rgb(255, 205, 60)
			row.count.Text = q.done and "DONE!" or string.format("%d / %d", q.prog, goal)
			row.reward.Text = q.done and "Paid ✔" or "+" .. cash(Config.Quests.RewardMult)
			row.frame.BackgroundColor3 = q.done and rgb(35, 110, 70) or rgb(30, 60, 120)
		end
	end
	local left = 86400 - (os.time() % 86400)
	local bonusDone = attr("QuestBonusDay", 0) == Config.PlayDay(os.time())
	footer.Text = (
		bonusDone and "🎉 All done today! "
		or string.format("🎁 Finish all 3: +%s + a free drink!  ", cash(Config.Quests.BonusMult))
	)
		.. "New quests in "
		.. clock(left)
end

-- chip in the left column
local chip = Instance.new("TextButton")
chip.Name = "QuestsChip"
chip.Text = ""
chip.AutoButtonColor = true
chip.Size = UDim2.fromOffset(176, 40)
chip.LayoutOrder = 4
chip.Visible = false
chip.BackgroundColor3 = rgb(70, 185, 110)
UIKit.corner(chip, 12)
UIKit.stroke(chip, INK, 3)
UIKit.gradient(chip, Color3.new(1, 1, 1), rgb(175, 175, 175))
local chipText = UIKit.label(chip, "", UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4), 22, 1, nil, 2.5)
chipText.ZIndex = chip.ZIndex + 1
local chipScale = Instance.new("UIScale")
chipScale.Parent = chip
chip.Activated:Connect(function()
	openWindow:Fire("Quests")
end)
task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local col = menu and menu:WaitForChild("LeftColumn", 30)
	local hints = col and col:WaitForChild("HintChips", 30)
	if hints then
		chip.Parent = hints
	end
end)

local function seenGrow(): boolean
	return string.find("," .. attr("SeenHints", "") .. ",", ",Grow,", 1, true) ~= nil
end

local lastDone = -1
local function refreshChip()
	local qs = quests()
	local done = 0
	for _, q in qs do
		if q.done then
			done += 1
		end
	end
	chip.Visible = #qs > 0 and (seenGrow() or attr("TreeTier", 0) >= 2 or attr("Replants", 0) > 0)
	chipText.Text = string.format("📋 Quests %d/%d", done, #qs)
	if lastDone >= 0 and done > lastDone then -- a quest just finished: pop the chip
		chipScale.Scale = 1.25
		TweenService:Create(chipScale, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	lastDone = done
end

for _, n in { "Quests", "QuestBonusDay", "SeenHints", "TreeTier", "TreeLevel", "Replants" } do
	player:GetAttributeChangedSignal(n):Connect(function()
		refreshChip()
		if win.frame.Visible then
			refresh()
		end
	end)
end
refreshChip()

openWindow.Event:Connect(function(which: string)
	if which == "Quests" then
		if win.frame.Visible then
			win.frame.Visible = false
			return
		end
		refresh()
		UIKit.popIn(win, camera)
	else
		win.frame.Visible = false
	end
end)

-- the countdown in the footer
task.spawn(function()
	while true do
		task.wait(30)
		if win.frame.Visible then
			refresh()
		end
	end
end)

return nil
