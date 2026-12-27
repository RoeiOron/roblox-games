--!strict
-- Shows what the next rebirth gives and which pancakes it still needs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local GearSettings = require(Shared.settings.Gear)
local PancakeSettings = require(Shared.settings.Pancakes)
local Format = require(Shared.logic.Format)
local PancakeKinds = require(Shared.logic.PancakeKinds)
local RebirthMath = require(Shared.logic.RebirthMath)

local Client = script.Parent.Parent
local Hud = require(Client.ui.Hud)
local PlayerStats = require(Client.ui.PlayerStats)
local Theme = require(Client.ui.Theme)
local Toasts = require(Client.ui.Toasts)
local Widgets = require(Client.ui.Widgets)
local Windows = require(Client.ui.Windows)

local Remotes = ReplicatedStorage.Remotes
local RebirthRemote = Remotes.Rebirth :: RemoteFunction

local RebirthWindow = {}

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

local unlocks: Frame
local requirements: Frame
local moneyFill: Frame
local moneyText: TextLabel
local rebirthButton: TextButton

local function heading(window: Frame, name: string, text: string, y: number)
	local l = Widgets.label(
		window,
		name,
		text,
		UDim2.new(1, -30, 0, 30),
		UDim2.fromOffset(15, y),
		26,
		Theme.BUTTER,
		Enum.TextXAlignment.Center
	)
	l.ZIndex = 2
	Widgets.outline(l, 2)
end

local function tileRow(window: Frame, y: number, height: number, gap: number): Frame
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.Size = UDim2.new(1, -30, 0, height)
	row.Position = UDim2.fromOffset(15, y)
	row.ZIndex = 2
	row.Parent = window
	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, gap)
	layout.Parent = row
	return row
end

local function tile(row: Frame, width: number, title: string): Frame
	local t = Instance.new("Frame")
	t.Size = UDim2.fromOffset(width, 104)
	t.BackgroundColor3 = Color3.fromRGB(70, 52, 40)
	t.BorderSizePixel = 0
	t.ZIndex = 3
	Widgets.corner(t, 10)
	Widgets.stroke(t, Color3.fromRGB(30, 20, 12), 3)
	t.Parent = row
	local top = Widgets.label(
		t,
		"Top",
		title,
		UDim2.new(1, -8, 0, 24),
		UDim2.fromOffset(4, 4),
		16,
		WHITE,
		Enum.TextXAlignment.Center
	)
	top.ZIndex = 4
	top.TextScaled = true
	Widgets.outline(top, 1.5, BLACK)
	return t
end

local function unlockTile(title: string, text: string, color: Color3)
	local l = Widgets.label(
		tile(unlocks, 110, title),
		"Mid",
		text,
		UDim2.new(1, -8, 0, 60),
		UDim2.fromOffset(4, 32),
		30,
		color,
		Enum.TextXAlignment.Center
	)
	l.ZIndex = 4
	l.TextWrapped = true
	Widgets.outline(l, 2, BLACK)
end

-- A missing pancake is shown as a black shape.
local function requirementTile(kind: string, isOnPlate: boolean)
	local t = tile(requirements, 130, PancakeKinds.name(kind))
	local icon = Widgets.kindIcon(t, kind, 56, UDim2.new(0.5, -28, 0, 30), 4)
	if not isOnPlate then
		icon.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
		local picture = icon:FindFirstChildOfClass("ImageLabel")
		if picture then
			picture.ImageColor3 = BLACK
		end
	end
	local mark = Widgets.label(
		t,
		"Mark",
		if isOnPlate then "✅" else "❌",
		UDim2.fromOffset(28, 28),
		UDim2.new(1, -30, 1, -30),
		20,
		WHITE,
		Enum.TextXAlignment.Center
	)
	mark.ZIndex = 5
end

local function clearTiles(row: Frame)
	for _, child in ipairs(row:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function showUnlocks(nextRebirth: number)
	clearTiles(unlocks)
	unlockTile("PLATE", "+1 SLOT", Color3.fromRGB(120, 255, 120))
	for _, gear in ipairs(GearSettings.List) do
		if gear.kind == "pan" and gear.rebirth == nextRebirth then
			unlockTile(gear.name:upper(), gear.icon, WHITE)
		end
	end
	for _, tier in ipairs(PancakeSettings.Tiers) do
		if tier.needRebirth == nextRebirth then
			unlockTile(tier.name:upper() .. " GRIDDLE", "🔥", WHITE)
		end
	end
end

-- Returns true if every required pancake is on the plate.
local function showRequirements(nextRebirth: number): boolean
	clearTiles(requirements)
	local onPlate = PlayerStats.list("SlotsData")
	local hasAll = true
	for _, kind in ipairs(RebirthMath.requirements(nextRebirth)) do
		local index = table.find(onPlate, kind)
		if index then
			table.remove(onPlate, index)
		else
			hasAll = false
		end
		requirementTile(kind, index ~= nil)
	end
	return hasAll
end

local function refresh()
	local coins = PlayerStats.number("Coins")
	local cost = math.max(1, PlayerStats.number("RebirthCost"))
	local nextRebirth = PlayerStats.number("Rebirths") + 1
	showUnlocks(nextRebirth)
	moneyFill.Size = UDim2.fromScale(math.clamp(coins / cost, 0, 1), 1)
	moneyText.Text = ("$ %s / $ %s"):format(Format.short(math.min(coins, cost)), Format.short(cost))
	local isReady = showRequirements(nextRebirth) and coins >= cost
	rebirthButton.BackgroundColor3 = if isReady then Color3.fromRGB(200, 150, 30) else Color3.fromRGB(150, 130, 110)
	rebirthButton.Text = if isReady then "✨ REBIRTH" else "✨ REBIRTH  (not yet)"
end

function RebirthWindow.init()
	local window = Windows.create("rebirth", "✨ REBIRTH", Vector2.new(700, 560))
	local warning = Widgets.label(
		window,
		"Warn",
		"[WARNING] You will lose all cash and the required pancakes when you Rebirth",
		UDim2.new(1, -30, 0, 26),
		UDim2.fromOffset(15, 74),
		19,
		Color3.fromRGB(235, 120, 30),
		Enum.TextXAlignment.Center
	)
	warning.ZIndex = 2
	warning.TextScaled = true
	heading(window, "UnlockHead", "You Will Unlock:", 106)
	unlocks = tileRow(window, 140, 110, 8)
	heading(window, "ReqHead", "Requirements:", 256)
	local moneyBar
	moneyBar, moneyFill, moneyText =
		Widgets.bar(window, "Money", UDim2.new(1, -60, 0, 38), UDim2.new(0.5, 0, 0, 334), Theme.GOOD, Theme.BORDER)
	moneyBar.Visible = true
	moneyBar.ZIndex = 2
	moneyFill.ZIndex = 3
	moneyText.ZIndex = 4
	moneyText.TextSize = 24
	requirements = tileRow(window, 346, 112, 10)
	rebirthButton = Widgets.button(
		window,
		"Go",
		"✨ REBIRTH",
		UDim2.fromOffset(340, 62),
		UDim2.new(0.5, -170, 1, -78),
		Theme.SYRUP,
		Theme.CREAM
	)
	rebirthButton.TextSize = 34
	rebirthButton.ZIndex = 2
	Widgets.outline(rebirthButton, 2.5)
	Widgets.stroke(rebirthButton, Theme.DARK_BORDER, 3)
	rebirthButton.MouseButton1Click:Connect(function()
		local ok, message = RebirthRemote:InvokeServer()
		Toasts.showResult(ok, message)
		if ok then
			Windows.close("rebirth")
		end
	end)

	Hud.menuButtons.rebirth.MouseButton1Click:Connect(function()
		Windows.toggle("rebirth")
		refresh()
	end)
	-- Coins change every second, so a closed window is left alone.
	PlayerStats.watch({ "Coins", "Rebirths", "RebirthCost", "SlotsData" }, function()
		if Windows.isOpen("rebirth") then
			refresh()
		end
	end)
end

return RebirthWindow
