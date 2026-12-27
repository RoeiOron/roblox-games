--!strict
--[[
	the "NEW TREE!" moment.

	The next tree is a MYSTERY until you get it: the Evolve button says "❓ ??? Tree" and the
	elevator says "Opens with tree #5: ???". When your TreeTier goes UP (Evolve, or your first
	tree), this plays a reveal while the new tree rises: a white flash, light rays, then a card
	"NEW TREE! Mango Tree — New fruit: Mango · worth x16!". A Replant (tier goes back to 1)
	or joining the game shows nothing. Client-only; it never blocks input.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)
local DELAY = 1.9 -- the server swaps the tree ~1.6 s after the purchase: reveal as it rises

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeEvolveReveal"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.ZIndex = 1
flash.Parent = gui

local holder = Instance.new("Frame") -- everything else, centered
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Position = UDim2.fromScale(0.5, 0.42)
holder.Size = UDim2.fromOffset(620, 300)
holder.BackgroundTransparency = 1
holder.ZIndex = 2
holder.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = holder

-- light rays: 12 long thin beams turning slowly behind the card
local rays = Instance.new("Frame")
rays.AnchorPoint = Vector2.new(0.5, 0.5)
rays.Position = UDim2.fromScale(0.5, 0.5)
rays.Size = UDim2.fromOffset(10, 10)
rays.BackgroundTransparency = 1
rays.ZIndex = 2
rays.Parent = holder
local beams = {}
for i = 1, 12 do
	local b = Instance.new("Frame")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromScale(0.5, 0.5)
	b.Size = UDim2.fromOffset(900, 46)
	b.Rotation = i * 15
	b.BackgroundColor3 = Color3.fromRGB(255, 230, 120)
	b.BackgroundTransparency = 0.72
	b.BorderSizePixel = 0
	b.ZIndex = 2
	b.Parent = rays
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = b
	beams[i] = b
end

local function label(text: string, size: UDim2, pos: UDim2, max: number, color: Color3, z: number?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0)
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	l.ZIndex = z or 4
	l.Parent = holder
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 4
	s.Parent = l
	return l
end

local top = label("🌳 NEW TREE!", UDim2.new(1, 0, 0, 60), UDim2.new(0.5, 0, 0, 10), 56, Color3.fromRGB(255, 225, 90))
local name = label("", UDim2.new(1, 0, 0, 96), UDim2.new(0.5, 0, 0, 74), 88, Color3.new(1, 1, 1))
local fruitRow = Instance.new("Frame")
fruitRow.AnchorPoint = Vector2.new(0.5, 0)
fruitRow.Position = UDim2.new(0.5, 0, 0, 186)
fruitRow.Size = UDim2.fromOffset(560, 54)
fruitRow.BackgroundColor3 = Color3.fromRGB(30, 32, 48)
fruitRow.BackgroundTransparency = 0.15
fruitRow.ZIndex = 3
fruitRow.Parent = holder
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 27)
	c.Parent = fruitRow
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.Parent = fruitRow
end
local dot = Instance.new("Frame") -- the new fruit's color
dot.Size = UDim2.fromOffset(38, 38)
dot.Position = UDim2.fromOffset(9, 8)
dot.ZIndex = 4
dot.Parent = fruitRow
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = dot
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = 3
	s.Parent = dot
end
local fruitText = Instance.new("TextLabel")
fruitText.BackgroundTransparency = 1
fruitText.Position = UDim2.fromOffset(58, 6)
fruitText.Size = UDim2.new(1, -70, 1, -12)
fruitText.FontFace = Config.FONT
fruitText.TextScaled = true
fruitText.TextXAlignment = Enum.TextXAlignment.Left
fruitText.TextColor3 = Color3.fromRGB(255, 240, 170)
fruitText.ZIndex = 4
fruitText.Parent = fruitRow
do
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2.5
	s.Parent = fruitText
end

local spin: RBXScriptConnection? = nil
local playing = 0 -- a newer reveal cancels the fade of an older one

local function setAlpha(a: number) -- 0 = visible, 1 = gone
	for _, d in holder:GetDescendants() do
		if d:IsA("TextLabel") then
			d.TextTransparency = a
		elseif d:IsA("UIStroke") then
			d.Transparency = a
		end
	end
	fruitRow.BackgroundTransparency = 0.15 + a * 0.85
	dot.BackgroundTransparency = a
	for _, b in beams do
		b.BackgroundTransparency = 0.72 + a * 0.28
	end
end

local function reveal(tier: number)
	local def = Config.Trees[tier]
	if not def then
		return
	end
	playing += 1
	local mine = playing
	name.Text = def.Name .. "!"
	dot.BackgroundColor3 = def.FruitColor
	local ratio = tier > 1 and Config.FruitBaseValue(tier, 1) / math.max(1, Config.FruitBaseValue(tier - 1, 1)) or nil
	fruitText.Text = "New fruit: "
		.. def.Fruit
		.. (ratio and string.format("  ·  worth x%d!", math.floor(ratio + 0.5)) or "")
	top.Text = tier == 1 and "🌱 YOUR FIRST TREE!" or "🌳 NEW TREE!"
	local vs = workspace.CurrentCamera.ViewportSize
	local fit = math.clamp(math.min((vs.X - 20) / 620, (vs.Y - 40) / 320), 0.45, 1.2)
	setAlpha(0)
	gui.Enabled = true
	flash.BackgroundTransparency = 0.05
	TweenService
		:Create(
			flash,
			TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ BackgroundTransparency = 1 }
		)
		:Play()
	scale.Scale = fit * 0.3
	TweenService:Create(scale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
	if spin then
		spin:Disconnect()
	end
	local angle = 0
	spin = RunService.RenderStepped:Connect(function(dt)
		angle += dt * 20
		rays.Rotation = angle
	end)
	-- (the confetti for a new tree comes from Announce)
	task.wait(3.6)
	if playing ~= mine then
		return
	end
	-- fade out
	local t0 = os.clock()
	while os.clock() - t0 < 0.6 do
		if playing ~= mine then
			return
		end
		setAlpha((os.clock() - t0) / 0.6)
		task.wait()
	end
	if playing ~= mine then
		return
	end
	gui.Enabled = false
	if spin then
		spin:Disconnect()
		spin = nil
	end
end

-- TreeTier goes UP = a new tree (not on join: the first value is just remembered)
local last = player:GetAttribute("TreeTier")
player:GetAttributeChangedSignal("TreeTier"):Connect(function()
	local now = player:GetAttribute("TreeTier") or 0
	local before = last
	last = now
	if before ~= nil and now > before and now >= 1 then
		task.delay(DELAY, reveal, now)
	end
end)

return nil
