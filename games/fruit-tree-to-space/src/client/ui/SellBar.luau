--!strict
--[[
	ONE hotbar for everything. Config.Ragdoll.UnifiedBar.
	  • dark numbered slots above the bottom buttons: the coils (not owned = R$ tag, tap = the info card), the
	    Bat, every weapon you own, the Bug Spray and your fruit throw. Keys 1-9 / 0 or tap.
	  • the last slot ✏= MOVE: tap it, tap one item, tap another = they swap. Tap ✏again = done.
	    The order is saved (DataService "HotbarOrder" via the "Weapons" remote).
	  • the old 1-2-3 coil bar (GearTools) and the 4-5 toy slots (Toys) hide in this mode.
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
if not Config.Ragdoll.UnifiedBar then
	return nil
end
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = SkyTree:WaitForChild("Remotes")
local weaponsRemote = remotes:WaitForChild("Weapons", 60) :: RemoteEvent?

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rgb = Color3.fromRGB
local INK = UIKit.INK or rgb(15, 15, 22)
local buyInfo = ClientEvents.get("BuyInfo") :: BindableEvent?

local FRUIT_ICON = {
	Apple = "🍎",
	Orange = "🍊",
	Mango = "🥭",
	Cherry = "🍒",
	["Raindrop Berry"] = "🫐",
	["Candy Puff"] = "🍬",
	Gem = "💎",
	["Moon Rock"] = "🌑",
	["Star Fruit"] = "⭐",
	["Mini Planet"] = "🪐",
}

-- every item the bar knows: key -> { tool name, icon, coil def? }
local ITEMS = {}
local DEFAULT = {}
local function add(key: string, tool: string, icon: string, coil: any?)
	ITEMS[key] = { tool = tool, icon = icon, coil = coil }
	table.insert(DEFAULT, key)
end
add("Bat", "Bat", "🏏")
for _, k in Config.Weapons.Order do
	if k ~= "Bat" then
		add(k, k, Config.Weapons[k].Icon)
	end
end
add("BugSpray", "BugSpray", "🧴")
add("Fruit", "Fruit", "🍎")
for _, def in Config.GearTools do
	add("Coil" .. def.Key, def.Name, def.Icon, def)
end

local function toolOf(name: string): (Tool?, boolean)
	local char = player.Character
	local t = char and char:FindFirstChild(name)
	if t and t:IsA("Tool") then
		return t, true
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	t = bp and bp:FindFirstChild(name)
	if t and t:IsA("Tool") then
		return t, false
	end
	return nil, false
end
local function ownsCoil(def): boolean
	return player:GetAttribute("Pass_" .. def.Key) == true
end

-- the bar has the Bat + ONE weapon: the one you picked (DataService "Weapon"). ✏EDIT shows every
-- weapon you own above the bar to pick from.
local IS_WEAPON = {}
for _, k in Config.Weapons.Order do
	if k ~= "Bat" then
		IS_WEAPON[k] = true
	end
end
local function chosenWeapon(): string?
	local w = player:GetAttribute("Weapon")
	if typeof(w) == "string" and IS_WEAPON[w] and toolOf(w) then
		return w
	end
	return nil
end

-- what shows, in the player's order
local function visibleKeys(): { string }
	local show = {}
	local quiet = Config.IsQuietStart and Config.IsQuietStart(player)
	local weapon = chosenWeapon()
	for _, k in DEFAULT do
		local it = ITEMS[k]
		if it.coil then
			if ownsCoil(it.coil) or not quiet then
				show[k] = true
			end
		elseif IS_WEAPON[k] then
			show[k] = k == weapon or nil
		elseif toolOf(it.tool) then
			show[k] = true
		end
	end
	local out, used = {}, {}
	for k in string.gmatch(player:GetAttribute("HotbarOrder") or "", "[^,]+") do
		if show[k] and not used[k] then
			table.insert(out, k)
			used[k] = true
		end
	end
	for _, k in DEFAULT do
		if show[k] and not used[k] then
			table.insert(out, k)
			used[k] = true
		end
	end
	return out
end

-- the bar
local SLOT, GAP = 60, 6
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.AnchorPoint = Vector2.new(0.5, 1)
bar.BackgroundTransparency = 1
bar.Position = UDim2.new(0.5, 0, 1, -112)
bar.Size = UDim2.fromOffset(SLOT, SLOT)
bar.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = bar
local list = Instance.new("UIListLayout")
list.FillDirection = Enum.FillDirection.Horizontal
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.VerticalAlignment = Enum.VerticalAlignment.Bottom
list.Padding = UDim.new(0, GAP)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = bar
local hint =
	UIKit.label(gui, "", UDim2.fromOffset(460, 28), UDim2.new(0.5, -230, 1, -200), 20, 5, rgb(255, 235, 120), 2.5)
hint.Visible = false

local editing = false
local picked: string? = nil
local order: { string } = {}
local buttons: { [string]: { b: TextButton, stroke: UIStroke?, num: TextLabel, icon: TextLabel, tag: Frame? } } = {}

local function save()
	if weaponsRemote then
		weaponsRemote:FireServer("HotbarOrder", table.concat(order, ","))
	end
	player:SetAttribute("HotbarOrder", table.concat(order, ",")) -- (shows at once; the server keeps it)
end

local function equip(key: string)
	local it = ITEMS[key]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (it and hum) or hum.Health <= 0 then
		return
	end
	if it.coil and not ownsCoil(it.coil) then
		if buyInfo then
			buyInfo:Fire("Pass", it.coil.Key)
		end
		return
	end
	local tool, held = toolOf(it.tool)
	if held then
		hum:UnequipTools()
	elseif tool then
		hum:EquipTool(tool)
	end
end

local editB: TextButton
local function slotButton(key: string): TextButton
	local b = Instance.new("TextButton")
	b.Name = key
	b.Text = ""
	b.AutoButtonColor = true
	b.Size = UDim2.fromOffset(SLOT, SLOT)
	-- light gray, see-through: dark icons show too
	b.BackgroundColor3 = rgb(228, 231, 238)
	b.BackgroundTransparency = 0.3
	b.Parent = bar
	UIKit.corner(b, 12)
	local stroke = UIKit.stroke(b, INK, 3)
	local icon = UIKit.label(b, "", UDim2.new(1, -10, 1, -14), UDim2.fromOffset(5, 9), 36, 3, nil, 0)
	local num = UIKit.label(b, "", UDim2.fromOffset(18, 18), UDim2.fromOffset(4, 2), 15, 4, rgb(255, 255, 255), 2)
	num.TextXAlignment = Enum.TextXAlignment.Left
	local tag
	local it = ITEMS[key]
	if it and it.coil then
		tag = UIKit.frame(b, rgb(40, 185, 90), UDim2.fromOffset(50, 20), UDim2.new(0.5, -25, 0, -14), 5)
		UIKit.corner(tag, 8)
		UIKit.stroke(tag, INK, 2)
		local p = Config.GamePasses[it.coil.Key]
		UIKit.label(
			tag,
			(UIKit.ROBUX or "R$") .. tostring(p and p.RobuxPrice or ""),
			UDim2.new(1, -4, 1, -4),
			UDim2.fromOffset(2, 2),
			16,
			6,
			nil,
			2
		)
	end
	buttons[key] = { b = b, stroke = stroke, num = num, icon = icon, tag = tag }
	b.Activated:Connect(function()
		if editing then
			if not picked then
				picked = key
			elseif picked == key then
				picked = nil
			else
				local a, c = table.find(order, picked), table.find(order, key)
				if a and c then
					order[a], order[c] = order[c], order[a]
					save()
				end
				picked = nil
			end
		else
			equip(key)
		end
	end)
	return b
end

editB = Instance.new("TextButton")
editB.Name = "Move"
editB.Text = ""
editB.Size = UDim2.fromOffset(SLOT, SLOT)
editB.BackgroundColor3 = rgb(200, 205, 218)
editB.BackgroundTransparency = 0.3
editB.LayoutOrder = 999
editB.Parent = bar
UIKit.corner(editB, 12)
local editStroke = UIKit.stroke(editB, INK, 3)
local editIcon = UIKit.label(editB, "✏️", UDim2.new(1, -10, 1, -20), UDim2.fromOffset(5, 3), 30, 3, nil, 0)
local editText =
	UIKit.label(editB, "EDIT", UDim2.new(1, -4, 0, 16), UDim2.new(0, 2, 1, -18), 14, 3, rgb(255, 255, 255), 2)
local _ = editIcon

-- the weapon picker: a row over the bar while you edit (every weapon you own; tap = it's your weapon)
local pickRow = Instance.new("Frame")
pickRow.Name = "WeaponPick"
pickRow.AnchorPoint = Vector2.new(0.5, 1)
pickRow.BackgroundColor3 = rgb(28, 28, 38)
pickRow.BackgroundTransparency = 0.25
pickRow.Size = UDim2.fromOffset(200, 64)
pickRow.Visible = false
pickRow.Parent = gui
UIKit.corner(pickRow, 14)
UIKit.stroke(pickRow, rgb(255, 255, 255), 2, 0.5)
local pickScale = Instance.new("UIScale")
pickScale.Parent = pickRow
local pickList = Instance.new("UIListLayout")
pickList.FillDirection = Enum.FillDirection.Horizontal
pickList.HorizontalAlignment = Enum.HorizontalAlignment.Center
pickList.VerticalAlignment = Enum.VerticalAlignment.Center
pickList.Padding = UDim.new(0, 6)
pickList.SortOrder = Enum.SortOrder.LayoutOrder
pickList.Parent = pickRow
local pickPad = Instance.new("UIPadding")
pickPad.PaddingLeft = UDim.new(0, 8)
pickPad.PaddingRight = UDim.new(0, 8)
pickPad.Parent = pickRow
local pickTitle =
	UIKit.label(pickRow, "🗡️ YOUR WEAPON", UDim2.fromOffset(110, 40), UDim2.new(), 16, 3, rgb(255, 220, 80), 2)
pickTitle.LayoutOrder = 0
pickTitle.TextWrapped = true
local pickNone = UIKit.label(
	pickRow,
	"Buy weapons at the 🗡️ booth!",
	UDim2.fromOffset(220, 40),
	UDim2.new(),
	16,
	3,
	rgb(255, 255, 255),
	2
)
pickNone.LayoutOrder = 50
local pickButtons: { [string]: { b: TextButton, stroke: UIStroke? } } = {}
for i, k in Config.Weapons.Order do
	if IS_WEAPON[k] then
		local pb = Instance.new("TextButton")
		pb.Name = k
		pb.Text = ""
		pb.Size = UDim2.fromOffset(52, 52)
		pb.BackgroundColor3 = rgb(228, 231, 238)
		pb.BackgroundTransparency = 0.3
		pb.LayoutOrder = i
		pb.Visible = false
		pb.Parent = pickRow
		UIKit.corner(pb, 10)
		local ps = UIKit.stroke(pb, INK, 3)
		UIKit.label(pb, Config.Weapons[k].Icon, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 32, 3, nil, 0)
		pickButtons[k] = { b = pb, stroke = ps }
		pb.Activated:Connect(function()
			if weaponsRemote then
				weaponsRemote:FireServer("Equip", k)
			end
			player:SetAttribute("Weapon", k) -- (shows at once; the server saves it)
		end)
	end
end

editB.Activated:Connect(function()
	editing = not editing
	picked = nil
	hint.Text = editing and "✏️ Pick your weapon ⬆️ · tap 2 slots to swap them · ✔ = done" or ""
	hint.Visible = editing
end)

local function refresh()
	local keys = visibleKeys()
	order = keys
	local seen = {}
	local char = player.Character
	local held = char and char:FindFirstChildOfClass("Tool")
	local tier = math.clamp(player:GetAttribute("TreeTier") or 1, 1, #Config.Trees)
	local bugs = false
	local f = workspace:FindFirstChild("SkyTreeBugs")
	for _, x in f and f:GetChildren() or {} do
		if x:GetAttribute("Owner") == player.UserId then
			bugs = true
			break
		end
	end
	local pulse = (math.sin(os.clock() * 8) + 1) / 2
	for i, k in keys do
		seen[k] = true
		local s = buttons[k]
		if not s then
			slotButton(k)
			s = buttons[k]
		end
		local it = ITEMS[k]
		s.b.Visible = true
		s.b.LayoutOrder = i
		s.num.Text = i <= 10 and tostring(i % 10) or ""
		local icon = it.icon
		if k == "Fruit" then
			icon = FRUIT_ICON[Config.Trees[tier].Fruit] or "🍎"
		end
		s.icon.Text = icon
		local owned = not it.coil or ownsCoil(it.coil)
		s.icon.TextTransparency = owned and 0 or 0.45
		if s.tag then
			s.tag.Visible = not owned
		end
		local isHeld = held ~= nil and held.Name == it.tool
		local color, thick = INK, 3
		if editing and picked == k then
			color, thick = rgb(255, 210, 60), 5
		elseif isHeld then
			color, thick = rgb(255, 200, 40), 5 -- (gold: white didn't show on the light slots)
		elseif k == "BugSpray" and bugs then
			color, thick = rgb(255, 60, 60):Lerp(rgb(255, 230, 60), pulse), 4 + pulse * 2 -- grab the spray!
		end
		if s.stroke then
			s.stroke.Color = color
			s.stroke.Thickness = thick
		end
		s.b.Rotation = editing and math.sin(os.clock() * 14 + i) * 3 or 0
	end
	for k, s in buttons do
		if not seen[k] then
			s.b.Visible = false
		end
	end
	editB.BackgroundColor3 = editing and rgb(70, 200, 90) or rgb(200, 205, 218)
	editB.BackgroundTransparency = editing and 0 or 0.3
	editText.Text = editing and "DONE" or "EDIT"
	editIcon.Text = editing and "✔️" or "✏️"
	if editStroke then
		editStroke.Color = editing and rgb(255, 255, 255) or INK
	end
	local n = #keys + 1
	bar.Size = UDim2.fromOffset(n * SLOT + (n - 1) * GAP, SLOT)
	-- above the bottom buttons, and never wider than the screen (phones)
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	local main = hud
		and (hud:FindFirstChild("ClimbBar") and hud.ClimbBar.Visible and hud.ClimbBar or hud:FindFirstChild("MainBar"))
	local base = 1
	if main and main:IsA("GuiObject") and main.AbsoluteSize.Y > 0 then
		local sc = main:FindFirstChildOfClass("UIScale")
		base = sc and sc.Scale or 1
		local top = main.AbsolutePosition.Y - gui.AbsolutePosition.Y
		bar.Position = UDim2.new(0.5, 0, 0, top - 8)
	end
	local vp = camera.ViewportSize
	-- big enough to tap on phones (~45 px slots on a 381 px tall phone), never wider than the screen
	scale.Scale = math.min(math.max(base, vp.Y < 450 and 0.75 or 0.9), (vp.X - 24) / bar.Size.X.Offset)
	bar.Visible = (player:GetAttribute("TreeTier") or 0) >= 1 or #keys > 3
	local barTop = bar.AbsolutePosition.Y - gui.AbsolutePosition.Y
	-- the weapon picker over the bar while editing
	local weapon = chosenWeapon()
	local nOwned = 0
	for k, pbs in pickButtons do
		local own = toolOf(k) ~= nil
		pbs.b.Visible = own
		if own then
			nOwned += 1
		end
		if pbs.stroke then
			pbs.stroke.Color = k == weapon and rgb(255, 200, 40) or INK
			pbs.stroke.Thickness = k == weapon and 5 or 3
		end
	end
	pickNone.Visible = nOwned == 0
	pickRow.Size = UDim2.fromOffset(16 + 110 + 6 + (nOwned == 0 and 226 or nOwned * 58), 64)
	pickRow.Visible = editing and bar.Visible
	pickScale.Scale = scale.Scale
	pickRow.Position = UDim2.new(0.5, 0, 0, barTop - 8)
	local hintY = editing and (barTop - 8 - 64 * scale.Scale - 34) or (barTop - 34)
	hint.Position = UDim2.new(0.5, -230, 0, hintY)
	-- a weapon that just left the bar: put it away
	local heldW = held and IS_WEAPON[held.Name] and held.Name ~= weapon
	if heldW then
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:UnequipTools()
		end
	end
end

task.spawn(function()
	while true do
		pcall(refresh)
		task.wait(editing and 0.03 or 0.15)
	end
end)

local KEYS = {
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
	local i = KEYS[input.KeyCode]
	if i and order[i] then
		equip(order[i])
	end
end)

return nil
