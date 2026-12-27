--!strict
-- DevPanel: testing buttons for the developer only (the server sets the IsDev attribute for Config.DevUserIds and
-- checks it again on every request). A small "DEV" button top-right opens: +$1M cash, +100k Alien Points, and
-- Finish quest (completes the current objective).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end
local UI = require(script.Parent.Parent.ui.UI)

local player = Players.LocalPlayer
while not player:GetAttribute("IsDev") do
	player:GetAttributeChangedSignal("IsDev"):Wait()
end
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("DevPanel") :: RemoteEvent

local gui = UI.screen("DevPanel", 20)
local toggle = UI.make("TextButton", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 300),
	Size = UDim2.fromOffset(70, 34),
	BackgroundColor3 = Color3.fromRGB(120, 40, 160),
	FontFace = UI.FACE,
	TextSize = 18,
	TextColor3 = UI.WHITE,
	Text = "DEV",
}, gui)
UI.corner(toggle, 0.25)
UI.make("UIStroke", { Thickness = 2, Color = UI.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, toggle)

local panel = UI.make("Frame", {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -16, 0, 340),
	Size = UDim2.fromOffset(200, 220),
	BackgroundColor3 = Color3.fromRGB(24, 26, 32),
	BackgroundTransparency = 0.1,
	Visible = false,
}, gui)
UI.corner(panel, 0.08)
UI.make(
	"UIPadding",
	{
		PaddingTop = UDim.new(0, 8),
		PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 8),
		PaddingRight = UDim.new(0, 8),
	},
	panel
)
UI.make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, panel)

local function add(order: number, text: string, color: Color3, op: string)
	local b = UI.make("TextButton", {
		Size = UDim2.new(1, 0, 0, 44),
		BackgroundColor3 = color,
		FontFace = UI.FACE,
		TextSize = 18,
		TextColor3 = UI.WHITE,
		Text = text,
		LayoutOrder = order,
	}, panel)
	UI.corner(b, 0.2)
	b.Activated:Connect(function()
		remote:FireServer(op)
	end)
end
add(1, "+ $1,000,000", Color3.fromRGB(40, 150, 70), "cash")
add(2, "+ 100,000 AP", Color3.fromRGB(60, 120, 200), "ap")
add(3, "Finish quest", Color3.fromRGB(200, 120, 40), "quest")

-- reset: two taps (the first arms it for 3 s)
local reset = UI.make("TextButton", {
	Size = UDim2.new(1, 0, 0, 44),
	BackgroundColor3 = Color3.fromRGB(170, 40, 40),
	FontFace = UI.FACE,
	TextSize = 18,
	TextColor3 = UI.WHITE,
	Text = "Reset my station",
	LayoutOrder = 4,
}, panel)
UI.corner(reset, 0.2)
local armedUntil = 0
reset.Activated:Connect(function()
	if os.clock() > armedUntil then
		armedUntil = os.clock() + 3
		reset.Text = "Tap again to RESET"
		task.delay(3, function()
			if os.clock() >= armedUntil then
				reset.Text = "Reset my station"
			end
		end)
		return
	end
	armedUntil = 0
	reset.Text = "Resetting…"
	remote:FireServer("reset")
end)

toggle.Activated:Connect(function()
	panel.Visible = not panel.Visible
end)

return nil
