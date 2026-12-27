--!strict
-- Big notices at the top, and the waiting-car alert.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.Parent.UI)

local HudParts = require(script.Parent.HudParts)

local TopNotices = {}

-- Top-middle (under the radio buttons): crew-wide notices — the End Day vote first, upgrade notices under it,
-- and the big "car waiting" alert. Its own unscaled ScreenGui so it lines up with the radio bar.
local topGui = UI.screen("TopNotices", 6)
TopNotices.topStack = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 64),
		Size = UDim2.fromOffset(520, 200),
		BackgroundTransparency = 1,
	},
	topGui
)
UI.make(
	"UIListLayout",
	{
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	},
	TopNotices.topStack
)
local topOrder = 0
function TopNotices.topNotice(msg: string, kind: string)
	topOrder += 1
	local isVote = kind == "vote"
	local pill = UI.make("TextLabel", {
		Size = UDim2.fromOffset(500, 34),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = if isVote then Color3.fromRGB(70, 40, 120) else Color3.fromRGB(30, 70, 40),
		BackgroundTransparency = 0.1,
		FontFace = HudParts.SEMI,
		TextSize = 18,
		TextWrapped = true,
		TextColor3 = HudParts.WHITE,
		Text = msg,
		-- the vote always sits on top; upgrade notices stack under it
		LayoutOrder = if isVote then topOrder else 100000 + topOrder,
	}, TopNotices.topStack)
	UI.corner(pill, 0.3)
	UI.make(
		"UIPadding",
		{
			PaddingTop = UDim.new(0, 5),
			PaddingBottom = UDim.new(0, 5),
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
		},
		pill
	)
	if isVote then
		for _, c in TopNotices.topStack:GetChildren() do
			if c ~= pill and c:IsA("TextLabel") and c.LayoutOrder < 100000 then
				c:Destroy() -- only the latest vote message
			end
		end
	end
	task.delay(if isVote then 10 else 6, function()
		if pill.Parent then
			local tw =
				TweenService:Create(pill, TweenInfo.new(0.4), { TextTransparency = 1, BackgroundTransparency = 1 })
			tw:Play()
			tw.Completed:Wait()
			pill:Destroy()
		end
	end)
end

-- "car waiting" alert: orange pill with an icon, pulsing, plus a horn when a new car pulls up
local carAlert = UI.make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.fromOffset(0, 44),
	AutomaticSize = Enum.AutomaticSize.X, -- the pill grows with the sentence
	BackgroundColor3 = Color3.fromRGB(240, 140, 30),
	FontFace = HudParts.BOLD,
	TextSize = 22,
	TextColor3 = HudParts.WHITE,
	Text = "",
	Visible = false,
	LayoutOrder = 50000,
}, TopNotices.topStack)
UI.corner(carAlert, 0.3)
UI.make("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20) }, carAlert)
UI.make("UIStroke", { Thickness = 3, Color = HudParts.WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, carAlert)
local honk = Instance.new("Sound")
honk.SoundId = "rbxassetid://" .. tostring(Config.Sfx.Honk)
honk.Volume = 0.6
honk.Parent = topGui
local lastCars = 0
function TopNotices.setCars(n: number)
	carAlert.Visible = n > 0
	carAlert.Text = if n == 1
		then "⛽🚗  A CAR IS WAITING AT THE PUMP!"
		else string.format("⛽🚗  %d CARS WAITING AT THE PUMPS!", n)
	if n > lastCars then
		honk:Play()
	end
	lastCars = n
end
RunService.Heartbeat:Connect(function()
	if carAlert.Visible then
		local t = (math.sin(os.clock() * 6) + 1) / 2
		carAlert.BackgroundColor3 = Color3.fromRGB(240, 140, 30):Lerp(Color3.fromRGB(230, 60, 40), t)
	end
end)

return TopNotices
