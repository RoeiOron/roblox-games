--!strict
-- Race event pop-up: bottom card (never the centre) with the map name, a JOIN button and a countdown bar.
-- Reads the ReplicatedStorage attributes RaceState / RaceEndsAt / RaceMapName set by RaceEventService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config: any = require(ReplicatedStorage.Shared.settings)

local RaceEventController = { Priority = 95 }

local R: any = Config.RaceEvent
local joined = false
local card: Frame
local title: TextLabel
local button: TextButton
local bar: Frame
local goLabel: TextLabel
local goScale: UIScale
local timerLabel: TextLabel
local lastShown = ""

-- big coloured 3 / 2 / 1 / GO! with a little pop each time it changes
local function showCount(text: string, color: Color3)
	goLabel.Visible = true
	goLabel.TextColor3 = color
	if text ~= lastShown then
		lastShown = text
		goLabel.Text = text
		goScale.Scale = 1.6
		game:GetService("TweenService")
			:Create(goScale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
			:Play()
	end
end

local function build()
	local gui = Instance.new("ScreenGui")
	gui.Name = "RaceEventUI"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -90)
	card.Size = UDim2.new(0, 360, 0, 96)
	card.BackgroundColor3 = Color3.fromRGB(35, 30, 60)
	card.BorderSizePixel = 0
	card.Visible = false
	card.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(255, 200, 60)
	stroke.Thickness = 3
	stroke.Parent = card

	title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 12, 0, 6)
	title.Size = UDim2.new(1, -24, 0, 30)
	title.Font = Enum.Font.FredokaOne
	title.TextSize = 24
	title.TextColor3 = Color3.new(1, 1, 1)
	title.Text = ""
	title.Parent = card

	button = Instance.new("TextButton")
	button.Position = UDim2.new(0.5, -90, 0, 40)
	button.Size = UDim2.new(0, 180, 0, 40)
	button.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
	button.BorderSizePixel = 0
	button.Font = Enum.Font.FredokaOne
	button.TextSize = 22
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = R.Ui.Join
	button.Parent = card
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 10)
	bc.Parent = button

	local track = Instance.new("Frame")
	track.Position = UDim2.new(0, 12, 1, -12)
	track.Size = UDim2.new(1, -24, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(70, 65, 100)
	track.BorderSizePixel = 0
	track.Parent = card
	bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 1, 0)
	bar.BackgroundColor3 = Color3.fromRGB(255, 200, 60)
	bar.BorderSizePixel = 0
	bar.Parent = track

	goLabel = Instance.new("TextLabel")
	goLabel.AnchorPoint = Vector2.new(0.5, 0)
	goLabel.Position = UDim2.new(0.5, 0, 0, 90)
	goLabel.Size = UDim2.new(0, 300, 0, 70)
	goLabel.BackgroundTransparency = 1
	goLabel.Font = Enum.Font.FredokaOne
	goLabel.TextSize = 96
	goLabel.Size = UDim2.new(0, 360, 0, 120)
	goLabel.TextColor3 = Color3.fromRGB(255, 220, 60)
	goLabel.TextStrokeTransparency = 1
	goLabel.Text = ""
	goLabel.Visible = false
	goLabel.Parent = gui
	local goStroke = Instance.new("UIStroke")
	goStroke.Thickness = 6
	goStroke.Color = Color3.fromRGB(20, 20, 28)
	goStroke.Parent = goLabel
	goScale = Instance.new("UIScale")
	goScale.Parent = goLabel

	-- the race timer: top centre while you race
	timerLabel = Instance.new("TextLabel")
	timerLabel.AnchorPoint = Vector2.new(0.5, 0)
	timerLabel.Position = UDim2.new(0.5, 0, 0, 14)
	timerLabel.Size = UDim2.new(0, 220, 0, 52)
	timerLabel.BackgroundColor3 = Color3.fromRGB(35, 30, 60)
	timerLabel.Font = Enum.Font.FredokaOne
	timerLabel.TextSize = 34
	timerLabel.TextColor3 = Color3.new(1, 1, 1)
	timerLabel.Text = ""
	timerLabel.Visible = false
	timerLabel.Parent = gui
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 14)
	tc.Parent = timerLabel
	local ts = Instance.new("UIStroke")
	ts.Color = Color3.fromRGB(255, 200, 60)
	ts.Thickness = 3
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ts.Parent = timerLabel

	button.Activated:Connect(function()
		if joined then
			return
		end
		joined = true
		local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RaceJoin") :: RemoteEvent
		remote:FireServer()
		button.Text = "JOINED"
		button.BackgroundColor3 = Color3.fromRGB(110, 110, 130)
	end)
end

function RaceEventController:Init() end

function RaceEventController:Start()
	if not R.Enabled then
		return
	end
	build()
	RunService.RenderStepped:Connect(function()
		local state = ReplicatedStorage:GetAttribute("RaceState")
		local endsAt = ReplicatedStorage:GetAttribute("RaceEndsAt")
		local left = if type(endsAt) == "number" then math.max(0, endsAt - workspace:GetServerTimeNow()) else 0
		if state == "Open" then
			card.Visible = true
			title.Text = string.gsub(R.Ui.Open, "{map}", tostring(ReplicatedStorage:GetAttribute("RaceMapName") or ""))
			bar.Size = UDim2.new(math.clamp(left / R.JoinSeconds, 0, 1), 0, 1, 0)
			goLabel.Visible = false
		else
			card.Visible = false
			if state == "Idle" then
				joined = false
				button.Text = R.Ui.Join
				button.BackgroundColor3 = Color3.fromRGB(70, 200, 90)
			end
			if state == "Countdown" and joined then
				local n = math.clamp(math.ceil(left / R.CountTick), 1, 3)
				showCount(tostring(n), R.CountColors[n])
			elseif state == "Running" and joined and left > R.MaxRaceSeconds - 1.2 then
				showCount(R.Ui.Go, R.CountColors.Go)
			else
				goLabel.Visible = false
				lastShown = ""
			end
			timerLabel.Visible = state == "Running" and joined
			if timerLabel.Visible then
				local s = math.ceil(left)
				timerLabel.Text = string.format("⏱ %d:%02d", s // 60, s % 60)
				timerLabel.TextColor3 = if s <= 10 then Color3.fromRGB(255, 90, 90) else Color3.new(1, 1, 1)
			end
		end
	end)
end

return RaceEventController
