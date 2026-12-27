--!strict
-- Lane air minigame (client): draws this player's own coins (small soda icon) and multiplier rings, plays the pick-up
-- feedback, and sends the steer axis (A/D, arrows, thumbstick, or two big buttons on touch screens, bottom corners).
-- The server decides every pick-up (LaunchService.collectAir); this script only draws and reports the steer axis.
-- Numbers: Shared.LaneConfig.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local LC: any = require(ReplicatedStorage.Shared.settings.features.LaneConfig)
local StateController = require(script.Parent.Parent.state.StateController)

local LaneAirController = { Priority = 97 }

local localPlayer = Players.LocalPlayer
local steerRemote: RemoteEvent
local airRemote: RemoteEvent

local folder: Folder? = nil
local coinParts: { [number]: BasePart } = {}
local ringParts: { [number]: BasePart } = {}
local counter: TextLabel? = nil
local banner: TextLabel? = nil
local gui: ScreenGui? = nil
local leftHeld, rightHeld = false, false
local touchAxis = 0
local lastSent = 0
local active = false
local totalCoins = 0

local function axis(): number
	local value = (if rightHeld then 1 else 0) - (if leftHeld then 1 else 0)
	if value == 0 then
		value = touchAxis
	end
	return value
end

local function send(force: boolean?)
	if not active then
		return
	end
	local value = axis()
	if force or value ~= lastSent then
		lastSent = value
		steerRemote:FireServer(value)
	end
end

local function clearAll()
	active = false
	if folder then
		folder:Destroy()
		folder = nil
	end
	table.clear(coinParts)
	table.clear(ringParts)
	if gui then
		gui:Destroy()
		gui = nil
	end
	counter, banner = nil, nil
	leftHeld, rightHeld, touchAxis = false, false, 0
	lastSent = 0
	ContextActionService:UnbindAction("LaneSteerLeft")
	ContextActionService:UnbindAction("LaneSteerRight")
end

local function makeLabel(parent: Instance, text: string, size: UDim2, position: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = textSize
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = parent
	return label
end

local function buildGui(total: number)
	local screen = Instance.new("ScreenGui")
	screen.Name = "LaneAirUI"
	screen.ResetOnSpawn = false
	screen.DisplayOrder = 12
	screen.Parent = localPlayer:WaitForChild("PlayerGui")
	gui = screen
	-- top edge: coin counter and ring banner (the centre of the screen stays empty)
	counter = makeLabel(screen, `🥤 0/{total}`, UDim2.fromOffset(220, 40), UDim2.new(0.5, 0, 0, 70), 30)
	banner = makeLabel(screen, "", UDim2.fromOffset(320, 44), UDim2.new(0.5, 0, 0, 112), 34)
	banner.TextColor3 = Color3.fromRGB(255, 220, 60)
	if UserInputService.TouchEnabled then
		for _, side in ipairs({ -1, 1 }) do
			local button = Instance.new("TextButton")
			button.Size = UDim2.fromOffset(96, 96)
			button.AnchorPoint = Vector2.new(0.5, 1)
			button.Position = UDim2.new(if side < 0 then 0.14 else 0.86, 0, 1, -40)
			button.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			button.BackgroundTransparency = 0.6
			button.BorderSizePixel = 0
			button.Font = Enum.Font.FredokaOne
			button.TextSize = 54
			button.TextColor3 = Color3.new(1, 1, 1)
			button.Text = if side < 0 then "<" else ">"
			button.AutoButtonColor = false
			button.Parent = screen
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(1, 0)
			corner.Parent = button
			button.InputBegan:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					touchAxis = side
					send()
				end
			end)
			button.InputEnded:Connect(function(input)
				if
					input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
				then
					if touchAxis == side then
						touchAxis = 0
						send()
					end
				end
			end)
		end
	end
end

local function spawnCoin(spec: any, radius: number)
	local coin = Instance.new("Part")
	coin.Name = "LaneCoin"
	coin.Shape = Enum.PartType.Ball
	coin.Size = Vector3.new(radius * 0.7, radius * 0.7, radius * 0.7)
	coin.Material = Enum.Material.Neon
	coin.Color = Color3.fromRGB(255, 190, 40)
	coin.Anchored = true
	coin.CanCollide = false
	coin.CanQuery = false
	coin.CanTouch = false
	coin.CastShadow = false
	coin.Position = spec.pos
	coin.Parent = folder
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(56, 56)
	billboard.AlwaysOnTop = false
	billboard.MaxDistance = 600
	billboard.Parent = coin
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 1)
	icon.Text = "🥤"
	icon.TextScaled = true
	icon.Parent = billboard
	coinParts[spec.id] = coin
end

local function spawnRing(spec: any, radius: number, direction: Vector3)
	local ring = Instance.new("Part")
	ring.Name = "LaneRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(1.2, radius * 2, radius * 2)
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(80, 220, 255)
	ring.Transparency = 0.45
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.CFrame = CFrame.lookAt(spec.pos, spec.pos + direction) * CFrame.Angles(0, math.rad(90), 0)
	ring.Parent = folder
	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromOffset(120, 50)
	billboard.StudsOffset = Vector3.new(0, radius + 4, 0)
	billboard.MaxDistance = 900
	billboard.Parent = ring
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = Color3.fromRGB(255, 255, 255)
	text.TextStrokeTransparency = 0.2
	text.Text = `x{spec.mult}`
	text.Parent = billboard
	ringParts[spec.id] = ring
end

local function onAir(data: any)
	if type(data) ~= "table" then
		return
	end
	if data.kind == "Start" then
		clearAll()
		active = true
		folder = Instance.new("Folder")
		folder.Name = "LaneAirFx"
		folder.Parent = workspace
		for _, coin in ipairs(data.coins) do
			spawnCoin(coin, data.coinRadius)
		end
		for _, ring in ipairs(data.rings) do
			spawnRing(ring, data.ringRadius, data.direction)
		end
		totalCoins = #data.coins
		buildGui(totalCoins)
		ContextActionService:BindAction("LaneSteerLeft", function(_, state)
			leftHeld = state == Enum.UserInputState.Begin
			send()
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.A, Enum.KeyCode.Left)
		ContextActionService:BindAction("LaneSteerRight", function(_, state)
			rightHeld = state == Enum.UserInputState.Begin
			send()
			return Enum.ContextActionResult.Pass
		end, false, Enum.KeyCode.D, Enum.KeyCode.Right)
	elseif data.kind == "Coin" then
		local coin = coinParts[data.id]
		if coin then
			coin:Destroy()
			coinParts[data.id] = nil
		end
		if counter then
			counter.Text = `🥤 {data.n}/{totalCoins}`
		end
	elseif data.kind == "Ring" then
		local ring = ringParts[data.id]
		if ring then
			ring.Color = Color3.fromRGB(255, 220, 60)
			ring.Transparency = 0.8
		end
		if banner then
			banner.Text = (string.gsub(LC.Ui.Ring, "{mult}", tostring(data.mult)))
		end
	elseif data.kind == "End" then
		task.delay(1.2, clearAll)
	end
end

function LaneAirController:Init()
	steerRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LaneSteer") :: RemoteEvent
	airRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("LaneAir") :: RemoteEvent
end

function LaneAirController:Start()
	airRemote.OnClientEvent:Connect(onAir)
	-- thumbstick steer + safety: if the flight state is gone, drop everything
	RunService.Heartbeat:Connect(function()
		if not active then
			return
		end
		local state = StateController.GetValue("launchState")
		if state ~= "flying" and state ~= "landed" then
			clearAll()
			return
		end
		local stick = 0
		for _, gamepad in ipairs(UserInputService:GetConnectedGamepads()) do
			for _, input in ipairs(UserInputService:GetGamepadState(gamepad)) do
				if input.KeyCode == Enum.KeyCode.Thumbstick1 and math.abs(input.Position.X) > 0.25 then
					stick = math.sign(input.Position.X)
				end
			end
		end
		if stick ~= 0 and not leftHeld and not rightHeld and touchAxis == 0 then
			touchAxis = stick
			send()
		elseif stick == 0 and touchAxis ~= 0 and not UserInputService.TouchEnabled then
			touchAxis = 0
			send()
		end
	end)
end

return LaneAirController
