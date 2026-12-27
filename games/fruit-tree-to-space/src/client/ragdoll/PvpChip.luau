--!strict
-- The switch for fighting other players.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll
local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local remote = remotes:WaitForChild("Ragdoll") :: RemoteEvent

local RagdollState = require(script.Parent.RagdollState)

local PvpChip = {}

-- PvP chip in the left column (near the World Tree, or after the quiet start)
local pvp = Instance.new("TextButton")
pvp.Name = "PvPChip"
pvp.Text = ""
pvp.AutoButtonColor = true
pvp.Size = UDim2.fromOffset(176, 40)
pvp.LayoutOrder = 5
pvp.Visible = false
local pvpText: TextLabel
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = pvp
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = pvp
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = pvp
	pvpText = Instance.new("TextLabel")
	pvpText.BackgroundTransparency = 1
	pvpText.Size = UDim2.new(1, -12, 1, -8)
	pvpText.Position = UDim2.fromOffset(6, 4)
	pvpText.FontFace = Config.FONT
	pvpText.TextScaled = true
	pvpText.TextColor3 = Color3.new(1, 1, 1)
	pvpText.Parent = pvp
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 22
	tc.Parent = pvpText
	local ts = Instance.new("UIStroke")
	ts.Color = INK
	ts.Thickness = 2.5
	ts.Parent = pvpText
end
local function paintPvP()
	local on = player:GetAttribute("PvP") == true
	pvp.BackgroundColor3 = on and Color3.fromRGB(230, 70, 70) or Color3.fromRGB(120, 125, 145)
	pvpText.Text = on and "⚔️ PvP: ON" or "🛡️ PvP: OFF"
end
player:GetAttributeChangedSignal("PvP"):Connect(paintPvP)
paintPvP()
pvp.Activated:Connect(function()
	remote:FireServer("PvP", not (player:GetAttribute("PvP") == true))
end)
task.spawn(function()
	if RC.Lite then
		return -- punch test: no PvP chip yet
	end
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		pvp.Parent = list
	end
	while true do
		local _, _, root = RagdollState.charParts()
		local near = false
		if root then
			local wt = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
			local c = wt and wt:GetAttribute("Center")
			if typeof(c) == "Vector3" then
				near = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude < 130
			end
		end
		pvp.Visible = near or player:GetAttribute("PvP") == true or not Config.IsQuietStart(player)
		task.wait(0.5)
	end
end)

return PvpChip
