--!strict
--[[
	SKY STEPS. Jump, then press Jump again while you're in the air: a block pops up under your feet
	and you jump off it. Keep pressing (or hold Jump) to go up like stairs.
	  • You get it in the Seed Shop (2 Seeds, after a Replant) or with Robux (pass SkySteps).
	  • Robux extras: Super Steps (bigger blocks that stand longer and bounce you higher) and 4
	  block STYLES (Rainbow / Lava / Galaxy / Cloud, Config.SkyStepStyles).
	  • The SKY STEPS WINDOW (OpenWindow "SkySteps", from the Shop's "Sky Steps" tab) has all of
	    it + the ON / OFF switch. The server checks everything (SkyStepsService, MonetizationService).
	  • YOUR block is made right here (only your client has it, so it never lags); the server shows a
	    copy to everyone else (no collision) and we hide that copy.
	  • Not while you hold a trunk, not into a floor you haven't unlocked (same rule as climbing), not
	    more than MaxAboveFloor over the floor you're on, and not at the World Tree during a live Fruit
	    Rush (everyone climbs that one at the same speed).
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local stepRemote = remotes:WaitForChild("SkyStep")
local optRemote = remotes:WaitForChild("SkyStepsOptions")
local buyInfo = ClientEvents.get("BuyInfo") -- ℹevery Robux button opens the info card first (BuyInfo)

local player = Players.LocalPlayer
local S = Config.SkySteps
local rgb = Color3.fromRGB
local R = UIKit.ROBUX
local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"

local function attr(name: string, default: any): any
	local v = player:GetAttribute(name)
	if v == nil then
		return default
	end
	return v
end
local function hasPass(key: string): boolean
	return attr("Pass_" .. key, false) == true
end
-- the Seed Shop perk or the Robux pass
local function owns(): boolean
	return Config.PerkLevel(attr("ReplantPerks", ""), "SkySteps") >= 1 or hasPass("SkySteps")
end
local function enabled(): boolean
	return owns() and attr("SkyStepsOff", 0) ~= 1
end
local function super(): boolean
	return hasPass("SuperSteps")
end
-- the style in use: one you own, else nil (= your tree look's color)
local function currentStyle()
	local st = Config.StepStyleByKey(attr("StepStyle", ""))
	if st and hasPass(st.Pass) then
		return st
	end
	return nil
end
local function sfx(name: string)
	local e = ClientEvents.find("PlaySfx")
	if e then
		e:Fire(name)
	end
end

local mine = Instance.new("Folder") -- our own blocks (this client only)
mine.Name = "MySkySteps"
mine.Parent = workspace

local alive: { BasePart } = {}
local lastStep = 0
local count = 0
local toastAt = 0

-- a short message under the top bar (the game's banners come from the server)
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeSkySteps"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")
local toast = Instance.new("TextLabel")
toast.AnchorPoint = Vector2.new(0.5, 0)
toast.Position = UDim2.fromScale(0.5, 0.16)
toast.Size = UDim2.fromOffset(560, 40)
toast.BackgroundTransparency = 1
toast.FontFace = Config.FONT
toast.TextScaled = true
toast.TextColor3 = rgb(255, 235, 120)
toast.TextTransparency = 1
toast.Parent = gui
local toastStroke = Instance.new("UIStroke")
toastStroke.Thickness = 3
toastStroke.Transparency = 1
toastStroke.Parent = toast

local function showToast(text: string, now: boolean?)
	if not now and os.clock() - toastAt < 4 then
		return
	end
	toastAt = os.clock()
	local stamp = toastAt
	toast.Text = text
	toast.TextTransparency = 0
	toastStroke.Transparency = 0
	task.delay(2.2, function()
		if toastAt == stamp then
			TweenService:Create(toast, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			TweenService:Create(toastStroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
	end)
end

-- rules
-- the HUD climbs with a LinearVelocity on your root part: no blocks while you hold a trunk
local function climbing(root: BasePart): boolean
	return root:FindFirstChildOfClass("LinearVelocity") ~= nil
end

-- may a block go here? (feetY = the bottom of your feet)
local function allowed(feetY: number, pos: Vector3): (boolean, string?)
	local nextFloor = Config.Layers[(attr("Layer", 1)) + 1]
	if nextFloor and feetY > nextFloor.FloorY - 20 then
		return false, string.format("🔒 The %s floor opens with tree #%d!", nextFloor.Name, nextFloor.UnlockTier or 0)
	end
	local here = Config.Layers[Config.FloorAtY(feetY)]
	if here and feetY - here.FloorY > S.MaxAboveFloor then
		return false, "🧱 That's as high as Sky Steps go!"
	end
	if workspace:GetAttribute("RushState") == "Live" and Vector2.new(pos.X, pos.Z).Magnitude < S.RushRadius then
		return false, "🧱 No Sky Steps at the World Tree during a Fruit Rush!"
	end
	return true, nil
end

-- the blocks
local function removeBlock(p: BasePart)
	local i = table.find(alive, p)
	if i then
		table.remove(alive, i)
	end
	if p.Parent then
		p:Destroy()
	end
end

local function fade(p: BasePart, to: number, t: number): Tween
	local tw = TweenService:Create(p, TweenInfo.new(t), { Transparency = to })
	tw:Play()
	for _, c in p:GetChildren() do
		if c:IsA("BasePart") then
			TweenService:Create(c, TweenInfo.new(t), { Transparency = to }):Play()
		end
	end
	return tw
end

local function smallPart(
	name: string,
	shape: Enum.PartType,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	parent: Instance
): Part
	local b = Instance.new("Part")
	b.Name = name
	b.Shape = shape
	b.Anchored = true
	b.CanCollide = false
	b.CanTouch = false
	b.CanQuery = false
	b.CastShadow = false
	b.Size = size
	b.CFrame = cf
	b.Color = color
	b.Material = Enum.Material.SmoothPlastic
	b.Transparency = 0.6
	b.Parent = parent
	return b
end

-- studs (LEGO) or cloud puffs on top, and the style's effects
local function decorate(p: BasePart, st, color: Color3, size: Vector3)
	local top = p.Position + Vector3.new(0, size.Y / 2, 0)
	if st and st.Puffs then
		local d = size.X * 0.42
		for _, o in
			{
				Vector3.new(-0.28, 0.1, -0.2),
				Vector3.new(0.25, 0.15, 0.22),
				Vector3.new(0, 0.25, 0),
				Vector3.new(0.05, 0.05, -0.32),
			}
		do
			smallPart(
				"Puff",
				Enum.PartType.Ball,
				Vector3.new(d, d, d),
				CFrame.new(top + Vector3.new(o.X * size.X, o.Y * d, o.Z * size.Z)),
				color,
				p
			)
		end
	else
		local q = size.X / 4
		for _, o in { Vector3.new(-q, 0, -q), Vector3.new(q, 0, -q), Vector3.new(-q, 0, q), Vector3.new(q, 0, q) } do
			smallPart(
				"Stud",
				Enum.PartType.Cylinder,
				Vector3.new(0.45, size.X / 4, size.X / 4),
				CFrame.new(top + o + Vector3.new(0, 0.22, 0)) * CFrame.Angles(0, 0, math.pi / 2),
				color:Lerp(Color3.new(1, 1, 1), 0.15),
				p
			)
		end
	end
	if st and st.Fire then
		local f = Instance.new("Fire")
		f.Size = size.X * 0.6
		f.Heat = 6
		f.Color = rgb(255, 120, 30)
		f.SecondaryColor = rgb(255, 220, 80)
		f.Parent = p
	end
	if st and st.Sparkle then
		local e = Instance.new("ParticleEmitter")
		e.Texture = SPARKLE
		e.Color = ColorSequence.new(rgb(255, 255, 255), rgb(190, 150, 255))
		e.LightEmission = 1
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0.9),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Rate = 24
		e.Speed = NumberRange.new(0.5, 2)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Parent = p
	end
end

local function makeStep(root: BasePart, hum: Humanoid): boolean
	local size = super() and S.Super.Size or S.Size
	local life = super() and S.Super.Life or S.Life
	local feetY = root.Position.Y - hum.HipHeight - root.Size.Y / 2
	local pos = Vector3.new(root.Position.X, feetY - size.Y / 2 - 0.05, root.Position.Z)
	local ok, why = allowed(feetY, pos)
	if not ok then
		if why then
			showToast(why)
		end
		return false
	end
	count += 1
	local st = currentStyle()
	local color, material = Config.SkyStepLook(attr("TreeLook", ""), st and st.Key or "", count)
	local p = Instance.new("Part")
	p.Name = "SkyStep"
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Transparency = 0.6
	decorate(p, st, color, size)
	p.Parent = mine
	fade(p, 0, 0.12)
	table.insert(alive, p)
	while #alive > S.MaxAlive do
		removeBlock(alive[1])
	end
	stepRemote:FireServer(pos)
	sfx("Pick")
	task.delay(life, function()
		if p.Parent then
			fade(p, 1, 0.4).Completed:Wait()
			removeBlock(p)
		end
	end)
	return true
end

-- a jump press while you're in the air: block under you + jump off it
UserInputService.JumpRequest:Connect(function()
	if not enabled() or os.clock() - lastStep < S.Cooldown then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 or climbing(root) then
		return
	end
	if hum.FloorMaterial ~= Enum.Material.Air then
		return -- on the ground: a normal jump
	end
	local state = hum:GetState()
	if state == Enum.HumanoidStateType.Seated or state == Enum.HumanoidStateType.Swimming then
		return
	end
	lastStep = os.clock()
	if makeStep(root, hum) then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
		if super() then -- Super Steps: bounce higher
			task.delay(0.05, function()
				if not root.Parent then
					return
				end
				local v = root.AssemblyLinearVelocity
				local jumpV = hum.UseJumpPower and hum.JumpPower or math.sqrt(2 * workspace.Gravity * hum.JumpHeight)
				root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(v.Y, jumpV * S.Super.Bounce), v.Z)
			end)
		end
	end
end)

-- a new character: the old blocks go
player.CharacterAdded:Connect(function()
	for i = #alive, 1, -1 do
		removeBlock(alive[i])
	end
end)

-- the server's copies of OUR blocks are for the other players only
task.spawn(function()
	local fx = workspace:WaitForChild("SkySteps", 60)
	if not fx then
		return
	end
	local function hide(p: Instance)
		if p:GetAttribute("Owner") == player.UserId then
			p:Destroy()
		end
	end
	fx.ChildAdded:Connect(hide)
	for _, p in fx:GetChildren() do
		hide(p)
	end
end)

-- THE SKY STEPS WINDOW (OpenWindow "SkySteps"): get it, Super Steps, styles, ON / OFF
local openWindow = ClientEvents.get("OpenWindow")

local shopFrame = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreePopups"):WaitForChild("Shop")
local page = shopFrame:WaitForChild("Panel"):WaitForChild("SkyStepsPage")
local function shown(): boolean
	return shopFrame.Visible and page.Visible
end
local grid = UIKit.grid(page, 1)
local status = UIKit.label(page, "", UDim2.new(1, -8, 0, 44), UDim2.new(), 25, UIKit.Z.CardText, rgb(255, 235, 150), 3)
status.LayoutOrder = 0
status.TextWrapped = true

-- a Robux pass that isn't created on Creator Hub yet (Id 0) can only be "bought" in Studio
local function available(passKey: string): boolean
	local pass = Config.GamePasses[passKey]
	return pass ~= nil and (pass.Id > 0 or RunService:IsStudio())
end
local function price(passKey: string): string
	return R .. " " .. tostring(Config.GamePasses[passKey].RobuxPrice)
end

local cards = {}
local function card(order: number, key: string, icon: string, title: string, desc: string, c1: Color3, c2: Color3)
	local c = UIKit.card(grid, order, { icon = icon, title = title, desc = desc, color = c1, color2 = c2 })
	c.card.Name = key
	local tag = UIKit.tag(c.card, "", c2)
	c.tagFrame = tag
	c.tag = tag:FindFirstChildOfClass("TextLabel")
	cards[key] = c
	return c
end

card(
	1,
	"SkySteps",
	"🧱",
	"Sky Steps",
	"A block pops up under your feet when you jump in the air",
	rgb(110, 205, 255),
	rgb(40, 150, 245)
)
card(
	2,
	"SuperSteps",
	"⚡",
	"Super Steps",
	"Bigger blocks, they stay 6 s and bounce you higher",
	rgb(200, 150, 255),
	rgb(130, 70, 235)
)
card(3, "Default", "🎨", "Your Color", "Blocks in your tree look's color", rgb(120, 230, 120), rgb(40, 170, 70))
for i, st in Config.SkyStepStyles do
	card(
		3 + i,
		st.Key,
		st.Icon,
		st.Name,
		st.Desc,
		st.Color:Lerp(Color3.new(1, 1, 1), 0.2),
		st.Color:Lerp(Color3.new(0, 0, 0), 0.3)
	)
end

local function setButton(c, green: boolean, text: string)
	c.button.BackgroundColor3 = green and UIKit.GREEN or UIKit.GREY
	c.text.Text = text
end

local function refresh()
	local have = owns()
	if have then
		status.Text = enabled() and "🧱 Sky Steps is ON: jump, then press Jump again in the air!"
			or "🧱 Sky Steps is OFF. Switch it on below."
	else
		status.Text =
			"Jump in the air and a block pops up under you! Get it here, or for 🌰 2 Seeds in the Seed Shop after a Replant."
	end
	-- Sky Steps
	local c = cards.SkySteps
	c.tagFrame.Visible = have
	c.tag.Text = "OWNED"
	if have then
		setButton(c, enabled(), enabled() and "ON" or "OFF")
	else
		setButton(c, available("SkySteps"), available("SkySteps") and price("SkySteps") or "SOON")
	end
	-- Super Steps
	c = cards.SuperSteps
	c.tagFrame.Visible = super()
	c.tag.Text = "OWNED"
	if super() then
		setButton(c, false, "✔ Owned")
	else
		setButton(c, have and available("SuperSteps"), available("SuperSteps") and price("SuperSteps") or "SOON")
	end
	-- styles
	local cur = currentStyle()
	c = cards.Default
	c.tagFrame.Visible = false
	setButton(c, cur ~= nil, cur == nil and "USING" or "USE")
	for _, st in Config.SkyStepStyles do
		c = cards[st.Key]
		local own = hasPass(st.Pass)
		c.tagFrame.Visible = own
		c.tag.Text = "OWNED"
		if own then
			setButton(c, cur ~= st, cur == st and "USING" or "USE")
		else
			setButton(c, have and available(st.Pass), available(st.Pass) and price(st.Pass) or "SOON")
		end
	end
end

cards.SkySteps.button.Activated:Connect(function()
	if owns() then
		optRemote:FireServer("On", not enabled())
	elseif available("SkySteps") then
		buyInfo:Fire("Pass", "SkySteps")
	end
end)
cards.SuperSteps.button.Activated:Connect(function()
	if super() or not available("SuperSteps") then
		return
	end
	if not owns() then
		sfx("Nope")
		showToast("🧱 Get Sky Steps first!", true)
		return
	end
	buyInfo:Fire("Pass", "SuperSteps")
end)
cards.Default.button.Activated:Connect(function()
	optRemote:FireServer("Style", "Default")
end)
for _, st in Config.SkyStepStyles do
	cards[st.Key].button.Activated:Connect(function()
		if hasPass(st.Pass) then
			optRemote:FireServer("Style", st.Key)
		elseif not available(st.Pass) then
			return
		elseif not owns() then
			sfx("Nope")
			showToast("🧱 Get Sky Steps first!", true)
		else
			buyInfo:Fire("Pass", st.Pass)
		end
	end)
end

openWindow.Event:Connect(function(which: string)
	if which == "SkySteps" then
		refresh() -- Menu opens the Shop on this tab
	end
end)
-- fresh numbers whenever the tab (or the Shop) is shown
page:GetPropertyChangedSignal("Visible"):Connect(function()
	if shown() then
		refresh()
	end
end)
shopFrame:GetPropertyChangedSignal("Visible"):Connect(function()
	if shown() then
		refresh()
	end
end)
refresh()

local watch = { "ReplantPerks", "SkyStepsOff", "StepStyle", "TreeLook", "Pass_SkySteps", "Pass_SuperSteps" }
for _, st in Config.SkyStepStyles do
	table.insert(watch, "Pass_" .. st.Pass)
end
for _, a in watch do
	player:GetAttributeChangedSignal(a):Connect(function()
		if string.sub(a, 1, 5) == "Pass_" and attr(a, false) == true and shown() then
			sfx("Buy")
		end
		if shown() then
			refresh()
		end
	end)
end

return nil
