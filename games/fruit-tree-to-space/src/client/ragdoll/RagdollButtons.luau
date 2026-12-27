--!strict
-- The ragdoll and throw buttons.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)

local RagdollState = require(script.Parent.RagdollState)
local SelfRagdoll = require(script.Parent.SelfRagdoll)
local Hand = require(script.Parent.Hand)

local RagdollButtons = {}

-- buttons: (when you can use it), throw (phones, while holding)
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeRagdoll"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local function roundButton(icon: string, color: Color3, key: string?): (TextButton, UIScale)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(64, 64)
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = color
	b.Text = ""
	b.AutoButtonColor = true
	b.Visible = false
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = b
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = b
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = b
	local t = Instance.new("TextLabel")
	t.Name = "Icon"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(0.8, 0.8)
	t.Position = UDim2.fromScale(0.1, 0.08)
	t.FontFace = Config.FONT
	t.TextScaled = true
	t.Text = icon
	t.Parent = b
	if key then
		local kc = Instance.new("TextLabel")
		kc.Name = "Key"
		kc.Size = UDim2.fromOffset(24, 24)
		kc.Position = UDim2.new(1, -18, 1, -18)
		kc.BackgroundColor3 = Color3.new(1, 1, 1)
		kc.FontFace = Config.FONT
		kc.TextScaled = true
		kc.TextColor3 = INK
		kc.Text = key
		local kcc = Instance.new("UICorner")
		kcc.CornerRadius = UDim.new(0, 6)
		kcc.Parent = kc
		local ks = Instance.new("UIStroke")
		ks.Color = INK
		ks.Thickness = 2
		ks.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		ks.Parent = kc
		kc.Parent = b
	end
	local sc = Instance.new("UIScale")
	sc.Parent = b
	b.Parent = gui
	return b, sc
end

local selfB, selfScale = roundButton("🤸", Color3.fromRGB(255, 150, 60), not Hand.touchOnly() and "R" or nil)
local throwB, throwScale = roundButton("🫨", Color3.fromRGB(255, 200, 60))
selfB.Activated:Connect(SelfRagdoll.doSelf)
throwB.Activated:Connect(function()
	Hand.dropIt(true)
end)

local function shown(b: TextButton, sc: UIScale, on: boolean)
	if on and not b.Visible then
		b.Visible = true
		sc.Scale = 0.5
		TweenService:Create(sc, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	elseif not on then
		b.Visible = false
	end
end

local function layout()
	local touch = Hand.touchOnly()
	local vs = camera.ViewportSize
	local s = math.clamp(vs.Y / 620, 0.72, 1)
	local jump = nil
	local tg = player.PlayerGui:FindFirstChild("TouchGui")
	if touch and tg then
		jump = tg:FindFirstChild("JumpButton", true)
	end
	if jump and jump:IsA("GuiObject") and jump.AbsoluteSize.X > 0 then
		local c = jump.AbsolutePosition
			+ jump.AbsoluteSize / 2
			+ Vector2.new(0, game:GetService("GuiService"):GetGuiInset().Y)
		local r = jump.AbsoluteSize.X
		selfB.Position = UDim2.fromOffset(c.X - r * 1.05, c.Y + r * 0.1)
		throwB.Position = UDim2.fromOffset(c.X - r * 0.95, c.Y - r * 0.95)
	else
		selfB.Position = UDim2.new(1, -60 * s, 1, -70 * s)
		throwB.Position = UDim2.new(1, -60 * s, 1, -150 * s)
	end
	selfB.Size = UDim2.fromOffset(64 * s, 64 * s)
	throwB.Size = UDim2.fromOffset(64 * s, 64 * s)
end

local lastUi = 0
RunService.Heartbeat:Connect(function()
	if os.clock() - lastUi < 0.15 then
		return
	end
	lastUi = os.clock()
	layout()
	local char, hum = RagdollState.charParts()
	if not (char and hum) or hum.Health <= 0 then
		shown(selfB, selfScale, false)
		shown(throwB, throwScale, false)
		return
	end
	shown(selfB, selfScale, SelfRagdoll.canSelf())
	shown(throwB, throwScale, RagdollState.holding ~= nil and Hand.touchOnly())
end)

return RagdollButtons
