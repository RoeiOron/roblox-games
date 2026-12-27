--!strict
--[[
	the dummies' speech bubbles. The server (DummyBrain) sets the dummy attribute "Say" =
	"text<TAB>stamp"; we pop a dark pill bubble over its head for a few seconds (one bubble per
	dummy, a new line replaces it).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local camera = workspace.CurrentCamera

local LIFE = 2.8

local function bubble(d: Model, text: string)
	local head = d:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	if (head.Position - camera.CFrame.Position).Magnitude > 110 then
		return
	end
	local old = head:FindFirstChild("TalkBubble")
	if old then
		old:Destroy()
	end
	local g = Instance.new("BillboardGui")
	g.Name = "TalkBubble"
	g.Adornee = head
	g.Size = UDim2.fromOffset(300, 46)
	g.StudsOffset = Vector3.new(0, 4.4, 0)
	g.MaxDistance = 100
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	local pill = Instance.new("Frame")
	pill.AnchorPoint = Vector2.new(0.5, 1)
	pill.Position = UDim2.fromScale(0.5, 1)
	pill.Size = UDim2.fromOffset(0, 34)
	pill.AutomaticSize = Enum.AutomaticSize.X
	pill.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
	pill.BackgroundTransparency = 0.1
	pill.Parent = g
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 17)
	c.Parent = pill
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(255, 255, 255)
	s.Transparency = 0.6
	s.Thickness = 1.5
	s.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 12)
	pad.PaddingRight = UDim.new(0, 12)
	pad.Parent = pill
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(0, 1)
	l.AutomaticSize = Enum.AutomaticSize.X
	l.FontFace = Config.FONT
	l.TextSize = 20
	l.TextColor3 = Color3.new(1, 1, 1)
	l.Text = text
	l.Parent = pill
	local sc = Instance.new("UIScale")
	sc.Scale = 0.3
	sc.Parent = pill
	g.Parent = head
	TweenService:Create(sc, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(LIFE, function()
		if g.Parent then
			TweenService:Create(sc, TweenInfo.new(0.2), { Scale = 0 }):Play()
			task.delay(0.22, function()
				g:Destroy()
			end)
		end
	end)
end

local function watch(d: Instance)
	if not d:IsA("Model") then
		return
	end
	d:GetAttributeChangedSignal("Say"):Connect(function()
		local v = d:GetAttribute("Say")
		if typeof(v) == "string" then
			local text = v:match("^(.-)\t") or v
			bubble(d, text)
		end
	end)
end

local folder = workspace:WaitForChild("RagdollDummies", 120)
if folder then
	for _, d in folder:GetChildren() do
		watch(d)
	end
	folder.ChildAdded:Connect(watch)
end

return nil
