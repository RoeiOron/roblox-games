--!strict
-- Creates the pop-up windows and makes sure only one is open.

local Client = script.Parent.Parent
local Screen = require(Client.ui.Screen)
local Theme = require(Client.ui.Theme)
local Widgets = require(Client.ui.Widgets)

local Windows = {}

local windows: { [string]: Frame } = {}

function Windows.create(key: string, title: string, size: Vector2): Frame
	local f = Widgets.studPanel(
		Screen.gui,
		"Modal_" .. key,
		UDim2.fromOffset(size.X, size.Y),
		UDim2.fromScale(0.5, 0.5),
		Vector2.new(0.5, 0.5)
	)
	f.Visible = false
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 64)
	header.BackgroundColor3 = Theme.BUTTER
	header.BorderSizePixel = 0
	Widgets.corner(header, 14)
	Widgets.stroke(header, Theme.BORDER, 4)
	header.ZIndex = 2
	header.Parent = f
	local t = Widgets.label(
		header,
		"Title",
		title,
		UDim2.new(1, -140, 0, 64),
		UDim2.fromOffset(20, 0),
		40,
		Color3.new(1, 1, 1)
	)
	t.ZIndex = 3
	Widgets.outline(t, 3)
	local close =
		Widgets.button(header, "Close", "X", UDim2.fromOffset(56, 56), UDim2.new(1, -62, 0, 4), Theme.BAD, Theme.CREAM)
	close.TextSize = 34
	close.ZIndex = 3
	Widgets.outline(close, 2)
	Widgets.stroke(close, Theme.DARK_BORDER, 3)
	close.MouseButton1Click:Connect(function()
		f.Visible = false
	end)
	windows[key] = f
	return f
end

function Windows.isOpen(key: string): boolean
	return windows[key].Visible
end

-- Opens a window and closes the others.
function Windows.show(key: string)
	for k, window in pairs(windows) do
		window.Visible = k == key
	end
end

-- What a menu button does: opens the window, or closes it if it is already open.
function Windows.toggle(key: string)
	for k, window in pairs(windows) do
		window.Visible = k == key and not window.Visible
	end
end

function Windows.close(key: string)
	windows[key].Visible = false
end

function Windows.closeAll()
	for _, window in pairs(windows) do
		window.Visible = false
	end
end

return Windows
