--!strict
--[[
	SERVER-WIDE SHOUT-OUTS + CONFETTI.

	The server (AnnounceService) fires "Announce"(text, color, aboutUserId):
	  • a big banner slides in at the top for everyone (queued, one at a time)
	  • the same line goes into the chat as a system message
	  • if it's about YOU: a confetti burst + a happy sound
	Also: confetti when your own tree evolves (TreeTier goes up).

	Exposes PlayerScripts.Confetti (BindableEvent) so other client scripts can celebrate too
	(e.g. hatching a rare helper).
]]

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")

local remotes = ReplicatedStorage:WaitForChild("SkyTree"):WaitForChild("Remotes")
local announce = remotes:WaitForChild("Announce")

local player = Players.LocalPlayer
local INK = Color3.fromRGB(15, 15, 22)

local gui = Instance.new("ScreenGui")
gui.Name = "SkyTreeAnnounce"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

-- Banner (queued)
local banner = Instance.new("Frame")
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.new(0.5, 0, 0, -80)
banner.Size = UDim2.fromOffset(640, 54)
banner.BackgroundColor3 = Color3.fromRGB(25, 28, 45)
banner.BackgroundTransparency = 0.1
banner.Visible = false
banner.Parent = gui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 16)
	c.Parent = banner
end
local bannerStroke = Instance.new("UIStroke")
bannerStroke.Thickness = 3
bannerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
bannerStroke.Parent = banner
local bannerText = Instance.new("TextLabel")
bannerText.BackgroundTransparency = 1
bannerText.Size = UDim2.new(1, -24, 1, -10)
bannerText.Position = UDim2.fromOffset(12, 5)
bannerText.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
bannerText.TextScaled = true
bannerText.TextColor3 = Color3.new(1, 1, 1)
bannerText.Parent = banner
do
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = 30
	c.Parent = bannerText
	local s = Instance.new("UIStroke")
	s.Color = INK
	s.Thickness = 2.5
	s.Parent = bannerText
end
local bannerScale = Instance.new("UIScale")
bannerScale.Parent = banner
local camera = workspace.CurrentCamera
-- the banner now sits at ~22% of the screen height (240 px on a 1080p PC, ~84 px on a phone) and
-- shrinks with the screen height too, so the center stays clear.
local SHOWN_Y = 240
local function fit()
	local vs = camera.ViewportSize
	bannerScale.Scale = math.clamp(math.min((vs.X - 20) / 660, vs.Y / 900), 0.5, 1)
	SHOWN_Y = math.floor(math.clamp(vs.Y * 0.22, 56, 240))
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()

local queue: { { text: string, color: Color3 } } = {}
local showing = false

local function showNext()
	if showing or #queue == 0 then
		return
	end
	showing = true
	local item = table.remove(queue, 1)
	bannerText.Text = item.text
	bannerStroke.Color = item.color
	banner.Visible = true
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	TweenService:Create(
		banner,
		TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, 0, 0, SHOWN_Y) }
	):Play()
	task.delay(4.2, function()
		local out = TweenService:Create(banner, TweenInfo.new(0.25), { Position = UDim2.new(0.5, 0, 0, -80) })
		out:Play()
		out.Completed:Wait()
		banner.Visible = false
		showing = false
		showNext()
	end)
end

-- Confetti (GUI pieces falling + spinning)
local CONFETTI_COLORS = {
	Color3.fromRGB(255, 80, 80),
	Color3.fromRGB(255, 200, 40),
	Color3.fromRGB(80, 220, 110),
	Color3.fromRGB(70, 160, 255),
	Color3.fromRGB(200, 100, 255),
	Color3.fromRGB(255, 130, 200),
}
local rng = Random.new()

local function confetti(amount: number?)
	for _ = 1, amount or 60 do
		local p = Instance.new("Frame")
		p.BorderSizePixel = 0
		p.Size = UDim2.fromOffset(rng:NextInteger(8, 14), rng:NextInteger(12, 20))
		p.BackgroundColor3 = CONFETTI_COLORS[rng:NextInteger(1, #CONFETTI_COLORS)]
		p.Position = UDim2.new(rng:NextNumber(0.05, 0.95), 0, 0, rng:NextInteger(-120, -20))
		p.Rotation = rng:NextInteger(0, 360)
		p.Parent = gui
		local fall = rng:NextNumber(1.8, 3.2)
		TweenService:Create(p, TweenInfo.new(fall, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
			Position = p.Position + UDim2.new(rng:NextNumber(-0.08, 0.08), 0, 1.1, 0),
			Rotation = p.Rotation + rng:NextInteger(-540, 540),
		}):Play()
		task.delay(fall, function()
			p:Destroy()
		end)
	end
end

local function sound(id: string, volume: number)
	if game:GetService("Players").LocalPlayer:GetAttribute("SfxOff") == 1 then
		return -- sounds turned off (the button, Sounds)
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	SoundService:PlayLocalSound(s)
	task.delay(4, function()
		s:Destroy()
	end)
end

-- other scripts can celebrate: PlayerScripts.Confetti:Fire()
local confettiEvent = ClientEvents.get("Confetti")

confettiEvent.Event:Connect(function(amount)
	confetti(amount)
	sound("rbxasset://sounds/electronicpingshort.wav", 0.6)
end)

-- Chat line
local function chatLine(text: string, color: Color3)
	pcall(function()
		local channels = TextChatService:FindFirstChild("TextChannels")
		local channel = channels and (channels:FindFirstChild("RBXSystem") or channels:FindFirstChild("RBXGeneral"))
		if channel then
			channel:DisplaySystemMessage(string.format('<font color="#%s">%s</font>', color:ToHex(), text))
		end
	end)
end

announce.OnClientEvent:Connect(function(text: string, color: Color3, aboutUserId: number)
	if typeof(text) ~= "string" then
		return
	end
	color = typeof(color) == "Color3" and color or Color3.fromRGB(255, 230, 120)
	table.insert(queue, { text = text, color = color })
	if #queue > 4 then
		table.remove(queue, 1) -- never fall far behind
	end
	showNext()
	chatLine(text, color)
	if aboutUserId == player.UserId then
		confetti(70)
		sound("rbxasset://sounds/electronicpingshort.wav", 0.8)
	else
		sound("rbxasset://sounds/electronicpingshort.wav", 0.25)
	end
end)

return nil
