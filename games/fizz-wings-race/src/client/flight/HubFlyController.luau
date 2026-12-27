--!strict
-- Free fly + glide. Works EVERYWHERE while launchState is idle: lobby, plaza, lane, caves, Sky
-- Meadow.
--   FUEL  one tank (Formulas.HubFlyTank(bottle) seconds), shown on a bar that is always there. FLY burns it, gliding is free,
--         and it refills ONLY while you stand on the ground (Config.HubFly.Fuel). It is never infinite, and there is no height
--         limit any more: the tank (and each map's invisible walls / sky ceiling) is the limit.
--   FLY (soda): hold FlyKeys (Ctrl / RT) or the FLY button -> fly like Superman toward where the camera looks (+ the
--     move stick: strafe / back), the body stretched along the flight, wings FOLDED, bottle hugged + spraying.
--     From the ground you lift off first. Out of fuel = the soda stops; in the air the wings open by themselves.
--   GLIDE: while FALLING press Jump (Space / A / touch jump) -> the wings open, from any ledge anywhere.
--     You fly where the camera looks (+ PitchOffset): look down to dive and speed up, look up to trade speed for height;
--     too slow and the nose drops. Jump again folds the wings. Ground under you ends it. Holding FLY while gliding folds
--     the wings for the boost; let go and they open again.
-- Zones Config.HubFly.SpeedZones: inside a box the soda fly and the glide are faster. Physics
-- LinearVelocity "HubFlyMove" (world velocity) + AlignOrientation "HubFlyAlign" (body pose) on the
--          HumanoidRootPart, Humanoid.PlatformStand while flying / gliding. PC: the mouse steers the camera (LockMouse).
-- Server   HubFly("fly" | "glide" | "off") -> FlightService shows the hug, spray and wings to everyone and mirrors the tank
--          (it can cut a soda flight that outlasts it: FlightState{kind = "HubFuel"} -> the tank here goes to 0).
-- Studio   LocalPlayer attributes for tests: "HubFlyTestHold" = true holds FLY; "HubFlyTestJump" (any change) = a Jump
--          press; "HubFlyTestLook" = Vector3 overrides the camera look. Read back (Studio only): "HubFlyFuel", "HubFlyTank",
--          "HubFlyMode".

local CollectionService = game:GetService("CollectionService")
local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local Formulas: any = require(ReplicatedStorage.Shared.logic.Formulas)
local FrameManager = require(script.Parent.Parent.ui.FrameManager)
local SoundController = require(script.Parent.Parent.audio.SoundController)
local StateController = require(script.Parent.Parent.state.StateController)
local UiKit = require(script.Parent.Parent.ui.UiKit)

local HF = Config.HubFly
local G = HF.Glide
local FU = HF.Fuel
local FUI = HF.Ui.Fuel
local FLY_ACTION = "FizzHubFly"
local RAD = math.rad

local HubFlyController = { Priority = 62 }

local localPlayer = Players.LocalPlayer
local remote: RemoteEvent
local mode = "off" -- "off" | "fly" | "glide"
local wingsOpen = false -- glide wanted (a FLY hold folds them; let go -> glide again)
local keyHeld = false
local touchHeld = false
local bound = false
local mover: LinearVelocity? = nil
local aligner: AlignOrientation? = nil
local moverRoot: BasePart? = nil
local vel = Vector3.zero
local glideSpeed = 0
local glideDir = Vector3.new(0, 0, -1)
local ventLift = 0
local roll = 0
local lastYaw = 0
local takeoffUntil = 0
local lastJumpRequest = -1
local boostOn = false -- JumpBoost: the boost is on (toggled by jump presses)
local groundJumpAt = -math.huge -- when the last jump from the ground happened (DoubleJumpDelay)
local mouseLocked = false
local sprayLoop: Sound? = nil
local controls: any = nil
local label: TextLabel -- text on the fuel bar
local fuelFrame: Frame
local fuelFill: Frame
local fuelBadge: TextLabel -- "LV 15" under the soda badge
local fuelPop: UIScale
local fuelBase = 1 -- the fuel bar's screen scale: min(1, HudController.ScaleFor(screen))
local bubbles: { Frame } = {}
local shownLevel = -1
local emptyHint: TextLabel
local flyButton: TextButton
local hint: TextLabel
local hintsShown = 0
local hintUntil = 0
local wasIdle = false
local fuel = -1 -- tank seconds left (-1 = not set yet: the first step fills it)
local tank = 0 -- tank size in seconds
local emptyLock = false -- ran dry while FLY was held: no flying again until FLY is let go
local lastFuelText = ""
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function isTouch(): boolean
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

-- the camera's look, pitched up by PitchOffset and clamped
local function viewDir(minPitch: number, maxPitch: number): Vector3
	local test = localPlayer:GetAttribute("HubFlyTestLook")
	local look = if RunService:IsStudio()
			and typeof(test) == "Vector3"
			and test.Magnitude > 0
		then test.Unit
		else Workspace.CurrentCamera.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local pitch = math.clamp(math.asin(math.clamp(look.Y, -1, 1)) + RAD(HF.PitchOffset), RAD(minPitch), RAD(maxPitch))
	return (CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)).LookVector
end

local function moveVector(): Vector3
	if controls then
		local ok, mv = pcall(function()
			return controls:GetMoveVector()
		end)
		if ok and typeof(mv) == "Vector3" then
			return mv
		end
	end
	return Vector3.zero
end

local function flyWanted(): boolean
	if RunService:IsStudio() and localPlayer:GetAttribute("HubFlyTestHold") == true then
		return true
	end
	if HF.JumpBoost then
		return boostOn
	end
	return keyHeld or touchHeld
end

-- free to fly: not on a launch pad, not in a launch / course flight, not frozen, not seated
-- speed factor of the place you are in (Config.HubFly.SpeedZones, e.g. the Sky Meadow x1.5), 1 elsewhere
local function zoneMult(p: Vector3): number
	for _, z in ipairs(HF.SpeedZones or {}) do
		local lo, hi = z.Min, z.Max
		if p.X >= lo.X and p.X <= hi.X and p.Y >= lo.Y and p.Y <= hi.Y and p.Z >= lo.Z and p.Z <= hi.Z then
			return z.Mult
		end
	end
	return 1
end

local function idleNow(humanoid: Humanoid, root: BasePart): boolean
	local state = StateController.GetValue("launchState")
	return (state == nil or state == "idle") and not root.Anchored and not humanoid.Sit
end

local function ensureMovers(root: BasePart): (LinearVelocity, AlignOrientation)
	if mover and aligner and moverRoot == root and mover.Parent and aligner.Parent then
		return mover :: LinearVelocity, aligner :: AlignOrientation
	end
	local attachment = root:FindFirstChild("HubFlyAttach") or Instance.new("Attachment")
	attachment.Name = "HubFlyAttach"
	attachment.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Name = "HubFlyMove"
	lv.Attachment0 = attachment :: Attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.MaxForce = HF.MaxForce
	lv.Enabled = false
	lv.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Name = "HubFlyAlign"
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = attachment :: Attachment
	ao.MaxTorque = math.huge
	ao.Responsiveness = HF.Responsiveness
	ao.Enabled = false
	ao.Parent = root
	mover, aligner, moverRoot = lv, ao, root
	return lv, ao
end

local function lockMouse(on: boolean)
	if not HF.LockMouse or isTouch() then
		return
	end
	if on then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		mouseLocked = true
	elseif mouseLocked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.Default
		mouseLocked = false
	end
end

local function setMode(newMode: string, humanoid: Humanoid?, root: BasePart?)
	if newMode == mode then
		return
	end
	local oldMode = mode
	mode = newMode
	if RunService:IsStudio() then
		localPlayer:SetAttribute("HubFlyMode", newMode)
	end
	if newMode == "off" then
		if mover then
			mover.Enabled = false
		end
		if aligner then
			aligner.Enabled = false
		end
		if humanoid then
			humanoid.PlatformStand = false
		end
		if root then
			local look = root.CFrame.UpVector -- lying along the flight: head forward
			local yaw = if math.abs(look.Y) < 0.95 then math.atan2(-look.X, -look.Z) else lastYaw
			root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)
			if oldMode ~= "off" then
				root.AssemblyLinearVelocity = Vector3.new(vel.X, math.min(vel.Y, 20), vel.Z)
				root.AssemblyAngularVelocity = Vector3.zero
			end
		end
		lockMouse(false)
	else
		if humanoid then
			humanoid.PlatformStand = true
		end
		lockMouse(true)
	end
	if newMode == "fly" then
		if not sprayLoop then
			sprayLoop =
				SoundController.Play(Config.Flight.Sounds.Boost, { parent = label, looped = true, volume = 0.25 })
		end
	elseif sprayLoop then
		sprayLoop:Destroy()
		sprayLoop = nil
	end
	remote:FireServer(newMode)
end

-- no ground within `distance` studs straight below the root
local function airBelow(root: BasePart, character: Model, distance: number): boolean
	rayParams.FilterDescendantsInstances = { character }
	return Workspace:Raycast(root.Position, Vector3.new(0, -distance, 0), rayParams) == nil
end

local function canOpenWings(humanoid: Humanoid, root: BasePart, character: Model): boolean
	if humanoid.FloorMaterial ~= Enum.Material.Air then
		return false
	end
	if root.AssemblyLinearVelocity.Y > -HF.OpenMinFall then
		return false
	end
	return airBelow(root, character, HF.OpenMinHeight + 3)
end

-- Jump pressed (edge): open / fold the wings
local function onJumpPress()
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not (root and root:IsA("BasePart")) then
		return
	end
	if HF.JumpBoost then
		-- one button: double jump = boost, jump while boosting = glide, jump while gliding = boost again
		if not idleNow(humanoid, root) then
			return
		end
		local now = os.clock()
		if mode == "fly" then
			boostOn = false
			wingsOpen = true -- the fly branch opens them (glide) as soon as the boost stops
		elseif mode == "glide" then
			if fuel > 0.05 then
				boostOn = true
				wingsOpen = true
				emptyLock = false
			else
				wingsOpen = false
				boostOn = false
				groundJumpAt = -1 -- the next Space in the air opens them again (no double-jump delay)
				setMode("off", humanoid, root)
			end
		elseif humanoid.FloorMaterial ~= Enum.Material.Air then
			groundJumpAt = now -- a normal jump (Roblox does it)
		elseif now - groundJumpAt >= HF.DoubleJumpDelay then
			if fuel > 0.05 then
				boostOn = true
				wingsOpen = true
				emptyLock = false
			elseif humanoid.FloorMaterial == Enum.Material.Air and airBelow(root, character, 3) then
				-- no fall needed
				wingsOpen = true -- no fuel: just glide
				vel = root.AssemblyLinearVelocity
				glideSpeed = math.max(G.StartSpeed, vel.Magnitude)
				glideDir = if vel.Magnitude > 1 then vel.Unit else viewDir(G.MinPitch, G.MaxPitch)
				setMode("glide", humanoid, root)
			end
		end
		return
	end
	if mode == "glide" then
		wingsOpen = false
		setMode("off", humanoid, root)
	elseif mode == "fly" then
		wingsOpen = not wingsOpen -- after the boost: glide or fall
	elseif mode == "off" and idleNow(humanoid, root) and canOpenWings(humanoid, root, character) then
		wingsOpen = true
		vel = root.AssemblyLinearVelocity
		glideSpeed = math.max(G.StartSpeed, vel.Magnitude)
		glideDir = if vel.Magnitude > 1 then vel.Unit else viewDir(G.MinPitch, G.MaxPitch)
		setMode("glide", humanoid, root)
	end
end

local function bindFly(on: boolean)
	if on == bound then
		return
	end
	bound = on
	if on then
		ContextActionService:BindActionAtPriority(FLY_ACTION, function(_, state)
			if state == Enum.UserInputState.Begin then
				keyHeld = true
			elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
				keyHeld = false
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(HF.FlyKeys))
	else
		ContextActionService:UnbindAction(FLY_ACTION)
		keyHeld = false
	end
end

local function showHint()
	local text = if isTouch()
		then HF.Ui.Hints.Touch
		elseif UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled then HF.Ui.Hints.Gamepad
		else HF.Ui.Hints.Keyboard
	hint.Text = text
	hintUntil = os.clock() + HF.Ui.HintSeconds
end

local function stopAll()
	bindFly(false)
	touchHeld = false
	boostOn = false
	flyButton.Visible = false
	fuelFrame.Visible = false
	emptyHint.Visible = false
	hint.Visible = false
	if mode ~= "off" then
		local character = localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		setMode("off", humanoid, if root and root:IsA("BasePart") then root else nil)
	end
	wingsOpen = false
end

-- the bar: fill, colour, "8.4s"; the "land to refuel" line while dry in the air
local function drawFuel(humanoid: Humanoid)
	local fraction = if tank > 0 then math.clamp(fuel / tank, 0, 1) else 0
	fuelFill.Size = UDim2.fromScale(fraction, 1)
	fuelFill.BackgroundColor3 = if fraction <= FU.LowFraction then FUI.LowColor else FUI.FillColor
	-- fizz bubbles rising through the fill (they live inside the fill, so they only show where there is fuel)
	local t = os.clock()
	for i, b in ipairs(bubbles) do
		local speed = 0.35 + (i % 3) * 0.12
		local y = 1.2 - ((t * speed + i * 0.37) % 1.4)
		local x = ((i * 0.618) % 1) * 0.92 + 0.04 + math.sin(t * 2 + i) * 0.02
		b.Position = UDim2.fromScale(x, y)
	end
	local text =
		UiKit.Fill(FUI.Text, { fuel = string.format("%.1f", fuel), tank = string.format("%d", math.floor(tank + 0.5)) })
	if text ~= lastFuelText then
		lastFuelText = text
		label.Text = text
	end
	emptyHint.Visible = fuel <= 0.05 and humanoid.FloorMaterial == Enum.Material.Air
	flyButton.BackgroundTransparency = if fuel <= 0.05 then 0.5 else 0
	if RunService:IsStudio() then
		localPlayer:SetAttribute("HubFlyFuel", math.floor(fuel * 10 + 0.5) / 10)
		localPlayer:SetAttribute("HubFlyTank", tank)
	end
end

local function step(dt: number)
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or humanoid.Health <= 0 or not (root and root:IsA("BasePart")) then
		stopAll()
		wasIdle = false
		return
	end
	if not idleNow(humanoid, root) then
		stopAll()
		wasIdle = false
		return
	end
	bindFly(not HF.JumpBoost) -- JumpBoost: no FLY key / button, the jump button does it all
	flyButton.Visible = isTouch() and not HF.JumpBoost
	fuelFrame.Visible = FrameManager.Current() == nil -- the bar sits over the top of the panels: hidden while one is open
	if not wasIdle then
		wasIdle = true
		if hintsShown < HF.Ui.HintTimes then
			hintsShown += 1
			showHint()
		end
	end
	hint.Visible = os.clock() < hintUntil
	local lv, ao = ensureMovers(root)
	local now = os.clock()

	-- FIZZ FUEL: the tank follows your Fizz level (Formulas.FuelFor), not the bottle; a level-up never
	-- costs fuel
	local fizzLevel = Formulas.LevelOf(
		tonumber(StateController.GetValue("fizz")) or 0,
		tonumber(StateController.GetValue("rebirths")) or 0
	)
	local newTank = Formulas.HubFlyTank(Formulas.FuelSeconds(fizzLevel))
	if fuel >= 0 and newTank > tank then
		fuel += newTank - tank -- the extra capacity comes full
	end
	tank = newTank
	if fizzLevel ~= shownLevel then
		if shownLevel >= 0 and fizzLevel > shownLevel and fuelPop then
			fuelPop.Scale = fuelBase * 1.15 -- the bar pops: more Fizz = more fuel
			TweenService
				:Create(
					fuelPop,
					TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
					{ Scale = fuelBase }
				)
				:Play()
		end
		shownLevel = fizzLevel
		if fuelBadge then
			fuelBadge.Text = UiKit.Fill(FUI.Level, { level = tostring(fizzLevel) })
		end
	end
	if fuel < 0 then
		fuel = tank
	end
	fuel = math.min(fuel, tank)

	-- FLY (soda) while the key / button is held and there is fuel
	local wanted = flyWanted()
	if not wanted then
		emptyLock = false
	end
	if wanted and not emptyLock and fuel > 0 then
		if mode ~= "fly" then
			vel = root.AssemblyLinearVelocity
			if humanoid.FloorMaterial ~= Enum.Material.Air then
				takeoffUntil = now + HF.TakeoffSeconds
			end
			setMode("fly", humanoid, root)
		end
		fuel = math.max(0, fuel - FU.BurnPerSecond * dt)
		local look = viewDir(-85, 85)
		local cam = Workspace.CurrentCamera.CFrame
		local mv = moveVector()
		local dir = look
		if mv.Magnitude > 0.1 then
			dir = look * -mv.Z + cam.RightVector * mv.X
			if dir.Magnitude < 0.1 then
				dir = look
			end
		end
		if now < takeoffUntil then
			dir = dir.Unit + Vector3.yAxis * HF.TakeoffLift
		end
		local bottle = tonumber(StateController.GetValue("equippedBottle")) or 1
		local speed = (HF.FlySpeed + HF.FlySpeedPerBottle * math.max(0, bottle - 1)) * zoneMult(root.Position)
		vel = vel:Lerp(dir.Unit * speed, 1 - math.exp(-HF.FlyAccel * dt))
		if fuel <= 0 then
			-- dry: the soda stops. In the air the wings open by themselves, so you glide down instead of dropping.
			emptyLock = true
			boostOn = false
			if airBelow(root, character, HF.OpenMinHeight + 3) then
				wingsOpen = true
			end
		end
	elseif mode == "fly" then
		-- let go (or dry): open the wings again if they were open, else just fall
		if wingsOpen then
			glideSpeed = math.max(G.StartSpeed, vel.Magnitude)
			glideDir = if vel.Magnitude > 1 then vel.Unit else viewDir(G.MinPitch, G.MaxPitch)
			setMode("glide", humanoid, root)
		else
			setMode("off", humanoid, root)
		end
	end

	-- GLIDE: free, but it only loses height (air boosters lift it)
	if mode == "glide" then
		local look = viewDir(G.MinPitch, G.MaxPitch)
		local back = moveVector().Z > 0.5
			or UserInputService:IsKeyDown(Enum.KeyCode.S)
			or UserInputService:IsKeyDown(Enum.KeyCode.Down)
		if not back then -- touch thumbstick fallback: the humanoid's move direction points away from the camera's look
			local md = humanoid.MoveDirection
			local camLook = Workspace.CurrentCamera.CFrame.LookVector
			local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
			back = md.Magnitude > 0.5 and flatLook.Magnitude > 1e-3 and md.Unit:Dot(flatLook.Unit) < -0.6
		end
		if HF.JumpBoost and back then
			-- S held = DIVE: same heading, nose DivePitch down (you cannot fold the wings, so this is how you come
			-- down)
			local flat = Vector3.new(look.X, 0, look.Z)
			flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
			look = (flat * math.cos(RAD(-HF.DivePitch)) - Vector3.yAxis * math.sin(RAD(-HF.DivePitch))).Unit
		end
		glideDir = glideDir:Lerp(look, 1 - math.exp(-G.TurnRate * dt))
		if glideDir.Magnitude < 1e-3 then
			glideDir = look
		end
		glideDir = glideDir.Unit
		local sinP = glideDir.Y
		local k = zoneMult(root.Position) -- faster glide in a speed zone (the Sky Meadow)
		glideSpeed += (-G.Gravity * sinP - G.Drag * (glideSpeed - G.LevelSpeed * k)) * dt
		glideSpeed = math.clamp(glideSpeed, 0, G.MaxSpeed * k)
		if glideSpeed < G.StallSpeed then
			local k = 1 - glideSpeed / G.StallSpeed
			glideDir = (glideDir - Vector3.yAxis * RAD(G.StallDrop) * k * dt * 3).Unit
		end
		vel = glideDir * glideSpeed - Vector3.yAxis * G.Sink * (1 - math.abs(sinP))
		-- air boosters: updraft columns lift a gliding player
		local want = 0
		local rp = root.Position
		for _, col in ipairs(CollectionService:GetTagged("Updraft")) do
			if col:IsA("BasePart") then
				local c = col.Position
				local r = (col:GetAttribute("Radius") :: number?) or 10
				local hh = (col:GetAttribute("Height") :: number?) or 100
				local dx, dz = rp.X - c.X, rp.Z - c.Z
				if dx * dx + dz * dz < r * r and math.abs(rp.Y - c.Y) < hh / 2 + 4 then
					want = math.max(want, (col:GetAttribute("Lift") :: number?) or 40)
				end
			end
		end
		ventLift += (want - ventLift) * (1 - math.exp(-(Config.Flight.Vent.Rise or 30) * 0.1 * dt * 10))
		vel += Vector3.yAxis * ventLift
		-- ground under you ends the glide
		rayParams.FilterDescendantsInstances = { character }
		if vel.Y <= 2 and Workspace:Raycast(root.Position, Vector3.new(0, -HF.LandRay, 0), rayParams) then
			wingsOpen = false
			boostOn = false
			setMode("off", humanoid, root)
		end
	end

	-- the tank refills ONLY while you stand on the ground (never in the air, never while flying or gliding)
	if mode == "off" and humanoid.FloorMaterial ~= Enum.Material.Air then
		fuel = math.min(tank, fuel + tank / FU.RefillSeconds * dt)
	end
	drawFuel(humanoid)

	if mode == "off" then
		lv.Enabled = false
		ao.Enabled = false
		return
	end
	-- body: stretched along the flight, banked into turns (same pose as the course flight)
	local dir = if vel.Magnitude > 2 then vel.Unit else viewDir(-60, 60)
	local yaw = math.atan2(-dir.X, -dir.Z)
	local pitch = math.asin(math.clamp(dir.Y, -0.996, 0.996))
	local turn = ((yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi) / math.max(dt, 1e-3)
	lastYaw = yaw
	local bankTarget = math.clamp(-turn * HF.BankPerTurn, -RAD(HF.BankMax), RAD(HF.BankMax))
	roll += (bankTarget - roll) * math.min(1, 6 * dt)
	ao.CFrame = CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(pitch, 0, 0)
		* CFrame.Angles(0, 0, roll)
		* CFrame.Angles(-math.pi / 2, 0, 0)
	lv.VectorVelocity = vel
	lv.Enabled = true
	ao.Enabled = true
	if humanoid.PlatformStand ~= true then
		humanoid.PlatformStand = true
	end
	if mouseLocked then
		UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
	end
end

local function rounded(instance: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = instance
end

function HubFlyController:Init()
	remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("HubFly") :: RemoteEvent
end

function HubFlyController:Start()
	local playerScripts = localPlayer:WaitForChild("PlayerScripts")
	task.spawn(function()
		local ok, module = pcall(function()
			return require(playerScripts:WaitForChild("PlayerModule", 10) :: any)
		end)
		if ok and module then
			controls = module:GetControls()
		end
	end)
	local gui = Instance.new("ScreenGui")
	gui.Name = "HubFlyUI"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 5

	-- fuel bar (always visible while the free fly is available): Fizz-green bar like the HUD level bar
	-- with fizz bubbles in it, a round soda badge on the left with your Fizz level, "FIZZ FUEL 8.4s" on
	-- it and "More Fizz = more fuel!" under it
	fuelFrame = Instance.new("Frame")
	fuelFrame.Name = "FuelBar"
	fuelFrame.AnchorPoint = Vector2.new(0.5, 0)
	fuelFrame.Position = UDim2.new(0.5, FUI.BadgeSize / 2, 0, FUI.Top) -- under the world banner + hint + next-goal lines
	fuelFrame.Size = UDim2.fromOffset(FUI.Size.X, FUI.Size.Y)
	fuelPop = Instance.new("UIScale")
	fuelPop.Parent = fuelFrame
	fuelFrame.BackgroundColor3 = FUI.BackColor
	fuelFrame.BorderSizePixel = 0
	fuelFrame.Visible = false
	rounded(fuelFrame, FUI.Corner)
	local frameStroke = Instance.new("UIStroke")
	frameStroke.Thickness = Config.UiStyle.StrokeThickness
	frameStroke.Color = Config.UiStyle.StrokeColor
	frameStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	frameStroke.Parent = fuelFrame
	fuelFill = Instance.new("Frame")
	fuelFill.Name = "Fill"
	fuelFill.Size = UDim2.fromScale(1, 1)
	fuelFill.BackgroundColor3 = FUI.FillColor
	fuelFill.BorderSizePixel = 0
	rounded(fuelFill, FUI.Corner)
	fuelFill.ClipsDescendants = true
	local fillGradient = Instance.new("UIGradient")
	fillGradient.Rotation = 90
	fillGradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.72, 0.8, 0.75)) -- light top, deeper bottom
	fillGradient.Parent = fuelFill
	local shine = Instance.new("Frame")
	shine.Name = "Shine"
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.65
	shine.BorderSizePixel = 0
	shine.Position = UDim2.new(0, 6, 0, 3)
	shine.Size = UDim2.new(1, -12, 0.22, 0)
	rounded(shine, 4)
	shine.ZIndex = 2
	shine.Parent = fuelFill
	for i = 1, FUI.Bubbles do
		local b = Instance.new("Frame")
		b.Name = "Bubble"
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		local s = 4 + (i % 3) * 2
		b.Size = UDim2.fromOffset(s, s)
		b.BackgroundColor3 = Color3.new(1, 1, 1)
		b.BackgroundTransparency = 0.35
		b.BorderSizePixel = 0
		b.ZIndex = 2
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(1, 0)
		bc.Parent = b
		b.Parent = fuelFill
		table.insert(bubbles, b)
	end
	fuelFill.Parent = fuelFrame

	-- the soda badge (left) + your Fizz level pill under it
	local badge = Instance.new("TextLabel")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(1, 0.5)
	badge.Position = UDim2.new(0, 10, 0.5, -4)
	badge.Size = UDim2.fromOffset(FUI.BadgeSize, FUI.BadgeSize)
	badge.BackgroundColor3 = FUI.BadgeColor
	badge.Font = Enum.Font.FredokaOne
	badge.TextScaled = true
	badge.Text = FUI.Badge
	badge.ZIndex = 4
	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(1, 0)
	badgeCorner.Parent = badge
	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Thickness = 3
	badgeStroke.Color = Config.UiStyle.StrokeColor
	badgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	badgeStroke.Parent = badge
	local badgeGradient = Instance.new("UIGradient")
	badgeGradient.Rotation = 90
	badgeGradient.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.7, 0.75, 0.7))
	badgeGradient.Parent = badge
	local badgePad = Instance.new("UIPadding")
	badgePad.PaddingTop = UDim.new(0.16, 0)
	badgePad.PaddingBottom = UDim.new(0.16, 0)
	badgePad.Parent = badge
	badge.Parent = fuelFrame
	fuelBadge = Instance.new("TextLabel")
	fuelBadge.Name = "Level"
	fuelBadge.AnchorPoint = Vector2.new(0.5, 0)
	fuelBadge.Position = UDim2.new(0, 10 - FUI.BadgeSize / 2, 0.5, FUI.BadgeSize / 2 - 10)
	fuelBadge.Size = UDim2.fromOffset(58, 18)
	fuelBadge.BackgroundColor3 = FUI.FillColor
	fuelBadge.Font = Enum.Font.FredokaOne
	fuelBadge.TextScaled = true
	fuelBadge.TextColor3 = Color3.new(1, 1, 1)
	fuelBadge.TextStrokeTransparency = 0.2
	fuelBadge.Text = ""
	fuelBadge.ZIndex = 5
	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = fuelBadge
	local pillStroke = Instance.new("UIStroke")
	pillStroke.Thickness = 2
	pillStroke.Color = Config.UiStyle.StrokeColor
	pillStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	pillStroke.Parent = fuelBadge
	fuelBadge.Parent = fuelFrame
	local caption = Instance.new("TextLabel")
	caption.Name = "Caption"
	caption.AnchorPoint = Vector2.new(0, 0.5) -- right of the bar (under it is the HUD hint line)
	caption.Position = UDim2.new(1, 10, 0.5, 0)
	caption.Size = UDim2.fromOffset(150, 40)
	caption.BackgroundTransparency = 1
	caption.Font = Enum.Font.FredokaOne
	caption.TextWrapped = true
	caption.TextXAlignment = Enum.TextXAlignment.Left
	caption.TextSize = 18
	caption.TextColor3 = FUI.CaptionColor
	caption.TextStrokeTransparency = 0.3
	caption.Text = FUI.Caption
	caption.Parent = fuelFrame
	label = Instance.new("TextLabel")
	label.Name = "Fuel"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextSize = FUI.TextSize
	label.TextColor3 = Config.UiStyle.TextColor
	label.TextStrokeColor3 = Config.UiStyle.StrokeColor
	label.TextStrokeTransparency = 0.2
	label.Text = ""
	label.ZIndex = 3
	label.Parent = fuelFrame
	fuelFrame.Parent = gui

	emptyHint = Instance.new("TextLabel")
	emptyHint.Name = "EmptyHint"
	emptyHint.AnchorPoint = Vector2.new(0.5, 0)
	emptyHint.Position = UDim2.new(0.5, 0, 0, FUI.Top + FUI.Size.Y + 6)
	emptyHint.Size = UDim2.fromOffset(300, 28)
	emptyHint.BackgroundTransparency = 1
	emptyHint.Font = Enum.Font.FredokaOne
	emptyHint.TextSize = 24
	emptyHint.TextColor3 = FUI.LowColor
	emptyHint.TextStrokeTransparency = 0.2
	emptyHint.Text = FUI.EmptyHint
	emptyHint.Visible = false
	emptyHint.Parent = gui

	hint = Instance.new("TextLabel")
	hint.Name = "Hint"
	hint.AnchorPoint = Vector2.new(0.5, 1)
	hint.Position = UDim2.new(0.5, 0, 1, -150)
	hint.Size = UDim2.new(0.8, 0, 0, 52) -- two lines on a phone
	hint.BackgroundTransparency = 1
	hint.Font = Enum.Font.FredokaOne
	hint.TextScaled = true
	hint.TextWrapped = true
	hint.TextColor3 = Color3.fromRGB(255, 240, 170)
	hint.TextStrokeTransparency = 0.2
	hint.Visible = false
	local hintLimit = Instance.new("UITextSizeConstraint")
	hintLimit.MaxTextSize = 22
	hintLimit.Parent = hint
	local hintWidth = Instance.new("UISizeConstraint")
	hintWidth.MaxSize = Vector2.new(700, 52)
	hintWidth.Parent = hint
	hint.Parent = gui
	local size = HF.Ui.ButtonSize
	flyButton = Instance.new("TextButton")
	flyButton.Name = "Fly"
	flyButton.AnchorPoint = Vector2.new(1, 1)
	flyButton.Position = UDim2.new(1, -HF.Ui.ButtonMargin.X, 1, -HF.Ui.ButtonMargin.Y)
	flyButton.Size = UDim2.fromOffset(size, size)
	flyButton.BackgroundColor3 = Color3.fromRGB(110, 200, 255)
	flyButton.Font = Enum.Font.FredokaOne
	flyButton.TextSize = 26
	flyButton.TextColor3 = Color3.new(1, 1, 1)
	flyButton.TextStrokeTransparency = 0.3
	flyButton.Text = HF.Ui.FlyButton
	flyButton.AutoButtonColor = true
	flyButton.Visible = false
	rounded(flyButton, 1000)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 3
	stroke.Color = Color3.new(1, 1, 1)
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = flyButton
	flyButton.InputBegan:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			touchHeld = true
		end
	end)
	flyButton.InputEnded:Connect(function(input)
		if
			input.UserInputType == Enum.UserInputType.Touch
			or input.UserInputType == Enum.UserInputType.MouseButton1
		then
			touchHeld = false
		end
	end)
	flyButton.Parent = gui
	gui.Parent = localPlayer:WaitForChild("PlayerGui")
	-- the fuel bar follows the HUD scale (never above 1, so PC is unchanged); on touch the FLY button sits
	-- left of the jump button, under the right-hand offer column
	local function fit()
		local ok, hud: any = pcall(require, script.Parent.HudController)
		local s = if ok and hud and hud.ScaleFor then hud.ScaleFor(gui.AbsoluteSize) else 1
		fuelBase = math.min(1, s)
		fuelPop.Scale = fuelBase
		emptyHint.Position = UDim2.new(0.5, 0, 0, FUI.Top + (FUI.Size.Y + 6) * fuelBase)
		emptyHint.TextSize = math.floor(24 * fuelBase + 0.5)
		if isTouch() then
			local b = HF.Ui.TouchButtonSize
			flyButton.Size = UDim2.fromOffset(b, b)
			flyButton.Position = UDim2.new(1, -HF.Ui.TouchButtonMargin.X, 1, -HF.Ui.TouchButtonMargin.Y)
			flyButton.TextSize = 20
		end
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	-- Jump presses (edges): JumpRequest repeats while the jump input is held, so a new press needs a gap
	UserInputService.JumpRequest:Connect(function()
		local now = os.clock()
		local fresh = now - lastJumpRequest > HF.JumpGap
		lastJumpRequest = now
		if fresh then
			onJumpPress()
		end
	end)
	if RunService:IsStudio() then
		localPlayer:GetAttributeChangedSignal("HubFlyTestJump"):Connect(onJumpPress)
	end
	-- falling into a world cave: tell them how to open the wings
	local flightState = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("FlightState") :: RemoteEvent
	flightState.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		if payload.kind == "Arrive" then
			-- no "Jump off and press SPACE" toast on arrival any more (the tower's own sign says it)
		elseif payload.kind == "HubFuel" then
			-- the server's mirror says the soda flight outlasted the tank: the tank here goes to what it says (0)
			fuel = math.min(fuel, tonumber(payload.fuel) or 0)
		end
	end)
	localPlayer.CharacterAdded:Connect(function()
		mover, aligner, moverRoot = nil, nil, nil
		mode = "off"
		wingsOpen = false
		boostOn = false
		fuel = -1 -- a new life starts with a full tank
		emptyLock = false
		wasIdle = false
		lockMouse(false)
		if sprayLoop then
			sprayLoop:Destroy()
			sprayLoop = nil
		end
	end)
	RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok then
			warn(`[HubFlyController] {err}`)
		end
	end)
end

return HubFlyController
