--!strict
-- The toy slots next to the hotbar.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local player = Players.LocalPlayer
local RC = Config.Ragdoll
local rgb = Color3.fromRGB

local ToyParts = require(script.Parent.ToyParts)

local ToySlots: any = {}

-- the two slots, next to the coil bar
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeToys"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local SLOT, GAP = 64, 10
local bar = Instance.new("Frame")
bar.Name = "Toys"
bar.BackgroundTransparency = 1
bar.Size = UDim2.fromOffset(2 * SLOT + GAP, SLOT + 14)
bar.Position = UDim2.new(0.5, 0, 1, -112)
bar.Visible = false
bar.Parent = gui
local barScale = Instance.new("UIScale")
barScale.Parent = bar

local function slot(i: number, name: string, color: Color3, icon: string, key: string)
	local b, ic = UIKit.button(
		bar,
		color,
		UDim2.fromOffset(SLOT, SLOT),
		UDim2.fromOffset((i - 1) * (SLOT + GAP), 14),
		2,
		icon,
		40
	)
	b.Name = name
	ic.Size = UDim2.new(1, -8, 1, -10)
	ic.Position = UDim2.fromOffset(4, 4)
	local num = UIKit.label(b, key, UDim2.fromOffset(18, 18), UDim2.fromOffset(4, 2), 16, 4, nil, 2)
	num.TextXAlignment = Enum.TextXAlignment.Left
	num.Visible = not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	return b, ic, b:FindFirstChildOfClass("UIStroke")
end
-- a sky-blue slot: the bat pops
local BAT_BG = rgb(70, 170, 255)
local batB, batIcon
batB, batIcon, ToySlots.batStroke = slot(1, "Bat", BAT_BG, "🏏", "4")

-- slot 4 = the Bug Spray at your tree; near the dummies at the World Tree it's the Bat
local function nearDummies(): boolean
	local _, _, root = ToyParts.charParts()
	local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
	local c = wt and wt:GetAttribute("Center")
	if not (root and typeof(c) == "Vector3") then
		return false
	end
	return Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude < 110 and root.Position.Y < 120
end
-- slot 4 = the Bat everywhere, and the Spray only while YOUR bugs are attacking (not at the
-- dummies)
local function bugsOnMe(): boolean
	local f = workspace:FindFirstChild("SkyTreeBugs")
	for _, b in f and f:GetChildren() or {} do
		if b:GetAttribute("Owner") == player.UserId then
			return true
		end
	end
	return false
end
-- the weapon you picked (DataService "Weapon"), if its tool is here
local function weaponPick(): string
	local key = player:GetAttribute("Weapon")
	if
		typeof(key) == "string"
		and key ~= "Bat"
		and Config.Weapons
		and Config.Weapons[key]
		and ToyParts.toolNamed(key)
	then
		return key
	end
	return "Bat"
end
local function slot4(): string
	return (bugsOnMe() and not nearDummies()) and "BugSpray" or weaponPick()
end
local SLOT4_TOOLS = { "Bat", "BugSpray" }
for _, k in (Config.Weapons and Config.Weapons.Order or {}) do
	if k ~= "Bat" then
		table.insert(SLOT4_TOOLS, k)
	end
end
local fruitB, fruitIcon, fruitStroke = slot(2, "Fruit", rgb(225, 70, 60), "🍎", "5")

-- a small note over the bar ("Bugs! Grab your bat")
ToySlots.note =
	UIKit.label(bar, "", UDim2.fromOffset(260, 26), UDim2.new(0.5, -130, 0, -22), 20, 3, rgb(255, 235, 120), 3)
ToySlots.note.Visible = false

local function refreshFruitSlot()
	local tier = math.clamp(player:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
	local def = Config.Trees[tier]
	fruitIcon.Text = ToyParts.FRUIT_ICON[def.Fruit] or "🍎"
	fruitB.BackgroundColor3 = def.FruitColor or rgb(225, 70, 60)
end
refreshFruitSlot()
player:GetAttributeChangedSignal("TreeTier"):Connect(refreshFruitSlot)

ToySlots.glowing = false -- (a bug wave: the bat slot pulses, see the end)
function ToySlots.refreshHeld()
	if ToySlots.glowing then
		return
	end
	local _, batHeld = ToyParts.toolNamed(slot4())
	local _, fruitHeld = ToyParts.toolNamed("Fruit")
	if ToySlots.batStroke then
		ToySlots.batStroke.Color = batHeld and rgb(255, 225, 40) or UIKit.INK
		ToySlots.batStroke.Thickness = batHeld and 5 or 3
	end
	if fruitStroke then
		fruitStroke.Color = fruitHeld and rgb(255, 225, 40) or UIKit.INK
		fruitStroke.Thickness = fruitHeld and 5 or 3
	end
end

local function toggle(name: string)
	local _, hum = ToyParts.charParts()
	if not hum or hum.Health <= 0 then
		return
	end
	local tool, held = ToyParts.toolNamed(name)
	if held then
		hum:UnequipTools()
	elseif tool then
		hum:EquipTool(tool)
	end
	task.defer(ToySlots.refreshHeld)
end
batB.Activated:Connect(function()
	toggle(slot4())
end)
fruitB.Activated:Connect(function()
	toggle("Fruit")
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or RC.UnifiedBar then
		return
	end
	if input.KeyCode == Enum.KeyCode.Four then
		toggle(slot4())
	elseif input.KeyCode == Enum.KeyCode.Five then
		toggle("Fruit")
	end
end)

-- left of the coil bar when it shows, else where it would be (GearTools places it)
task.spawn(function()
	while true do
		local gear = player.PlayerGui:FindFirstChild("SkyTreeGearBar")
		local slots = gear and gear:FindFirstChild("Slots")
		if slots and slots:IsA("GuiObject") and slots.AbsoluteSize.X > 0 then
			local sc = slots:FindFirstChildOfClass("UIScale")
			local s = sc and sc.Scale or 1
			barScale.Scale = s
			local w = bar.Size.X.Offset * s
			local h = bar.Size.Y.Offset * s
			local gx, gy = gui.AbsolutePosition.X, gui.AbsolutePosition.Y
			local sx, sy = slots.AbsolutePosition.X, slots.AbsolutePosition.Y
			local sw = slots.AbsoluteSize.X
			local left, top
			if not slots.Visible then
				-- no coil bar: right where it would be (GearTools keeps that spot clear)
				left, top = sx, sy
			else
				-- right of the coils when there's room, else on top of them
				local limit = gx + gui.AbsoluteSize.X - 12
				local touch = player.PlayerGui:FindFirstChild("TouchGui")
				local jump = touch and touch:FindFirstChild("JumpButton", true)
				if jump and jump:IsA("GuiObject") and jump.Visible and jump.AbsoluteSize.X > 0 then
					limit = math.min(limit, jump.AbsolutePosition.X - 8)
				end
				if sx + sw + GAP * s + w <= limit then
					left, top = sx + sw + GAP * s, sy
				else
					left, top = sx + sw - w, sy - h + 6 * s
				end
			end
			bar.AnchorPoint = Vector2.new(0, 0)
			bar.Position = UDim2.fromOffset(left - gx, top - gy)
		end
		-- shown from your first tree on (the very first minutes stay calm)
		bar.Visible = not RC.UnifiedBar and (player:GetAttribute("TreeTier") or 0) >= 1
		-- slot 4 follows where you are; holding the other one? swap it in your hand
		local want = slot4()
		local wdef = Config.Weapons and Config.Weapons[want]
		batIcon.Text = want == "BugSpray" and "🧴" or (wdef and wdef.Icon or "🏏")
		batB.BackgroundColor3 = want == "BugSpray" and rgb(70, 200, 90) or BAT_BG
		-- holding another slot-4 tool (the bat, the spray, another weapon)? swap it for this one
		for _, other in (RC.UnifiedBar and {} or SLOT4_TOOLS) do
			if other ~= want then
				local _, holdingOther = ToyParts.toolNamed(other)
				if holdingOther then
					local t = ToyParts.toolNamed(want)
					local _, hum = ToyParts.charParts()
					if t and hum then
						hum:EquipTool(t)
					end
					break
				end
			end
		end
		ToySlots.refreshHeld()
		task.wait(0.25)
	end
end)

return ToySlots
