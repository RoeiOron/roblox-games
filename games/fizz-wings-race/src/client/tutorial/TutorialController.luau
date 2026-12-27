--!strict
-- First-join tutorial. Runs only while the saved flag tutorialDone is false.
--   Steps (Config.Tutorial.Steps) finish by themselves from the server state, in order:
--     Gate    left the main lobby (or shakes / launches >= 1)  "Step into the green LAUNCH LANE gate!"
--     Shake   shakes >= Config.Tutorial.ShakeTarget          "Click to shake your soda! (n/20)"
--     Pad     standing on a launch pad (or launches >= 1)     "Go to a LAUNCH PAD!"
--     Launch  launches >= 1                                   "Hold LAUNCH... release in the green!"
--     Bottle  Config.Tutorial.BottleToBuy is owned            "Shake 23/60 Fizz, then buy a bigger bottle!" (bottles cost Fizz)
--   A step that is already true when the tutorial starts is skipped (an old account finishes it at once, silently).
--   UI: MainHUD.Root.TutorialHint = a copy of HintLine placed under the NextGoal line (the rotating hint and the NextGoal
--   line stay where they are) + a SKIP button under it. A Beam from the character to the target part is the arrow.
--   Done / SKIP -> remote TutorialDone -> SettingsService saves profile.tutorialDone = true.
--   TutorialController.IsActive() -> boolean

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local TutorialController = { Priority = 64 }

local T = Config.Tutorial
local raceTutorial: () -> ()
local localPlayer = Players.LocalPlayer

local doneRemote: RemoteEvent
local active = false
local stepIndex = 1
local container: Frame? = nil
local label: TextLabel? = nil
local beam: Beam? = nil
local fromAttachment: Attachment? = nil
local toAttachment: Attachment? = nil
local beamConnection: RBXScriptConnection? = nil
local stateConnection: RBXScriptConnection? = nil
local target: BasePart? = nil
local advance: () -> () -- forward declaration (defined under Flow; the arrow loop calls it for the position-based Gate step)

-- State checks
local function onPad(): boolean
	local launchState = StateController.GetValue("launchState")
	return launchState == "pad" or launchState == "charging" or launchState == "flying"
end

local function ownsBottle(): boolean
	local bottles = StateController.GetValue("bottles")
	return type(bottles) == "table" and bottles[T.BottleToBuy] == true
end

local function shakes(): number
	return tonumber(StateController.GetValue("shakes")) or 0
end

local function launches(): number
	return tonumber(StateController.GetValue("launches")) or 0
end

local function leftLobby(): boolean
	local lobby = Config.Flight.Lobby
	local character = localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not lobby or not root then
		return false
	end
	return (root.Position - lobby.Center).Magnitude > T.LobbyRadius
end

-- true when step `id` is already done
local function stepDone(id: string): boolean
	if id == "Gate" then
		return shakes() >= 1 or launches() >= 1 or leftLobby() -- an old account is never sent to the gate
	elseif id == "Shake" then
		return shakes() >= T.ShakeTarget
	elseif id == "Pad" then
		return onPad() or launches() >= 1
	elseif id == "Launch" then
		return launches() >= 1
	elseif id == "Bottle" then
		return ownsBottle()
	end
	return true
end

local function clearBeam()
	if beamConnection then
		beamConnection:Disconnect()
		beamConnection = nil
	end
	for _, instance in ipairs({ beam, fromAttachment, toAttachment }) do
		if instance then
			instance:Destroy()
		end
	end
	beam, fromAttachment, toAttachment, target = nil, nil, nil, nil
end

local function destroyUi()
	clearBeam()
	if container then
		container:Destroy()
		container = nil
		label = nil
	end
end

local function refreshText()
	local step = T.Steps[stepIndex]
	if label and step then
		local done, total = math.min(shakes(), T.ShakeTarget), T.ShakeTarget
		if step.Id == "Bottle" then
			-- bottles cost Wins: show how many Wins of the price you have
			local bottle = Config.Bottles[T.BottleToBuy]
			total = if bottle then bottle.Price else total
			done = math.min(tonumber(StateController.GetValue("wins")) or 0, total)
		end
		label.Text = UiKit.Fill(step.Text, { done = Format.Number(done), total = Format.Number(total) })
	end
end

-- Flow
function TutorialController.IsActive(): boolean
	return active
end

function TutorialController.Finish(completed: boolean)
	if not active then
		return
	end
	active = false
	if stateConnection then
		stateConnection:Disconnect()
		stateConnection = nil
	end
	destroyUi()
	doneRemote:FireServer()
	if completed then
		PopupController.Toast(T.DoneText, "Good")
	end
	task.defer(function()
		local ok, tour: any = pcall(require, script.Parent.AreaTourController)
		if ok and tour then
			tour.Play()
		end
	end)
end

function advance()
	while active and T.Steps[stepIndex] and stepDone(T.Steps[stepIndex].Id) do
		stepIndex += 1
	end
	if not active then
		return
	end
	if not T.Steps[stepIndex] then
		TutorialController.Finish(stepIndex > 1 and container ~= nil)
		return
	end
	refreshText()
end

-- the new tutorial: "starting inside a 3 2 1 countdown like the race, then spawn in the main lobby,
-- then a free cam showing the lobby, level portals, training pads, launch lane (pointing) and Sky
-- Meadow, enjoy!". The server runs it (TutorialRaceService) and tells us the phase through the player
-- attribute TutorialPhase: "Countdown" (+ TutorialGoAt) -> 3-2-1-GO, "Tour" -> the camera tour.
local TR: any = require(ReplicatedStorage.Shared.settings.features.TourConfig).TutorialRace
local raceRunning = false

local function countdown()
	local R = Config.RaceEvent
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialCountdown"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 40
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	local title = Instance.new("TextLabel")
	title.AnchorPoint = Vector2.new(0.5, 0.5)
	title.Position = UDim2.fromScale(0.5, 0.3)
	title.Size = UDim2.fromOffset(520, 60)
	title.BackgroundTransparency = 1
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextStrokeTransparency = 0
	title.Text = TR.Title
	title.Parent = gui
	local big = Instance.new("TextLabel")
	big.AnchorPoint = Vector2.new(0.5, 0.5)
	big.Position = UDim2.fromScale(0.5, 0.45)
	big.Size = UDim2.fromOffset(360, 140)
	big.BackgroundTransparency = 1
	big.Font = Enum.Font.FredokaOne
	big.TextScaled = true
	big.Text = ""
	big.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 6
	stroke.Color = Color3.fromRGB(20, 20, 28)
	stroke.Parent = big
	local pop = Instance.new("UIScale")
	pop.Parent = big
	local tween = game:GetService("TweenService")
	local function show(text: string, color: Color3)
		big.Text = text
		big.TextColor3 = color
		pop.Scale = 1.6
		tween:Create(pop, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		local ok, sounds: any = pcall(require, script.Parent.SoundController)
		if ok and sounds and sounds.Play then
			pcall(sounds.Play, "Click")
		end
	end
	local goAt = tonumber(localPlayer:GetAttribute("TutorialGoAt"))
		or (workspace:GetServerTimeNow() + R.CountdownSeconds)
	local shown = 0
	while workspace:GetServerTimeNow() < goAt do
		local left = goAt - workspace:GetServerTimeNow()
		local n = math.clamp(math.ceil(left / R.CountTick), 1, 3)
		if n ~= shown then
			shown = n
			show(tostring(n), R.CountColors[n])
		end
		task.wait()
	end
	show(TR.Go, R.CountColors.Go)
	task.wait(0.9)
	gui:Destroy()
end

-- a frozen card with the WASD keys (joystick text on touch) before the race; returns when closed
local function wasdCard()
	local W = TR.Wasd
	local UIS = game:GetService("UserInputService")
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialWasd"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 41
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.Active = true
	dim.Parent = gui
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(420, 330)
	card.BackgroundColor3 = Color3.fromRGB(40, 44, 70)
	card.Parent = dim
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 22)
	local cs = Instance.new("UIStroke", card)
	cs.Thickness = 4
	cs.Color = Color3.fromRGB(255, 255, 255)
	local scale = Instance.new("UISizeConstraint", card)
	scale.MaxSize = Vector2.new(420, 330)
	local function label(text: string, y: number, h: number, size: number?): TextLabel
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, 0, 0, y)
		t.Size = UDim2.new(0.9, 0, 0, h)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = text
		t.Parent = card
		local st = Instance.new("UIStroke", t)
		st.Thickness = 2
		st.Color = Color3.fromRGB(20, 20, 28)
		return t
	end
	label(W.Title, 14, 40)
	local keys = Instance.new("Frame")
	keys.AnchorPoint = Vector2.new(0.5, 0)
	keys.Position = UDim2.new(0.5, 0, 0, 66)
	keys.Size = UDim2.fromOffset(210, 140)
	keys.BackgroundTransparency = 1
	keys.Parent = card
	local caps = {}
	local function cap(letter: string, x: number, y: number)
		local k = Instance.new("TextLabel")
		k.Position = UDim2.fromOffset(x, y)
		k.Size = UDim2.fromOffset(64, 64)
		k.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		k.Font = Enum.Font.FredokaOne
		k.TextSize = 38
		k.TextColor3 = Color3.fromRGB(40, 44, 70)
		k.Text = letter
		k.Parent = keys
		Instance.new("UICorner", k).CornerRadius = UDim.new(0, 12)
		local ks = Instance.new("UIStroke", k)
		ks.Thickness = 3
		ks.Color = Color3.fromRGB(120, 230, 120)
		caps[letter] = k
	end
	if touch then
		local stick = Instance.new("TextLabel")
		stick.AnchorPoint = Vector2.new(0.5, 0.5)
		stick.Position = UDim2.fromScale(0.5, 0.5)
		stick.Size = UDim2.fromOffset(130, 130)
		stick.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		stick.BackgroundTransparency = 0.3
		stick.Font = Enum.Font.FredokaOne
		stick.TextSize = 60
		stick.Text = "🕹️"
		stick.Parent = keys
		Instance.new("UICorner", stick).CornerRadius = UDim.new(1, 0)
	else
		cap("W", 73, 0)
		cap("A", 3, 72)
		cap("S", 73, 72)
		cap("D", 143, 72)
	end
	label(if touch then W.Touch else W.Keyboard, 214, 34)
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -14)
	button.Size = UDim2.fromOffset(200, 54)
	button.BackgroundColor3 = Color3.fromRGB(90, 210, 90)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = W.Button
	button.Parent = card
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 14)
	local bs = Instance.new("UIStroke", button)
	bs.Thickness = 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Color = Color3.fromRGB(30, 110, 30)
	local closed = false
	button.Activated:Connect(function()
		closed = true
	end)
	-- the pressed key lights up (a tiny "try it")
	local pressCon = UIS.InputBegan:Connect(function(input)
		local k = caps[input.KeyCode.Name]
		if k then
			k.BackgroundColor3 = Color3.fromRGB(120, 230, 120)
		end
	end)
	local releaseCon = UIS.InputEnded:Connect(function(input)
		local k = caps[input.KeyCode.Name]
		if k then
			k.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		end
	end)
	local started = os.clock()
	while not closed and os.clock() - started < W.AutoSeconds and gui.Parent do
		task.wait(0.05)
	end
	pressCon:Disconnect()
	releaseCon:Disconnect()
	gui:Destroy()
end

-- a frozen text card (TourConfig.TutorialRace.FlyCard / LoopCard): title, an optional key picture, a
-- few lines and a button; returns when it is closed (or after AutoSeconds)
local function infoCard(def: any)
	if not def then
		return
	end
	local UIS = game:GetService("UserInputService")
	local touch = UIS.TouchEnabled and not UIS.KeyboardEnabled
	local lines: { string } = if touch and def.TouchLines then def.TouchLines else def.Lines
	local vh = if def.Visual then 80 else 0
	local height = 62 + vh + 8 + #lines * 52 + 20 + 68
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialInfoCard"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 41
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	local dim = Instance.new("Frame")
	dim.Size = UDim2.fromScale(1, 1)
	dim.BackgroundColor3 = Color3.new(0, 0, 0)
	dim.BackgroundTransparency = 0.45
	dim.Active = true
	dim.Parent = gui
	local card = Instance.new("Frame")
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Size = UDim2.fromOffset(440, height)
	card.BackgroundColor3 = Color3.fromRGB(40, 44, 70)
	card.Parent = dim
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 22)
	local cs = Instance.new("UIStroke", card)
	cs.Thickness = 4
	cs.Color = Color3.fromRGB(255, 255, 255)
	local fit = Instance.new("UIScale", card) -- small phones: shrink the whole card, never above 1
	local function refit()
		local s = math.min(1, gui.AbsoluteSize.X / 480, gui.AbsoluteSize.Y / (height + 40))
		fit.Scale = math.max(0.5, s)
	end
	refit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	local function label(text: string, y: number, h: number): TextLabel
		local t = Instance.new("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, 0, 0, y)
		t.Size = UDim2.new(0.92, 0, 0, h)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextWrapped = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = text
		t.Parent = card
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 28
		limit.Parent = t
		local st = Instance.new("UIStroke", t)
		st.Thickness = 2
		st.Color = Color3.fromRGB(20, 20, 28)
		return t
	end
	label(def.Title, 14, 40)
	if def.Visual then
		local key = Instance.new("TextLabel")
		key.AnchorPoint = Vector2.new(0.5, 0)
		key.Position = UDim2.new(0.5, 0, 0, 62)
		key.Size = if touch then UDim2.fromOffset(76, 76) else UDim2.fromOffset(140, 66)
		key.BackgroundColor3 = Color3.fromRGB(245, 245, 250)
		key.Font = Enum.Font.FredokaOne
		key.TextSize = if touch then 40 else 34
		key.TextColor3 = Color3.fromRGB(40, 44, 70)
		key.Text = if touch then "🚀" else "CTRL"
		key.Parent = card
		Instance.new("UICorner", key).CornerRadius = if touch then UDim.new(1, 0) else UDim.new(0, 12)
		local ks = Instance.new("UIStroke", key)
		ks.Thickness = 3
		ks.Color = Color3.fromRGB(120, 230, 120)
	end
	for i, line in ipairs(lines) do
		label(line, 62 + vh + 8 + (i - 1) * 52, 48)
	end
	local button = Instance.new("TextButton")
	button.AnchorPoint = Vector2.new(0.5, 1)
	button.Position = UDim2.new(0.5, 0, 1, -14)
	button.Size = UDim2.fromOffset(200, 54)
	button.BackgroundColor3 = Color3.fromRGB(90, 210, 90)
	button.Font = Enum.Font.FredokaOne
	button.TextScaled = true
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Text = def.Button
	button.Parent = card
	Instance.new("UICorner", button).CornerRadius = UDim.new(0, 14)
	local bs = Instance.new("UIStroke", button)
	bs.Thickness = 3
	bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bs.Color = Color3.fromRGB(30, 110, 30)
	local closed = false
	button.Activated:Connect(function()
		closed = true
	end)
	local started = os.clock()
	while not closed and os.clock() - started < def.AutoSeconds and gui.Parent do
		task.wait(0.05)
	end
	gui:Destroy()
end

-- an arrow (beam from you + a bouncing marker over the target) and a line of text, one step at a time
-- (TourConfig.TutorialRace.Guide)
local function guide()
	local steps = TR.Guide
	if not steps then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "TutorialGuide"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 30
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	local text = Instance.new("TextLabel")
	text.AnchorPoint = Vector2.new(0.5, 0)
	text.Position = UDim2.new(0.5, 0, 0, 160) -- under the HUD hint line
	text.Size = UDim2.new(0.8, 0, 0, 44)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.TextColor3 = TR.GuideColor
	text.Parent = gui
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = 36
	limit.Parent = text
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.fromRGB(20, 20, 28)
	stroke.Parent = text
	for _, step in ipairs(steps) do
		local target: Instance? = workspace
		for _, name in ipairs(step.Target) do
			target = target and target:FindFirstChild(name)
		end
		if not (target and target:IsA("BasePart")) then
			continue
		end
		local part = target :: BasePart
		text.Text = step.Text
		local to = Instance.new("Attachment")
		to.Name = "GuideTo"
		to.Position = Vector3.new(0, part.Size.Y / 2 + 2, 0)
		to.Parent = part
		local marker = Instance.new("BillboardGui")
		marker.Name = "GuideMarker"
		marker.Size = UDim2.fromOffset(90, 90)
		marker.AlwaysOnTop = true
		marker.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 10, 0)
		marker.Adornee = part
		marker.Parent = gui
		local arrow = Instance.new("TextLabel")
		arrow.Size = UDim2.fromScale(1, 1)
		arrow.BackgroundTransparency = 1
		arrow.Font = Enum.Font.FredokaOne
		arrow.TextScaled = true
		arrow.TextColor3 = TR.GuideColor
		arrow.TextStrokeTransparency = 0
		arrow.Text = TR.GuideArrow
		arrow.Parent = marker
		local from: Attachment? = nil
		local beam: Beam? = nil
		local started = os.clock()
		local inside = 0
		local last = os.clock()
		while os.clock() - started < step.MaxSeconds do
			task.wait()
			local now = os.clock()
			local dt = now - last
			last = now
			marker.StudsOffsetWorldSpace = Vector3.new(0, part.Size.Y / 2 + 10 + math.abs(math.sin(now * 4)) * 3, 0)
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				if not from or from.Parent ~= root then
					if from then
						from:Destroy()
					end
					from = Instance.new("Attachment")
					from.Name = "GuideFrom"
					from.Parent = root
					beam = Instance.new("Beam")
					beam.Attachment0 = from
					beam.Attachment1 = to
					beam.Color = ColorSequence.new(TR.GuideColor)
					beam.Width0 = 1.6
					beam.Width1 = 1.6
					beam.FaceCamera = true
					beam.LightEmission = 1
					beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
					beam.TextureMode = Enum.TextureMode.Wrap
					beam.TextureLength = 4
					beam.TextureSpeed = 2
					beam.Parent = from
				end
				local flat = Vector3.new(root.Position.X - part.Position.X, 0, root.Position.Z - part.Position.Z)
				if flat.Magnitude <= step.Radius then
					inside += dt
				else
					inside = 0
				end
				-- the portal sends you away: far from the lobby = done
				local far = (root.Position - part.Position).Magnitude > 600
				if inside >= step.HoldSeconds and (flat.Magnitude <= step.Radius or far) then
					break
				end
				if far then
					break
				end
			end
		end
		if from then
			from:Destroy()
		end
		to:Destroy()
		marker:Destroy()
		local ok, sounds: any = pcall(require, script.Parent.SoundController)
		if ok and sounds and sounds.Play then
			pcall(sounds.Play, "Click")
		end
	end
	gui:Destroy()
	PopupController.Toast(TR.GuideDone, "Good")
end

-- the server already put us on the race start (TutorialPhase "Intro"); WASD card -> "ready" ->
-- 3-2-1-GO -> race -> back on the lobby spawn (the server saves tutorialDone; no tour any more)
raceTutorial = function()
	if raceRunning or active then
		return
	end
	raceRunning = true
	local raced = false
	local function onPhase()
		local phase = localPlayer:GetAttribute("TutorialPhase")
		if phase == "Countdown" then
			task.spawn(countdown)
		elseif phase == "Racing" then
			raced = true
		elseif phase == nil and raced then
			raceRunning = false
			raced = false
			task.delay(
				1,
				function() -- back on the spawn: the 4-line card (18:15), then the training pad, then the portal
					infoCard(TR.LoopCard)
					guide()
				end
			)
		end
	end
	local connection = localPlayer:GetAttributeChangedSignal("TutorialPhase"):Connect(onPhase)
	task.spawn(function()
		local started = os.clock()
		while raceRunning and os.clock() - started < 180 do
			task.wait(1)
		end
		raceRunning = false
		connection:Disconnect()
	end)
	wasdCard()
	infoCard(TR.FlyCard) -- how to steer + boost, then the countdown
	doneRemote:FireServer("ready") -- the server starts the countdown (TutorialRaceService)
end

function TutorialController:Init()
	doneRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TutorialDone") :: RemoteEvent
end

function TutorialController:Start()
	task.spawn(function()
		StateController.WaitForLoad()
		local loading: any = require(script.Parent.Parent.ui.LoadingController)
		while not loading.IsDone() do
			task.wait(0.25)
		end
		task.wait(T.StartDelaySeconds)
		if StateController.GetValue("tutorialDone") ~= true then
			raceTutorial() -- WASD card + the race start (the old step hints, begin, and the tour are no longer used)
		end
	end)
	-- /tutorial (admin) sets the flag back to false: the tutorial can be replayed without rejoining
	StateController.Changed:Connect(function(changed, state)
		if changed.tutorialDone and state.tutorialDone == false and not active then
			task.defer(raceTutorial)
		end
	end)
end

return TutorialController
