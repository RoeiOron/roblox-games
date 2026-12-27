--!strict
--[[
	the DECORATIONS window.

	Opens from the Styles stall ("Decor" button in the Base Styles window) or
	OpenWindow:Fire("Decor").
	  Left:  the shop. ALL decorations are listed (so you see what could come); the ones in
	         this restock can be bought. Restock every 10 min for everyone (Config.DecorStock).
	  Right: a mini map of YOUR plot with the decoration spots. Tap an item from your
	         inventory, then a spot to place it. Tap a filled spot (nothing selected) to take
	         it back. While the window is open the spots also glow on your real plot.

	Also animates every decoration in the world (no network cost): windmill rotors
	(tag DecorSpin) and balloons (tag DecorBob).

	The client only ASKS (remote "Decor": Buy / Place / Remove). The server checks everything.
]]

local CollectionService = game:GetService("CollectionService")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local decorRemote = remotes:WaitForChild("Decor")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local fmt = Config.Abbrev
local INK = Color3.fromRGB(15, 15, 22)

local openWindow = ClientEvents.get("OpenWindow")

local function attr(n: string): any
	return player:GetAttribute(n)
end

-- UI helpers (same look as the Egg stall)
local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end
local function stroke(p: Instance, color: Color3, t: number): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end
local function label(parent: Instance, text: string, size: UDim2, pos: UDim2, max: number, color: Color3?): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.ZIndex = 3
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = max
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2
	s.Parent = l
	return l
end
local function button(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2): (TextButton, TextLabel)
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = true
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.ZIndex = 3
	b.Parent = parent
	corner(b, 10)
	stroke(b, INK, 3)
	local l = label(b, text, UDim2.new(1, -8, 1, -6), UDim2.fromOffset(4, 3), 24)
	l.ZIndex = 4
	return b, l
end
local function clock(s: number): string
	s = math.max(0, math.ceil(s))
	return string.format("%d:%02d", math.floor(s / 60), s % 60)
end
local GREY = Color3.fromRGB(80, 80, 92)

-- Window
local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeDecor"
gui.ResetOnSpawn = false
gui.DisplayOrder = 12
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local W, H = 860, 540
local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.53)
win.Size = UDim2.fromOffset(W, H)
win.BackgroundColor3 = Color3.fromRGB(52, 40, 62)
win.Parent = gui
corner(win, 18)
stroke(win, INK, 5)
UIKit.skin(win, { top = 72 }) -- blue glossy frame + LEGO-stud panel
local winScale = Instance.new("UIScale")
winScale.Parent = win

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 64)
header.BackgroundColor3 = Color3.fromRGB(240, 140, 80)
header.Parent = win
corner(header, 18)
UIKit.skinHeader(header)
label(header, "🌻 Decorations", UDim2.new(0, 300, 0, 46), UDim2.fromOffset(16, 9), 38)
local stylesBtn = button(
	header,
	"🎨 Plot Styles",
	Color3.fromRGB(150, 90, 200),
	UDim2.fromOffset(180, 44),
	UDim2.fromOffset(330, 10)
)
local close = button(win, "X", Color3.fromRGB(225, 60, 60), UDim2.fromOffset(46, 46), UDim2.new(1, -58, 0, 9))
close.Name = "Close"
win.Name = "Window"

-- SHOP (left)
local shop = Instance.new("Frame")
shop.Name = "Shop"
shop.BackgroundTransparency = 1
shop.Position = UDim2.fromOffset(16, 76)
shop.Size = UDim2.fromOffset(470, H - 88)
shop.Parent = win
local restockText = label(shop, "", UDim2.new(1, 0, 0, 28), UDim2.new(), 24, Color3.fromRGB(255, 230, 140))
restockText.TextXAlignment = Enum.TextXAlignment.Left

local list = Instance.new("ScrollingFrame")
list.Name = "ShopList"
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.Position = UDim2.fromOffset(0, 34)
list.Size = UDim2.new(1, 0, 1, -34)
list.ScrollBarThickness = 8
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.CanvasSize = UDim2.new()
list.Parent = shop
local ll = Instance.new("UIListLayout")
ll.Padding = UDim.new(0, 6)
ll.SortOrder = Enum.SortOrder.LayoutOrder
ll.Parent = list

local rows = {}
for i, key in Config.DecorOrder do
	local d = Config.Decorations[key]
	local rc = Config.Rarities[d.Rarity].Color
	local row = Instance.new("Frame")
	row.Name = key -- names make the UI testable (Studio input tools click by path)
	row.LayoutOrder = i
	row.Size = UDim2.new(1, -12, 0, 62)
	row.BackgroundColor3 = Color3.fromRGB(60, 120, 215)
	row.Parent = list
	corner(row, 12)
	stroke(row, rc, 3)
	UIKit.gradient(row, Color3.new(1, 1, 1), Color3.fromRGB(185, 195, 215))
	label(row, d.Icon, UDim2.fromOffset(50, 50), UDim2.fromOffset(6, 6), 40)
	local name = label(row, d.Name, UDim2.fromOffset(200, 26), UDim2.fromOffset(60, 5), 24)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local info = label(row, "", UDim2.fromOffset(200, 20), UDim2.fromOffset(60, 34), 17, rc)
	info.TextXAlignment = Enum.TextXAlignment.Left
	local price = label(row, "", UDim2.fromOffset(90, 26), UDim2.fromOffset(258, 18), 22, Color3.fromRGB(255, 225, 90))
	local buy, buyText =
		button(row, "BUY", Color3.fromRGB(60, 200, 80), UDim2.fromOffset(98, 44), UDim2.new(1, -106, 0, 9))
	buy.Name = "Buy"
	buy.Activated:Connect(function()
		if rows[key].canBuy then
			decorRemote:FireServer("Buy", key) -- the server checks stock, tier and coins
		end
	end)
	rows[key] = { row = row, info = info, price = price, buy = buy, buyText = buyText, canBuy = false, order = i }
end

local function cycle(): number
	return math.floor(workspace:GetServerTimeNow() / Config.DecorRestockSeconds)
end
local function counts(s: string?): { [string]: number }
	local t = {}
	for key, n in string.gmatch(s or "", "([%w_]+):(%d+)") do
		t[key] = tonumber(n)
	end
	return t
end
local function placedMap(): { [number]: string }
	local t = {}
	for i, key in string.gmatch(attr("DecorPlaced") or "", "(%d+):([%w_]+)") do
		t[tonumber(i)] = key
	end
	return t
end

local function refreshShop()
	local now = workspace:GetServerTimeNow()
	restockText.Text = "🔄 New decorations in "
		.. clock(Config.DecorRestockSeconds - (now % Config.DecorRestockSeconds))
	local stock = Config.DecorStock(cycle())
	local bought = attr("DecorCycle") == cycle() and counts(attr("DecorBought")) or {}
	local tier, level, coins = attr("TreeTier") or 0, attr("TreeLevel") or 1, attr("Coins") or 0
	for key, r in rows do
		local d = Config.Decorations[key]
		local price = Config.DecorPrice(key, tier, level)
		local remaining = (stock[key] or 0) - (bought[key] or 0)
		r.price.Text = "$" .. fmt(price)
		r.canBuy = false
		r.row.BackgroundTransparency = 0
		-- what's buyable now floats to the top
		r.row.LayoutOrder = (stock[key] or 0) > 0 and r.order or 100 + r.order
		if tier < (d.MinTier or 1) then
			r.info.Text = d.Rarity .. " · 🔒 " .. Config.Trees[d.MinTier].Name
			r.buyText.Text = "LOCKED"
			r.buy.BackgroundColor3 = GREY
		elseif (stock[key] or 0) == 0 then
			r.info.Text = d.Rarity .. " · not in this restock"
			r.buyText.Text = "OUT"
			r.buy.BackgroundColor3 = GREY
			r.row.BackgroundTransparency = 0.35
		elseif remaining <= 0 then
			r.info.Text = d.Rarity .. " · SOLD OUT"
			r.buyText.Text = "SOLD"
			r.buy.BackgroundColor3 = GREY
		else
			r.info.Text = d.Rarity .. " · " .. remaining .. " in stock"
			r.buyText.Text = "BUY"
			r.buy.BackgroundColor3 = coins >= price and Color3.fromRGB(60, 200, 80) or Color3.fromRGB(70, 120, 75)
			r.canBuy = true
		end
	end
end

-- MY PLOT (right): mini map + inventory
local plotPanel = Instance.new("Frame")
plotPanel.Name = "PlotPanel"
plotPanel.Position = UDim2.fromOffset(500, 76)
plotPanel.Size = UDim2.fromOffset(344, H - 88)
plotPanel.BackgroundColor3 = Color3.fromRGB(18, 52, 120)
plotPanel.Parent = win
corner(plotPanel, 14)
local hint = label(plotPanel, "", UDim2.new(1, -16, 0, 24), UDim2.fromOffset(8, 6), 19, Color3.fromRGB(255, 240, 200))

local MAP = 264
local map = Instance.new("Frame")
map.Name = "Map"
map.Position = UDim2.new(0.5, -MAP / 2, 0, 36)
map.Size = UDim2.fromOffset(MAP, MAP)
map.BackgroundColor3 = Color3.fromRGB(110, 180, 75)
map.Parent = plotPanel
corner(map, 10)
stroke(map, Color3.fromRGB(150, 150, 160), 4)

-- plot-local (x, z) -> map position. Seen from the entrance: entrance at the bottom,
-- the stall row (+x) on the LEFT — the same as you see it walking in.
local function toMap(x: number, z: number): UDim2
	return UDim2.fromScale(0.5 - x / Config.PlotSize, 0.5 - z / Config.PlotSize)
end
local function mapMark(text: string, x: number, z: number, w: number, h: number, color: Color3?)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = toMap(x, z)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color or Color3.fromRGB(150, 110, 70)
	f.BackgroundTransparency = color and 0 or 0.2
	f.Parent = map
	corner(f, 6)
	label(f, text, UDim2.fromScale(1, 1), UDim2.new(), 18)
	return f
end
local tree = mapMark("🌳", 0, 0, 54, 54, Color3.fromRGB(80, 140, 60))
tree:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 27)
mapMark("💰", 49, -6, 22, 26)
mapMark("🎨", 47, -23, 22, 26)
mapMark("👢", 49, -40, 22, 26)
mapMark("🥚", 51, 11, 22, 26)
mapMark("▲", 0, 50, 34, 22, Color3.fromRGB(120, 200, 255))
local entrance = label(
	map,
	"⬇ entrance ⬇",
	UDim2.fromOffset(140, 16),
	UDim2.new(0.5, -70, 1, -18),
	14,
	Color3.fromRGB(255, 255, 230)
)
entrance.ZIndex = 5

local selected: string? = nil
local spotButtons = {}
for i, s in Config.DecorSpots do
	local b, t = button(map, tostring(i), Color3.fromRGB(255, 255, 255), UDim2.fromOffset(40, 40), toMap(s.X, s.Y))
	b.Name = "Spot" .. i
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundTransparency = 0.45
	b.ZIndex = 6
	t.ZIndex = 7
	spotButtons[i] = { b = b, t = t }
	b.Activated:Connect(function()
		if selected then
			decorRemote:FireServer("Place", i, selected)
			selected = nil
		elseif placedMap()[i] then
			decorRemote:FireServer("Remove", i) -- back to your inventory
		end
	end)
end

label(plotPanel, "Your decorations", UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 36 + MAP + 8), 19)
local inv = Instance.new("ScrollingFrame")
inv.Name = "Inventory"
inv.BackgroundTransparency = 1
inv.BorderSizePixel = 0
inv.Position = UDim2.fromOffset(8, 36 + MAP + 34)
inv.Size = UDim2.new(1, -16, 0, 84)
inv.ScrollBarThickness = 6
inv.ScrollingDirection = Enum.ScrollingDirection.X
inv.AutomaticCanvasSize = Enum.AutomaticSize.X
inv.CanvasSize = UDim2.new()
inv.Parent = plotPanel
local il = Instance.new("UIListLayout")
il.FillDirection = Enum.FillDirection.Horizontal
il.Padding = UDim.new(0, 6)
il.SortOrder = Enum.SortOrder.LayoutOrder
il.Parent = inv
local invEmpty = label(
	plotPanel,
	"Buy something from the shop!",
	UDim2.new(1, -16, 0, 26),
	UDim2.fromOffset(8, 36 + MAP + 60),
	20,
	Color3.fromRGB(200, 190, 215)
)

local chips = {}
for i, key in Config.DecorOrder do
	local d = Config.Decorations[key]
	local b = Instance.new("TextButton")
	b.Name = key
	b.Text = ""
	b.LayoutOrder = i
	b.Size = UDim2.fromOffset(70, 74)
	b.BackgroundColor3 = Color3.fromRGB(70, 56, 84)
	b.Visible = false
	b.ZIndex = 3
	b.Parent = inv
	corner(b, 10)
	local st = stroke(b, Config.Rarities[d.Rarity].Color, 2)
	label(b, d.Icon, UDim2.new(1, 0, 0, 40), UDim2.fromOffset(0, 4), 34).ZIndex = 4
	local n = label(b, "", UDim2.new(1, -6, 0, 22), UDim2.fromOffset(3, 46), 16, Color3.fromRGB(255, 240, 200))
	n.ZIndex = 4
	chips[key] = { b = b, n = n, st = st }
end

local function refreshPlot()
	local owned = counts(attr("Decor"))
	local placed = placedMap()
	local used = {}
	for _, key in placed do
		used[key] = (used[key] or 0) + 1
	end
	local any = false
	for key, c in chips do
		local n = owned[key] or 0
		local free = n - (used[key] or 0)
		c.b.Visible = n > 0
		any = any or n > 0
		c.n.Text = free > 0 and (free .. " free") or "all placed"
		c.st.Thickness = selected == key and 5 or 2
		c.b.BackgroundColor3 = selected == key and Color3.fromRGB(110, 90, 140) or Color3.fromRGB(70, 56, 84)
	end
	invEmpty.Visible = not any
	for i, sb in spotButtons do
		local key = placed[i]
		sb.t.Text = key and Config.Decorations[key].Icon or tostring(i)
		sb.b.BackgroundTransparency = key and 0.1 or 0.45
		sb.b.BackgroundColor3 = selected and Color3.fromRGB(120, 255, 140) or Color3.fromRGB(255, 255, 255)
	end
	if selected then
		hint.Text = "Now tap a spot for your " .. Config.Decorations[selected].Name
	elseif any then
		hint.Text = "Tap an item, then a spot · tap a prop to take it back"
	else
		hint.Text = "Decorate your plot — visitors see it!"
	end
end

for key, c in chips do
	c.b.Activated:Connect(function()
		selected = selected ~= key and key or nil
		refreshPlot()
	end)
end

-- Glowing spot markers on the real plot (client only, while the window is open)
local markers: Folder? = nil
local function clearMarkers()
	if markers then
		markers:Destroy()
	end
	markers = nil
end
local function showMarkers()
	clearMarkers()
	local index = attr("PlotIndex")
	local plots = workspace:FindFirstChild("SkyTreePlots")
	local plot = index and plots and plots:FindFirstChild("Plot" .. index)
	local center = plot and plot:GetAttribute("Center")
	if not center then
		return
	end
	markers = Instance.new("Folder")
	markers.Name = "DecorSpotMarkers"
	local placed = placedMap()
	for i in Config.DecorSpots do
		local cf = Config.DecorSpotCFrame(center, i)
		local ring = Instance.new("Part")
		ring.Shape = Enum.PartType.Cylinder
		ring.Size = Vector3.new(0.2, 7, 7)
		ring.CFrame = CFrame.new(cf.Position + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.pi / 2)
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CastShadow = false
		ring.Material = Enum.Material.Neon
		ring.Color = placed[i] and Color3.fromRGB(255, 200, 90) or Color3.fromRGB(120, 255, 140)
		ring.Transparency = 0.45
		ring.Parent = markers
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(40, 40)
		bb.StudsOffset = Vector3.new(0, placed[i] and 12 or 3, 0)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 200
		bb.Parent = ring
		label(bb, tostring(i), UDim2.fromScale(1, 1), UDim2.new(), 30)
	end
	markers.Parent = workspace
end

-- Open / close
local nearStall = false -- opened at the stall -> close when you walk away
local function stallDistance(): number
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local index = attr("PlotIndex")
	local plotStatic = index and workspace.World.Plots:FindFirstChild("Plot" .. index)
	local stall = plotStatic and plotStatic:FindFirstChild("StyleStall")
	if not (root and stall) then
		return 0
	end
	return (root.Position - stall:GetPivot().Position).Magnitude
end
local function hide()
	gui.Enabled = false
	selected = nil
	clearMarkers()
end
local function open()
	gui.Enabled = true -- before the Fire below, so our own handler doesn't re-open
	openWindow:Fire("Decor") -- closes the other windows
	selected = nil
	refreshShop()
	refreshPlot()
	showMarkers()
	nearStall = stallDistance() < 40
	gui.Enabled = true
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fit =
		math.clamp(math.min((vs.X - 20) / W, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / H), 0.4, 1)
	winScale.Scale = fit * 0.6
	TweenService:Create(winScale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
end
close.Activated:Connect(hide)
stylesBtn.Activated:Connect(function()
	hide()
	openWindow:Fire("Styles")
end)
openWindow.Event:Connect(function(which)
	if which == "Decor" then
		if not gui.Enabled then
			open()
		end
	elseif gui.Enabled then
		hide()
	end
end)

for _, n in { "Coins", "TreeTier", "TreeLevel", "DecorBought", "DecorCycle" } do
	player:GetAttributeChangedSignal(n):Connect(function()
		if gui.Enabled then
			refreshShop()
		end
	end)
end
for _, n in { "Decor", "DecorPlaced" } do
	player:GetAttributeChangedSignal(n):Connect(function()
		if gui.Enabled then
			refreshPlot()
			showMarkers()
		end
	end)
end

-- restock timer + close when you walk away from the stall
task.spawn(function()
	while true do
		task.wait(0.5)
		if gui.Enabled then
			refreshShop()
			-- 70 studs: far enough to walk over and look at your spots, close enough to notice
			if nearStall and stallDistance() > 70 then
				hide()
			end
		end
	end
end)

-- Decoration animations (every plot): windmill rotors + floating balloons
local spinners: { [Model]: CFrame } = {}
local bobbers: { [Model]: CFrame } = {}
local function track(tag: string, store: { [Model]: CFrame })
	local function add(m: Instance)
		if m:IsA("Model") then
			task.defer(function() -- wait until it's parented and in place
				if m.Parent then
					store[m] = m:GetPivot()
				end
			end)
		end
	end
	for _, m in CollectionService:GetTagged(tag) do
		add(m)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(m)
		store[m] = nil
	end)
end
track("DecorSpin", spinners)
track("DecorBob", bobbers)

RunService.RenderStepped:Connect(function()
	local t = os.clock()
	local camPos = camera.CFrame.Position
	for m, base in spinners do
		if m.Parent and (base.Position - camPos).Magnitude < 300 then
			m:PivotTo(base * CFrame.Angles(0, 0, t * (m:GetAttribute("Speed") or 1)))
		end
	end
	for m, base in bobbers do
		if m.Parent and (base.Position - camPos).Magnitude < 300 then
			m:PivotTo(base * CFrame.new(0, math.sin(t * 1.6 + base.Position.X) * 0.4, 0))
		end
	end
end)

return nil
