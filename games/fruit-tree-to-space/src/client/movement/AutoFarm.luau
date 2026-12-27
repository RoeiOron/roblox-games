--!strict
--[[
	the AFK FARM switch. A chip in the left column for players who own the pass: "AFK Farm: OFF"
	-> tap -> ON. While it's on, the HUD keeps picking the best fruit on your tree and sells
	when the basket is full (local player attribute "AfkOn"; the server checks the pass when you
	sell). Roblox disconnects anyone who doesn't touch the game for 20 minutes (we don't get around
	that).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIKit = require(ReplicatedStorage.SkyTree.Shared.visuals.UIKit)

local player = Players.LocalPlayer
local rgb = Color3.fromRGB

local chip = Instance.new("TextButton")
chip.Name = "AfkChip"
chip.Text = ""
chip.AutoButtonColor = true
chip.Size = UDim2.fromOffset(176, 40)
chip.LayoutOrder = 6
chip.Visible = false
chip.BackgroundColor3 = rgb(120, 125, 140)
UIKit.corner(chip, 12)
UIKit.stroke(chip, UIKit.INK, 3)
UIKit.gradient(chip, Color3.new(1, 1, 1), rgb(175, 175, 175))
local text = UIKit.label(chip, "", UDim2.new(1, -12, 1, -8), UDim2.fromOffset(6, 4), 22, 1, nil, 2.5)
text.ZIndex = chip.ZIndex + 1

local function refresh()
	local own = player:GetAttribute("Pass_AutoFarm") == true
	local on = own and player:GetAttribute("AfkOn") == true
	chip.Visible = own
	chip.BackgroundColor3 = on and rgb(60, 200, 90) or rgb(120, 125, 140)
	text.Text = on and "🤖 AFK Farm: ON" or "🤖 AFK Farm: OFF"
end

chip.Activated:Connect(function()
	local on = player:GetAttribute("AfkOn") ~= true
	player:SetAttribute("AfkOn", on)
	refresh()
	-- tell the server: no bugs while AFK Farm is ON
	local remotes = ReplicatedStorage.SkyTree:FindFirstChild("Remotes")
	local bugs = remotes and remotes:FindFirstChild("Bugs")
	if bugs and bugs:IsA("RemoteEvent") then
		bugs:FireServer("Afk", on)
	end
end)

task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		chip.Parent = list
	end
end)

for _, a in { "Pass_AutoFarm", "AfkOn" } do
	player:GetAttributeChangedSignal(a):Connect(refresh)
end
refresh()

return nil
