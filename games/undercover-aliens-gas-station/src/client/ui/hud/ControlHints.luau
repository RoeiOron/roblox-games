--!strict
-- Which button does what right now, and what you are holding.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(script.Parent.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local HudParts = require(script.Parent.HudParts)

local ControlHints = {}

local hints = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 16, 1, -20),
		Size = UDim2.fromOffset(800, 190),
		BackgroundTransparency = 1,
	},
	HudParts.root
)
UI.make(
	"UIListLayout",
	{
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 10),
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	hints
)
local function hintRow(order: number): (TextLabel, TextLabel, Frame)
	local row =
		UI.make("Frame", { Size = UDim2.fromOffset(800, 50), BackgroundTransparency = 1, LayoutOrder = order }, hints)
	local key = UI.make(
		"TextLabel",
		{
			Size = UDim2.fromOffset(70, 46),
			Position = UDim2.fromOffset(0, 2),
			BackgroundTransparency = 1,
			FontFace = HudParts.BOLD,
			TextSize = 26,
			TextColor3 = HudParts.WHITE,
			Text = "",
		},
		row
	)
	UI.make(
		"UIStroke",
		{ Thickness = 2, Color = HudParts.WHITE, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
		key
	)
	UI.corner(key, 0.18)
	local txt = HudParts.label(
		{
			Position = UDim2.fromOffset(88, 0),
			Size = UDim2.fromOffset(710, 50),
			FontFace = HudParts.SEMI,
			TextSize = 31,
			Text = "",
		},
		row
	)
	return key, txt, row
end
local carryKey, carryText, carryRow = hintRow(1)
local actKey
actKey, ControlHints.actText, ControlHints.actRow = hintRow(2)
local dropKey, dropText, dropRow = hintRow(0)
carryKey.Text = "🖐"
actKey.Text = "E"
ControlHints.actText.Text = "Interact"
dropKey.Text = "E" -- E drops when nothing to interact with is in view (G still works)
dropText.Text = "Drop"
-- the Drop row is also a button (phones / clicking): the G / gamepad B key binding lives in Drop.client
local DropRemote = Remotes:WaitForChild("Drop") :: RemoteEvent
local dropHit = UI.make(
	"TextButton",
	{ Size = UDim2.fromOffset(300, 50), BackgroundTransparency = 1, Text = "", ZIndex = 5 },
	dropRow
)
dropHit.Activated:Connect(function()
	DropRemote:FireServer()
end)
local function drawDrop()
	local kind = HudParts.player:GetAttribute("CarryKind")
	dropRow.Visible = type(kind) == "string" and kind ~= "" and kind ~= "Nozzle"
	dropText.Text = if kind == "Camera" then "Put away" else "Drop"
end
HudParts.player:GetAttributeChangedSignal("CarryKind"):Connect(drawDrop)
drawDrop()

-- Carry hint
local function drawCarry()
	local l = HudParts.player:GetAttribute("CarryLabel") :: string?
	carryRow.Visible = l ~= nil and l ~= ""
	carryText.Text = l or ""
end
HudParts.player:GetAttributeChangedSignal("CarryLabel"):Connect(drawCarry)
drawCarry()

return ControlHints
