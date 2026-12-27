--!strict
-- Units, music and sound settings.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local player = Players.LocalPlayer
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)

local SettingsWindow = {}

-- SETTINGS window (Menu > Settings). The server saves every choice (remotes SetUnits / SetSound ->
-- attributes Imperial / MusicOff / SfxOff).
local setUnits = remotes:WaitForChild("SetUnits")
local setSound = remotes:WaitForChild("SetSound")
local settingsBody
SettingsWindow.settingsWin, settingsBody, SettingsWindow.settingsScale =
	Windows.window("Settings", 440, 536, "⚙️ Settings", Color3.fromRGB(110, 125, 150))
local settingsPaint: { () -> () } = {}
function SettingsWindow.settingRow(order: number, text: string): Frame
	local r = Instance.new("Frame")
	r.BackgroundColor3 = Color3.fromRGB(25, 45, 90)
	r.BackgroundTransparency = 0.25
	r.Size = UDim2.new(1, 0, 0, 62)
	r.Position = UDim2.fromOffset(0, (order - 1) * 72)
	r.Parent = settingsBody
	MenuParts.corner(r, 12)
	local l = MenuParts.label(r, text, UDim2.new(1, -196, 1, -16), UDim2.fromOffset(12, 8), 28, nil, 2.5)
	l.TextXAlignment = Enum.TextXAlignment.Left
	return r
end
-- a switch button: green when it's the active choice, grey otherwise
local function switchButton(
	row: Frame,
	x: number,
	w: number,
	text: string,
	isOn: () -> boolean,
	onTap: () -> ()
): TextLabel
	local b = MenuParts.chunkyButton(row, Color3.fromRGB(60, 200, 80), UDim2.fromOffset(w, 46), UDim2.new(1, x, 0.5, 0))
	b.AnchorPoint = Vector2.new(0, 0.5)
	local t = MenuParts.label(b, text, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 26, nil, 2.5)
	t.ZIndex = 6
	b.Activated:Connect(onTap)
	table.insert(settingsPaint, function()
		local on = isOn()
		b.BackgroundColor3 = on and Color3.fromRGB(60, 200, 80) or Color3.fromRGB(80, 88, 105)
		t.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(190, 195, 210)
	end)
	return t
end
function SettingsWindow.paintSettings()
	for _, f in settingsPaint do
		f()
	end
end
do
	-- m | ft (most players are American; the first time it's chosen by country)
	local units = SettingsWindow.settingRow(1, "📏 Height units")
	for i, u in { { false, "m" }, { true, "ft" } } do
		switchButton(units, -176 + (i - 1) * 84, 76, u[2], function()
			return (MenuParts.attr("Imperial") == true) == u[1]
		end, function()
			if (MenuParts.attr("Imperial") == true) ~= u[1] then
				setUnits:FireServer(u[1]) -- the server saves it and flips the attribute
			end
		end)
	end
	-- / on-off
	for i, s in { { "Music", "🎵 Music" }, { "Sfx", "🔊 Sound effects" } } do
		local key = s[1]
		local function on(): boolean
			return MenuParts.attr(key .. "Off") ~= 1
		end
		local t = switchButton(SettingsWindow.settingRow(i + 1, s[2]), -176, 160, "ON", on, function()
			setSound:FireServer(key, not on())
		end)
		table.insert(settingsPaint, function()
			t.Text = on() and "ON" or "OFF"
		end)
	end
	-- x2 Climb on / off + climb speed. The server saves them (remote SetClimb -> attributes FastClimbOff
	-- / ClimbSpeedPct); the HUD uses them. The World Tree's fair speed doesn't change.
	local setClimb = remotes:WaitForChild("SetClimb")
	local x2 = switchButton(SettingsWindow.settingRow(4, "⚡ x2 Climb"), -176, 160, "ON", function()
		return MenuParts.hasPass("FastClimb") and MenuParts.attr("FastClimbOff") ~= 1
	end, function()
		if not MenuParts.hasPass("FastClimb") then
			openWindow:Fire("Offer", "FastClimb")
		else
			setClimb:FireServer("X2", MenuParts.attr("FastClimbOff") == 1)
		end
	end)
	table.insert(settingsPaint, function()
		x2.Text = not MenuParts.hasPass("FastClimb") and "🔒 GET"
			or (MenuParts.attr("FastClimbOff") == 1 and "OFF" or "ON")
	end)
	local speedRow = SettingsWindow.settingRow(5, "🧗 Climb speed")
	local function pct(): number
		return math.clamp(MenuParts.attr("ClimbSpeedPct") or 100, 10, 100)
	end
	local minus = MenuParts.chunkyButton(
		speedRow,
		Color3.fromRGB(80, 140, 255),
		UDim2.fromOffset(46, 46),
		UDim2.new(1, -176, 0.5, 0)
	)
	minus.AnchorPoint = Vector2.new(0, 0.5)
	minus.Name = "ClimbSlower"
	MenuParts.label(minus, "-", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 32, nil, 2.5).ZIndex = 6
	local value =
		MenuParts.label(speedRow, "100%", UDim2.fromOffset(64, 40), UDim2.new(1, -126, 0.5, -20), 26, nil, 2.5)
	local plus = MenuParts.chunkyButton(
		speedRow,
		Color3.fromRGB(80, 140, 255),
		UDim2.fromOffset(46, 46),
		UDim2.new(1, -60, 0.5, 0)
	)
	plus.AnchorPoint = Vector2.new(0, 0.5)
	plus.Name = "ClimbFaster"
	MenuParts.label(plus, "+", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 32, nil, 2.5).ZIndex = 6
	minus.Activated:Connect(function()
		if pct() > 10 then
			setClimb:FireServer("Pct", pct() - 10)
		end
	end)
	plus.Activated:Connect(function()
		if pct() < 100 then
			setClimb:FireServer("Pct", pct() + 10)
		end
	end)
	table.insert(settingsPaint, function()
		value.Text = pct() .. "%"
		minus.BackgroundColor3 = pct() > 10 and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(80, 88, 105)
		plus.BackgroundColor3 = pct() < 100 and Color3.fromRGB(80, 140, 255) or Color3.fromRGB(80, 88, 105)
	end)
end
for _, n in { "Imperial", "MusicOff", "SfxOff", "FastClimbOff", "ClimbSpeedPct", "Pass_FastClimb" } do
	player:GetAttributeChangedSignal(n):Connect(SettingsWindow.paintSettings)
end
SettingsWindow.paintSettings()

return SettingsWindow
