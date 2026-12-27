--!strict
--[[
	the DAILY STREAK popup.

	Pops up by itself when today's reward is ready (attribute StreakReady from StreakService):
	a 7-day calendar, your day highlighted, CLAIM button -> remote ClaimStreak (no arguments:
	the server decides everything). Miss a day and the calendar starts at Day 1 again.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local claimStreak = remotes:WaitForChild("ClaimStreak")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)
local REWARDS = Config.Streak.Rewards

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end
local function stroke(p: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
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
	l.ZIndex = 3
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2.5
	s.Parent = l
	return l
end

-- what a day's reward looks like on its card
local function look(r): (string, string)
	if r.Kind == "Bundle" then
		return "🎁", "Mega Pack"
	elseif r.Kind == "Item" and Config.Items[r.Item] then
		local item = Config.Items[r.Item]
		return item.Icon, item.Name
	end
	return "💰", "Cash"
end

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeStreak"
gui.ResetOnSpawn = false
gui.DisplayOrder = 25
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local W, H = 700, 340
local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(W, H)
win.BackgroundColor3 = Color3.fromRGB(32, 44, 70)
win.Parent = gui
corner(win, 18)
stroke(win, INK, 5)
UIKit.skin(win, { top = 70 }) -- blue glossy frame + LEGO-stud panel
local scale = Instance.new("UIScale")
scale.Parent = win

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 62)
header.BackgroundColor3 = Color3.fromRGB(255, 120, 40)
header.Parent = win
corner(header, 18)
UIKit.skinHeader(header)
local title = label(header, "", UDim2.new(1, -120, 0, 46), UDim2.fromOffset(60, 8), 36)

local close = Instance.new("TextButton")
close.Text = ""
close.Size = UDim2.fromOffset(46, 46)
close.Position = UDim2.new(1, -58, 0, 8)
close.BackgroundColor3 = Color3.fromRGB(225, 60, 60)
close.Parent = win
corner(close, 10)
stroke(close, INK, 3)
label(close, "X", UDim2.fromScale(1, 1), UDim2.new(), 28)
close.Activated:Connect(function()
	gui.Enabled = false
end)

local row = Instance.new("Frame")
row.BackgroundTransparency = 1
row.Position = UDim2.fromOffset(16, 76)
row.Size = UDim2.new(1, -32, 0, 150)
row.Parent = win
local rl = Instance.new("UIGridLayout")
rl.CellSize = UDim2.new(1 / 7, -8, 1, 0)
rl.CellPadding = UDim2.fromOffset(8, 0)
rl.SortOrder = Enum.SortOrder.LayoutOrder
rl.Parent = row

local cells = {}
for i, r in REWARDS do
	local cell = Instance.new("Frame")
	cell.LayoutOrder = i
	cell.BackgroundColor3 = Color3.fromRGB(150, 110, 240)
	cell.Parent = row
	corner(cell, 12)
	UIKit.gradient(cell, Color3.new(1, 1, 1), Color3.fromRGB(185, 190, 210)) -- glossy card
	local st = Instance.new("UIStroke")
	st.Color = INK
	st.Thickness = 3
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = cell
	local icon, name = look(r)
	label(cell, "Day " .. i, UDim2.new(1, -6, 0, 24), UDim2.fromOffset(3, 4), 22)
	label(cell, icon, UDim2.new(1, 0, 0, 46), UDim2.fromOffset(0, 32), 42)
	local n = label(cell, name, UDim2.new(1, -6, 0, 36), UDim2.fromOffset(3, 80), 16, Color3.fromRGB(255, 245, 210))
	n.TextWrapped = true
	local mark = label(cell, "", UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 1, -28), 22, Color3.fromRGB(120, 255, 120))
	cells[i] = { cell = cell, stroke = st, mark = mark }
end

local claim = Instance.new("TextButton")
claim.Text = ""
claim.Size = UDim2.fromOffset(260, 54)
claim.AnchorPoint = Vector2.new(0.5, 0)
claim.Position = UDim2.new(0.5, 0, 0, 238)
claim.BackgroundColor3 = Color3.fromRGB(60, 200, 80)
claim.Parent = win
corner(claim, 12)
stroke(claim, INK, 3)
local claimText = label(claim, "CLAIM!", UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 32)
local hint = label(win, "", UDim2.new(1, -40, 0, 24), UDim2.new(0, 20, 1, -32), 20, Color3.fromRGB(255, 230, 150))

local function refresh()
	local ready = player:GetAttribute("StreakReady") == true
	local nextDay = player:GetAttribute("StreakNext") or 1
	local slot = ((nextDay - 1) % #REWARDS) + 1
	title.Text = ready and string.format("🔥 Daily Streak · Day %d!", nextDay)
		or string.format("🔥 %d-day streak!", nextDay)
	for i, c in cells do
		local done = i < slot or (not ready and i == slot)
		local isToday = ready and i == slot
		c.mark.Text = done and "✔" or (isToday and "TODAY" or "")
		c.mark.TextColor3 = done and Color3.fromRGB(120, 255, 120) or Color3.fromRGB(255, 220, 90)
		-- glossy cards: green = today, grey = done, purple = still to come
		c.cell.BackgroundColor3 = isToday and Color3.fromRGB(70, 200, 80)
			or (done and Color3.fromRGB(120, 128, 155) or Color3.fromRGB(150, 110, 240))
		c.stroke.Color = isToday and Color3.fromRGB(255, 220, 90) or INK
	end
	claim.BackgroundColor3 = ready and Color3.fromRGB(60, 200, 80) or Color3.fromRGB(110, 115, 130)
	claimText.Text = ready and "CLAIM!" or "✔ Claimed"
	hint.Text = ready and "Come back every day! Miss a day and you start again at Day 1."
		or "Come back tomorrow to keep your streak going!"
end

local function open()
	refresh()
	gui.Enabled = true
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fit =
		math.clamp(math.min((vs.X - 20) / W, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / H), 0.45, 1)
	scale.Scale = fit * 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
end

claim.Activated:Connect(function()
	if player:GetAttribute("StreakReady") then
		claimStreak:FireServer()
	end
end)

local wasReady = false
local function onChanged()
	local ready = player:GetAttribute("StreakReady") == true
	if gui.Enabled then
		refresh()
		if wasReady and not ready then
			local confetti = ClientEvents.find("Confetti")
			if confetti then
				confetti:Fire(50)
			end
			task.delay(1.6, function()
				gui.Enabled = false
			end)
		end
	elseif ready and not wasReady then
		task.delay(3, open) -- let the rest of the HUD load first
	end
	wasReady = ready
end
player:GetAttributeChangedSignal("StreakReady"):Connect(onChanged)
player:GetAttributeChangedSignal("StreakNext"):Connect(function()
	if gui.Enabled then
		refresh()
	end
end)
onChanged()

return nil
