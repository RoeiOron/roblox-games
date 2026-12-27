--!strict
--[[
	the opt-in "Watch ad → free Cash Shake"
	button in the left HUD column (HintChips). See AdRewardService on the server.

	Shown only when ALL are true:
	  • ads are on for this game (workspace attribute AdsEnabled, set by the server)
	  • you have free drinks left today (AdsLeft) and your cooldown is over (AdReadyAt)
	  • Roblox has an ad for you right now (AdService:GetAdAvailabilityNowAsync)
	Tapping only ASKS the server (remote "WatchAd"); the server plays the ad and gives the reward.
]]

local AdService = game:GetService("AdService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local watchRemote = remotes:WaitForChild("WatchAd")

local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)

local chip = Instance.new("TextButton")
chip.Name = "AdChip"
chip.Text = ""
chip.AutoButtonColor = true
chip.Size = UDim2.fromOffset(176, 40)
chip.LayoutOrder = 5
chip.Visible = false
chip.BackgroundColor3 = Color3.fromRGB(255, 170, 40)
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 12)
c.Parent = chip
local s = Instance.new("UIStroke")
s.Color = INK
s.Thickness = 3
s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
s.Parent = chip
local g = Instance.new("UIGradient")
g.Rotation = 90
g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(175, 175, 175))
g.Parent = chip
local t = Instance.new("TextLabel")
t.BackgroundTransparency = 1
t.Size = UDim2.new(1, -12, 1, -8)
t.Position = UDim2.fromOffset(6, 4)
t.FontFace = Config.FONT
t.TextScaled = true
t.TextColor3 = Color3.new(1, 1, 1)
local item = Config.Items[Config.Ads.Item]
-- Roblox wants a clear call to action: say it's an ad and what you get
t.Text = "📺 Ad: free " .. (item and item.Name or "drink")
t.Parent = chip
local tc = Instance.new("UITextSizeConstraint")
tc.MaxTextSize = 22
tc.Parent = t
local ts = Instance.new("UIStroke")
ts.Color = INK
ts.Thickness = 2.5
ts.Parent = t

task.spawn(function()
	local menu = player:WaitForChild("PlayerGui"):WaitForChild("SkyTreeMenu", 30)
	local list = menu and menu:WaitForChild("LeftColumn"):WaitForChild("HintChips", 30)
	if list then
		chip.Parent = list
	end
end)

local waiting = false -- tapped, the ad is starting
chip.Activated:Connect(function()
	if waiting then
		return
	end
	waiting = true
	chip.Visible = false
	watchRemote:FireServer()
	task.delay(5, function()
		waiting = false
	end)
end)

local adReady = false
local function checkAvailability()
	if Config.Products.AdReward <= 0 and RunService:IsStudio() then
		adReady = true -- Studio test without a product: the server fakes the ad
		return
	end
	local ok, result = pcall(AdService.GetAdAvailabilityNowAsync, AdService, Enum.AdFormat.RewardedVideo)
	adReady = ok and result ~= nil and result.AdAvailabilityResult == Enum.AdAvailabilityResult.IsAvailable
end

local function eligible(): boolean
	return workspace:GetAttribute("AdsEnabled") == true
		and (player:GetAttribute("AdsLeft") or 0) > 0
		and workspace:GetServerTimeNow() >= (player:GetAttribute("AdReadyAt") or 0)
end

-- every few seconds: show the button when everything lines up (ads are rare, no rush)
task.spawn(function()
	local lastCheck = -math.huge
	while true do
		local ok = eligible()
		if ok and os.clock() - lastCheck > 30 then
			lastCheck = os.clock()
			checkAvailability()
		end
		chip.Visible = ok and adReady and not waiting
		task.wait(2)
	end
end)

return nil
