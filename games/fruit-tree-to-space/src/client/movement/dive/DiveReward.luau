--!strict
-- Shows what a jump is worth and what you earned.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local DiveReward = {}

-- UI: "Jump to earn $X" under the top bar + the landing "+$X" and coins into the money pill
local fxGui = Instance.new("ScreenGui")
fxGui.Name = "SkyTreeDiveFx"
fxGui.ResetOnSpawn = false
fxGui.IgnoreGuiInset = true
fxGui.DisplayOrder = 6
fxGui.Parent = player:WaitForChild("PlayerGui")

local function moneyPill(): GuiObject?
	local top = player.PlayerGui:FindFirstChild("SkyTreeTopBar")
	local pill = top and top:FindFirstChild("Money", true)
	return pill and pill:IsA("GuiObject") and pill or nil
end
local function moneyPillCenter(): Vector2?
	local pill = moneyPill()
	if pill then
		return pill.AbsolutePosition + pill.AbsoluteSize / 2 + GuiService:GetGuiInset()
	end
	return nil
end
local function uiScale(): number
	local vs = camera.ViewportSize
	return math.clamp(math.min(vs.X / 1400, vs.Y / 800), 0.55, 1.1) -- phones get it smaller
end

local function textLabel(parent: Instance, text: string, size: number, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.FontFace = Config.FONT
	l.Text = text
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0
	l.Size = UDim2.fromOffset(600, size + 10)
	l.Parent = parent
	return l
end

-- the "Jump to earn" label: small line + big gold number
DiveReward.earn = Instance.new("Frame")
DiveReward.earn.Name = "JumpToEarn"
DiveReward.earn.AnchorPoint = Vector2.new(0.5, 0)
DiveReward.earn.Size = UDim2.fromOffset(400, 78)
DiveReward.earn.BackgroundTransparency = 1
DiveReward.earn.Visible = false
DiveReward.earn.Parent = fxGui
local earnScale = Instance.new("UIScale")
earnScale.Parent = DiveReward.earn
DiveReward.earnTop = textLabel(DiveReward.earn, "🪂 Jump to earn", 24, Color3.new(1, 1, 1))
DiveReward.earnTop.Position = UDim2.new(0.5, 0, 0, 14)
DiveReward.earnTop.Size = UDim2.new(1, 0, 0, 28)
DiveReward.earnValue = textLabel(DiveReward.earn, "", 42, Color3.fromRGB(255, 220, 60))
DiveReward.earnValue.Position = UDim2.new(0.5, 0, 0, 52)
DiveReward.earnValue.Size = UDim2.new(1, 0, 0, 46)
function DiveReward.placeEarn()
	local pill = moneyPill()
	local y = 70
	if pill then
		y = pill.AbsolutePosition.Y + GuiService:GetGuiInset().Y + pill.AbsoluteSize.Y + 6
	end
	DiveReward.earn.Position = UDim2.new(0.5, 0, 0, y)
	earnScale.Scale = uiScale()
end

-- "+$X" (upper middle, the center stays clear) and gold coins flying from `from` (screen points)
-- into the money pill
local function guiCoin(at: Vector2, size: number): Frame
	local c = Instance.new("Frame")
	c.AnchorPoint = Vector2.new(0.5, 0.5)
	c.Size = UDim2.fromOffset(size, size)
	c.Position = UDim2.fromOffset(at.X, at.Y)
	c.BackgroundColor3 = Color3.fromRGB(255, 200, 40)
	c.Parent = fxGui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = c
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(150, 90, 10)
	st.Thickness = 2
	st.Parent = c
	local l = textLabel(c, "$", math.floor(size * 0.7), Color3.fromRGB(255, 245, 190))
	l.Size = UDim2.fromScale(1, 1)
	l.Position = UDim2.fromScale(0.5, 0.5)
	return c
end

function DiveReward.showReward(coins: number, drop: number, fromPoints: { Vector2 })
	local view = camera.ViewportSize
	local s = uiScale()
	local at = Vector2.new(view.X / 2, view.Y * 0.27)
	local big = textLabel(fxGui, "+$" .. Config.Abbrev(coins), math.floor(64 * s), Color3.fromRGB(255, 220, 60))
	big.Position = UDim2.fromOffset(at.X, at.Y)
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = big
	local sub = textLabel(
		fxGui,
		"🪂 " .. Config.FormatHeight(drop, player:GetAttribute("Imperial") == true) .. " DIVE!",
		math.floor(28 * s),
		Color3.new(1, 1, 1)
	)
	sub.Position = UDim2.fromOffset(at.X, at.Y + 52 * s)
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(1.3, function()
		local fade = TweenInfo.new(0.45)
		TweenService:Create(
			big,
			fade,
			{ TextTransparency = 1, TextStrokeTransparency = 1, Position = UDim2.fromOffset(at.X, at.Y - 30 * s) }
		):Play()
		TweenService:Create(sub, fade, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(0.5, function()
			big:Destroy()
			sub:Destroy()
		end)
	end)
	local target = moneyPillCenter() or Vector2.new(view.X / 2, 30)
	for i, p in fromPoints do
		local c = guiCoin(p, math.floor(math.random(26, 34) * s))
		task.delay(i * 0.03, function()
			local fly = TweenService:Create(c, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = UDim2.fromOffset(target.X, target.Y),
				Size = UDim2.fromOffset(14, 14),
			})
			fly:Play()
			fly.Completed:Wait()
			c:Destroy()
		end)
	end
	local sfx = ClientEvents.find("PlaySfx")
	if sfx then
		sfx:Fire("Sell")
	end
end

return DiveReward
