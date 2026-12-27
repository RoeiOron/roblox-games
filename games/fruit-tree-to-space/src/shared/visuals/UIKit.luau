--!strict
--[[
	  UIKit.window(parent, opts) -> a window with:
	      • a themed header: striped AWNING (shops) or a colored BANNER (everything else)
	      • a big outlined title, a chunky red X
	      • optional TABS (yellow = selected)
	      • a dark-blue PANEL with a LEGO-stud background for the content
	  UIKit.card(parent, opts) -> glossy card: sunburst behind a big icon, title, small text,
	      chunky price button (green = buy, grey = owned)

	Everything is plain Frames (no image uploads to wait for). The stud background is built the
	first time a window opens, and only once (cheap on phones).

	ZINDEX: our ScreenGuis use Global ZIndex, so layers are fixed numbers (see Z below).
]]

local TweenService = game:GetService("TweenService")

local UIKit = {}

local rgb = Color3.fromRGB
UIKit.INK = rgb(15, 15, 22)
UIKit.GREEN = rgb(60, 210, 70)
UIKit.GREY = rgb(120, 125, 140)
UIKit.YELLOW = rgb(255, 205, 40)
UIKit.TAB = rgb(95, 175, 255)
UIKit.ROBUX = utf8.char(0xE002) -- Roblox's built-in Robux icon glyph (renders in any font)
local INK = UIKit.INK

-- layer numbers (Global ZIndex)
local Z = {
	Win = 2,
	Panel = 3,
	Studs = 4,
	Page = 5,
	Card = 6,
	Rays = 7,
	CardFront = 8,
	CardText = 9,
	Tag = 10,
	Tabs = 6,
	TabText = 7,
	Awning = 12,
	AwningFront = 13,
	Title = 15,
	Close = 15,
	CloseText = 16,
}
UIKit.Z = Z

-- basics
function UIKit.corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
	return c
end

function UIKit.stroke(p: Instance, color: Color3, t: number, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end

function UIKit.gradient(p: Instance, top: Color3, bottom: Color3, rotation: number?)
	local g = Instance.new("UIGradient")
	g.Rotation = rotation or 90
	g.Color = ColorSequence.new(top, bottom)
	g.Parent = p
	return g
end

function UIKit.frame(parent: Instance, color: Color3?, size: UDim2, pos: UDim2?, z: number?): Frame
	local f = Instance.new("Frame")
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or Color3.new(1, 1, 1)
	f.BackgroundTransparency = color and 0 or 1
	f.Size = size
	f.Position = pos or UDim2.new()
	f.ZIndex = z or 1
	f.Parent = parent
	return f
end

-- white, chunky, outlined text (Nunito) that shrinks to fit
function UIKit.label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	maxSize: number,
	z: number,
	color: Color3?,
	outline: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.ZIndex = z
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.Parent = l
	if (outline or 2.5) > 0 then
		local s = Instance.new("UIStroke")
		s.Color = INK
		s.Thickness = outline or 2.5
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = l
	end
	return l
end

-- grows a bit on hover, squishes on press (feels like a real button)
function UIKit.bouncy(b: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Parent = b
	local function to(v: number)
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.05)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.92)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.05)
	end)
end

-- chunky glossy button with a dark outline and a darker "lip" at the bottom (3D look)
function UIKit.button(
	parent: Instance,
	color: Color3,
	size: UDim2,
	pos: UDim2?,
	z: number?,
	text: string?,
	maxText: number?
): (TextButton, TextLabel)
	z = z or Z.CardFront
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Size = size
	b.Position = pos or UDim2.new()
	b.ZIndex = z
	b.Parent = parent
	UIKit.corner(b, 10)
	UIKit.stroke(b, INK, 3)
	local g = Instance.new("UIGradient") -- light top, darker bottom lip
	g.Rotation = 90
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.75, rgb(225, 225, 225)),
		ColorSequenceKeypoint.new(0.76, rgb(165, 165, 165)),
		ColorSequenceKeypoint.new(1, rgb(150, 150, 150)),
	})
	g.Parent = b
	UIKit.bouncy(b)
	local t = UIKit.label(b, text or "", UDim2.new(1, -10, 0.78, -4), UDim2.fromOffset(5, 3), maxText or 28, z + 1)
	return b, t
end

-- LEGO studs: a grid of rounded studs (light face + dark rim), like our HUD bar and menu art
function UIKit.studs(parent: GuiObject, w: number, h: number, pitch: number?, z: number?)
	pitch = pitch or 32
	local holder = UIKit.frame(parent, nil, UDim2.fromScale(1, 1), nil, z or Z.Studs)
	holder.Name = "Studs"
	holder.ClipsDescendants = true
	local grid = Instance.new("UIGridLayout")
	local s = math.floor(pitch * 0.5)
	grid.CellSize = UDim2.fromOffset(s, s)
	grid.CellPadding = UDim2.fromOffset(pitch - s, pitch - s)
	grid.Parent = holder
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, math.floor((pitch - s) / 2))
	pad.PaddingTop = UDim.new(0, math.floor((pitch - s) / 2))
	pad.Parent = holder
	local cols, rows = math.ceil(w / pitch), math.ceil(h / pitch)
	for _ = 1, cols * rows do
		local stud = Instance.new("Frame")
		stud.BackgroundColor3 = Color3.new(1, 1, 1)
		stud.BackgroundTransparency = 0.88
		stud.BorderSizePixel = 0
		stud.ZIndex = holder.ZIndex
		stud.Parent = holder
		UIKit.corner(stud, math.floor(s * 0.32))
		UIKit.stroke(stud, Color3.new(0, 0, 0), 2, 0.72)
	end
	return holder
end

-- sunburst: soft glow + light rays behind an icon
function UIKit.sunburst(parent: Instance, size: number, pos: UDim2, color: Color3, z: number)
	local holder = UIKit.frame(parent, nil, UDim2.fromOffset(size, size), pos, z)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local glow = UIKit.frame(holder, color, UDim2.fromScale(0.8, 0.8), UDim2.fromScale(0.5, 0.5), z)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.BackgroundTransparency = 0.25
	UIKit.corner(glow, size)
	local gg = Instance.new("UIGradient")
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Parent = glow
	local rays = UIKit.frame(holder, nil, UDim2.fromScale(1, 1), nil, z)
	for k = 0, 5 do
		local ray =
			UIKit.frame(rays, color, UDim2.new(1.15, 0, 0, math.floor(size * 0.13)), UDim2.fromScale(0.5, 0.5), z)
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Rotation = k * 30
		local rg = Instance.new("UIGradient")
		rg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.15),
			NumberSequenceKeypoint.new(1, 1),
		})
		rg.Parent = ray
	end
	return holder, rays
end

-- slanted ribbon in a card corner ("BEST!", "NEW!")
function UIKit.tag(parent: Instance, text: string, color: Color3)
	-- sits mostly inside the card so it doesn't cover the next card
	local t = UIKit.frame(parent, color, UDim2.fromOffset(84, 26), UDim2.new(1, -80, 0, -10), Z.Tag)
	t.Rotation = 12
	UIKit.corner(t, 8)
	UIKit.stroke(t, INK, 2.5)
	UIKit.label(t, text, UDim2.new(1, -8, 1, -4), UDim2.fromOffset(4, 2), 18, Z.Tag + 1, nil, 2)
	return t
end

-- CARD
--   opts: color (top), color2 (bottom), rays (sunburst color), icon, title, desc
--   returns { card, icon, title, desc, button, text }
function UIKit.card(parent: Instance, order: number, opts: { [string]: any })
	local c = UIKit.frame(parent, opts.color or rgb(110, 205, 255), UDim2.fromOffset(176, 214), nil, Z.Card)
	c.LayoutOrder = order
	UIKit.corner(c, 14)
	UIKit.stroke(c, INK, 3)
	UIKit.gradient(c, opts.color or rgb(110, 205, 255), opts.color2 or rgb(40, 150, 245))
	-- inner light rim (glossy plastic)
	local rim = UIKit.frame(c, nil, UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), Z.Card)
	UIKit.corner(rim, 11)
	UIKit.stroke(rim, Color3.new(1, 1, 1), 2, 0.55)
	UIKit.sunburst(c, 120, UDim2.new(0.5, 0, 0, 52), opts.rays or Color3.new(1, 1, 1), Z.Rays)
	local icon =
		UIKit.label(c, opts.icon or "", UDim2.fromOffset(84, 70), UDim2.new(0.5, -42, 0, 16), 64, Z.CardFront, nil, 0)
	local title =
		UIKit.label(c, opts.title or "", UDim2.new(1, -12, 0, 30), UDim2.fromOffset(6, 92), 27, Z.CardText, nil, 3)
	local desc = UIKit.label(
		c,
		opts.desc or "",
		UDim2.new(1, -16, 0, 36),
		UDim2.fromOffset(8, 122),
		17,
		Z.CardText,
		rgb(255, 252, 225),
		2
	)
	desc.TextWrapped = true
	local b, t = UIKit.button(c, UIKit.GREEN, UDim2.new(1, -24, 0, 44), UDim2.new(0, 12, 1, -54), Z.CardFront, "", 28)
	return { card = c, icon = icon, title = title, desc = desc, button = b, text = t }
end

-- WINDOW
--   opts: name, title, w, h, theme ("awning" | "banner"), color (frame), headerColor (banner),
--         stripe (awning stripe color), tabs = { {key, text, color?, action?} }
--   returns win table: frame, scale, panel, pages, tabs, select(key), page(key), onTab(fn)
function UIKit.window(parent: Instance, opts: { [string]: any })
	local w, h = opts.w or 820, opts.h or 560
	local theme = opts.theme or "banner"
	local self = { pages = {}, tabs = {}, selected = nil, tabHandlers = {} }

	local win =
		UIKit.frame(parent, opts.color or rgb(40, 130, 235), UDim2.fromOffset(w, h), UDim2.fromScale(0.5, 0.53), Z.Win)
	win.Name = opts.name or "Window"
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Visible = false
	UIKit.corner(win, 18)
	UIKit.stroke(win, INK, 5)
	UIKit.gradient(win, Color3.new(1, 1, 1), rgb(190, 200, 220))
	local sc = Instance.new("UIScale")
	sc.Parent = win
	self.frame, self.scale = win, sc

	local top -- where the tabs / panel start
	if theme == "awning" then
		-- striped shop awning hanging over the top edge, with scalloped bottom
		local aw = UIKit.frame(win, nil, UDim2.new(1, 24, 0, 96), UDim2.fromOffset(-12, -40), Z.Awning)
		aw.Name = "Awning"
		local n = 12
		local sw = (w + 24) / n
		local red = opts.stripe or rgb(235, 60, 65)
		for i = 0, n - 1 do
			local col = (i % 2 == 0) and red or rgb(248, 248, 248)
			local x = math.floor(i * sw)
			local rect = UIKit.frame(aw, col, UDim2.fromOffset(math.ceil(sw) + 1, 70), UDim2.fromOffset(x, 0), Z.Awning)
			local scal = UIKit.frame(
				aw,
				col,
				UDim2.fromOffset(math.ceil(sw) + 1, math.ceil(sw)),
				UDim2.fromOffset(x, 70 - math.ceil(sw) / 2),
				Z.Awning
			)
			UIKit.corner(scal, math.ceil(sw))
			if i % 2 == 0 then -- soft shading on the red stripes
				UIKit.gradient(rect, Color3.new(1, 1, 1), rgb(215, 215, 215))
			end
		end
		-- shadow under the scallops + a dark rail on top
		local shadow =
			UIKit.frame(aw, Color3.new(0, 0, 0), UDim2.new(1, 0, 0, 14), UDim2.fromOffset(0, 74), Z.Awning - 1)
		shadow.BackgroundTransparency = 0.7
		UIKit.corner(shadow, 7)
		local rail = UIKit.frame(aw, rgb(170, 30, 40), UDim2.new(1, 8, 0, 14), UDim2.fromOffset(-4, -4), Z.AwningFront)
		UIKit.corner(rail, 7)
		UIKit.stroke(rail, INK, 3)
		top = 72
	else
		local header = UIKit.frame(win, opts.headerColor or rgb(255, 170, 40), UDim2.new(1, 0, 0, 70), nil, Z.Awning)
		header.Name = "Header"
		UIKit.corner(header, 18)
		UIKit.gradient(header, Color3.new(1, 1, 1), rgb(190, 190, 190))
		UIKit.stroke(header, INK, 4)
		top = 84
	end

	-- big tilted title (shop) or centered title (banner)
	if theme == "awning" then
		self.title =
			UIKit.label(win, opts.title or "", UDim2.fromOffset(300, 78), UDim2.fromOffset(6, -52), 70, Z.Title, nil, 6)
		self.title.Rotation = -4
		self.title.TextXAlignment = Enum.TextXAlignment.Left
	else
		self.title =
			UIKit.label(win, opts.title or "", UDim2.new(1, -150, 0, 54), UDim2.fromOffset(75, 8), 44, Z.Title, nil, 4)
	end

	local close, closeText = UIKit.button(
		win,
		rgb(230, 55, 60),
		UDim2.fromOffset(62, 58),
		UDim2.new(1, -52, 0, theme == "awning" and -22 or 6),
		Z.Close,
		"✖",
		34
	)
	closeText.Size = UDim2.new(1, -8, 1, -10)
	closeText.ZIndex = Z.CloseText
	close.Name = "Close"
	close.Activated:Connect(function()
		win.Visible = false
	end)
	self.close = close

	-- tabs
	local tabs = opts.tabs
	if tabs and #tabs > 0 then
		local bar = UIKit.frame(win, nil, UDim2.new(1, -48, 0, 50), UDim2.fromOffset(24, top), Z.Tabs)
		bar.Name = "TabBar"
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.Padding = UDim.new(0, 10)
		list.VerticalAlignment = Enum.VerticalAlignment.Bottom
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = bar
		local tw = math.min(190, math.floor((w - 48 - 10 * (#tabs - 1)) / #tabs))
		for i, t in tabs do
			local b, l = UIKit.button(bar, t.color or UIKit.TAB, UDim2.fromOffset(tw, 42), nil, Z.Tabs, t.text, 24)
			b.Name = t.key .. "Tab"
			b.LayoutOrder = i
			l.ZIndex = Z.TabText
			self.tabs[t.key] = { button = b, color = t.color or UIKit.TAB, action = t.action }
			b.Activated:Connect(function()
				if t.action then
					t.action()
				else
					self.select(t.key)
				end
			end)
		end
		top += 52
	end

	-- the content panel: dark blue, LEGO studs, rounded
	local pw, ph = w - 40, h - top - 18
	local panel = UIKit.frame(
		win,
		opts.panelColor or rgb(22, 78, 165),
		UDim2.fromOffset(pw, ph),
		UDim2.fromOffset(20, top),
		Z.Panel
	)
	panel.Name = "Panel"
	UIKit.corner(panel, 14)
	UIKit.stroke(panel, INK, 3, 0.2)
	UIKit.gradient(panel, Color3.new(1, 1, 1), rgb(200, 200, 200))
	self.panel = panel
	self.panelSize = Vector2.new(pw, ph)
	local studsBuilt = false
	win:GetPropertyChangedSignal("Visible"):Connect(function()
		if win.Visible and not studsBuilt then
			studsBuilt = true
			local st = UIKit.studs(panel, pw, ph, 32, Z.Studs)
			UIKit.corner(st, 14)
		end
	end)

	-- a page = a scrolling area inside the panel (one per tab, or one "Main")
	function self.page(key: string): ScrollingFrame
		local s = Instance.new("ScrollingFrame")
		s.Name = key .. "Page"
		s.BackgroundTransparency = 1
		s.BorderSizePixel = 0
		s.Position = UDim2.fromOffset(8, 8)
		s.Size = UDim2.new(1, -16, 1, -16)
		s.ScrollBarThickness = 8
		s.ScrollBarImageColor3 = rgb(255, 230, 120)
		s.AutomaticCanvasSize = Enum.AutomaticSize.Y
		s.CanvasSize = UDim2.new()
		s.ZIndex = Z.Page
		s.Visible = false
		s.Parent = panel
		self.pages[key] = s
		return s
	end

	function self.select(key: string)
		if not self.pages[key] then
			return
		end
		self.selected = key
		for k, p in self.pages do
			p.Visible = k == key
		end
		for k, t in self.tabs do
			if not t.action then
				t.button.BackgroundColor3 = k == key and UIKit.YELLOW or t.color
				t.button.Size = UDim2.fromOffset(t.button.Size.X.Offset, k == key and 48 or 42)
			end
		end
		for _, fn in self.tabHandlers do
			fn(key)
		end
	end
	function self.onTab(fn)
		table.insert(self.tabHandlers, fn)
	end

	return self
end

-- SKIN an older window in the same look (Gifts, Items, Boots, Styles, Decor, Codes...):
-- blue glossy frame + ink outline, and a dark-blue LEGO-stud panel behind the content.
-- Call it right after creating the window frame, BEFORE adding the content, so the
-- content draws on top. opts.top = where the panel starts (under the header).
function UIKit.skin(win: Frame, opts: { [string]: any }?)
	local o = opts or {}
	win.BackgroundColor3 = o.color or rgb(40, 130, 235)
	win.BackgroundTransparency = 0
	if not win:FindFirstChildOfClass("UIGradient") then
		UIKit.gradient(win, Color3.new(1, 1, 1), rgb(190, 200, 220))
	end
	local st = win:FindFirstChildOfClass("UIStroke") or UIKit.stroke(win, INK, 5)
	st.Color = INK
	st.Thickness = math.max(st.Thickness, 4)
	if not win:FindFirstChildOfClass("UICorner") then
		UIKit.corner(win, 18)
	end
	local top, inset = o.top or 76, o.inset or 12
	local panel = UIKit.frame(
		win,
		o.panelColor or rgb(22, 78, 165),
		UDim2.new(1, -inset * 2, 1, -(top + inset)),
		UDim2.fromOffset(inset, top),
		win.ZIndex
	)
	panel.Name = "SkinPanel"
	UIKit.corner(panel, 14)
	UIKit.stroke(panel, INK, 3, 0.2)
	UIKit.gradient(panel, Color3.new(1, 1, 1), rgb(200, 200, 200))
	local built = false
	local function build()
		if built then
			return
		end
		built = true
		local w, h = win.Size.X.Offset - inset * 2, win.Size.Y.Offset - top - inset
		if w <= 0 or h <= 0 then
			w, h = 900, 560
		end -- scale-sized window: the holder clips
		local s = UIKit.studs(panel, w, h, 32, win.ZIndex)
		UIKit.corner(s, 14)
	end
	-- studs are built the first time the window is actually shown (cheap on phones)
	local function check()
		local sg = win:FindFirstAncestorWhichIsA("LayerCollector")
		if win.Visible and (not sg or sg.Enabled) then
			build()
		end
	end
	win:GetPropertyChangedSignal("Visible"):Connect(check)
	local sg = win:FindFirstAncestorWhichIsA("LayerCollector")
	if sg then
		sg:GetPropertyChangedSignal("Enabled"):Connect(check)
	end
	task.defer(check)
	return panel
end

-- a header bar in the same look (colored, glossy, ink outline)
function UIKit.skinHeader(header: GuiObject)
	if not header:FindFirstChildOfClass("UIGradient") then
		UIKit.gradient(header, Color3.new(1, 1, 1), rgb(190, 190, 190))
	end
	local st = header:FindFirstChildOfClass("UIStroke") or UIKit.stroke(header, INK, 4)
	st.Color = INK
end

-- a light glossy card / row (replaces the old dark navy cells)
function UIKit.skinCard(card: GuiObject, color: Color3?)
	card.BackgroundColor3 = color or rgb(95, 175, 255)
	card.BackgroundTransparency = 0
	local g = card:FindFirstChildOfClass("UIGradient")
	if g then
		g:Destroy()
	end
	UIKit.gradient(card, Color3.new(1, 1, 1), rgb(185, 195, 215))
	local st = card:FindFirstChildOfClass("UIStroke") or UIKit.stroke(card, INK, 3)
	st.Color = INK
	st.Thickness = math.max(st.Thickness, 3)
	st.Transparency = 0
end

-- a grid of cards inside a page (with an optional section title above it)
function UIKit.grid(page: Instance, order: number, title: string?): Frame
	local list = page:FindFirstChildOfClass("UIListLayout")
	if not list then
		list = Instance.new("UIListLayout")
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 8)
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.Parent = page
	end
	if title then
		local t = UIKit.label(page, title, UDim2.new(1, -8, 0, 40), UDim2.new(), 34, Z.CardText, nil, 3.5)
		t.LayoutOrder = order
	end
	local holder = UIKit.frame(page, nil, UDim2.new(1, -8, 0, 0), nil, Z.Page)
	holder.AutomaticSize = Enum.AutomaticSize.Y
	holder.LayoutOrder = order + 1
	local g = Instance.new("UIGridLayout")
	g.CellSize = UDim2.fromOffset(176, 214)
	g.CellPadding = UDim2.fromOffset(12, 12)
	g.HorizontalAlignment = Enum.HorizontalAlignment.Center
	g.SortOrder = Enum.SortOrder.LayoutOrder
	g.Parent = holder
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 6)
	pad.PaddingBottom = UDim.new(0, 6)
	pad.Parent = holder
	return holder
end

-- pop a window in with a little bounce, scaled to fit the screen
function UIKit.popIn(win, camera: Camera)
	local f = win.frame
	local vs = camera.ViewportSize
	-- +60 px of room for the awning/title sticking out above the window
	local fitS = math.clamp(math.min((vs.X - 20) / f.Size.X.Offset, (vs.Y - 90) / (f.Size.Y.Offset + 60)), 0.35, 1)
	f.Visible = true
	win.scale.Scale = fitS * 0.6
	TweenService
		:Create(win.scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitS })
		:Play()
end

return UIKit
