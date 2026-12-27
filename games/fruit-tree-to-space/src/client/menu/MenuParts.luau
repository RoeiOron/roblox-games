--!strict
-- Colours, buttons and helpers used across the menu.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local MenuParts = {}

function MenuParts.attr(name: string): any
	return player:GetAttribute(name)
end
function MenuParts.hasPass(key: string): boolean
	return MenuParts.attr("Pass_" .. key) == true
end
function MenuParts.now(): number
	return workspace:GetServerTimeNow()
end
function MenuParts.clock(seconds: number): string
	seconds = math.max(0, math.ceil(seconds))
	local h, m, s = math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end
-- Items bag ("CashShake:2,ClimbSoda:1" -> table). Display only: the server owns the real count.
function MenuParts.parseItems(): { [string]: number }
	local bag = {}
	for key, n in string.gmatch(MenuParts.attr("Items") or "", "([%w_]+):(%d+)") do
		if Config.Items[key] then
			bag[key] = tonumber(n) or 0
		end
	end
	return bag
end
function MenuParts.itemTotal(): number
	local t = 0
	for _, n in MenuParts.parseItems() do
		t += n
	end
	return t
end
function MenuParts.boostLeft(kind: string): number
	return math.max(0, (MenuParts.attr("Boost" .. kind .. "Until") or 0) - MenuParts.now())
end

-- UI helpers (same chunky LEGO look as the HUD)
MenuParts.INK = Color3.fromRGB(15, 15, 22)

function MenuParts.corner(parent: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
end
function MenuParts.border(parent: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
end
function MenuParts.shine(parent: Instance) -- lighter on top, darker at the bottom
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = parent
end
function MenuParts.label(
	parent: Instance,
	text: string,
	size: UDim2,
	pos: UDim2,
	maxSize: number,
	color: Color3?,
	outline: number?
): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = size
	l.Position = pos
	l.FontFace = Config.FONT
	l.TextScaled = true
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Text = text
	l.ZIndex = 4
	l.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = maxSize
	c.Parent = l
	local s = Instance.new("UIStroke")
	s.Color = MenuParts.INK
	s.Thickness = outline or 2.5
	s.Parent = l
	return l
end
-- z: these ScreenGuis use GLOBAL ZIndex, so on a button (ZIndex 3) the studs need z 4 to show
function MenuParts.studs(parent: GuiObject, w: number, h: number, z: number?)
	local zi = z or 2
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.ClipsDescendants = true
	f.Size = UDim2.fromScale(1, 1)
	f.ZIndex = zi
	f.Parent = parent
	for x = 0, math.ceil(w / 22) do
		for y = 0, math.ceil(h / 22) do
			local s = Instance.new("Frame")
			s.Size = UDim2.fromOffset(11, 11)
			s.Position = UDim2.fromOffset(6 + x * 22, 6 + y * 22)
			s.BackgroundTransparency = 1
			s.ZIndex = zi
			s.Parent = f
			MenuParts.corner(s, 3)
			local st = Instance.new("UIStroke")
			st.Color = Color3.new(1, 1, 1)
			st.Transparency = 0.75
			st.Thickness = 1.5
			st.Parent = s
		end
	end
end
function MenuParts.bouncy(button: GuiButton)
	local sc = Instance.new("UIScale")
	sc.Parent = button
	local function to(v: number)
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad), { Scale = v }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.06)
	end)
	button.MouseLeave:Connect(function()
		to(1)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.92)
	end)
	button.MouseButton1Up:Connect(function()
		to(1.06)
	end)
end
function MenuParts.chunkyButton(parent: Instance, color: Color3, size: UDim2, pos: UDim2?): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundColor3 = color
	b.Size = size
	if pos then
		b.Position = pos
	end
	b.ZIndex = 3
	b.Parent = parent
	MenuParts.corner(b, 10)
	MenuParts.border(b, MenuParts.INK, 3)
	MenuParts.shine(b)
	MenuParts.bouncy(b)
	return b
end

MenuParts.gui = Instance.new("ScreenGui")
MenuParts.gui.Name = "SkyTreeMenu"
MenuParts.gui.ResetOnSpawn = false
MenuParts.gui.DisplayOrder = 5
MenuParts.gui.Parent = player:WaitForChild("PlayerGui")

MenuParts.popups = Instance.new("ScreenGui") -- windows + popups above everything
MenuParts.popups.Name = "SkyTreePopups"
MenuParts.popups.ResetOnSpawn = false
MenuParts.popups.DisplayOrder = 20
MenuParts.popups.Parent = player.PlayerGui

return MenuParts
