--!strict
-- Client side of shaking. Sends intents only; the server decides every number.
--   * the HUD SHAKE button (HudController calls BindButton: press = 1 shake, hold = repeat) or the gamepad action -> Shake remote.
--     Clicking / tapping the world does NOT shake any more; AUTO is server driven
--     (not on a launch pad)
--   * the bottle in the right hand jumps (tween of its weld offset) and sprays fizz (ParticleEmitter on the
--     "Nozzle" attachment) with a rate that grows with the shake streak
--   * "+N Fizz" popups are handed to PopupController (batched there); N = Fizz the server really added
--   * AUTO is the HUD's AUTO button (HudController); toasts are PopupController
--   * the CoreGui backpack is hidden (the bottle is a Model, not a Tool)
--   * the bottle jumps around where it rests: the weld attribute BaseC0 (BottleService: the size levels move it from the hand to
--     beside you); ShakeController.IsShaking() tells BottleFxController not to tremble it in the middle of a jump

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Zones = require(ReplicatedStorage.Shared.logic.Zones)
local PopupController = require(script.Parent.Parent.ui.PopupController)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)

local ShakeController = { Priority = 50 }

local FX = Config.ShakeFx
local HOLD = Config.BottleHold

local localPlayer = Players.LocalPlayer
local shakeRemote: RemoteEvent

-- bottle in hand
local currentModel: Model? = nil
local weld: Weld? = nil
local baseC0 = CFrame.new()
local emitter: ParticleEmitter? = nil
local shakeTween: Tween? = nil
local side = 1 -- alternates every shake so the bottle jiggles up/down
local baseWatch: RBXScriptConnection? = nil -- the weld's BaseC0 attribute (size levels move the bottle)

-- inflating bottles: parts tagged Inflate=true swell sideways, welds named InflateWeld move outward
type InflatePart = { part: BasePart, size: Vector3, mesh: SpecialMesh?, scale: Vector3 }
type InflateWeld = { weld: Weld, c0: CFrame }
local inflateParts: { InflatePart } = {}
local inflateWelds: { InflateWeld } = {}
local inflateScanned = false -- scanned lazily on the first shake: joints can replicate after the model

-- streak and input
local streak = 0
local lastShakeAt = -math.huge
local idleToken = 0
local lastSentAt = -math.huge
local lastFizz = 0
local lastShakes = 0

-- Helpers
local function rootPart(): BasePart?
	local character = localPlayer.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Bottle in hand: animation + fizz
-- where the bottle rests now (BottleService sets the weld attribute BaseC0 with every size level)
local function restC0(handWeld: Weld): CFrame
	local base = handWeld:GetAttribute("BaseC0")
	return if typeof(base) == "CFrame" then base else baseC0
end

local function unbindBottle()
	if baseWatch then
		baseWatch:Disconnect()
		baseWatch = nil
	end
	currentModel = nil
	table.clear(inflateParts)
	table.clear(inflateWelds)
	inflateScanned = false
	weld = nil
	emitter = nil
	if shakeTween then
		shakeTween:Cancel()
		shakeTween = nil
	end
end

local function bindBottle(model: Model)
	if currentModel == model then
		return
	end
	local handle = model:WaitForChild("Handle", 5)
	local handWeld = handle and handle:WaitForChild(HOLD.WeldName, 5)
	if not (handle and handWeld and handWeld:IsA("Weld")) or model.Parent == nil then
		return
	end
	unbindBottle()
	currentModel = model
	weld = handWeld :: Weld
	baseC0 = (handWeld :: Weld).C0
	baseWatch = (handWeld :: Weld):GetAttributeChangedSignal("BaseC0"):Connect(function()
		-- a new size level: stop a jump that would end at the old rest and snap to the new one
		local w = weld
		if w and w.Parent and not w:GetAttribute("Hugged") then
			if shakeTween then
				shakeTween:Cancel()
				shakeTween = nil
			end
			w.C0 = restC0(w)
		end
	end)

	local nozzle = handle:FindFirstChild("Nozzle")
	if nozzle and nozzle:IsA("Attachment") then
		local particles = Instance.new("ParticleEmitter")
		particles.Texture = FX.ParticleTexture
		particles.Color = FX.ParticleColor
		particles.Lifetime = FX.ParticleLifetime
		particles.Speed = FX.ParticleSpeed
		particles.Size = NumberSequence.new(FX.ParticleSize)
		particles.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		particles.SpreadAngle = Vector2.new(FX.ParticleSpread, FX.ParticleSpread)
		particles.EmissionDirection = Enum.NormalId.Top
		particles.LightEmission = 0.6
		particles.Rate = 0
		particles.Enabled = false
		particles.Parent = nozzle
		emitter = particles
	end
end

local function scanInflate()
	inflateScanned = true
	local model = currentModel
	if not model then
		return
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("Inflate") == true then
			local mesh = d:FindFirstChildOfClass("SpecialMesh")
			table.insert(
				inflateParts,
				{ part = d, size = d.Size, mesh = mesh, scale = if mesh then mesh.Scale else Vector3.one }
			)
		elseif d:IsA("Weld") and d.Name == "InflateWeld" then
			table.insert(inflateWelds, { weld = d, c0 = d.C0 })
		end
	end
end

-- alpha 0..1 -> width factor 1 + InflateMax * alpha (height unchanged). Cylinders run along X, so Y/Z are the width.
local function setInflate(alpha: number, seconds: number)
	if not inflateScanned then
		scanInflate()
	end
	if #inflateParts == 0 and #inflateWelds == 0 then
		return
	end
	local k = 1 + FX.InflateMax * alpha
	local info = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for _, item in ipairs(inflateParts) do
		if item.part.Parent then
			if item.mesh then
				TweenService
					:Create(item.mesh, info, { Scale = Vector3.new(item.scale.X * k, item.scale.Y, item.scale.Z * k) })
					:Play()
			else
				TweenService
					:Create(item.part, info, { Size = Vector3.new(item.size.X, item.size.Y * k, item.size.Z * k) })
					:Play()
			end
		end
	end
	for _, item in ipairs(inflateWelds) do
		if item.weld.Parent then
			local p = item.c0.Position
			local target = CFrame.new(p.X * k, p.Y, p.Z * k) * item.c0.Rotation
			TweenService:Create(item.weld, info, { C0 = target }):Play()
		end
	end
end

local function bindCharacter(character: Model)
	unbindBottle()
	character.ChildAdded:Connect(function(child)
		if child.Name == HOLD.ModelName and child:IsA("Model") then
			task.spawn(bindBottle, child)
		end
	end)
	character.ChildRemoved:Connect(function(child)
		if child == currentModel then
			unbindBottle()
		end
	end)
	local existing = character:FindFirstChild(HOLD.ModelName)
	if existing and existing:IsA("Model") then
		task.spawn(bindBottle, existing)
	end
end

-- Visual feedback for `count` shakes (the bottle jumps once, the fizz follows the streak).
local function showShake(count: number)
	local now = os.clock()
	if now - lastShakeAt > FX.StreakWindow then
		streak = 0
	end
	lastShakeAt = now
	streak += count
	setInflate(math.clamp(streak / FX.StreakMax, 0, 1), FX.InflateSeconds)

	local handWeld = weld
	if handWeld and handWeld.Parent and not handWeld:GetAttribute("Hugged") then
		side = -side
		if shakeTween then
			shakeTween:Cancel()
		end
		local rest = restC0(handWeld)
		handWeld.C0 = rest * CFrame.new(FX.ShakeOffset * side) * CFrame.Angles(FX.ShakeTilt * side, 0, 0)
		local tween = TweenService:Create(
			handWeld,
			TweenInfo.new(FX.ShakeSeconds, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ C0 = rest }
		)
		shakeTween = tween
		tween:Play()
	end

	SoundController.Shake()

	local particles = emitter
	if particles and particles.Parent then
		-- "Reduce effects" lowers the fizz spray as well
		local factor = if SettingsController.Get("lowFx") then Config.LaunchFx.LowFxFactor else 1
		local alpha = math.clamp(streak / FX.StreakMax, 0, 1)
		particles.Rate = (FX.ParticleRateMin + (FX.ParticleRateMax - FX.ParticleRateMin) * alpha) * factor
		particles.Enabled = true
		particles:Emit(math.max(1, math.floor(FX.ParticleBurst * factor)))
	end

	idleToken += 1
	local token = idleToken
	task.delay(FX.StreakWindow, function()
		if idleToken ~= token then
			return
		end
		streak = 0
		setInflate(0, FX.DeflateSeconds)
		if emitter then
			emitter.Enabled = false
		end
	end)
end

-- Input
local function trySendShake()
	if not StateController.IsLoaded() or StateController.GetValue("shakeBlocked") == true then
		return
	end
	local root = rootPart()
	if not root or Zones.OnLaunchPad(root.Position) then
		return -- no shaking on a launch pad (the server checks too)
	end
	local now = os.clock()
	if now - lastSentAt < 1 / Config.Shake.MaxPerSecond then
		return
	end
	lastSentAt = now
	shakeRemote:FireServer()
	showShake(1)
end

-- Public: the gamepad action (ConsoleController) shakes the same way as a click
function ShakeController.Shake()
	trySendShake()
end

-- Public: one visual shake without a click, used by the training pad on every curl rep (bottle jump +
-- fizz + sound)
function ShakeController.Pulse()
	showShake(1)
end

-- Public: true while the bottle's shake jump is still settling (BottleFxController does not tremble it then)
function ShakeController.IsShaking(): boolean
	return os.clock() - lastShakeAt < FX.ShakeSeconds + 0.05
end

-- Public: the HUD SHAKE button. Press = 1 shake, hold = repeat at Config.Shake.MaxPerSecond (the
-- server caps it too).
-- Nothing else on screen shakes: clicking or tapping the world (also while a bomb or tool is held) does nothing.
function ShakeController.BindButton(button: GuiButton)
	local held: InputObject? = nil
	button.InputBegan:Connect(function(input: InputObject)
		if
			input.UserInputType ~= Enum.UserInputType.MouseButton1
			and input.UserInputType ~= Enum.UserInputType.Touch
		then
			return
		end
		if held ~= nil then
			return
		end
		held = input
		trySendShake()
		task.spawn(function()
			while held == input do
				task.wait(1 / Config.Shake.MaxPerSecond)
				if held ~= input then
					break
				end
				trySendShake()
			end
		end)
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input == held then
			held = nil
		end
	end)
end

-- Lifecycle
function ShakeController:Init()
	shakeRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Shake") :: RemoteEvent
end

function ShakeController:Start()
	task.spawn(function()
		for _ = 1, 10 do
			if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Backpack, false) then
				break
			end
			task.wait(0.5)
		end
	end)

	localPlayer.CharacterAdded:Connect(bindCharacter)
	if localPlayer.Character then
		bindCharacter(localPlayer.Character)
	end

	-- Popups and AUTO feedback come from the server's numbers: every state update that raised `shakes`
	-- also carries the Fizz those shakes earned.
	StateController.Changed:Connect(function(changed, state, isSnapshot)
		if isSnapshot then
			lastFizz = state.fizz or 0
			lastShakes = state.shakes or 0
			return
		end
		if changed.shakes then
			local shakes = state.shakes or 0
			local count = shakes - lastShakes
			lastShakes = shakes
			local gained = (state.fizz or 0) - lastFizz
			-- No "BAR FULL" note while shaking any more (Fuel1): a full bar is shown by the HUD (MAX! REBIRTH) and once per flight.
			if count > 0 and gained > 0 then
				PopupController.QueueFizz(gained)
				if os.clock() - lastSentAt > FX.StreakWindow / 2 then
					showShake(count) -- AUTO: nobody clicked, so animate from the server update
				end
			end
		end
		if changed.fizz then
			lastFizz = state.fizz or 0
		end
	end)
end

return ShakeController
