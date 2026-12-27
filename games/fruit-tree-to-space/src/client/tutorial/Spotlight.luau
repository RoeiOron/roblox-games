--!strict
-- Darkens the screen around the button to press.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local GuideState = require(script.Parent.GuideState)
local GroundArrows = require(script.Parent.GroundArrows)

local Spotlight: any = {}

-- Button pointers ("" above a HUD button the first time you can afford it)
Spotlight.pointer = Instance.new("TextLabel")
Spotlight.pointer.AnchorPoint = Vector2.new(0.5, 1)
Spotlight.pointer.Size = UDim2.fromOffset(70, 70)
Spotlight.pointer.BackgroundTransparency = 1
Spotlight.pointer.FontFace = Config.FONT
Spotlight.pointer.TextScaled = true
Spotlight.pointer.Text = "👇"
Spotlight.pointer.Visible = false
Spotlight.pointer.ZIndex = 10
Spotlight.pointer.Parent = GroundArrows.guideGui
Spotlight.pointerTip = Instance.new("TextLabel")
Spotlight.pointerTip.AnchorPoint = Vector2.new(0.5, 1)
Spotlight.pointerTip.Position = UDim2.new(0.5, 0, 0, 0)
-- a dark pill behind the tip so it stays readable on top of anything (meter, sky, tree)
Spotlight.pointerTip.Size = UDim2.fromOffset(0, 32)
Spotlight.pointerTip.AutomaticSize = Enum.AutomaticSize.X
Spotlight.pointerTip.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
Spotlight.pointerTip.BackgroundTransparency = 0.15
Spotlight.pointerTip.FontFace = Config.FONT
Spotlight.pointerTip.TextSize = 20
Spotlight.pointerTip.TextColor3 = GroundArrows.ARROW_COLOR
Spotlight.pointerTip.TextStrokeTransparency = 0
Spotlight.pointerTip.Parent = Spotlight.pointer
Spotlight.pointerTip.ZIndex = 10 -- (Global ZIndex) stay above the Grow spotlight's dim
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 10)
	c.Parent = Spotlight.pointerTip
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.Parent = Spotlight.pointerTip
end

-- FIRST GROW SPOTLIGHT: the screen dims around the Grow button + a big banner, until you press it
-- once. Four dark frames around a hole; they don't take clicks (Active = false), so the game and every
-- button keep working.
local spot = Instance.new("Frame")
spot.Name = "GrowSpotlight"
spot.BackgroundTransparency = 1
spot.Size = UDim2.fromScale(1, 1)
spot.Visible = false
spot.Active = false
spot.ZIndex = 1
spot.Parent = GroundArrows.guideGui
local shades = {}
for i = 1, 4 do
	local f = Instance.new("Frame")
	f.BackgroundColor3 = Color3.new(0, 0, 0)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Active = false
	f.ZIndex = 1
	f.Parent = spot
	shades[i] = f
end
local ring = Instance.new("Frame")
ring.BackgroundTransparency = 1
ring.Active = false
ring.ZIndex = 2
ring.Parent = spot
local ringStroke = Instance.new("UIStroke")
ringStroke.Color = GroundArrows.ARROW_COLOR
ringStroke.Thickness = 5
ringStroke.Parent = ring
local ringCorner = Instance.new("UICorner")
ringCorner.CornerRadius = UDim.new(0, 18)
ringCorner.Parent = ring
local banner = Instance.new("TextLabel")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 1) -- placed above the every frame, see showSpotlight
banner.Position = UDim2.fromScale(0.5, 0.42)
banner.Size = UDim2.fromOffset(0, 64)
banner.AutomaticSize = Enum.AutomaticSize.X
banner.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
banner.BackgroundTransparency = 0.1
banner.FontFace = Config.FONT
banner.TextSize = 34
banner.TextColor3 = GroundArrows.ARROW_COLOR
banner.TextStrokeTransparency = 0.2
banner.Text = "🌳 You can GROW your tree!"
banner.Active = false
banner.ZIndex = 3
banner.Parent = spot
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = banner
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 22)
	pad.PaddingRight = UDim.new(0, 22)
	pad.Parent = banner
	local st = Instance.new("UIStroke")
	st.Color = GroundArrows.ARROW_COLOR
	st.Thickness = 3
	st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	st.Parent = banner
end
local sub = Instance.new("TextLabel")
sub.AnchorPoint = Vector2.new(0.5, 0)
sub.Position = UDim2.new(0.5, 0, 1, 8)
sub.Size = UDim2.fromOffset(0, 30)
sub.AutomaticSize = Enum.AutomaticSize.X
sub.BackgroundTransparency = 1
sub.FontFace = Config.FONT
sub.TextSize = 24
sub.TextColor3 = Color3.new(1, 1, 1)
sub.TextStrokeTransparency = 0.2
sub.Text = "Taller tree = bigger fruit = more coins"
sub.Active = false
sub.ZIndex = 3
sub.Parent = banner

-- The dim + banner come in fast and fade away after a few seconds (so you can keep
-- playing); the gold ring around Grow + the stay until you press it.
local SPOT_DIM, SPOT_HOLD, SPOT_FADE = 0.35, 7, 1.5
local spotSince: number? = nil
function Spotlight.showSpotlight(button: GuiButton?, t: number)
	if not button then
		spot.Visible = false
		spotSince = nil
		return
	end
	spotSince = spotSince or t
	local age = t - spotSince
	local k = math.clamp(age / 0.4, 0, 1) * (1 - math.clamp((age - SPOT_HOLD) / SPOT_FADE, 0, 1)) -- 0..1
	for _, f in shades do
		f.BackgroundTransparency = 1 - (1 - SPOT_DIM) * k
	end
	banner.Visible = k > 0.02
	banner.BackgroundTransparency = 1 - 0.9 * k
	banner.TextTransparency = 1 - k
	banner.TextStrokeTransparency = 1 - 0.8 * k
	banner.UIStroke.Transparency = 1 - k
	sub.TextTransparency = 1 - k
	sub.TextStrokeTransparency = 1 - 0.8 * k
	-- the hole, in this ScreenGui's space (the HUD may use a different top inset)
	local origin = GroundArrows.guideGui.AbsolutePosition
	local p, s = button.AbsolutePosition - origin, button.AbsoluteSize
	local m = 10
	local x0, y0, x1, y1 = p.X - m, p.Y - m, p.X + s.X + m, p.Y + s.Y + m
	local W, H = GroundArrows.guideGui.AbsoluteSize.X, GroundArrows.guideGui.AbsoluteSize.Y
	shades[1].Position, shades[1].Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(W, math.max(0, y0)) -- top
	shades[2].Position, shades[2].Size = UDim2.fromOffset(0, y1), UDim2.fromOffset(W, math.max(0, H - y1)) -- bottom
	shades[3].Position, shades[3].Size = UDim2.fromOffset(0, y0), UDim2.fromOffset(math.max(0, x0), y1 - y0) -- left
	shades[4].Position, shades[4].Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(math.max(0, W - x1), y1 - y0) -- right
	ring.Position, ring.Size = UDim2.fromOffset(x0, y0), UDim2.fromOffset(x1 - x0, y1 - y0)
	ringStroke.Transparency = 0.15 + math.abs(math.sin(t * 4)) * 0.5
	banner.Text = (
		UserInputService.TouchEnabled and "🌳 Tap GROW to make your tree taller!"
		or "🌳 Click GROW to make your tree taller!"
	)
	-- Now it sits just above the tip, in the free room between the left column and the fruit panel, and
	-- shrinks to fit.
	local bottom = p.Y - 165 -- (70) + its tip (32) + bounce + the sub line under the banner (38)
	local L, R = 12, W - 12
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	local tracker = hud and hud:FindFirstChild("FruitTracker")
	if tracker and tracker:IsA("GuiObject") and tracker.Visible then
		R = math.min(R, tracker.AbsolutePosition.X - origin.X - 10)
	end
	local top = bottom - banner.AbsoluteSize.Y
	local menu = player.PlayerGui:FindFirstChild("SkyTreeMenu")
	local col = menu and menu:FindFirstChild("LeftColumn")
	if col then
		for _, c in col:GetDescendants() do
			if c:IsA("GuiButton") and c.Visible and c.AbsoluteSize.X > 0 then
				local cy0, cy1 = c.AbsolutePosition.Y - origin.Y, c.AbsolutePosition.Y - origin.Y + c.AbsoluteSize.Y
				if cy1 > top - 4 and cy0 < bottom + 42 then -- this chip is level with the banner + its sub line
					L = math.max(L, c.AbsolutePosition.X - origin.X + c.AbsoluteSize.X + 10)
				end
			end
		end
	end
	local room = math.max(120, R - L)
	local bw = banner.AbsoluteSize.X
	if bw > room then
		banner.TextSize = math.max(18, math.floor(banner.TextSize * room / bw))
	elseif banner.TextSize < 34 and bw < room * 0.85 then
		banner.TextSize += 1
	end
	local cx = p.X + s.X / 2
	cx = (bw >= room) and (L + R) / 2 or math.clamp(cx, L + bw / 2, R - bw / 2)
	banner.Position = UDim2.fromOffset(math.floor(cx), math.floor(bottom))
	spot.Visible = true
end

-- a big window on screen (Daily Streak, Shop, Eggs...)? Then the spotlight waits, so its few
-- seconds aren't spent hidden behind the window.
function Spotlight.windowOpen(): boolean
	for _, sg in player.PlayerGui:GetChildren() do
		if sg:IsA("ScreenGui") and sg.Enabled and sg.DisplayOrder >= 10 then
			for _, c in sg:GetChildren() do
				if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.X > 300 and c.AbsoluteSize.Y > 200 then
					return true
				end
			end
		end
	end
	return false
end

local function hudButton(name: string): GuiButton?
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	return hud and hud:FindFirstChild(name, true) or nil
end

-- the top row of the "Your Fruit" panel (built by the HUD), if there is one
local function firstFruitRow(): GuiButton?
	local hud = player.PlayerGui:FindFirstChild("SkyTreeHUD")
	local tracker = hud and hud:FindFirstChild("FruitTracker")
	local list = tracker and tracker:FindFirstChild("List")
	local row = list and list:FindFirstChild("FruitRow1")
	return row and row:IsA("GuiButton") and row or nil
end

-- Returns the button to point at + hint id + tip text, or nil
Spotlight.growAffordable = false -- the spotlight only when you can actually pay for the Grow
function Spotlight.currentButtonHint(): (GuiButton?, string?, string?)
	local tier = GuideState.attr("TreeTier") or 0
	Spotlight.growAffordable = false
	if tier < 1 then
		return nil
	end
	local coins = GuideState.attr("Coins") or 0
	local level = GuideState.attr("TreeLevel") or 1
	-- FIRST GROW comes first. Spotlight: see below. after the first sell the pointer stays on Grow even
	-- before you can pay: "Sell fruits to grow your tree!"
	if not GuideState.isSeen("Grow") and level < Config.MaxLevel then
		if coins >= Config.GrowCost(tier, level) then
			Spotlight.growAffordable = true
			return hudButton("GrowButton"), "Grow", "Make your tree taller!"
		elseif GuideState.isSeen("FirstSell") then
			return hudButton("GrowButton"), "Grow", "Sell fruits to grow your tree!"
		end
	end
	-- AUTO PICK lesson, right after your first sale: tapping a fruit in the panel on the right
	-- walks + climbs to it for you (the easy way to reach high fruit, above all on a phone).
	-- Ends the first time a fruit row is tapped (the HUD fires HintSeen "AutoPick").
	if GuideState.isSeen("FirstSell") and not GuideState.isSeen("AutoPick") then
		local row = firstFruitRow()
		if row then
			return row,
				"AutoPick",
				(UserInputService.TouchEnabled and "Tap" or "Click") .. " a fruit = auto climb! High fruit = 10x $"
		end
	end
	return nil
end

-- Mark hints as seen when the matching thing gets bought
local watch = {
	TreeLevel = "Grow",
	ClimbLevel = "Gear",
	BagCapacity = "Bag",
	OwnedStyles = "Style",
}
for attrName, hint in watch do
	local last = GuideState.attr(attrName)
	player:GetAttributeChangedSignal(attrName):Connect(function()
		local now = GuideState.attr(attrName)
		if last ~= nil and now ~= last and (GuideState.attr("TreeTier") or 0) >= 1 then
			GuideState.markSeen(hint)
		end
		last = now
	end)
end
-- First sale: FruitCount drops back to 0
do
	local lastCount = GuideState.attr("FruitCount") or 0
	player:GetAttributeChangedSignal("FruitCount"):Connect(function()
		local now = GuideState.attr("FruitCount") or 0
		if now == 0 and lastCount > 0 then
			GuideState.markSeen("FirstSell")
		end
		-- picked a fruit while on the tree = the climbing lesson is done
		if now > lastCount and GuideState.attr("ClimbingNow") == true then
			GuideState.markSeen("TreeFruit")
		end
		lastCount = now
	end)
end

return Spotlight
