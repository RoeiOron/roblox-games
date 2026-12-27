--!strict
-- Where players write us a message.

local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local openWindow = ClientEvents.get("OpenWindow")

local MenuParts = require(script.Parent.MenuParts)
local Windows = require(script.Parent.Windows)
local SettingsWindow = require(script.Parent.SettingsWindow)

local FeedbackWindow = {}

-- FEEDBACK. Settings > Feedback > WRITE opens a free-text box; SEND -> remote "Feedback". The server
-- answers with a short status line.
local FB_MAX = 500
do
	local fbRow = SettingsWindow.settingRow(6, "💬 Feedback")
	local w = MenuParts.chunkyButton(
		fbRow,
		Color3.fromRGB(90, 170, 255),
		UDim2.fromOffset(160, 46),
		UDim2.new(1, -176, 0.5, 0)
	)
	w.AnchorPoint = Vector2.new(0, 0.5)
	w.Name = "WriteFeedback"
	MenuParts.label(w, "WRITE", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 26, nil, 2.5).ZIndex = 6
	w.Activated:Connect(function()
		openWindow:Fire("Feedback")
	end)
end
local fbBody
FeedbackWindow.fbWin, fbBody, FeedbackWindow.fbScale =
	Windows.window("Feedback", 560, 420, "💬 Feedback", Color3.fromRGB(90, 170, 255))
MenuParts.label(
	fbBody,
	"Bugs, ideas, anything! We read every note 🙂",
	UDim2.new(1, 0, 0, 30),
	UDim2.new(),
	24,
	Color3.fromRGB(255, 235, 150),
	2
)
local fbBox = Instance.new("TextBox")
fbBox.Name = "Note"
fbBox.Size = UDim2.new(1, 0, 1, -104)
fbBox.Position = UDim2.fromOffset(0, 38)
fbBox.BackgroundColor3 = Color3.fromRGB(245, 247, 255)
fbBox.TextColor3 = Color3.fromRGB(30, 30, 45)
fbBox.PlaceholderText = "Write here..."
fbBox.PlaceholderColor3 = Color3.fromRGB(140, 145, 165)
fbBox.FontFace = Config.FONT
fbBox.TextSize = 22
fbBox.TextWrapped = true
fbBox.MultiLine = true
fbBox.ClearTextOnFocus = false
fbBox.TextXAlignment = Enum.TextXAlignment.Left
fbBox.TextYAlignment = Enum.TextYAlignment.Top
fbBox.Text = ""
fbBox.ZIndex = 5
fbBox.Parent = fbBody
MenuParts.corner(fbBox, 10)
do
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8)
	pad.Parent = fbBox
end
FeedbackWindow.fbStatus =
	MenuParts.label(fbBody, "", UDim2.new(1, -196, 0, 50), UDim2.new(0, 0, 1, -54), 22, Color3.new(1, 1, 1), 2)
FeedbackWindow.fbStatus.TextXAlignment = Enum.TextXAlignment.Left
FeedbackWindow.fbStatus.TextWrapped = true
fbBox:GetPropertyChangedSignal("Text"):Connect(function()
	if #fbBox.Text > FB_MAX then
		fbBox.Text = string.sub(fbBox.Text, 1, FB_MAX)
	end
	FeedbackWindow.fbStatus.Text = #fbBox.Text > FB_MAX - 60 and string.format("%d/%d", #fbBox.Text, FB_MAX) or ""
end)
local fbSend =
	MenuParts.chunkyButton(fbBody, Color3.fromRGB(60, 200, 80), UDim2.fromOffset(180, 50), UDim2.new(1, -180, 1, -54))
fbSend.Name = "Send"
MenuParts.label(fbSend, "SEND", UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 28, nil, 2.5).ZIndex = 6
local fbRemote: RemoteEvent? = nil
task.spawn(function()
	fbRemote = remotes:WaitForChild("Feedback", 60) :: RemoteEvent?
	if fbRemote then
		fbRemote.OnClientEvent:Connect(function(ok: boolean, msg: string)
			if ok then
				fbBox.Text = ""
			end -- (first: clearing the box resets the status line)
			FeedbackWindow.fbStatus.Text = tostring(msg or "")
		end)
	end
end)
fbSend.Activated:Connect(function()
	if not fbRemote then
		return
	end
	local UIS = game:GetService("UserInputService")
	local device = UIS.TouchEnabled and "touch"
		or (UIS.GamepadEnabled and not UIS.KeyboardEnabled and "gamepad" or "pc")
	FeedbackWindow.fbStatus.Text = "Sending..."
	fbRemote:FireServer(fbBox.Text, device)
end)

return FeedbackWindow
