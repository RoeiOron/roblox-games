--!strict
-- Free-camera tour of the three areas (racing area, launch lane, Sky Meadow) with a short caption each.
-- Played once by TutorialController.Finish for accounts that just did the tutorial. Stops: Shared.TourConfig.
-- Captions sit at the bottom edge, the centre stays empty. SKIP restores the camera at once.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local tour: any = require(ReplicatedStorage.Shared.settings.features.TourConfig)

local AreaTourController = { Priority = 96 }

local playing = false

function AreaTourController.IsPlaying(): boolean
	return playing
end

function AreaTourController.Play()
	if playing then
		return
	end
	playing = true
	local camera = workspace.CurrentCamera
	local player = Players.LocalPlayer
	local skipped = false

	local gui = Instance.new("ScreenGui")
	gui.Name = "AreaTour"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 30
	gui.Parent = player:WaitForChild("PlayerGui")

	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 1)
	card.Position = UDim2.new(0.5, 0, 1, -40)
	card.Size = UDim2.new(0.8, 0, 0, 110)
	card.BackgroundColor3 = Color3.fromRGB(30, 26, 55)
	card.BackgroundTransparency = 0.1
	card.BorderSizePixel = 0
	card.Parent = gui
	local cap = Instance.new("UISizeConstraint")
	cap.MaxSize = Vector2.new(560, 110)
	cap.Parent = card
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = card
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.new(0, 14, 0, 8)
	title.Size = UDim2.new(1, -28, 0, 36)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 210, 70)
	title.Parent = card
	local body = Instance.new("TextLabel")
	body.BackgroundTransparency = 1
	body.Position = UDim2.new(0, 14, 0, 48)
	body.Size = UDim2.new(1, -28, 0, 52)
	body.Font = Enum.Font.FredokaOne
	body.TextScaled = true
	body.TextWrapped = true
	body.TextColor3 = Color3.new(1, 1, 1)
	body.Parent = card

	local skip = Instance.new("TextButton")
	skip.AnchorPoint = Vector2.new(1, 0)
	skip.Position = UDim2.new(1, -16, 0, 16)
	skip.Size = UDim2.fromOffset(90, 40)
	skip.BackgroundColor3 = Color3.fromRGB(70, 65, 100)
	skip.BorderSizePixel = 0
	skip.Font = Enum.Font.FredokaOne
	skip.TextSize = 20
	skip.TextColor3 = Color3.new(1, 1, 1)
	skip.Text = tour.SkipText
	skip.Parent = gui
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 10)
	sc.Parent = skip
	skip.Activated:Connect(function()
		skipped = true
	end)

	-- a clean view: every other ScreenGui is hidden during the tour and comes back after it
	local hidden: { ScreenGui } = {}
	for _, other in ipairs(player.PlayerGui:GetChildren()) do
		if other:IsA("ScreenGui") and other ~= gui and other.Enabled then
			other.Enabled = false
			table.insert(hidden, other)
		end
	end
	local previous = camera.CameraType
	camera.CameraType = Enum.CameraType.Scriptable
	for index, stop in ipairs(tour.Stops) do
		if skipped then
			break
		end
		title.Text = stop.Title
		body.Text = stop.Text
		-- Point: a big bouncing arrow over a spot (the launch lane is only pointed at)
		local arrow: BasePart? = nil
		if stop.Point then
			local a = Instance.new("Part")
			a.Name = "TourArrow"
			a.Anchored = true
			a.CanCollide = false
			a.CanQuery = false
			a.CanTouch = false
			a.Transparency = 1
			a.Size = Vector3.new(1, 1, 1)
			a.Position = stop.Point
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.fromOffset(140, 140)
			bb.AlwaysOnTop = true
			bb.StudsOffsetWorldSpace = Vector3.new(0, 12, 0)
			bb.Parent = a
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Size = UDim2.fromScale(1, 1)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.Text = "⬇"
			t.TextColor3 = Color3.fromRGB(255, 220, 60)
			t.TextStrokeTransparency = 0
			t.Parent = bb
			a.Parent = workspace
			arrow = a
			task.spawn(function()
				while a.Parent do
					bb.StudsOffsetWorldSpace = Vector3.new(0, 12 + math.sin(os.clock() * 6) * 3, 0)
					task.wait()
				end
			end)
		end
		local goal = CFrame.lookAt(stop.From, stop.Look)
		if index == 1 then
			camera.CFrame = goal
		else
			local tween = TweenService:Create(
				camera,
				TweenInfo.new(tour.MoveSeconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
				{ CFrame = goal }
			)
			tween:Play()
			local t0 = os.clock()
			while os.clock() - t0 < tour.MoveSeconds and not skipped do
				task.wait(0.1)
			end
			tween:Cancel()
			camera.CFrame = goal
		end
		local t1 = os.clock()
		while os.clock() - t1 < tour.StopSeconds and not skipped do
			task.wait(0.1)
		end
		if arrow then
			arrow:Destroy()
		end
	end
	camera.CameraType = if previous == Enum.CameraType.Scriptable then Enum.CameraType.Custom else previous
	for _, other in ipairs(hidden) do
		if other.Parent then
			other.Enabled = true
		end
	end
	gui:Destroy()
	playing = false
end

function AreaTourController:Init() end
function AreaTourController:Start() end

return AreaTourController
