--!strict
--[[
	the CODES window.
	Opened from the Shop header (OpenWindow "Codes").
	  • type a code -> Redeem("Code", text)    (the server checks it, once per player)
	  • group reward button -> Redeem("Group") (the server asks Roblox if you joined)
	  • shows the current likes goal (Config.LikesGoal) so players know a new code is coming
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit) -- shared window look
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local redeem = remotes:WaitForChild("Redeem")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local INK = Color3.fromRGB(15, 15, 22)

local openWindow = ClientEvents.get("OpenWindow")

local function corner(p: Instance, r: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = p
end
local function stroke(p: Instance, color: Color3, t: number)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = t
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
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
	s.Thickness = 2.5
	s.Parent = l
	return l
end
local function button(parent: Instance, text: string, color: Color3, size: UDim2, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Text = ""
	b.Size = size
	b.Position = pos
	b.BackgroundColor3 = color
	b.Parent = parent
	corner(b, 12)
	stroke(b, INK, 3)
	label(b, text, UDim2.new(1, -10, 1, -8), UDim2.fromOffset(5, 4), 26)
	return b
end

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeCodes"
gui.ResetOnSpawn = false
gui.DisplayOrder = 21
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local W, H = 480, 360
local win = Instance.new("Frame")
win.AnchorPoint = Vector2.new(0.5, 0.5)
win.Position = UDim2.fromScale(0.5, 0.52)
win.Size = UDim2.fromOffset(W, H)
win.BackgroundColor3 = Color3.fromRGB(32, 44, 70)
win.Parent = gui
corner(win, 18)
stroke(win, INK, 5)
UIKit.skin(win, { top = 70 }) -- blue glossy frame + LEGO-stud panel
local scale = Instance.new("UIScale")
scale.Parent = win

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 62)
header.BackgroundColor3 = Color3.fromRGB(255, 170, 40)
header.Parent = win
corner(header, 18)
UIKit.skinHeader(header)
label(header, "🎟️ Codes", UDim2.new(1, -120, 0, 46), UDim2.fromOffset(60, 8), 38)
local close = button(win, "X", Color3.fromRGB(225, 60, 60), UDim2.fromOffset(46, 46), UDim2.new(1, -58, 0, 8))
close.Activated:Connect(function()
	gui.Enabled = false
end)

local box = Instance.new("TextBox")
box.Size = UDim2.new(1, -40, 0, 54)
box.Position = UDim2.fromOffset(20, 80)
box.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
box.FontFace = Config.FONT
box.TextSize = 28
box.TextColor3 = Color3.fromRGB(30, 30, 50)
box.PlaceholderText = "Type a code..."
box.PlaceholderColor3 = Color3.fromRGB(140, 150, 175)
box.Text = ""
box.ClearTextOnFocus = false
box.Parent = win
corner(box, 12)
stroke(box, Color3.fromRGB(255, 200, 80), 2.5)

local redeemB = button(win, "Redeem", Color3.fromRGB(60, 200, 80), UDim2.new(1, -40, 0, 50), UDim2.fromOffset(20, 146))
redeemB.Activated:Connect(function()
	local text = box.Text
	if #text > 0 and #text <= 30 then
		redeem:FireServer("Code", text) -- the server checks it and tells us the result
		box.Text = ""
	end
end)

local groupB = button(
	win,
	"👥 Joined our group? Get 2 Mega drinks!",
	Color3.fromRGB(90, 120, 255),
	UDim2.new(1, -40, 0, 46),
	UDim2.fromOffset(20, 210)
)
groupB.Activated:Connect(function()
	redeem:FireServer("Group")
end)

label(
	win,
	string.format("👍 Like the game! At %s likes: %s", Config.Abbrev(Config.LikesGoal.Goal), Config.LikesGoal.Reward),
	UDim2.new(1, -40, 0, 44),
	UDim2.fromOffset(20, 270),
	22,
	Color3.fromRGB(255, 230, 150)
).TextWrapped =
	true

local function open()
	gui.Enabled = true
	local vs = camera.ViewportSize
	-- the Roblox top bar (GuiInset) isn't room for the window: phones cut it off at the bottom otherwise
	local fit =
		math.clamp(math.min((vs.X - 20) / W, (vs.Y - game:GetService("GuiService"):GetGuiInset().Y - 24) / H), 0.45, 1)
	scale.Scale = fit * 0.6
	TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit })
		:Play()
end

openWindow.Event:Connect(function(which)
	if which == "Codes" then
		if gui.Enabled then
			gui.Enabled = false
		else
			open()
		end
	elseif gui.Enabled then
		gui.Enabled = false -- another window opened
	end
end)

return nil
