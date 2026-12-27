--!strict
--[[
	the ALTITUDE METER.

	A big chunky vertical bar hugging the RIGHT EDGE of the screen that shows the whole world
	height: Earth (ground) → Sky floor → Space floor → the top with a marker (your avatar's
	face) at YOUR height, a at the top of YOUR tree, and just your height on top ("1.2 km"). Units
	follow the m | ft setting (player attribute "Imperial", Config.FormatHeight).

	Client-only display: it just reads your character's position and your plot's attributes.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)

-- top of the meter: a bit above the tallest possible tree
local TOP =
	math.max(Config.TreeHeight(Config.MaxTier, Config.MaxLevel) + 75, Config.Layers[#Config.Layers].FloorY + 500)

local LAYER_COLORS = {
	Earth = { Color3.fromRGB(120, 210, 90), Color3.fromRGB(60, 150, 60) },
	Sky = { Color3.fromRGB(190, 230, 255), Color3.fromRGB(90, 170, 245) },
	Space = { Color3.fromRGB(120, 80, 210), Color3.fromRGB(25, 15, 60) },
}

local function corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
local function outline(parent: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end
local function text(parent: Instance, str: string, size: UDim2, pos: UDim2, maxSize: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = str
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2
	s.Parent = l
	return l
end

-- UI: a BIG chunky meter against the right edge (the fruit panel sits to its left)
--   • a thick glossy capsule split in 3 zones: green Earth -> blue Sky -> starry Space
--   • round icon badges at each floor on the RIGHT of the bar, a at the top
--   • YOUR avatar riding the bar, with a pointer; = the top of YOUR tree (left of the bar)
--   • your height on top, just the number + unit ("1.2 km")
-- Frame layout (unscaled, 122 wide): -34 | bar 40-78 | floor badges 84-122
local W = 122 -- the meter frame's width (everything it draws fits inside it)
local BAR_X, BAR_W = 40, 38

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeAltitude"
gui.ResetOnSpawn = false
gui.DisplayOrder = 3
gui.Parent = player:WaitForChild("PlayerGui")

local meter = Instance.new("Frame")
meter.Name = "AltitudeMeter"
meter.AnchorPoint = Vector2.new(1, 0.5)
meter.Position = UDim2.new(1, -8, 0.5, 0)
meter.Size = UDim2.fromOffset(W, 420)
meter.BackgroundTransparency = 1
meter.Parent = gui
local meterScale = Instance.new("UIScale")
meterScale.Parent = meter
local camera = workspace.CurrentCamera
meterScale.Scale = math.clamp(camera.ViewportSize.Y / 800, 0.6, 1.1) -- placed + sized by layout() below

-- your height on top: just the number + unit, right-aligned with the meter's right edge
local heightText = text(meter, "", UDim2.fromOffset(170, 34), UDim2.new(1, 0, 0, -16), 30) -- (above the )
heightText.AnchorPoint = Vector2.new(1, 1)
heightText.TextXAlignment = Enum.TextXAlignment.Right
heightText.ZIndex = 7
heightText:FindFirstChildOfClass("UIStroke").Thickness = 3

-- the bar
local bar = Instance.new("Frame")
bar.Name = "Bar"
bar.Position = UDim2.new(0, BAR_X, 0, 8)
bar.Size = UDim2.new(0, BAR_W, 1, -16)
bar.BackgroundColor3 = INK
bar.Parent = meter
corner(bar, BAR_W / 2)
outline(bar, INK, 4)

-- y (studs) -> 0..1 from the bottom of the bar
local function frac(y: number): number
	return math.clamp(y / TOP, 0, 1)
end

-- zones holder. (It used to be a CanvasGroup with a UICorner to clip the ends round, but
-- that clipping does not always render, leaving square corners poking out of the outline,
-- and it costs texture memory on phones. Now the END zones are rounded themselves, below.)
local zones = Instance.new("Frame")
zones.Size = UDim2.fromScale(1, 1)
zones.BackgroundTransparency = 1
zones.Parent = bar
local R = BAR_W / 2 -- same radius as the capsule
local ICONS = { Earth = "🌍", Sky = "☁️", Space = "🚀" }
local rng = Random.new(3)
for i, layer in Config.Layers do
	local y0 = layer.FloorY
	local y1 = Config.Layers[i + 1] and Config.Layers[i + 1].FloorY or TOP
	local first, last = i == 1, i == #Config.Layers
	local isEnd = (first or last) and not (first and last)
	local seg = Instance.new("Frame")
	seg.AnchorPoint = Vector2.new(0, 1)
	-- End zones (green bottom, purple top) get round corners like the capsule. Their INNER end is
	-- pushed R px under the neighbouring zone, which is drawn on top (ZIndex 2), so only the
	-- outer end shows the rounding and the zones still meet with a straight edge.
	seg.Position = UDim2.new(0, 0, 1 - frac(y0), (last and isEnd) and R or 0)
	seg.Size = UDim2.new(1, 0, frac(y1) - frac(y0), isEnd and R or 0)
	seg.ZIndex = isEnd and 1 or 2
	seg.BorderSizePixel = 0
	seg.BackgroundColor3 = Color3.new(1, 1, 1)
	seg.Parent = zones
	if first or last then
		corner(seg, R)
	end
	local g = Instance.new("UIGradient")
	g.Rotation = -90 -- light at the top of each zone
	local c = LAYER_COLORS[layer.Name] or LAYER_COLORS.Earth
	g.Color = ColorSequence.new(c[2], c[1])
	g.Parent = seg
	if layer.Name == "Space" then -- little stars
		for _ = 1, 14 do
			local st = Instance.new("Frame")
			local sz = rng:NextInteger(2, 4)
			st.Size = UDim2.fromOffset(sz, sz)
			st.Position = UDim2.fromScale(rng:NextNumber(0.1, 0.85), rng:NextNumber(0.05, 0.95))
			st.BackgroundColor3 = Color3.new(1, 1, 1)
			st.BorderSizePixel = 0
			st.Parent = seg
			corner(st, 2)
		end
	end
	-- floor line across the bar + round icon badge on its RIGHT
	if i > 1 then
		local line = Instance.new("Frame")
		line.AnchorPoint = Vector2.new(0, 0.5)
		line.Position = UDim2.fromScale(0, 1 - frac(y0))
		line.Size = UDim2.new(1, 0, 0, 3)
		line.BackgroundColor3 = Color3.new(1, 1, 1)
		line.BackgroundTransparency = 0.2
		line.BorderSizePixel = 0
		line.ZIndex = 3 -- over both zones it separates
		line.Parent = zones
	end
	local badge = Instance.new("Frame")
	badge.Name = layer.Name .. "Badge"
	badge.AnchorPoint = Vector2.new(0, 0.5)
	badge.Position = UDim2.new(1, 6, 1 - frac(y0), i == 1 and -14 or 0)
	badge.Size = UDim2.fromOffset(38, 38)
	badge.BackgroundColor3 = (LAYER_COLORS[layer.Name] or LAYER_COLORS.Earth)[1]
	badge.ZIndex = 4
	badge.Parent = bar
	corner(badge, 19)
	outline(badge, INK, 3)
	local ic = text(badge, ICONS[layer.Name] or "•", UDim2.new(1, -4, 1, -4), UDim2.fromOffset(2, 2), 26)
	ic.ZIndex = 5
end
-- glossy highlight down the left side of the capsule
do
	local gloss = Instance.new("Frame")
	gloss.Position = UDim2.new(0, 5, 0, 10)
	gloss.Size = UDim2.new(0, 6, 1, -20)
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.6
	gloss.ZIndex = 2
	gloss.Parent = bar
	corner(gloss, 3)
	-- at the very top
	local star = text(bar, "⭐", UDim2.fromOffset(26, 26), UDim2.new(0.5, -13, 0, -22), 22)
	star.ZIndex = 5
end

-- your tree's top (a little flag on the LEFT of the bar; the floor badges are on the right)
local treeMark = Instance.new("Frame")
treeMark.AnchorPoint = Vector2.new(1, 0.5)
treeMark.Size = UDim2.fromOffset(34, 30)
treeMark.BackgroundColor3 = Color3.fromRGB(80, 190, 80)
treeMark.ZIndex = 6
treeMark.Parent = bar
corner(treeMark, 8)
outline(treeMark, INK, 2)
do
	local t = text(treeMark, "🌳", UDim2.fromScale(1, 1), UDim2.new(), 18)
	t.ZIndex = 7
end

-- YOU: your avatar's face in a big circle with a pointer, riding the bar
local you = Instance.new("ImageLabel")
you.Name = "You"
you.AnchorPoint = Vector2.new(0.5, 0.5)
you.Position = UDim2.new(0.5, 0, 1, 0)
you.Size = UDim2.fromOffset(50, 50)
you.BackgroundColor3 = Color3.fromRGB(255, 215, 60)
you.ZIndex = 8
you.Parent = bar
corner(you, 25)
outline(you, Color3.new(1, 1, 1), 3)
do
	local ring = Instance.new("UIStroke") -- second, dark ring around the white one
	ring.Color = INK
	ring.Thickness = 1
	ring.Parent = you
	local arrow =
		text(you, "▶", UDim2.fromOffset(18, 18), UDim2.new(0, -18, 0.5, -9), 16, Color3.fromRGB(255, 215, 60))
	arrow.ZIndex = 9
end
task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
	end)
	if ok then
		you.Image = img
	end
end)

-- Placement: the meter hugs the RIGHT EDGE of the screen (8 px); the fruit panel (the HUD) sits
-- to its left, using the "PanelRight" attribute set here.
--   • top: below the boost ads in the top-right corner; bottom: above the touch Jump button
--   • big screens: as tall as it fits (420 x scale), centered in that space
local GuiService = game:GetService("GuiService")
local RIGHT = 8 -- px from the screen's right edge
local function absBottom(g: GuiObject?): number?
	return g and g.Visible and (g.AbsolutePosition.Y + g.AbsoluteSize.Y) or nil
end
local function layout()
	local vs = camera.ViewportSize
	local s = math.clamp(vs.Y / 800, 0.6, 1.1)
	meterScale.Scale = s
	local guiTop = gui.AbsolutePosition.Y
	local guiH = gui.AbsoluteSize.Y > 50 and gui.AbsoluteSize.Y or (vs.Y - GuiService:GetGuiInset().Y)
	-- room: under the boost ads (top-right) ... above the Jump button (touch, bottom-right)
	local pg = player:FindFirstChild("PlayerGui")
	local menu = pg and pg:FindFirstChild("SkyTreeMenu")
	local adsBottom = absBottom(menu and menu:FindFirstChild("BoostAds") :: GuiObject?)
	local roomTop = (adsBottom and (adsBottom - guiTop) or 0) + 8 + 52 * s -- + the height number
	local touch = pg and pg:FindFirstChild("TouchGui")
	local jump = touch and touch.Enabled and touch:FindFirstChild("JumpButton", true) :: GuiObject?
	local roomBottom = guiH - 12
	if jump and jump.Visible and jump.AbsolutePosition.Y > guiTop then
		roomBottom = math.min(roomBottom, jump.AbsolutePosition.Y - guiTop - 10)
	end
	local want = 420 * s
	local h = math.max(120, math.min(want, roomBottom - roomTop))
	local top = roomTop + math.max(0, (roomBottom - roomTop - h) / 2)
	meter.AnchorPoint = Vector2.new(1, 0)
	meter.Position = UDim2.new(1, -RIGHT, 0, top)
	meter.Size = UDim2.fromOffset(W, h / s)
	-- the fruit panel goes just left of the meter
	meter:SetAttribute("PanelRight", math.floor(RIGHT + W * s + 10))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
task.spawn(function() -- the ads + the Jump button come and go: re-fit now and then (cheap)
	while true do
		layout()
		task.wait(1)
	end
end)

-- Live update
local function myPlot(): Instance?
	local index = player:GetAttribute("PlotIndex")
	local plots = workspace:FindFirstChild("SkyTreePlots")
	return index and plots and plots:FindFirstChild("Plot" .. index) or nil
end

local shown = 0 -- smoothed marker position (studs)
local lastText = 0
RunService.RenderStepped:Connect(function(dt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	meter.Visible = root ~= nil
	if not root then
		return
	end
	-- feet height above the ground (the root is ~3 studs above the feet)
	local y = math.max(0, root.Position.Y - 3 - Config.GroundY)
	shown += (y - shown) * math.min(1, dt * 10)
	you.Position = UDim2.new(0.5, 0, 1 - frac(shown), 0)

	local plot = myPlot()
	local h, bottom = plot and plot:GetAttribute("TreeHeight"), plot and plot:GetAttribute("TrunkBottomY")
	treeMark.Visible = h ~= nil and bottom ~= nil
	if treeMark.Visible then
		treeMark.Position = UDim2.new(0, -6, 1 - frac(bottom + h - Config.GroundY), 0)
	end

	-- text 5x a second is plenty
	lastText += dt
	if lastText >= 0.2 then
		lastText = 0
		heightText.Text = Config.FormatHeight(y, player:GetAttribute("Imperial") == true)
	end
end)

return nil
