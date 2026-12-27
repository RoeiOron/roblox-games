--!strict
--[[
	  • one row of dark numbered slots at the bottom middle, above the bottom buttons
	  • 1 ✋ Hand · 2 Fists (everyone, StarterPack) · then weapons you own (Tools with a "Hotbar"
	    attribute) · then the coils you own (GearKey). Nothing you don't own shows up: the Shop sells it.
	  • keys 1-9 / 0, tap / click a slot, pad L1 / R1 = previous / next. The slot in your hand gets a
	    white outline; a small box beside the bar shows that tool's controls (keyboard / pad only).
	  • the coil logic itself stays in GearTools (it hid its own 1-2-3 bar).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
-- punch test: no hotbar yet; the coil bar (GearTools) works like before
if Config.Ragdoll.Lite then
	return nil
end
local player = Players.LocalPlayer
local SLOT, GAP = 68, 7

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeHotbar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.BackgroundTransparency = 1
bar.Size = UDim2.fromOffset(SLOT, SLOT)
bar.Position = UDim2.new(0.5, 0, 1, -120)
bar.Parent = gui
local barScale = Instance.new("UIScale")
barScale.Parent = bar
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.VerticalAlignment = Enum.VerticalAlignment.Bottom
list.Padding = UDim.new(0, GAP)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = bar

-- the controls of the tool in your hand (PC / gamepad)
local hint = Instance.new("Frame")
hint.Name = "Hint"
hint.AnchorPoint = Vector2.new(1, 1)
hint.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
hint.BackgroundTransparency = 0.2
hint.AutomaticSize = Enum.AutomaticSize.XY
hint.Size = UDim2.fromOffset(0, 0)
hint.Visible = false
hint.Parent = gui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = hint
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, 8)
	p.PaddingRight = UDim.new(0, 10)
	p.PaddingTop = UDim.new(0, 6)
	p.PaddingBottom = UDim.new(0, 6)
	p.Parent = hint
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, 4)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = hint
end
local hintScale = Instance.new("UIScale")
hintScale.Parent = hint

local HINTS = {
	Hand = {
		keys = { { "Click", "grab / drop" }, { "Right-click", "throw" }, { "Wheel", "nearer / farther" } },
		pad = { { "R2", "grab / drop" }, { "L2", "throw" } },
	},
	Fist = {
		keys = { { "Click", "punch" }, { "R", "ragdoll (on a tree)" } },
		pad = { { "R2", "punch" }, { "B", "ragdoll (on a tree)" } },
	},
	GrappleHook = { keys = { { "Click", "hook a spot" } }, pad = { { "R2", "hook a spot" } } },
}

local function hintLine(i: number, key: string, text: string)
	local row = Instance.new("Frame")
	row.BackgroundTransparency = 1
	row.AutomaticSize = Enum.AutomaticSize.XY
	row.Size = UDim2.fromOffset(0, 22)
	row.LayoutOrder = i
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Padding = UDim.new(0, 6)
	l.Parent = row
	local k = Instance.new("TextLabel")
	k.BackgroundColor3 = Color3.fromRGB(58, 58, 66)
	k.AutomaticSize = Enum.AutomaticSize.X
	k.Size = UDim2.fromOffset(26, 26)
	k.FontFace = Config.FONT
	k.TextSize = 17
	k.TextColor3 = Color3.new(1, 1, 1)
	k.Text = key
	local kc = Instance.new("UICorner")
	kc.CornerRadius = UDim.new(0, 5)
	kc.Parent = k
	local kp = Instance.new("UIPadding")
	kp.PaddingLeft = UDim.new(0, 6)
	kp.PaddingRight = UDim.new(0, 6)
	kp.Parent = k
	k.Parent = row
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, 26)
	t.FontFace = Config.FONT
	t.TextSize = 19
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Text = text
	t.Parent = row
	row.Parent = hint
end

local function touchOnly(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local shownHint = ""
local hintWanted = false
local function setHint(kind: string?)
	local pad = UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1
	local id = (kind or "") .. (pad and "#pad" or "")
	if id == shownHint then
		return
	end
	shownHint = id
	for _, c in hint:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local h = kind and HINTS[kind]
	if not h or touchOnly() then
		hintWanted = false
		hint.Visible = false
		return
	end
	for i, line in (pad and h.pad or h.keys) do
		hintLine(i, line[1], line[2])
	end
	hintWanted = true
	hint.Visible = bar.Visible
end

-- what's in the bar
local function order(t: Tool): number
	local o = t:GetAttribute("HotbarOrder")
	if typeof(o) == "number" then
		return o
	end
	local key = t:GetAttribute("GearKey")
	if key then
		for i, def in Config.GearTools do
			if def.Key == key then
				return 50 + i
			end
		end
	end
	return 99
end

local function iconOf(t: Tool): string
	local i = t:GetAttribute("Icon")
	if typeof(i) == "string" then
		return i
	end
	local def = Config.GearToolByKey(t:GetAttribute("GearKey") or "")
	return def and def.Icon or "❔"
end

local function kindOf(t: Tool?): string?
	if not t then
		return nil
	end
	return t:GetAttribute("Hotbar") or t:GetAttribute("GearKey")
end

local function tools(): { Tool }
	local out = {}
	local seen = {}
	local function add(c: Instance?)
		if not c then
			return
		end
		for _, t in c:GetChildren() do
			if t:IsA("Tool") and not seen[t.Name] and (t:GetAttribute("Hotbar") or t:GetAttribute("GearKey")) then
				seen[t.Name] = true
				table.insert(out, t)
			end
		end
	end
	add(player.Character)
	add(player:FindFirstChildOfClass("Backpack"))
	table.sort(out, function(a, b)
		return order(a) < order(b)
	end)
	return out
end

local function held(): Tool?
	local char = player.Character
	return char and char:FindFirstChildOfClass("Tool") or nil
end

local function toggle(t: Tool)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	if t.Parent == char then
		hum:UnequipTools()
	else
		hum:EquipTool(t)
	end
end

local slots: { { button: TextButton, stroke: UIStroke, tool: Tool } } = {}
local current: { Tool } = {}

local function makeSlot(i: number, t: Tool)
	local b = Instance.new("TextButton")
	b.Name = "Slot" .. i
	b.LayoutOrder = i
	b.Size = UDim2.fromOffset(SLOT, SLOT)
	b.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	b.BackgroundTransparency = 0.15
	b.AutoButtonColor = true
	b.Text = ""
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = 3
	s.Transparency = 1
	s.Parent = b
	local icon = Instance.new("TextLabel")
	icon.Name = "Icon"
	icon.BackgroundTransparency = 1
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.55)
	icon.Size = UDim2.fromScale(0.68, 0.68)
	icon.FontFace = Config.FONT
	icon.TextScaled = true
	icon.Text = iconOf(t)
	icon.Parent = b
	local num = Instance.new("TextLabel")
	num.Name = "Num"
	num.BackgroundTransparency = 1
	num.Position = UDim2.fromOffset(5, 2)
	num.Size = UDim2.fromOffset(18, 18)
	num.FontFace = Config.FONT
	num.TextSize = 16
	num.TextXAlignment = Enum.TextXAlignment.Left
	num.TextColor3 = Color3.new(1, 1, 1)
	num.Text = tostring(i % 10)
	num.Parent = b
	-- the tool's name on hover (PC)
	local tip = Instance.new("TextLabel")
	tip.Name = "Tip"
	tip.AnchorPoint = Vector2.new(0.5, 1)
	tip.Position = UDim2.new(0.5, 0, 0, -4)
	tip.AutomaticSize = Enum.AutomaticSize.X
	tip.Size = UDim2.fromOffset(0, 22)
	tip.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
	tip.BackgroundTransparency = 0.15
	tip.FontFace = Config.FONT
	tip.TextSize = 15
	tip.TextColor3 = Color3.new(1, 1, 1)
	tip.Text = t.Name
	tip.Visible = false
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 6)
	tc.Parent = tip
	local tp = Instance.new("UIPadding")
	tp.PaddingLeft = UDim.new(0, 7)
	tp.PaddingRight = UDim.new(0, 7)
	tp.Parent = tip
	tip.Parent = b
	b.MouseEnter:Connect(function()
		tip.Visible = not touchOnly()
	end)
	b.MouseLeave:Connect(function()
		tip.Visible = false
	end)
	b.Activated:Connect(function()
		toggle(t)
	end)
	b.Parent = bar
	return { button = b, stroke = s, tool = t }
end

local function refresh()
	local h = held()
	for _, s in slots do
		local on = s.tool == h
		s.stroke.Transparency = on and 0 or 1
		s.button.BackgroundTransparency = on and 0.05 or 0.15
	end
	setHint(kindOf(h))
end

local function rebuild()
	local now = tools()
	local same = #now == #current
	if same then
		for i, t in now do
			if current[i] ~= t then
				same = false
				break
			end
		end
	end
	if not same then
		for _, s in slots do
			s.button:Destroy()
		end
		table.clear(slots)
		current = now
		for i, t in now do
			if i > 10 then
				break
			end
			table.insert(slots, makeSlot(i, t))
		end
		bar.Size = UDim2.fromOffset(math.max(1, #slots) * (SLOT + GAP) - GAP, SLOT)
	end
	refresh()
end

local pending = false
local function queue()
	if pending then
		return
	end
	pending = true
	task.defer(function()
		pending = false
		rebuild()
	end)
end

local function watch(c: Instance)
	c.ChildAdded:Connect(queue)
	c.ChildRemoved:Connect(queue)
end
player.CharacterAdded:Connect(function(char)
	watch(char)
	task.defer(function()
		local bp = player:WaitForChild("Backpack", 10)
		if bp then
			watch(bp)
		end
		queue()
	end)
end)
if player.Character then
	watch(player.Character)
end
do
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		watch(bp)
	end
end
queue()

-- keys
local NUM = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6,
	[Enum.KeyCode.Seven] = 7,
	[Enum.KeyCode.Eight] = 8,
	[Enum.KeyCode.Nine] = 9,
	[Enum.KeyCode.Zero] = 10,
}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local i = NUM[input.KeyCode]
	if i and slots[i] then
		toggle(slots[i].tool)
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonL1 or input.KeyCode == Enum.KeyCode.ButtonR1 then
		if #slots == 0 then
			return
		end
		local h = held()
		local at = 0
		for k, s in slots do
			if s.tool == h then
				at = k
			end
		end
		local step = input.KeyCode == Enum.KeyCode.ButtonR1 and 1 or -1
		local nxt = at + step
		if nxt < 1 then
			nxt = #slots
		elseif nxt > #slots then
			nxt = 1
		end
		toggle(slots[nxt].tool)
	end
end)
UserInputService.LastInputTypeChanged:Connect(function()
	setHint(kindOf(held()))
end)

-- where: the bottom middle, just above the bottom buttons (and the quick-sell buttons when they show)
local function nearWorldTree(): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local c = wt and wt:GetAttribute("Center")
	if not (root and typeof(c) == "Vector3") then
		return false
	end
	return Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude < 130
end

local function place()
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	local main = hud
		and (hud:FindFirstChild("ClimbBar") and hud.ClimbBar.Visible and hud.ClimbBar or hud:FindFirstChild("MainBar"))
	local gx, gy = gui.AbsolutePosition.X, gui.AbsolutePosition.Y
	local top = gui.AbsoluteSize.Y - 110
	local scale = 1
	if main and main:IsA("GuiObject") and main.Visible and main.AbsoluteSize.X > 10 then
		top = main.AbsolutePosition.Y
		local sc = main:FindFirstChildOfClass("UIScale")
		scale = sc and sc.Scale or 1
	end
	local qs = player.PlayerGui:FindFirstChild("SkyTreeQuickSell")
	if qs then
		for _, q in qs:GetDescendants() do
			if q:IsA("TextButton") and q.Visible and q.AbsoluteSize.Y > 0 then
				top = math.min(top, q.AbsolutePosition.Y)
			end
		end
	end
	scale = math.clamp(scale, 0.85, 1.2)
	barScale.Scale = scale
	hintScale.Scale = scale
	bar.Position = UDim2.fromOffset(gui.AbsoluteSize.X / 2, top - 10 - gy)
	local w = bar.Size.X.Offset * scale
	hint.Position = UDim2.fromOffset(gui.AbsoluteSize.X / 2 - w / 2 - 10, top - 10 - gy)
	local show = not Config.IsQuietStart(player) or nearWorldTree() or #slots > 2
	bar.Visible = show and #slots > 0
	hint.Visible = bar.Visible and hintWanted
end
task.spawn(function()
	while true do
		place()
		task.wait(0.25)
	end
end)

return nil
