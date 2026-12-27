--!strict
--[[
	the MYSTERY FRUIT reveal. The "?" fruit pops up, shakes harder and harder, FLASHES, and cracks
	open into the prize: cash, a boost drink, or a pet in full 3D with rays in its rarity color. The
	server already gave the prize (MysteryService); this script is only the show. "ⓘ What's inside?"
	lists the real odds (Config.MysteryFruit.Rewards). EVOLVE CHEST: result.source == "Chest"
	plays the same show with a GOLD CHEST instead of the "?" fruit, and the chest's own odds
	(Config.EvolveChest, EvolveChestService).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local SkyTree = ReplicatedStorage:WaitForChild("SkyTree")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)
local remote = SkyTree:WaitForChild("Remotes"):WaitForChild("Mystery")
local templates = SkyTree:WaitForChild("HelperModels", 10)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local rgb = Color3.fromRGB
local INK = UIKit.INK
local PURPLE = rgb(170, 80, 255)

local function tween(
	obj: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
)
	local tw = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out),
		props
	)
	tw:Play()
	return tw
end

-- UI
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeMystery"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 45
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local dim = UIKit.frame(gui, rgb(10, 5, 25), UDim2.fromScale(1, 1), nil, 1)
dim.BackgroundTransparency = 1
local flash = UIKit.frame(gui, Color3.new(1, 1, 1), UDim2.fromScale(1, 1), nil, 20)
flash.BackgroundTransparency = 1

local stage = UIKit.frame(gui, nil, UDim2.fromOffset(560, 600), UDim2.fromScale(0.5, 0.5), 2)
stage.Name = "Stage"
stage.AnchorPoint = Vector2.new(0.5, 0.5)
local stageScale = Instance.new("UIScale")
stageScale.Parent = stage
local function fit()
	stageScale.Scale = math.clamp(math.min(camera.ViewportSize.Y / 660, camera.ViewportSize.X / 600), 0.45, 1.1)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

-- the "?" fruit
local fruitHolder = UIKit.frame(stage, nil, UDim2.fromOffset(220, 220), UDim2.new(0.5, 0, 0, 220), 3)
fruitHolder.AnchorPoint = Vector2.new(0.5, 0.5)
local fruitScale = Instance.new("UIScale")
fruitScale.Parent = fruitHolder
local glow = UIKit.frame(fruitHolder, PURPLE, UDim2.fromScale(1.8, 1.8), UDim2.fromScale(0.5, 0.5), 2)
glow.AnchorPoint = Vector2.new(0.5, 0.5)
UIKit.corner(glow, 400)
do
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(0.7, 0.85),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = glow
end
local ball = UIKit.frame(fruitHolder, PURPLE, UDim2.fromScale(1, 1), nil, 3)
UIKit.corner(ball, 200)
UIKit.stroke(ball, INK, 5)
UIKit.gradient(ball, rgb(220, 150, 255), rgb(120, 40, 210))
local shineSpot = UIKit.frame(ball, Color3.new(1, 1, 1), UDim2.fromOffset(70, 34), UDim2.fromOffset(42, 26), 4)
shineSpot.BackgroundTransparency = 0.55
UIKit.corner(shineSpot, 17)
local q = UIKit.label(ball, "?", UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.1, 0.08), 170, 5, rgb(255, 225, 60), 6)

-- the prize
local _, rays = UIKit.sunburst(stage, 520, UDim2.new(0.5, 0, 0, 220), Color3.new(1, 1, 1), 4)
local raysHolder = rays.Parent :: Frame
raysHolder.Visible = false
local prizeIcon = UIKit.label(stage, "", UDim2.fromOffset(280, 250), UDim2.new(0.5, -140, 0, 95), 220, 6, nil, 0)
local prizeScale = Instance.new("UIScale")
prizeScale.Parent = prizeIcon
local vf = Instance.new("ViewportFrame")
vf.BackgroundTransparency = 1
vf.Size = UDim2.fromOffset(320, 320)
vf.Position = UDim2.new(0.5, -160, 0, 60)
vf.Ambient = rgb(170, 170, 180)
vf.LightColor = rgb(255, 250, 240)
vf.LightDirection = Vector3.new(-0.6, -1, 0.8)
vf.ZIndex = 6
vf.Visible = false
vf.Parent = stage
local vfScale = Instance.new("UIScale")
vfScale.Parent = vf
local vcam = Instance.new("Camera")
vcam.FieldOfView = 32
vcam.Parent = vf
vf.CurrentCamera = vcam
local petModel: Model? = nil

local tag = UIKit.frame(stage, rgb(255, 70, 70), UDim2.fromOffset(230, 40), UDim2.new(0.5, -115, 0, 360), 8)
UIKit.corner(tag, 12)
UIKit.stroke(tag, INK, 3)
local tagText = UIKit.label(tag, "", UDim2.new(1, -12, 1, -6), UDim2.fromOffset(6, 3), 26, 9)
local title = UIKit.label(stage, "", UDim2.new(1, 0, 0, 74), UDim2.fromOffset(0, 404), 66, 8, nil, 5)
local titleScale = Instance.new("UIScale")
titleScale.Parent = title
local sub = UIKit.label(stage, "", UDim2.new(1, -40, 0, 34), UDim2.fromOffset(20, 476), 30, 8, rgb(255, 230, 110), 3)

local okBtn =
	UIKit.button(stage, UIKit.GREEN, UDim2.fromOffset(230, 62), UDim2.new(0.5, -240, 0, 526), 9, "Awesome!", 34)
okBtn.Name = "Ok"
local infoBtn = UIKit.button(
	stage,
	rgb(70, 150, 255),
	UDim2.fromOffset(230, 62),
	UDim2.new(0.5, 10, 0, 526),
	9,
	"ⓘ What's inside?",
	26
)
infoBtn.Name = "Info"

-- the odds lists (honest: the same numbers the server rolls with), one for each source
local function makeOdds(header: string, rewards: { any }, describe: (any) -> (string, string), noteText: string): Frame
	local f = UIKit.frame(stage, rgb(30, 25, 60), UDim2.fromOffset(500, 420), UDim2.new(0.5, -250, 0, 40), 12)
	f.Visible = false
	UIKit.corner(f, 18)
	UIKit.stroke(f, INK, 4)
	UIKit.label(f, header, UDim2.new(1, -20, 0, 44), UDim2.fromOffset(10, 8), 34, 13, rgb(255, 225, 60), 3)
	local y = 58
	for _, r in rewards do
		local icon, name = describe(r)
		local row = UIKit.frame(f, rgb(60, 50, 110), UDim2.new(1, -24, 0, 40), UDim2.fromOffset(12, y), 13)
		UIKit.corner(row, 10)
		local l =
			UIKit.label(row, icon .. "  " .. name, UDim2.new(1, -100, 1, -8), UDim2.fromOffset(10, 4), 22, 14, nil, 2)
		l.TextXAlignment = Enum.TextXAlignment.Left
		local p = UIKit.label(
			row,
			(r.Pct % 1 == 0 and tostring(r.Pct) or string.format("%.1f", r.Pct)) .. "%",
			UDim2.fromOffset(80, 32),
			UDim2.new(1, -88, 0, 4),
			24,
			14,
			rgb(255, 225, 60),
			2
		)
		p.TextXAlignment = Enum.TextXAlignment.Right
		y += 46
	end
	local note =
		UIKit.label(f, noteText, UDim2.new(1, -20, 0, 24), UDim2.new(0, 10, 1, -32), 20, 13, rgb(200, 190, 255), 2)
	note.TextWrapped = true
	return f
end
local mysteryOdds = makeOdds("❓ Mystery Fruit odds", Config.MysteryFruit.Rewards, function(r)
	local icon, name = r.Icon, r.Name
	if r.Kind == "Pet" then
		local h = Config.Helpers[r.Pet]
		icon, name = h.Icon, h.Name .. " (" .. h.Rarity .. ", exclusive)"
	elseif r.Kind == "Egg" then
		name = "Free hatch from your best egg"
	elseif r.Kind == "Drink" then
		name = "Boost drink (x2 Cash / x2 Climb)"
	elseif r.Kind == "Jackpot" then
		name = "JACKPOT (big cash)"
	end
	return icon, name
end, "Grows near the TOP of your tree. Free, just climb!")
local chestOdds = makeOdds("🎁 Evolve Chest odds", Config.EvolveChest.Rewards, function(r)
	return r.Icon, r.Name
end, "Every Evolve gives one! Your first Evolve: always a pet.")
local odds = mysteryOdds -- the one for the show that's playing
infoBtn.Activated:Connect(function()
	odds.Visible = not odds.Visible
end)

-- the "?" fruit or the gold chest
local ballGrad = ball:FindFirstChildOfClass("UIGradient")
local function setLook(chest: boolean)
	local c1, c2, main = rgb(220, 150, 255), rgb(120, 40, 210), PURPLE
	if chest then
		c1, c2, main = rgb(255, 230, 120), rgb(220, 140, 20), rgb(255, 190, 40)
	end
	if ballGrad then
		ballGrad.Color = ColorSequence.new(c1, c2)
	end
	ball.BackgroundColor3 = main
	glow.BackgroundColor3 = main
	q.Text = chest and "🎁" or "?"
	odds.Visible = false
	odds = chest and chestOdds or mysteryOdds
end

-- Show
local spinT = 0
RunService.RenderStepped:Connect(function(dt)
	if not gui.Enabled then
		return
	end
	spinT += dt
	if raysHolder.Visible then
		rays.Rotation = (rays.Rotation + dt * 30) % 360
	end
	if petModel and vf.Visible then
		petModel:PivotTo(CFrame.Angles(0, spinT * 1.2, 0))
	end
end)

local function showPet(key: string)
	if petModel then
		petModel:Destroy()
		petModel = nil
	end
	local t = templates and templates:FindFirstChild(key)
	if not t then
		prizeIcon.Text = Config.Helpers[key].Icon
		return false
	end
	local m = t:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d:Destroy()
		end
	end
	m:PivotTo(CFrame.new())
	m.Parent = vf
	local _, sz = m:GetBoundingBox()
	local h = math.max(sz.Y, sz.X * 0.9, sz.Z * 0.6)
	local mid = Vector3.new(0, sz.Y / 2, 0)
	vcam.CFrame = CFrame.lookAt(mid + Vector3.new(0, h * 0.25, -h * 2.4), mid)
	petModel = m
	return true
end

local busy = false
local queue = {}
local closeSignal = Instance.new("BindableEvent")
okBtn.Activated:Connect(function()
	closeSignal:Fire()
end)

local function play(result)
	-- reset
	setLook(result.source == "Chest")
	odds.Visible = false
	raysHolder.Visible = false
	vf.Visible = false
	prizeIcon.Text = ""
	tag.Visible = false
	title.Text, sub.Text = "", ""
	okBtn.Visible, infoBtn.Visible = false, false
	fruitHolder.Visible = true
	fruitHolder.Rotation = 0
	fruitHolder.Position = UDim2.new(0.5, 0, 0, 220)
	gui.Enabled = true

	-- 1) dim + the fruit pops in
	tween(dim, 0.25, { BackgroundTransparency = 0.4 })
	fruitScale.Scale = 0
	tween(fruitScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.4)
	-- 2) shakes harder and harder, the glow swells
	local t0 = os.clock()
	while os.clock() - t0 < 1.4 do
		local k = (os.clock() - t0) / 1.4
		local amp = 3 + 22 * k
		fruitHolder.Rotation = math.sin(os.clock() * (30 + 30 * k)) * amp
		fruitHolder.Position = UDim2.new(0.5, math.random(-1, 1) * 3 * k, 0, 220 + math.random(-1, 1) * 3 * k)
		glow.Size = UDim2.fromScale(1.8 + k * 0.8, 1.8 + k * 0.8)
		fruitScale.Scale = 1 + 0.12 * k
		RunService.RenderStepped:Wait()
	end
	-- 3) FLASH: it cracks open
	flash.BackgroundTransparency = 0
	fruitHolder.Visible = false
	glow.Size = UDim2.fromScale(1.8, 1.8)
	tween(flash, 0.5, { BackgroundTransparency = 1 })

	-- 4) the prize
	local color = result.color or Color3.new(1, 1, 1)
	if result.kind == "Pet" then
		local rar = Config.Rarities[result.rarity or "Common"]
		color = rar and rar.Color or color
		if showPet(result.pet) then
			vf.Visible = true
			vfScale.Scale = 0.2
			tween(vfScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		tag.Visible = true
		tag.BackgroundColor3 = result.exclusive and rgb(255, 70, 160) or (rar and rar.Color or rgb(255, 70, 70))
		tagText.Text = (result.exclusive and "⭐ " or "")
			.. string.upper(result.rarity or "")
			.. (result.exclusive and " · EXCLUSIVE" or "")
	else
		prizeIcon.Text = result.icon or "🎁"
		prizeScale.Scale = 0.2
		tween(prizeScale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	end
	for _, r in rays:GetChildren() do
		if r:IsA("Frame") then
			r.BackgroundColor3 = color
		end
	end
	raysHolder.Visible = true
	title.Text = result.title or ""
	title.TextColor3 = result.kind == "Pet" and color:Lerp(Color3.new(1, 1, 1), 0.35) or Color3.new(1, 1, 1)
	sub.Text = result.sub or ""
	titleScale.Scale = 0.3
	tween(titleScale, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	task.wait(0.6)
	okBtn.Visible, infoBtn.Visible = true, true

	-- 5) wait for "Awesome!" (or close by itself after a while)
	local closed = false
	local conn = closeSignal.Event:Connect(function()
		closed = true
	end)
	local waitUntil = os.clock() + 12
	while not closed and os.clock() < waitUntil do
		task.wait(0.1)
	end
	conn:Disconnect()
	tween(dim, 0.2, { BackgroundTransparency = 1 })
	task.wait(0.15)
	gui.Enabled = false
	if petModel then
		petModel:Destroy()
		petModel = nil
	end
end

remote.OnClientEvent:Connect(function(result)
	if typeof(result) ~= "table" then
		return
	end
	table.insert(queue, result)
	if busy then
		return
	end
	busy = true
	while #queue > 0 do
		play(table.remove(queue, 1))
	end
	busy = false
end)

return nil
