--!strict
--[[
	the elevator's floor picker.

	Opens when you use any ProximityPrompt named "ElevatorPrompt" (the platform on your
	plot, or the platforms on the Sky / Space floors). Shows every floor:
	  • "You are here"  • GO (unlocked)  • + which tree unlocks it (the next goal!)

	The client only SHOWS and ASKS: Travel:FireServer(floorIndex). The server
	(LayerService) checks the floor is unlocked, that you stand at an elevator, rate-limits,
	and then moves you.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local travelRemote = remotes:WaitForChild("Travel")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local openWindow = ClientEvents.get("OpenWindow")

-- UI helpers (same chunky look as Menu)
local INK = Color3.fromRGB(15, 15, 22)

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
local function border(parent: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end
local function shine(parent: Instance)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = parent
end
local function label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	maxSize: number,
	color: Color3?,
	outline: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.ZIndex = 4
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = outline or 2.5
	s.Parent = l
	return l
end
local function chunkyButton(parent: Instance, color: Color3, size: UDim2, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Size = size
	b.Position = pos
	b.ZIndex = 3
	b.Parent = parent
	corner(b, 10)
	border(b, INK, 3)
	shine(b)
	return b
end

-- Window
local ROW_H, ROW_GAP = 74, 10
local W = 430
local H = 76 + #Config.Layers * (ROW_H + ROW_GAP) + 10

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeElevator"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.5)
win.Size = UDim2.fromOffset(W, H)
win.BackgroundColor3 = Color3.fromRGB(32, 44, 70)
win.Parent = gui
corner(win, 18)
border(win, INK, 5)
UIKit.skin(win, { top = 70 }) -- blue glossy frame + LEGO-stud panel
local winScale = Instance.new("UIScale")
winScale.Parent = win

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 62)
header.BackgroundColor3 = Color3.fromRGB(40, 150, 255)
header.Parent = win
corner(header, 18)
shine(header)
UIKit.skinHeader(header)
label(header, "▲ Elevator", UDim2.new(1, -120, 0, 46), UDim2.fromOffset(60, 8), 38, nil, 3.5)

local close = chunkyButton(win, Color3.fromRGB(225, 60, 60), UDim2.fromOffset(46, 46), UDim2.new(1, -58, 0, 8))
label(close, "X", UDim2.fromScale(1, 1), UDim2.new(), 28, nil, 2.5).ZIndex = 5

local FLOOR_COLORS = {
	Color3.fromRGB(70, 165, 80), -- Earth
	Color3.fromRGB(80, 160, 235), -- Sky
	Color3.fromRGB(105, 70, 190), -- Space
}

local rows = {}
-- highest floor at the top, like a real elevator panel
for i = #Config.Layers, 1, -1 do
	local layer = Config.Layers[i]
	local slot = #Config.Layers - i
	local row = Instance.new("Frame")
	row.Position = UDim2.fromOffset(14, 74 + slot * (ROW_H + ROW_GAP))
	row.Size = UDim2.new(1, -28, 0, ROW_H)
	row.BackgroundColor3 = FLOOR_COLORS[i] or FLOOR_COLORS[1]
	row.Parent = win
	corner(row, 12)
	border(row, INK, 3)
	shine(row)

	local name = label(row, layer.Display, UDim2.new(0.6, 0, 0, 36), UDim2.fromOffset(14, 6), 32, nil, 3)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local sub =
		label(row, "", UDim2.new(0.62, 0, 0, 24), UDim2.fromOffset(14, 42), 20, Color3.fromRGB(255, 245, 210), 2)
	sub.TextXAlignment = Enum.TextXAlignment.Left

	local go = chunkyButton(row, Color3.fromRGB(60, 200, 80), UDim2.fromOffset(120, 50), UDim2.new(1, -132, 0.5, -25))
	local goText = label(go, "GO", UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 28, nil, 2.5)
	goText.ZIndex = 5

	rows[i] = { sub = sub, go = go, goText = goText }
	go.Activated:Connect(function()
		if rows[i].canGo then
			travelRemote:FireServer(i) -- the server decides
			gui.Enabled = false
		end
	end)
end

-- State
local openPad: BasePart? = nil

local function rootPart(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- which floor you're standing on (by height)
local function currentFloor(): number
	local root = rootPart()
	if not root then
		return 1
	end
	local current = 1
	for i, l in Config.Layers do
		if root.Position.Y >= l.FloorY - 5 then
			current = i
		end
	end
	return current
end

local function refresh()
	local unlocked = player:GetAttribute("Layer") or 1
	local here = currentFloor()
	for i, r in rows do
		local layer = Config.Layers[i]
		r.canGo = false
		if i == here then
			r.sub.Text = "You are here"
			r.goText.Text = "HERE"
			r.go.BackgroundColor3 = Color3.fromRGB(110, 115, 130)
		elseif i <= unlocked then
			r.sub.Text = i == 1 and "Back to your plot" or "Arrive next to your tree"
			r.goText.Text = "GO"
			r.go.BackgroundColor3 = Color3.fromRGB(60, 200, 80)
			r.canGo = true
		else
			-- the tree that opens it stays a mystery ("???"), only its number is told
			r.sub.Text = layer.UnlockTier and string.format("🔒 Opens with tree #%d: ???", layer.UnlockTier)
				or "Locked"
			r.goText.Text = "LOCKED"
			r.go.BackgroundColor3 = Color3.fromRGB(80, 80, 92)
		end
	end
end

local function hide()
	gui.Enabled = false
	openPad = nil
end

local function open(pad: BasePart)
	openPad = pad
	openWindow:Fire("Elevator") -- closes the other windows
	refresh()
	gui.Enabled = true
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fit =
		math.clamp(math.min((vs.X - 20) / W, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / H), 0.45, 1)
	winScale.Scale = fit * 0.6
	TweenService:Create(winScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
end

close.Activated:Connect(hide)
player:GetAttributeChangedSignal("Layer"):Connect(function()
	if gui.Enabled then
		refresh()
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
	if who ~= player or prompt.Name ~= "ElevatorPrompt" then
		return
	end
	local pad = prompt.Parent
	if pad and pad:IsA("BasePart") then
		if gui.Enabled and openPad == pad then
			hide()
		else
			open(pad)
		end
	end
end)

openWindow.Event:Connect(function(which)
	if which ~= "Elevator" and gui.Enabled then
		hide() -- another window opened
	end
end)

-- close when you walk away from the pad
task.spawn(function()
	while true do
		task.wait(0.3)
		if gui.Enabled then
			local root = rootPart()
			if not (root and openPad and openPad.Parent) or (root.Position - openPad.Position).Magnitude > 16 then
				hide()
			end
		end
	end
end)

return nil
