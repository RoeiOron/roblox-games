--!strict
-- Message banners from the server.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local InputText = require(ReplicatedStorage.SkyTree.Shared.logic.InputText)

local HudParts = require(script.Parent.HudParts)

local Messages = {}

-- Big center messages ("+75 m!", "NEW TREE: Orange Tree!")
function Messages.banner(text: string, color: Color3, size: number)
	local l = Instance.new("TextLabel")
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.32)
	l.Size = UDim2.fromOffset(700, 80)
	l.BackgroundTransparency = 1
	l.FontFace = Config.FONT
	l.TextSize = size
	l.TextColor3 = color
	l.TextStrokeTransparency = 0
	l.Text = text
	l.Parent = HudParts.gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.3
	scale.Parent = l
	TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(1.8, function()
		TweenService:Create(
			l,
			TweenInfo.new(0.5),
			{ TextTransparency = 1, TextStrokeTransparency = 1, Position = UDim2.fromScale(0.5, 0.26) }
		):Play()
		task.delay(0.6, function()
			l:Destroy()
		end)
	end)
end
remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text: string)
	if typeof(text) == "string" then
		Messages.banner(InputText.fix(text), Color3.fromRGB(255, 235, 120), 36)
	end
end)

return Messages
