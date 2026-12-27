--!strict
-- Lobby: "Launching your game in N..." with a CANCEL button (server: Matchmaker sets player attribute AutoStartAt).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local cancelRemote = remotes:WaitForChild("AutoStartCancel", 30) :: RemoteEvent?
if not cancelRemote then
	return nil
end

local GREEN = Color3.fromRGB(110, 255, 140)
local TOTAL = 5

local gui = Instance.new("ScreenGui")
gui.Name = "AutoStartUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 40
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.Position = UDim2.new(0.5, 0, 0.12, 0)
panel.Size = UDim2.new(0, 460, 0, 190)
panel.BackgroundColor3 = Color3.fromRGB(14, 22, 30)
panel.BackgroundTransparency = 0 -- opaque: the welcome toast behind it showed through
panel.BorderSizePixel = 0
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 18)
local stroke = Instance.new("UIStroke")
stroke.Color = GREEN
stroke.Thickness = 3
stroke.Parent = panel
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(460, 190)
limit.Parent = panel
local scale = Instance.new("UIScale")
scale.Parent = panel

local function label(text: string, y: number, h: number, color: Color3, size: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.new(0, 10, 0, y)
	l.Size = UDim2.new(1, -20, 0, h)
	l.Font = Enum.Font.FredokaOne
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.6
	l.Text = text
	l.Parent = panel
	return l
end
local title = label("🛸 LAUNCHING YOUR GAME", 10, 34, GREEN, 28)
local count = label("5", 44, 62, Color3.new(1, 1, 1), 54)

local barBack = Instance.new("Frame")
barBack.Position = UDim2.new(0, 24, 0, 108)
barBack.Size = UDim2.new(1, -48, 0, 10)
barBack.BackgroundColor3 = Color3.fromRGB(40, 55, 60)
barBack.BorderSizePixel = 0
barBack.Parent = panel
Instance.new("UICorner", barBack).CornerRadius = UDim.new(1, 0)
local bar = Instance.new("Frame")
bar.Size = UDim2.fromScale(1, 1)
bar.BackgroundColor3 = GREEN
bar.BorderSizePixel = 0
bar.Parent = barBack
Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

local cancel = Instance.new("TextButton")
cancel.AnchorPoint = Vector2.new(0.5, 0)
cancel.Position = UDim2.new(0.5, 0, 0, 130)
cancel.Size = UDim2.new(0, 220, 0, 46)
cancel.BackgroundColor3 = Color3.fromRGB(235, 75, 75)
cancel.AutoButtonColor = true
cancel.Font = Enum.Font.FredokaOne
cancel.TextSize = 24
cancel.TextColor3 = Color3.new(1, 1, 1)
cancel.Text = "✖ CANCEL"
cancel.Parent = panel
Instance.new("UICorner", cancel).CornerRadius = UDim.new(0, 12)

-- small note after cancelling
local note = Instance.new("TextLabel")
note.AnchorPoint = Vector2.new(0.5, 0)
note.Position = UDim2.new(0.5, 0, 0.12, 0)
note.Size = UDim2.new(0, 460, 0, 44)
note.BackgroundColor3 = Color3.fromRGB(14, 22, 30)
note.BackgroundTransparency = 0.15
note.Font = Enum.Font.FredokaOne
note.TextSize = 20
note.TextColor3 = Color3.new(1, 1, 1)
note.Text = "Cancelled. Step on the green SOLO pad when you're ready!"
note.TextScaled = false
note.Visible = false
note.Parent = gui
Instance.new("UICorner", note).CornerRadius = UDim.new(0, 12)

local function fit()
	local cam = workspace.CurrentCamera
	if cam then
		scale.Scale = math.clamp(cam.ViewportSize.X / 560, 0.6, 1)
	end
end
fit()

local conn: RBXScriptConnection? = nil
local function hide()
	gui.Enabled = false
	if conn then
		conn:Disconnect()
		conn = nil
	end
end

local function show(at: number)
	hide()
	note.Visible = false
	gui.Enabled = true
	fit()
	conn = RunService.RenderStepped:Connect(function()
		local left = at - workspace:GetServerTimeNow()
		if left <= 0 then
			count.Text = "0"
			bar.Size = UDim2.fromScale(0, 1)
			title.Text = "🛸 TAKING OFF..."
			cancel.Visible = false
			return
		end
		title.Text = "🛸 LAUNCHING YOUR GAME"
		cancel.Visible = true
		count.Text = tostring(math.ceil(left))
		bar.Size = UDim2.fromScale(math.clamp(left / TOTAL, 0, 1), 1)
	end)
end

cancel.Activated:Connect(function()
	hide()
	cancelRemote:FireServer()
	note.Visible = true
	task.delay(4, function()
		note.Visible = false
	end)
end)

local function refresh()
	local at = player:GetAttribute("AutoStartAt")
	if type(at) == "number" then
		show(at)
	elseif gui.Enabled and not note.Visible then
		-- cleared by the server (teleport started): keep the "taking off" look, the screen goes away on its own
		hide()
	end
end
player:GetAttributeChangedSignal("AutoStartAt"):Connect(refresh)
refresh()

return nil
