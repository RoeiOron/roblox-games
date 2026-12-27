--!strict
-- Short loading cover with the game title. Built first (Priority 0), fades out when
--   * the first state from the server arrived, AND
--   * the key assets are preloaded with ContentProvider:PreloadAsync (HUD, pet models, sound ids), AND
--   * Config.Loading.MinSeconds passed (no flicker), or at the latest after Config.Loading.MaxSeconds.
--   LoadingController.IsDone() -> boolean        LoadingController.Done  Signal()

local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Signal = require(ReplicatedStorage.Shared.logic.Signal)
local StateController = require(script.Parent.Parent.state.StateController)

local LoadingController = { Priority = 0 }
LoadingController.Done = Signal.new()

local L = Config.Loading
local STYLE = Config.UiStyle
local localPlayer = Players.LocalPlayer

local done = false
local gui: ScreenGui? = nil

function LoadingController.IsDone(): boolean
	return done
end

local function label(parent: Instance, text: string, size: number, position: UDim2): TextLabel
	local item = Instance.new("TextLabel")
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Position = position
	item.Size = UDim2.new(1, -40, 0, size + 16)
	item.BackgroundTransparency = 1
	item.FontFace = Font.new(STYLE.Font)
	item.TextColor3 = STYLE.TextColor
	item.TextSize = size
	item.TextWrapped = true
	item.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness + 1
	stroke.Parent = item
	item.Parent = parent
	return item
end

local function buildCover(): ScreenGui
	local cover = Instance.new("ScreenGui")
	cover.Name = "LoadingUI"
	cover.ResetOnSpawn = false
	cover.IgnoreGuiInset = true
	cover.DisplayOrder = 1000
	cover.ScreenInsets = Enum.ScreenInsets.None
	local background = Instance.new("Frame")
	background.Name = "Cover"
	background.Size = UDim2.fromScale(1, 1)
	background.BackgroundColor3 = L.Background
	background.BorderSizePixel = 0
	background.Active = true -- sinks taps while loading
	background.Parent = cover
	label(background, L.Title, L.TitleSize, UDim2.fromScale(0.5, 0.45))
	label(background, L.Tagline, L.TaglineSize, UDim2.fromScale(0.5, 0.45) + UDim2.fromOffset(0, L.TitleSize))
	cover.Parent = localPlayer:WaitForChild("PlayerGui")
	return cover
end

-- Key assets: the HUD, the pet models and the sound ids from Config.Sounds (built-in rbxasset:// sounds are already local)
local function preloadList(): { any }
	local list: { any } = {}
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local hud = playerGui:FindFirstChild("MainHUD")
	if hud then
		table.insert(list, hud)
	end
	local pets = ReplicatedStorage:FindFirstChild("PetModels")
	if pets then
		table.insert(list, pets)
	end
	-- sounds go in as Sound instances: a bare "rbxassetid://" string is fetched as an image ("Asset type does not match")
	for _, value in pairs(Config.Sounds) do
		local id: string? = nil
		if type(value) == "number" and value > 0 then
			id = "rbxassetid://" .. tostring(value)
		elseif type(value) == "string" and string.sub(value, 1, 13) == "rbxassetid://" then
			id = value
		end
		if id then
			local sound = Instance.new("Sound")
			sound.SoundId = id
			table.insert(list, sound)
		end
	end
	return list
end

local function preload(): ()
	local list = preloadList()
	local pending = 0
	local batch: { any } = {}
	local function flush()
		if #batch == 0 then
			return
		end
		local current = batch
		batch = {}
		pending += 1
		task.spawn(function()
			pcall(ContentProvider.PreloadAsync, ContentProvider, current)
			pending -= 1
		end)
	end
	for _, item in ipairs(list) do
		table.insert(batch, item)
		if #batch >= L.PreloadBatch then
			flush()
		end
	end
	flush()
	while pending > 0 do
		task.wait(0.1)
	end
end

-- when the cover goes and you stand at the lobby spawn: the camera looks along the Portal Line toward the trophy, a little down
-- (Config.Loading.SpawnAim; the default camera looked 15 degrees down at the grass). The Custom camera keeps the new direction.
local function aimAtSpawn()
	local A = L.SpawnAim
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = workspace.CurrentCamera
	local courses = workspace:FindFirstChild("FlightCourses")
	local lobby = courses and courses:FindFirstChild("MainLobby")
	local spawn = lobby and lobby:FindFirstChild("MainSpawn")
	if not (A and character and root and root:IsA("BasePart") and camera and spawn and spawn:IsA("BasePart")) then
		return
	end
	if camera.CameraType ~= Enum.CameraType.Custom or (root.Position - spawn.Position).Magnitude > A.Radius then
		return
	end
	local head = character:FindFirstChild("Head")
	local focus = if head and head:IsA("BasePart") then head.Position else root.Position + Vector3.new(0, 1.5, 0)
	local zoom = math.clamp((camera.CFrame.Position - focus).Magnitude, 8, 20)
	local flat = spawn.CFrame.LookVector * Vector3.new(1, 0, 1)
	if flat.Magnitude < 0.1 then
		return
	end
	local pitch = math.rad(A.Pitch)
	local look = flat.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
	camera.CFrame = CFrame.lookAt(focus - look * zoom, focus)
end

local function finish()
	if done then
		return
	end
	done = true
	local cover = gui
	pcall(aimAtSpawn)
	LoadingController.Done:Fire()
	if not cover then
		return
	end
	local background = cover:FindFirstChild("Cover")
	local info = TweenInfo.new(L.FadeSeconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	if background and background:IsA("Frame") then
		background.Active = false
		TweenService:Create(background, info, { BackgroundTransparency = 1 }):Play()
		for _, descendant in ipairs(background:GetDescendants()) do
			if descendant:IsA("TextLabel") then
				TweenService:Create(descendant, info, { TextTransparency = 1 }):Play()
			elseif descendant:IsA("UIStroke") then
				TweenService:Create(descendant, info, { Transparency = 1 }):Play()
			end
		end
	end
	task.delay(L.FadeSeconds + 0.1, function()
		cover:Destroy()
	end)
	gui = nil
end

function LoadingController:Init()
	gui = buildCover()
end

function LoadingController:Start()
	local started = os.clock()
	local ready = false
	task.spawn(function()
		StateController.WaitForLoad()
		preload()
		ready = true
	end)
	task.spawn(function()
		while not done do
			local elapsed = os.clock() - started
			if (ready and elapsed >= L.MinSeconds) or elapsed >= L.MaxSeconds then
				finish()
				return
			end
			task.wait(0.1)
		end
	end)
end

return LoadingController
