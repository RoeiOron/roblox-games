--!strict
-- DailyWheel: the daily gift wheel. The server decides the prize (Remotes.DailySpin); this only
-- plays the spin and shows the result. Also keeps the sign above the chest in sync with this player's
-- attributes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local spinRemote = remotes:WaitForChild("DailySpin", 30) :: RemoteEvent?
if not spinRemote then
	return nil
end

local GOLD = Color3.fromRGB(255, 205, 70)
local LABELS = { "+60 👽", "$100", "+100 👽", "$200", "+80 👽", "$150", "+180 👽", "🎉 JACKPOT" }
local COLORS = {
	Color3.fromRGB(70, 130, 220),
	Color3.fromRGB(70, 190, 120),
	Color3.fromRGB(150, 90, 220),
	Color3.fromRGB(235, 140, 60),
	Color3.fromRGB(70, 130, 220),
	Color3.fromRGB(70, 190, 120),
	Color3.fromRGB(150, 90, 220),
	Color3.fromRGB(230, 70, 90),
}

-- the sign over the chest
task.spawn(function()
	local lobby = Workspace:WaitForChild("Lobby")
	local chest = lobby:WaitForChild("DailyChest", 30)
	if not chest then
		return
	end
	local status = chest:WaitForChild("SignAnchor"):WaitForChild("Sign"):WaitForChild("Status") :: TextLabel
	local function sync()
		local ready = player:GetAttribute("DailyReady")
		local streak = tonumber(player:GetAttribute("DailyStreak")) or 0
		if ready == false then
			status.Text = string.format("✔ DONE · STREAK %d", streak)
			status.TextColor3 = Color3.fromRGB(190, 200, 210)
		else
			status.Text = if streak > 0
				then string.format("PRESS E · DAY %d STREAK!", streak + 1)
				else "PRESS E TO SPIN"
			status.TextColor3 = Color3.new(1, 1, 1)
		end
	end
	player:GetAttributeChangedSignal("DailyReady"):Connect(sync)
	player:GetAttributeChangedSignal("DailyStreak"):Connect(sync)
	sync()
end)

-- the wheel
local gui = Instance.new("ScreenGui")
gui.Name = "DailyWheelUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 45
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Instance.new("Frame")
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.45
dim.BorderSizePixel = 0
dim.Parent = gui

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0.5)
panel.Position = UDim2.fromScale(0.5, 0.5)
panel.Size = UDim2.fromOffset(440, 570)
panel.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 20)
local pstroke = Instance.new("UIStroke")
pstroke.Color = GOLD
pstroke.Thickness = 3
pstroke.Parent = panel
local pscale = Instance.new("UIScale")
pscale.Parent = panel

local function text(parentGui: Instance, t: string, pos: UDim2, size: UDim2, color: Color3, ts: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = Enum.Font.FredokaOne
	l.TextSize = ts
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.6
	l.TextWrapped = true
	l.Text = t
	l.Parent = parentGui
	return l
end
text(panel, "🎁 DAILY GIFT", UDim2.fromOffset(10, 8), UDim2.new(1, -20, 0, 40), GOLD, 32)
local streakLabel =
	text(panel, "", UDim2.fromOffset(10, 48), UDim2.new(1, -20, 0, 24), Color3.fromRGB(200, 215, 230), 18)

local wheelHolder = Instance.new("Frame")
wheelHolder.BackgroundTransparency = 1
wheelHolder.Position = UDim2.fromOffset(60, 90)
wheelHolder.Size = UDim2.fromOffset(320, 320)
wheelHolder.Parent = panel

local wheel = Instance.new("Frame")
wheel.AnchorPoint = Vector2.new(0.5, 0.5)
wheel.Position = UDim2.fromScale(0.5, 0.5)
wheel.Size = UDim2.fromScale(1, 1)
wheel.BackgroundColor3 = Color3.fromRGB(30, 36, 48)
wheel.BorderSizePixel = 0
wheel.Parent = wheelHolder
Instance.new("UICorner", wheel).CornerRadius = UDim.new(1, 0)
local wstroke = Instance.new("UIStroke")
wstroke.Color = GOLD
wstroke.Thickness = 4
wstroke.Parent = wheel

-- 8 slices: each is a full-size transparent frame rotated around the centre, holding one coloured tab + label near the rim
for i = 1, 8 do
	local slice = Instance.new("Frame")
	slice.AnchorPoint = Vector2.new(0.5, 0.5)
	slice.Position = UDim2.fromScale(0.5, 0.5)
	slice.Size = UDim2.fromScale(1, 1)
	slice.BackgroundTransparency = 1
	slice.Rotation = (i - 1) * 45
	slice.Parent = wheel
	local tab = Instance.new("Frame")
	tab.AnchorPoint = Vector2.new(0.5, 0)
	tab.Position = UDim2.new(0.5, 0, 0, 10)
	tab.Size = UDim2.new(0, 96, 0, 70)
	tab.BackgroundColor3 = COLORS[i]
	tab.BorderSizePixel = 0
	tab.Parent = slice
	Instance.new("UICorner", tab).CornerRadius = UDim.new(0, 12)
	local lab = text(
		tab,
		LABELS[i],
		UDim2.fromScale(0, 0),
		UDim2.fromScale(1, 1),
		Color3.new(1, 1, 1),
		if i == 8 then 15 else 24
	)
	lab.TextStrokeTransparency = 0.3
end
local hub = Instance.new("Frame")
hub.AnchorPoint = Vector2.new(0.5, 0.5)
hub.Position = UDim2.fromScale(0.5, 0.5)
hub.Size = UDim2.fromOffset(46, 46)
hub.BackgroundColor3 = GOLD
hub.BorderSizePixel = 0
hub.ZIndex = 3
hub.Parent = wheelHolder
Instance.new("UICorner", hub).CornerRadius = UDim.new(1, 0)
local pointer =
	text(wheelHolder, "▼", UDim2.new(0.5, -22, 0, -22), UDim2.fromOffset(44, 40), Color3.fromRGB(255, 80, 80), 40)
pointer.ZIndex = 4

local result = text(panel, "", UDim2.fromOffset(10, 408), UDim2.new(1, -20, 0, 50), Color3.new(1, 1, 1), 34)
local sub = text(panel, "", UDim2.fromOffset(20, 456), UDim2.new(1, -40, 0, 40), Color3.fromRGB(190, 205, 220), 17)
local closeBtn = Instance.new("TextButton")
closeBtn.AnchorPoint = Vector2.new(0.5, 1)
closeBtn.Position = UDim2.new(0.5, 0, 1, -12)
closeBtn.Size = UDim2.fromOffset(200, 44)
closeBtn.BackgroundColor3 = Color3.fromRGB(70, 190, 120)
closeBtn.Font = Enum.Font.FredokaOne
closeBtn.TextSize = 24
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Text = "OK!"
closeBtn.Visible = false
closeBtn.Parent = panel
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 12)

local function fit()
	local cam = Workspace.CurrentCamera
	if cam then
		pscale.Scale = math.clamp(cam.ViewportSize.Y / 640, 0.55, 1.1)
	end
end

local running = false
closeBtn.Activated:Connect(function()
	gui.Enabled = false
	running = false
end)

local function hms(secs: number): string
	return string.format("%dh %02dm", math.floor(secs / 3600), math.floor(secs % 3600 / 60))
end

spinRemote.OnClientEvent:Connect(function(r: any)
	if type(r) ~= "table" then
		return
	end
	fit()
	gui.Enabled = true
	running = true
	closeBtn.Visible = false
	result.Text = ""
	sub.Text = ""
	if r.already then
		wheel.Rotation = 0
		streakLabel.Text = "You already opened today's gift"
		result.Text = "COME BACK TOMORROW"
		result.TextColor3 = Color3.fromRGB(190, 200, 210)
		result.TextSize = 26
		sub.Text = "New gift in " .. hms(tonumber(r.secs) or 0) .. ". Come every day: the prize grows!"
		closeBtn.Visible = true
		return
	end
	result.TextColor3 = Color3.new(1, 1, 1)
	result.TextSize = 34
	streakLabel.Text = string.format(
		"Day %d streak: +%d%% prizes",
		r.streak or 1,
		(math.clamp(tonumber(r.streak) or 1, 1, 7) - 1) * 25
	)
	wheel.Rotation = 0
	local index = math.clamp(tonumber(r.index) or 1, 1, 8)
	local target = 360 * 6 - (index - 1) * 45
	local tween = TweenService:Create(
		wheel,
		TweenInfo.new(5.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Rotation = target }
	)
	tween:Play()
	tween.Completed:Wait()
	if not running then
		return
	end
	result.Text = "YOU WON " .. string.gsub(tostring(r.text), "AP", "👽")
	sub.Text = "Paid into your station the next time you start it."
	closeBtn.Visible = true
	local pulse = TweenService:Create(
		result,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ TextSize = 40 }
	)
	pulse:Play()
end)

return nil
