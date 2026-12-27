--!strict
-- Bursts, landing ripples, camera shake and the meter counter.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Config: any = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local HudController = require(script.Parent.Parent.hud.HudController)
local SettingsController = require(script.Parent.Parent.ui.SettingsController)

local LaunchView = require(script.Parent.LaunchView)
local ResultPopup = require(script.Parent.ResultPopup)

local LaunchEffects = {}

-- Effects
local function burst(position: Vector3, count: number, dust: boolean)
	if SettingsController.Get("lowFx") then
		count = math.max(1, math.floor(count * LaunchView.FX.LowFxFactor))
	end
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = Config.ShakeFx.ParticleTexture
	emitter.Color = if dust then LaunchView.FX.DustColor else LaunchView.FX.BurstColor
	emitter.Speed = if dust then LaunchView.FX.DustSpeed else LaunchView.FX.BurstSpeed
	emitter.Lifetime = if dust then LaunchView.FX.DustLifetime else LaunchView.FX.BurstLifetime
	emitter.Size = NumberSequence.new(if dust then LaunchView.FX.DustSize else LaunchView.FX.BurstSize, 0)
	emitter.Transparency = NumberSequence.new(0, 1)
	local spread = if dust then LaunchView.FX.DustSpread else LaunchView.FX.BurstSpread
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.LightEmission = if dust then 0 else 0.5
	emitter.Parent = part
	part.Parent = workspace
	emitter:Emit(count)
	task.delay(LaunchView.FX.FxPartSeconds, function()
		part:Destroy()
	end)
end

local function fxPart(position: Vector3): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	return part
end

local function emitSpec(position: Vector3, spec: any)
	local count: number = spec.Count
	if SettingsController.Get("lowFx") then
		count = math.max(1, math.floor(count * LaunchView.FX.LowFxFactor))
	end
	local part = fxPart(position)
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	emitter.Texture = spec.Texture
	emitter.Color = spec.Color
	emitter.Speed = spec.Speed
	emitter.Lifetime = spec.Lifetime
	emitter.Size = NumberSequence.new(spec.SizeStart, spec.SizeEnd)
	emitter.Transparency = NumberSequence.new(spec.TransparencyStart or 0, 1)
	emitter.SpreadAngle = Vector2.new(spec.Spread, spec.Spread)
	emitter.Acceleration = spec.Acceleration
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.LightEmission = spec.LightEmission
	emitter.Parent = part
	part.Parent = workspace
	emitter:Emit(count)
	task.delay(LaunchView.FX.FxPartSeconds, function()
		part:Destroy()
	end)
end

-- Flat expanding ring on the floor (splash / bounce)
local function ripple(position: Vector3, ring: any)
	local disc = Instance.new("Part")
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CanTouch = false
	disc.CastShadow = false
	disc.Shape = Enum.PartType.Cylinder
	disc.Color = ring.Color
	disc.Transparency = ring.Transparency
	disc.Size = Vector3.new(0.3, ring.StartSize, ring.StartSize)
	disc.CFrame = CFrame.new(position - Vector3.new(0, LaunchView.LAND.GroundOffset, 0))
		* CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = workspace
	TweenService:Create(
		disc,
		TweenInfo.new(ring.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.3, ring.EndSize, ring.EndSize), Transparency = 1 }
	):Play()
	task.delay(ring.Seconds + 0.1, function()
		disc:Destroy()
	end)
end

-- Small camera hops for the local player (trampoline)
local function cameraBounce()
	local h = LaunchView.humanoid()
	if not h then
		return
	end
	local spec = LaunchView.LAND.Bounce
	task.spawn(function()
		local height: number = spec.Height
		for _ = 1, spec.Hops do
			if not h.Parent then
				return
			end
			local up = TweenService:Create(
				h,
				TweenInfo.new(spec.Seconds / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
				{ CameraOffset = Vector3.new(0, height, 0) }
			)
			up:Play()
			up.Completed:Wait()
			local down = TweenService:Create(
				h,
				TweenInfo.new(spec.Seconds / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.In),
				{ CameraOffset = Vector3.zero }
			)
			down:Play()
			down.Completed:Wait()
			height *= spec.Decay
		end
	end)
end

-- The zone floor (tag Zone, attributes WorldId / ZoneIndex) under a world position
local function zoneAt(position: Vector3): (number?, number?)
	for _, floor in ipairs(CollectionService:GetTagged(Config.Tags.Zone)) do
		if floor:IsA("BasePart") then
			local p = floor.CFrame:PointToObjectSpace(position)
			local half = floor.Size / 2
			if math.abs(p.X) <= half.X and math.abs(p.Z) <= half.Z then
				local worldId, zoneIndex = floor:GetAttribute("WorldId"), floor:GetAttribute("ZoneIndex")
				if type(worldId) == "number" and type(zoneIndex) == "number" then
					return worldId, zoneIndex
				end
			end
		end
	end
	return nil, nil
end

local function onLand(position: Vector3, mine: boolean)
	local worldId, zoneIndex = zoneAt(position)
	local world = worldId and Config.Worlds[worldId]
	local zone = world and zoneIndex and world.Zones[zoneIndex]
	local spec = LaunchView.LAND.Types[zone and zone.Fx or "Dust"] or LaunchView.LAND.Types.Dust
	emitSpec(position, spec)
	if spec.Ring then
		ripple(position, spec.Ring)
	end
	if mine then
		if spec.CameraBounce then
			cameraBounce()
		end
		LaunchView.playSound(if LaunchView.soundId(spec.Sound) then spec.Sound else "Land")
	end
end

local function cameraShake(spec: { Magnitude: number, Seconds: number })
	local h = LaunchView.humanoid()
	if not h then
		return
	end
	if LaunchView.shakeConnection then
		LaunchView.shakeConnection:Disconnect()
	end
	local started = os.clock()
	LaunchView.shakeConnection = RunService.RenderStepped:Connect(function()
		local t = (os.clock() - started) / spec.Seconds
		if t >= 1 or not h.Parent then
			h.CameraOffset = Vector3.zero
			if LaunchView.shakeConnection then
				LaunchView.shakeConnection:Disconnect()
				LaunchView.shakeConnection = nil
			end
			return
		end
		local m = spec.Magnitude * (1 - t)
		h.CameraOffset = Vector3.new((math.random() * 2 - 1) * m, (math.random() * 2 - 1) * m, 0)
	end)
end

local function startCounter(meters: number, duration: number)
	if LaunchView.counterConnection then
		LaunchView.counterConnection:Disconnect()
	end
	local started = os.clock()
	LaunchView.counter.Text = Format.Meters(0)
	LaunchView.counter.Visible = true
	LaunchView.counterConnection = RunService.RenderStepped:Connect(function()
		local t = math.min(1, (os.clock() - started) / duration)
		local eased = 1 - (1 - t) ^ 2
		LaunchView.counter.Text = Format.Meters(math.floor(meters * eased))
		if t >= 1 and LaunchView.counterConnection then
			LaunchView.counterConnection:Disconnect()
			LaunchView.counterConnection = nil
		end
	end)
end

function LaunchEffects.onFx(fx: any)
	if type(fx) ~= "table" or typeof(fx.position) ~= "Vector3" then
		return
	end
	local mine = fx.userId == LaunchView.localPlayer.UserId
	if fx.kind == "Launch" then
		burst(fx.position, LaunchView.FX.LaunchBurstCount, false)
		if SettingsController.Get("lowFx") then
			task.spawn(LaunchView.thinTrail, fx.userId)
		end
		if mine then
			ResultPopup.hidePopup()
			-- LaunchFx always arrives before the StateUpdate that carries the new Wins: freeze the counter until the popup
			HudController.HoldWins((tonumber(fx.duration) or 1) + LaunchView.HUD.WinsHoldExtraSeconds)
			cameraShake(LaunchView.FX.ShakeLaunch)
			LaunchView.playSound("Launch")
			startCounter(tonumber(fx.meters) or 0, tonumber(fx.duration) or 1)
		end
	elseif fx.kind == "Explode" then
		burst(fx.position, LaunchView.FX.ExplodeBurstCount, false)
		if mine then
			cameraShake(LaunchView.FX.ShakeExplode)
			LaunchView.playSound("Explode")
		end
	elseif fx.kind == "Land" then
		onLand(fx.position, mine)
	end
end

return LaunchEffects
