--!strict
--[[
	the "Details" ODDS popup.

	Roblox "paid random items" policy: a paid LUCK BOOST (our Server Luck product) must show the
	new odds as numbers before you buy. This table shows, for ONE fruit, the exact chance of
	every mutation (and of none) — normal vs with Server Luck — low and high on the tree, for
	the weather right now. Numbers come from Config.MutationOdds = the same maths the server
	uses (FruitService.rollMutation), and each column adds up to 100%.

	Open it with the BindableEvent PlayerScripts.ShowOdds:Fire("ServerLuck").
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)

local showOdds = ClientEvents.get("ShowOdds")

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

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeOdds"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30 -- above the shop
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local dim = Instance.new("TextButton") -- tap outside to close
dim.Text = ""
dim.AutoButtonColor = false
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.5
dim.Parent = gui

local win = Instance.new("Frame")
win.Name = "Window"
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(600, 420)
win.BackgroundColor3 = Color3.fromRGB(30, 48, 44)
win.Parent = gui
local wc = Instance.new("UICorner")
wc.CornerRadius = UDim.new(0, 16)
wc.Parent = win
local ws = Instance.new("UIStroke")
ws.Color = INK
ws.Thickness = 4
ws.Parent = win
UIKit.skin(win, { top = 72, color = Color3.fromRGB(50, 175, 95) }) -- green glossy frame (luck) + LEGO-stud panel
local scale = Instance.new("UIScale")
scale.Parent = win

label(
	win,
	"🍀 Server Luck — odds for one fruit",
	UDim2.new(1, -70, 0, 34),
	UDim2.fromOffset(16, 10),
	28,
	Color3.fromRGB(150, 255, 170)
)
local sub = label(win, "", UDim2.new(1, -32, 0, 20), UDim2.fromOffset(16, 46), 17, Color3.fromRGB(210, 230, 220))

local close = Instance.new("TextButton")
close.Name = "Close"
close.AnchorPoint = Vector2.new(1, 0)
close.Position = UDim2.new(1, -10, 0, 10)
close.Size = UDim2.fromOffset(40, 40)
close.BackgroundColor3 = Color3.fromRGB(225, 60, 60)
close.FontFace = Config.FONT
close.TextSize = 24
close.TextColor3 = Color3.new(1, 1, 1)
close.Text = "X"
close.Parent = win
local cc = Instance.new("UICorner")
cc.CornerRadius = UDim.new(0, 10)
cc.Parent = close

local tableFrame = Instance.new("Frame")
tableFrame.BackgroundTransparency = 1
tableFrame.Position = UDim2.fromOffset(16, 74)
tableFrame.Size = UDim2.new(1, -32, 1, -110)
tableFrame.Parent = win
local tl = Instance.new("UIListLayout")
tl.SortOrder = Enum.SortOrder.LayoutOrder
tl.Padding = UDim.new(0, 2)
tl.Parent = tableFrame

local foot = label(
	win,
	"Each column adds up to 100%. Higher fruit = better odds.",
	UDim2.new(1, -32, 0, 20),
	UDim2.new(0, 16, 1, -30),
	16,
	Color3.fromRGB(190, 210, 200)
)

local COLS = { 0.34, 0.33, 0.33 } -- name | normal | with luck
local function row(order: number, cells: { string }, color: Color3?, header: boolean?)
	local r = Instance.new("Frame")
	r.LayoutOrder = order
	r.Size = UDim2.new(1, 0, 0, header and 26 or 24)
	r.BackgroundColor3 = header and Color3.fromRGB(12, 36, 90) or Color3.fromRGB(30, 80, 160) -- blue rows on the stud panel
	r.BackgroundTransparency = header and 0 or (order % 2 == 0 and 0.2 or 0.5)
	r.BorderSizePixel = 0
	r.Parent = tableFrame
	local x = 0
	for i, text in cells do
		local l = label(
			r,
			text,
			UDim2.new(COLS[i], -8, 1, -4),
			UDim2.new(x, 4, 0, 2),
			header and 17 or 18,
			i == 1 and color or (header and Color3.fromRGB(255, 230, 140) or Color3.new(1, 1, 1))
		)
		l.TextXAlignment = i == 1 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
		x += COLS[i]
	end
end

local function pct(p: number): string
	if p >= 10 then
		return string.format("%.1f%%", p)
	end
	if p >= 1 then
		return string.format("%.2f%%", p)
	end
	return string.format("%.3f%%", p)
end

local function build()
	for _, c in tableFrame:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local weatherName = workspace:GetAttribute("Weather")
	if weatherName == "" then
		weatherName = nil
	end
	local w = weatherName and Config.WeatherByName(weatherName)
	sub.Text = "Weather now: " .. (w and w.Display or "☀️ Clear") .. "  ·  low on the tree → top of the tree"
	local low = Config.TreeFruit.MinHeightFraction
	local m = Config.ServerLuck.Multiplier
	-- a lucky private server already doubles every chance (stacks with Server Luck)
	local lucky = workspace:GetAttribute("LuckyServer") == true
		and player:GetAttribute("RandomItemsRestricted") == false
	local base = lucky and Config.LuckyServer.FruitLuckMult or 1
	if lucky then
		sub.Text ..= "  ·  🍀 Lucky server: x" .. base .. " already"
	end
	local nLow, nTop = Config.MutationOdds(low, weatherName, base), Config.MutationOdds(1, weatherName, base)
	local lLow, lTop = Config.MutationOdds(low, weatherName, base * m), Config.MutationOdds(1, weatherName, base * m)
	row(0, { "Mutation", lucky and ("Now (lucky x" .. base .. ")") or "Normal", "With Server Luck x" .. m }, nil, true)
	win.Size = UDim2.fromOffset(600, 74 + (#nLow + 1) * 26 + 50) -- fit the rows
	for i, o in nLow do
		local mut = Config.MutationByName(o.Name)
		local name = mut and string.format("%s (x%d $)", o.Name, mut.Multiplier) or "No mutation"
		row(
			i,
			{ name, pct(o.Pct) .. " → " .. pct(nTop[i].Pct), pct(lLow[i].Pct) .. " → " .. pct(lTop[i].Pct) },
			mut and mut.Color or Color3.fromRGB(220, 220, 220)
		)
	end
	foot.Text = "Each column adds up to 100%. During Sky Weather its weather mutation can grow too."
end

local function hide()
	gui.Enabled = false
end
close.Activated:Connect(hide)
dim.Activated:Connect(hide)
showOdds.Event:Connect(function()
	build()
	local vs = workspace.CurrentCamera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	scale.Scale = math.clamp(
		math.min((vs.X - 20) / 600, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / 420),
		0.45,
		1
	)
	gui.Enabled = true
end)
workspace:GetAttributeChangedSignal("Weather"):Connect(function()
	if gui.Enabled then
		build()
	end -- odds change with the weather: keep them live
end)

return nil
