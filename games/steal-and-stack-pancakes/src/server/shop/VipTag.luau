--!strict
-- The VIP label above a player's head.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local InterfaceSettings = require(Shared.settings.Interface)
local WorldSigns = require(Shared.logic.WorldSigns)

local VipTag = {}

local function addTag(character: Model)
	local head = character:WaitForChild("Head", 10)
	if not head or head:FindFirstChild("VIPTag") then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Name = "VIPTag"
	bb.Size = WorldSigns.size(90, 26)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 50
	bb.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Text = "👑 VIP"
	l.Font = InterfaceSettings.FONT_WORLD
	l.TextScaled = true
	l.TextColor3 = Color3.fromRGB(255, 215, 0)
	l.TextStrokeColor3 = Color3.fromRGB(60, 35, 20)
	l.TextStrokeTransparency = 0
	l.Parent = bb
	bb.Parent = head
end

function VipTag.give(player: Player)
	if player.Character then
		task.spawn(addTag, player.Character)
	end
	player.CharacterAdded:Connect(addTag)
end

return VipTag
