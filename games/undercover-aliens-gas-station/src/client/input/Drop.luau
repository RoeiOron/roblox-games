--!strict
-- Drop: put down whatever you're holding, right where you stand (sponge boots, a trash bag, an empty box, a
-- box that doesn't fit on the shelf...), or put the camera away. G on a keyboard, B on a gamepad, or the
-- on-screen button (every platform) that shows while you're holding something. The server does the dropping
-- (Carry.drop). The nozzle can't be dropped: hang it back on its pump.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Mode = require(ReplicatedStorage.Shared.logic.Mode)
if Mode.get() ~= "Game" then
	return nil
end

local UI = require(script.Parent.Parent.ui.UI)

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Drop") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "DropButton"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")
-- bottom centre-right, above the hotbar and clear of the phone jump button
local btn = UI.make("TextButton", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 150, 1, -96),
	Size = UDim2.fromOffset(150, 44),
	BackgroundColor3 = Color3.fromRGB(30, 32, 38),
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	FontFace = UI.FACE,
	TextSize = 20,
	TextColor3 = UI.WHITE,
	Text = "Drop  [G]",
	Visible = false,
}, gui)
UI.corner(btn, 0.25)
UI.make(
	"UIStroke",
	{ Thickness = 2, Color = Color3.fromRGB(255, 205, 70), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	btn
)
btn.Activated:Connect(function()
	remote:FireServer()
end)

local bound = false
local function onAction(_: string, inputState: Enum.UserInputState): Enum.ContextActionResult
	if inputState == Enum.UserInputState.Begin then
		remote:FireServer()
	end
	return Enum.ContextActionResult.Sink
end

local function refresh()
	local kind = player:GetAttribute("CarryKind")
	local want = type(kind) == "string" and kind ~= "" and kind ~= "Nozzle"
	btn.Visible = false -- the Drop [G] row now sits with the other key hints, bottom-left (HUD)
	btn.Text = if kind == "Camera" then "Put away  [G]" else "Drop  [G]"
	if want and not bound then
		ContextActionService:BindAction("DropHeld", onAction, false, Enum.KeyCode.G, Enum.KeyCode.ButtonB)
		bound = true
	elseif not want and bound then
		ContextActionService:UnbindAction("DropHeld")
		bound = false
	end
end

player:GetAttributeChangedSignal("CarryKind"):Connect(refresh)
refresh()

-- E drops too — but never when an E prompt is in view (PromptFocus sets EPromptInView), so E still uses
-- the shelf / pump / analyzer you're looking at
local lastE = 0
game:GetService("UserInputService").InputBegan:Connect(function(input, processed)
	if processed or input.KeyCode ~= Enum.KeyCode.E then
		return
	end
	local kind = player:GetAttribute("CarryKind")
	if type(kind) ~= "string" or kind == "" or kind == "Nozzle" or player:GetAttribute("EPromptInView") then
		return
	end
	-- a prompt that just finished on this press can clear the hands first; give it a moment
	local t = os.clock()
	if t - lastE < 0.4 then
		return
	end
	lastE = t
	task.delay(0.12, function()
		if player:GetAttribute("CarryKind") == kind and not player:GetAttribute("EPromptInView") then
			remote:FireServer()
		end
	end)
end)

return nil
