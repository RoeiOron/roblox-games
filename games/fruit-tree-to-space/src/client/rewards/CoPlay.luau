--!strict
--[[
	the friends side of the HUD:
	  • "Friends +20%" chip when friends are in your server (attribute FriendBoost, server-set)
	  • "Invite friends" button -> Roblox's own invite window (SocialService)
	  • hides the "❤Like this tree" prompt on YOUR OWN plot (you can't like yourself;
	    the server refuses it anyway)
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SocialService = game:GetService("SocialService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)

local function styled(f: GuiObject, color: Color3): TextLabel
	f.BackgroundColor3 = color
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 3
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
	g.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, -12, 1, -8)
	t.Position = UDim2.fromOffset(6, 4)
	t.FontFace = Config.FONT
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = f
	local tc = Instance.new("UITextSizeConstraint")
	tc.MaxTextSize = 22
	tc.Parent = t
	local ts = Instance.new("UIStroke")
	ts.Color = INK
	ts.Thickness = 2.5
	ts.Parent = t
	return t
end

local friendChip = Instance.new("Frame")
friendChip.Size = UDim2.fromOffset(176, 40)
friendChip.LayoutOrder = 3
friendChip.Visible = false
local friendText = styled(friendChip, Color3.fromRGB(255, 120, 170))

local invite = Instance.new("TextButton")
invite.Text = ""
invite.AutoButtonColor = true
invite.Size = UDim2.fromOffset(176, 40)
invite.LayoutOrder = 4
local inviteText = styled(invite, Color3.fromRGB(90, 120, 255))
inviteText.Text = string.format("💌 Invite friends +%d%%", math.floor(Config.FriendBoost.PerFriend * 100))

invite.Activated:Connect(function()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		pcall(SocialService.PromptGameInvite, SocialService, player)
	end
end)

task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		friendChip.Parent = list
		invite.Parent = list
	end
end)

local function refresh()
	local n = player:GetAttribute("FriendBoost") or 0
	friendChip.Visible = n > 0
	local pct = math.floor(math.min(Config.FriendBoost.Max, Config.FriendBoost.PerFriend * n) * 100 + 0.5)
	friendText.Text = string.format("👥 Friends +%d%% cash", pct)
end
player:GetAttributeChangedSignal("FriendBoost"):Connect(refresh)
refresh()

-- never show the Like prompt of your own plot
ProximityPromptService.PromptShown:Connect(function(prompt)
	if prompt.Name ~= "LikePrompt" then
		return
	end
	local plot = prompt:FindFirstAncestorWhichIsA("Model")
	if plot and plot:GetAttribute("OwnerId") == player.UserId then
		prompt.Enabled = false
	end
end)

return nil
