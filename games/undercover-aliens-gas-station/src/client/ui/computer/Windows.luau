--!strict
-- A window with a title bar and an info panel, used by every app.

local UI = require(script.Parent.Parent.UI)

-- window chrome
type Win = { frame: Frame, body: Frame, pill: TextLabel, info: Frame }

-- info panel helper (right side of a window)
type Info = { title: TextLabel, desc: TextLabel, price: TextLabel, action: TextButton }

local Desktop = require(script.Parent.Desktop)

local Windows = {}

local windows: { [string]: Win } = {}
function Windows.openWindow(name: string)
	for n, w in windows do
		w.frame.Visible = n == name
	end
end

function Windows.makeWindow(
	name: string,
	title: string,
	glyph: string,
	color: Color3,
	dark: Color3,
	pillIsAP: boolean
): Win
	local f = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 40, 0, 26),
			Size = UDim2.fromOffset(1260, 740),
			BackgroundColor3 = dark,
			BorderSizePixel = 0,
			Visible = false,
			ZIndex = 10,
		},
		Desktop.screen
	)
	local head = UI.make(
		"Frame",
		{ Size = UDim2.new(1, 0, 0, 64), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = 11 },
		f
	)
	Desktop.text(
		{
			Size = UDim2.fromScale(1, 1),
			Text = glyph .. "  " .. title,
			TextSize = 36,
			FontFace = Desktop.HEAVY,
			ZIndex = 12,
		},
		head
	)
	-- Windows-style "minimize": back to the desktop. It was a second red X right next to the screen's own
	-- red X (the real exit, top right), and players couldn't tell them apart.
	local close = Desktop.button(
		{
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -12, 0.5, 0),
			Size = UDim2.fromOffset(56, 48),
			BackgroundColor3 = Color3.fromRGB(64, 70, 84),
			Text = "—",
			TextSize = 30,
			FontFace = Desktop.HEAVY,
			ZIndex = 12,
		},
		head
	)
	UI.make(
		"UIStroke",
		{ Thickness = 2, Color = Desktop.WHITE, Transparency = 0.4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		close
	)
	close.Activated:Connect(function()
		f.Visible = false
	end)
	-- currency pill (icon box + amount) under the title bar
	local pillRow = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, -150, 0, 72),
			Size = UDim2.fromOffset(250, 46),
			BackgroundColor3 = Color3.fromRGB(240, 240, 236),
			BorderSizePixel = 0,
			ZIndex = 11,
		},
		f
	)
	UI.make(
		"Frame",
		{ Size = UDim2.fromOffset(46, 46), BackgroundColor3 = dark, BorderSizePixel = 0, ZIndex = 12 },
		pillRow
	)
	Desktop.text(
		{ Size = UDim2.fromOffset(46, 46), Text = if pillIsAP then "👽" else "💵", TextSize = 26, ZIndex = 13 },
		pillRow
	)
	local pill = Desktop.text(
		{
			Position = UDim2.fromOffset(52, 0),
			Size = UDim2.new(1, -58, 1, 0),
			Text = "",
			TextSize = 30,
			FontFace = Desktop.HEAVY,
			TextColor3 = Desktop.INK,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 12,
		},
		pillRow
	)
	local body = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(16, 128),
			Size = UDim2.new(1, -350, 1, -144),
			BackgroundTransparency = 1,
			ZIndex = 11,
		},
		f
	)
	local info = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, 0, 0, 64),
			Size = UDim2.new(0, 320, 1, -64),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = 11,
		},
		f
	)
	local w: Win = { frame = f, body = body, pill = pill, info = info }
	windows[name] = w
	return w
end

function Windows.appIcon(order: number, glyph: string, label: string, color: Color3, onOpen: () -> ()): Frame
	local b = Desktop.button(
		{ Size = UDim2.fromOffset(100, 112), BackgroundTransparency = 1, Text = "", LayoutOrder = order },
		Desktop.icons
	)
	local tile = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(78, 78),
			BackgroundColor3 = Color3.fromRGB(248, 248, 246),
			BorderSizePixel = 0,
		},
		b
	)
	UI.corner(tile, 0.16)
	UI.make("UIStroke", { Thickness = 4, Color = color }, tile)
	Desktop.text({ Size = UDim2.fromScale(1, 1), Text = glyph, TextSize = 46 }, tile)
	local plate = UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(2, 82),
			Size = UDim2.new(1, -4, 0, 28),
			BackgroundColor3 = Color3.fromRGB(15, 15, 20),
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
		},
		b
	)
	UI.corner(plate, 0.3)
	Desktop.text(
		{
			Size = UDim2.fromScale(1, 1),
			Text = label,
			TextSize = 20,
			TextStrokeTransparency = 0,
			TextStrokeColor3 = Color3.new(0, 0, 0),
		},
		plate
	)
	b.Activated:Connect(onOpen)
	return tile
end
function Windows.infoPanel(w: Win, actionText: string, actionColor: Color3): Info
	local p = w.info
	local t = Desktop.text(
		{
			Position = UDim2.fromOffset(12, 10),
			Size = UDim2.new(1, -24, 0, 44),
			Text = "",
			TextSize = 28,
			FontFace = Desktop.HEAVY,
			ZIndex = 12,
			TextWrapped = true,
		},
		p
	)
	UI.make(
		"Frame",
		{
			Position = UDim2.fromOffset(0, 60),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = Desktop.WHITE,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 12,
		},
		p
	)
	local d = Desktop.text(
		{
			Position = UDim2.fromOffset(16, 74),
			Size = UDim2.new(1, -32, 0, 300),
			Text = "",
			TextSize = 24,
			TextWrapped = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 12,
			RichText = true,
		},
		p
	)
	UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -150),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = Desktop.WHITE,
			BackgroundTransparency = 0.5,
			BorderSizePixel = 0,
			ZIndex = 12,
		},
		p
	)
	Desktop.text(
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -110),
			Size = UDim2.new(1, 0, 0, 34),
			Text = "Price",
			TextSize = 26,
			ZIndex = 12,
		},
		p
	)
	local pr = Desktop.text(
		{
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.new(0, 0, 1, -70),
			Size = UDim2.new(1, 0, 0, 40),
			Text = "",
			TextSize = 34,
			FontFace = Desktop.HEAVY,
			ZIndex = 12,
		},
		p
	)
	local a = Desktop.button(
		{
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -12),
			Size = UDim2.new(1, -40, 0, 50),
			BackgroundColor3 = actionColor,
			Text = actionText,
			TextSize = 26,
			ZIndex = 12,
		},
		p
	)
	UI.make(
		"UIStroke",
		{ Thickness = 2, Color = Desktop.WHITE, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		a
	)
	return { title = t, desc = d, price = pr, action = a }
end

return Windows
