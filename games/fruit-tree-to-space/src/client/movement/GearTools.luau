--!strict
--[[
	THE GEAR TOOLS. Config.GearTools; the server (GearToolService) gives the Tools to owners.
	  • THE SLOT BAR: 3 slots just above the bottom buttons (keys 1 / 2 / 3, or tap). Owned = tap to hold
	    it / put it away; not owned = an "R$15" tag, tap = the info card (BuyInfo). Roblox's own
	    hotbar is off (it sat right on the Grow / Basket buttons).
	  • Speed Coil: WalkSpeed while you hold it. Jump Coil: JumpHeight while you hold it.
	  • Grapple Hook: tap / click a spot -> a rope pulls you there. It can't replace climbing:
	      - never grabs a tree, fruit, the World Tree, a player or Sky Steps blocks
	      - only up to MaxRise studs above your feet, within Range
	      - Sky Steps' floor rules: not into a floor you haven't unlocked, not at a live Fruit Rush
	      - not while you hold a trunk
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local buyInfo = ClientEvents.get("BuyInfo")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)

local rgb = Color3.fromRGB
local DEFAULT_WALK = game:GetService("StarterPlayer").CharacterWalkSpeed
local DEFAULT_JUMP = game:GetService("StarterPlayer").CharacterJumpHeight
local DEFAULT_JUMP_POWER = game:GetService("StarterPlayer").CharacterJumpPower

-- our own slot bar instead of Roblox's hotbar
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then
			return
		end
		task.wait(1)
	end
end)

local function owns(def): boolean
	return player:GetAttribute("Pass_" .. def.Key) == true
end

local function heldTool(): Tool?
	local char = player.Character
	return char and char:FindFirstChildOfClass("Tool") or nil
end

local function toolFor(def): (Tool?, boolean)
	local char = player.Character
	local t = char and char:FindFirstChild(def.Name)
	if t and t:IsA("Tool") then
		return t, true
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	t = bp and bp:FindFirstChild(def.Name)
	if t and t:IsA("Tool") then
		return t, false
	end
	return nil, false
end

-- the slot bar
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeGearBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 6
gui.Parent = player:WaitForChild("PlayerGui")

local SLOT, GAP = 64, 10
local bar = Instance.new("Frame")
bar.Name = "Slots"
bar.AnchorPoint = Vector2.new(1, 1) -- right end of the bottom buttons (the tutorial hints point at Grow, on the left)
bar.BackgroundTransparency = 1
bar.Size = UDim2.fromOffset(#Config.GearTools * SLOT + (#Config.GearTools - 1) * GAP, SLOT + 14)
bar.Position = UDim2.new(0.5, 0, 1, -112)
bar.Parent = gui
local barScale = Instance.new("UIScale")
barScale.Parent = bar

local toast =
	UIKit.label(bar, "", UDim2.fromOffset(460, 30), UDim2.new(0.5, -230, 0, -36), 24, 3, rgb(255, 235, 120), 3)
toast.TextTransparency = 1
local toastStroke = toast:FindFirstChildOfClass("UIStroke")
if toastStroke then
	toastStroke.Transparency = 1
end
local toastAt = 0
local function say(text: string)
	toastAt = os.clock()
	local stamp = toastAt
	toast.Text = text
	toast.TextTransparency = 0
	if toastStroke then
		toastStroke.Transparency = 0
	end
	task.delay(1.8, function()
		if toastAt == stamp then
			TweenService:Create(toast, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			if toastStroke then
				TweenService:Create(toastStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
			end
		end
	end)
end

local slots = {}
for i, def in Config.GearTools do
	local b, icon = UIKit.button(
		bar,
		def.Color,
		UDim2.fromOffset(SLOT, SLOT),
		UDim2.fromOffset((i - 1) * (SLOT + GAP), 14),
		2,
		def.Icon,
		40
	)
	b.Name = def.Key
	icon.Size = UDim2.new(1, -8, 1, -10)
	icon.Position = UDim2.fromOffset(4, 4)
	local held = b:FindFirstChildOfClass("UIStroke") -- the button's ink outline turns gold while you hold it
	local num = UIKit.label(b, tostring(i), UDim2.fromOffset(18, 18), UDim2.fromOffset(4, 2), 16, 4, nil, 2)
	num.TextXAlignment = Enum.TextXAlignment.Left
	local price = UIKit.frame(b, rgb(40, 185, 90), UDim2.fromOffset(54, 22), UDim2.new(0.5, -27, 0, -16), 4)
	UIKit.corner(price, 8)
	UIKit.stroke(price, UIKit.INK, 2)
	UIKit.label(
		price,
		UIKit.ROBUX .. Config.GamePasses[def.Key].RobuxPrice,
		UDim2.new(1, -6, 1, -4),
		UDim2.fromOffset(3, 2),
		18,
		5,
		nil,
		2
	)
	slots[def.Key] = { button = b, held = held, price = price, icon = icon, def = def }
end

local function refreshSlots()
	local tool = heldTool()
	local key = tool and tool:GetAttribute("GearKey")
	-- quiet start: the R$15 slots stay hidden until your first Evolve unless you own one
	local ownAny = false
	for _, s in slots do
		if owns(s.def) then
			ownAny = true
		end
	end
	if Config.Ragdoll.Lite and not Config.Ragdoll.UnifiedBar then
		-- punch test: no ragdoll hotbar, so the coil bar works like before
		bar.Visible = ownAny or not Config.IsQuietStart(player)
		for _, s in slots do
			s.button.Visible = true
		end
	else
		-- the coils moved into the Hyper-Realistic-Ragdoll-style hotbar (Hotbar): this bar keeps no
		-- slots, it only carries the toast ("Too far!", "on its way"...)
		bar.Visible = true
		for _, s in slots do
			s.button.Visible = false
		end
	end
	for k, s in slots do
		local own = owns(s.def)
		s.price.Visible = not own
		local holding = own and key == k
		if s.held then
			s.held.Color = holding and rgb(255, 225, 40) or UIKit.INK
			s.held.Thickness = holding and 5 or 3
		end
		s.icon.TextTransparency = own and 0 or 0.25
		s.button.BackgroundColor3 = own and s.def.Color or s.def.Color:Lerp(rgb(120, 125, 140), 0.55)
	end
end

-- WHERE: right NEXT TO the bottom buttons. No room there (small phones / the touch Jump button) ->
-- above the bottom buttons' right end, and above the quick-sell buttons when they show.
local function place()
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	local main = hud
		and (hud:FindFirstChild("ClimbBar") and hud.ClimbBar.Visible and hud.ClimbBar or hud:FindFirstChild("MainBar"))
	if not (main and main:IsA("GuiObject") and main.AbsoluteSize.X > 10 and gui.AbsoluteSize.X > 10) then
		return
	end
	local sc = main:FindFirstChildOfClass("UIScale")
	local scale = sc and sc.Scale or 1
	barScale.Scale = scale
	local gx, gy = gui.AbsolutePosition.X, gui.AbsolutePosition.Y
	local w = bar.Size.X.Offset * scale
	local right = gx + gui.AbsoluteSize.X - 12
	local touch = player.PlayerGui:FindFirstChild("TouchGui")
	local jump = touch and touch:FindFirstChild("JumpButton", true)
	if jump and jump:IsA("GuiObject") and jump.Visible and jump.AbsoluteSize.X > 0 then
		right = math.min(right, jump.AbsolutePosition.X - 8)
	end
	local mainRight = main.AbsolutePosition.X + main.AbsoluteSize.X
	if mainRight + 14 + w <= right then
		-- beside: the slots' middle level with the bottom buttons' middle (14 = room for the R$ tags)
		bar.AnchorPoint = Vector2.new(0, 0)
		local midY = main.AbsolutePosition.Y + main.AbsoluteSize.Y / 2
		bar.Position = UDim2.fromOffset(mainRight + 14 - gx, midY - (14 + SLOT / 2) * scale - gy)
	else
		local top = main.AbsolutePosition.Y
		local qs = player.PlayerGui:FindFirstChild("SkyTreeQuickSell")
		if qs then
			for _, q in qs:GetDescendants() do
				if q:IsA("TextButton") and q.Visible and q.AbsoluteSize.Y > 0 then
					top = math.min(top, q.AbsolutePosition.Y)
				end
			end
		end
		bar.AnchorPoint = Vector2.new(1, 1)
		bar.Position = UDim2.fromOffset(mainRight - gx, top - 6 - gy)
	end
end
task.spawn(function()
	while true do
		place()
		task.wait(0.25)
	end
end)

-- hold / put away + what the coils do
local function apply()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local tool = heldTool()
		local def = tool and Config.GearToolByKey(tool:GetAttribute("GearKey") or "")
		hum.WalkSpeed = (def and def.WalkSpeed) or DEFAULT_WALK
		if hum.UseJumpPower then
			hum.JumpPower = (def and def.JumpHeight) and math.sqrt(2 * workspace.Gravity * def.JumpHeight)
				or DEFAULT_JUMP_POWER
		else
			hum.JumpHeight = (def and def.JumpHeight) or DEFAULT_JUMP
		end
	end
	refreshSlots()
end

local function toggle(def)
	if not owns(def) then
		buyInfo:Fire("Pass", def.Key)
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	local tool, held = toolFor(def)
	if held then
		hum:UnequipTools()
	elseif tool then
		hum:EquipTool(tool)
	else
		say("⏳ Your " .. def.Name .. " is on its way...")
	end
end

for _, s in slots do
	s.button.Activated:Connect(function()
		toggle(s.def)
	end)
end
-- number keys belong to Hotbar now (not in the punch test: Config.Ragdoll.Lite)
local KEYS = (Config.Ragdoll.Lite and not Config.Ragdoll.UnifiedBar)
		and { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }
	or {}
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local i = KEYS[input.KeyCode]
	if i and Config.GearTools[i] then
		toggle(Config.GearTools[i])
	end
end)

-- THE GRAPPLE HOOK
local mouse = player:GetMouse()
local lastHook = 0
local pulling: RBXScriptConnection? = nil
local rope: Beam? = nil
local ropeEnd: Attachment? = nil

local function stopPull(hop: boolean)
	if pulling then
		pulling:Disconnect()
		pulling = nil
	end
	if rope then
		rope:Destroy()
		rope = nil
	end
	if ropeEnd then
		ropeEnd:Destroy()
		ropeEnd = nil
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hop and root then
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X * 0.25, 28, v.Z * 0.25) -- a little hop onto the ledge
	end
end

-- trees, fruit, players and Sky Steps blocks can't be hooked
local function forbidden(inst: Instance): boolean
	local a: Instance? = inst
	while a and a ~= workspace do
		local n = a.Name
		if
			n == "Tree"
			or n == "WorldTree"
			or string.find(n, "Fruit", 1, true)
			or n == "MySkySteps"
			or n == "SkySteps"
		then
			return true
		end
		if a:IsA("Model") and Players:GetPlayerFromCharacter(a) then
			return true
		end
		a = a.Parent
	end
	return false
end

-- Sky Steps' floor rules (SkySteps.allowed)
local function floorOk(y: number, pos: Vector3): (boolean, string?)
	local nextFloor = Config.Layers[(player:GetAttribute("Layer") or 1) + 1]
	if nextFloor and y > nextFloor.FloorY - 20 then
		return false, string.format("🔒 The %s floor opens with tree #%d!", nextFloor.Name, nextFloor.UnlockTier or 0)
	end
	if
		workspace:GetAttribute("RushState") == "Live"
		and Vector2.new(pos.X, pos.Z).Magnitude < Config.SkySteps.RushRadius
	then
		return false, "⚓ No hooking at the World Tree during a Fruit Rush!"
	end
	return true, nil
end

local function fire(tool: Tool, def)
	local now = os.clock()
	if now - lastHook < def.Cooldown then
		return
	end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then
		return
	end
	if root:FindFirstChildOfClass("LinearVelocity") then
		return -- holding a trunk (climbing)
	end
	if char:GetAttribute("Ragdolled") or player:GetAttribute("RagdollBusy") then
		return -- limp / getting up
	end
	lastHook = now
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { char }
	for _, n in { "MySkySteps", "SkySteps" } do
		local f = workspace:FindFirstChild(n)
		if f then
			table.insert(skip, f)
		end
	end
	params.FilterDescendantsInstances = skip
	local ray = mouse.UnitRay
	local testAim = RunService:IsStudio() and player:GetAttribute("GrappleTestAim") -- (Studio tests aim with this)
	if typeof(testAim) == "Vector3" then
		ray = Ray.new(root.Position + Vector3.new(0, 3, 0), (testAim - root.Position - Vector3.new(0, 3, 0)).Unit)
	end
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, params)
	if not hit then
		say("⚓ Nothing to hook there!")
		return
	end
	if forbidden(hit.Instance) then
		say("⚓ The hook can't grab trees or fruit: climb them!")
		return
	end
	-- a top (floor, roof, ledge) = land ON it; a wall = hang next to it
	local onTop = hit.Normal.Y > 0.6
	local landAt = hit.Position
	if not onTop and math.abs(hit.Normal.Y) < 0.6 then
		-- the side of a roof / ledge / rock: if its top is just above the hook, land ON it (mantle)
		local probe =
			workspace:Raycast(hit.Position - hit.Normal * 3 + Vector3.new(0, 9, 0), Vector3.new(0, -10, 0), params)
		if
			probe
			and probe.Normal.Y > 0.6
			and probe.Position.Y > hit.Position.Y - 0.5
			and not forbidden(probe.Instance)
		then
			onTop, landAt = true, probe.Position
		end
	end
	local target = onTop and (landAt + Vector3.new(0, 3.5, 0)) or (hit.Position + hit.Normal * 2)
	local feetY = root.Position.Y - hum.HipHeight - root.Size.Y / 2
	if (hit.Position - root.Position).Magnitude > def.Range then
		say("⚓ Too far! Get closer.")
		return
	end
	if landAt.Y - feetY > def.MaxRise then
		say("⚓ Too high! It reaches " .. def.MaxRise .. " studs up.")
		return
	end
	local ok, why = floorOk(target.Y, target)
	if not ok then
		say(why or "⚓ Can't hook there!")
		return
	end

	stopPull(false)
	-- the rope (only on your screen)
	local tip = tool:FindFirstChild("Tip", true) :: Attachment?
	ropeEnd = Instance.new("Attachment")
	ropeEnd.WorldPosition = hit.Position
	ropeEnd.Parent = workspace.Terrain
	if tip then
		rope = Instance.new("Beam")
		rope.Attachment0 = tip
		rope.Attachment1 = ropeEnd
		rope.Width0 = 0.22
		rope.Width1 = 0.22
		rope.FaceCamera = true
		rope.Segments = 1
		rope.Color = ColorSequence.new(rgb(214, 168, 104))
		rope.LightInfluence = 0
		rope.Parent = tip
	end
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	local start, bestDist, bestAt = os.clock(), math.huge, os.clock()
	pulling = RunService.Heartbeat:Connect(function()
		local to = target - root.Position
		local d = to.Magnitude
		if d < bestDist - 0.5 then
			bestDist, bestAt = d, os.clock()
		end
		if
			d < 3
			or os.clock() - start > 3
			or os.clock() - bestAt > 0.45
			or tool.Parent ~= char
			or root:FindFirstChildOfClass("LinearVelocity")
			or hum.Health <= 0
		then
			stopPull(d < 8)
			return
		end
		-- landing ON something: come in from ABOVE its edge (aim higher while still far away)
		local flat = Vector3.new(to.X, 0, to.Z).Magnitude
		local aimAt = target
		if onTop then
			if root.Position.Y < target.Y - 1 and flat < 9 then
				aimAt = root.Position + Vector3.new(to.X * 0.2, 10, to.Z * 0.2) -- right under the edge: UP first
			else
				aimAt = target + Vector3.new(0, math.min(flat * 0.7, 18), 0)
			end
		end
		local dir = (aimAt - root.Position).Unit
		root.AssemblyLinearVelocity = dir * math.min(def.Speed, d * 6 + 20)
	end)
end

local hooked = setmetatable({}, { __mode = "k" })
local function watchTool(tool: Instance)
	if not tool:IsA("Tool") or hooked[tool] then
		return
	end
	local def = Config.GearToolByKey(tool:GetAttribute("GearKey") or "")
	if not def then
		return
	end
	hooked[tool] = true
	if def.Range then
		tool.Activated:Connect(function()
			fire(tool, def)
		end)
	end
	tool.Unequipped:Connect(function()
		stopPull(false)
	end)
end

local function onCharacter(char: Model)
	stopPull(false)
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			watchTool(c)
			apply()
		end
	end)
	char.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") then
			apply()
		end
	end)
	char:WaitForChild("Humanoid", 10)
	apply()
end
if player.Character then
	task.spawn(onCharacter, player.Character)
end
player.CharacterAdded:Connect(onCharacter)

for _, def in Config.GearTools do
	player:GetAttributeChangedSignal("Pass_" .. def.Key):Connect(refreshSlots)
end
player:GetAttributeChangedSignal("TreeTier"):Connect(refreshSlots)
player:GetAttributeChangedSignal("Replants"):Connect(refreshSlots)
refreshSlots()

return nil
