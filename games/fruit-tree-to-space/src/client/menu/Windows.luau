--!strict
-- How every menu window looks and opens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local camera = workspace.CurrentCamera

local MenuParts = require(script.Parent.MenuParts)

local Windows = {}

-- WINDOW frame (Shop, Soon, Offer share it)
function Windows.window(name: string, w: number, h: number, title: string, headerColor: Color3): (Frame, Frame, UIScale)
	local win = Instance.new("Frame")
	win.Name = name
	win.AnchorPoint = Vector2.new(0.5, 0.5)
	win.Position = UDim2.fromScale(0.5, 0.53)
	win.Size = UDim2.fromOffset(w, h)
	win.Visible = false
	win.Parent = MenuParts.popups
	MenuParts.corner(win, 18)
	MenuParts.border(win, MenuParts.INK, 5)
	-- the shared look: blue glossy frame + dark-blue LEGO-stud panel behind the content
	UIKit.skin(win, { top = 72 })
	local sc = Instance.new("UIScale")
	sc.Parent = win
	local header = Instance.new("Frame")
	header.Name = "Header" -- named so the Offer popup can find its title (UIKit.skin adds Frames first)
	header.Size = UDim2.new(1, 0, 0, 64)
	header.BackgroundColor3 = headerColor
	header.Parent = win
	MenuParts.corner(header, 18)
	MenuParts.shine(header)
	MenuParts.border(header, MenuParts.INK, 4)
	MenuParts.label(header, title, UDim2.new(1, -120, 0, 48), UDim2.fromOffset(60, 8), 40, nil, 3.5).Name = "Title"
	local close =
		MenuParts.chunkyButton(win, Color3.fromRGB(225, 60, 60), UDim2.fromOffset(48, 48), UDim2.new(1, -60, 0, 8))
	MenuParts.label(close, "X", UDim2.fromScale(1, 1), UDim2.new(), 30, nil, 2.5)
	close.Activated:Connect(function()
		win.Visible = false
	end)
	local body = Instance.new("Frame")
	body.BackgroundTransparency = 1
	body.Position = UDim2.fromOffset(16, 76)
	body.Size = UDim2.new(1, -32, 1, -88)
	body.Parent = win
	return win, body, sc
end

function Windows.popIn(win: Frame, sc: UIScale)
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fitS = math.clamp(
		math.min(
			(vs.X - 20) / win.Size.X.Offset,
			(vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / win.Size.Y.Offset
		),
		0.4,
		1
	)
	win.Visible = true
	sc.Scale = fitS * 0.6
	TweenService:Create(sc, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fitS })
		:Play()
end

return Windows
