--!strict
-- One car at a pump: driving, its speech bubble, leaving, and what the wrong fuel does.

local TweenService = game:GetService("TweenService")
local Mess = require(script.Parent.Parent.cleaning.Mess)
local CarArt = require(script.Parent.CarArt)
local Anim = require(script.Parent.Parent.util.Anim)

local FuelState = require(script.Parent.FuelState)
type Car = FuelState.Car

type Pump = FuelState.Pump

local Cars = {}

-- Cars

function Cars.makeCar(): (BasePart, Attachment)
	return CarArt.make(FuelState.rng) -- a Creator Store car model (ServerStorage.Props.Cars) or a built one
end

local function tweenTo(part: BasePart, cf: CFrame, speed: number)
	local dist = (part.Position - cf.Position).Magnitude
	local tw =
		TweenService:Create(part, TweenInfo.new(math.max(0.2, dist / speed), Enum.EasingStyle.Sine), { CFrame = cf })
	tw:Play()
	tw.Completed:Wait()
end

-- a car's root height at (x, z): wheels (root.Y - CarGroundDrop) sit on the road / forecourt surface.
-- The markers are at a fixed Y, which left every car ~0.6–0.9 studs sunk into the road.
function Cars.onGround(v: Vector3): Vector3
	local ground = FuelState.station and FuelState.station:FindFirstChild("Ground")
	if not ground then
		return v
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { ground }
	local hit = workspace:Raycast(Vector3.new(v.X, v.Y + 20, v.Z), Vector3.new(0, -60, 0), params)
	local y = if hit then hit.Position.Y else 0
	return Vector3.new(v.X, y + FuelState.cfg.CarGroundDrop, v.Z)
end

-- turn to face the target, then drive there (cars are straight legs, nose = LookVector)
function Cars.driveTo(part: BasePart, target: Vector3, speed: number)
	target = Cars.onGround(target)
	local from = part.Position
	if (target - from).Magnitude < 0.05 then
		return
	end
	local face = CFrame.lookAt(from, target)
	part.CFrame = face
	tweenTo(part, face - from + target, speed)
end

function Cars.pickFuel(): string
	local total = 0
	for _, ft in FuelState.cfg.FuelTypes do
		total += FuelState.cfg.FuelInfo[ft].weight
	end
	local r = FuelState.rng:NextNumber() * total
	for _, ft in FuelState.cfg.FuelTypes do
		r -= FuelState.cfg.FuelInfo[ft].weight
		if r <= 0 then
			return ft
		end
	end
	return FuelState.cfg.FuelTypes[1]
end

function Cars.bubbleText(car: Car, p: Pump): string
	local s = p.session
	if p.attached and s then
		return string.format("⛽ %s · %d/%d L", car.want, math.floor(s.dispensed), car.target)
	end
	return string.format("⛽ %s · %d L", car.want, car.target)
end

function Cars.carLeave(p: Pump, car: Car)
	if car.gone then
		return
	end
	car.gone = true
	car.waiting = false
	local glow = car.body:FindFirstChild("WaitGlow")
	if glow then
		glow:Destroy()
	end
	-- drivers leave a mess: something tossed out of the window, an oil drip where the car stood
	local here = car.body.Position
	if FuelState.rng:NextNumber() < FuelState.cfg.CarLitterChance * FuelState.state:ramp().mess then
		Mess.litterAt(here + car.body.CFrame.RightVector * 3.2, 1.5)
	end
	if FuelState.rng:NextNumber() < FuelState.cfg.OilStainChance * FuelState.state:ramp().mess then
		Mess.dirtAt(here, true, 0.5)
	end
	task.spawn(function()
		local mk = FuelState.station.Markers
		local stop = car.body.Position
		-- carry on forward past the pump, then up to the road and away
		local out = stop + car.body.CFrame.LookVector * FuelState.cfg.CarLaneRun
		local road = Vector3.new(out.X, stop.Y, mk.CarSpawn.Position.Z)
		local exit = mk.CarExit.Position
		for _, leg in { { out, 16 }, { road, 22 }, { Vector3.new(exit.X, stop.Y, exit.Z), 60 } } do
			if not car.body.Parent then
				break
			end
			Cars.driveTo(car.body, leg[1], leg[2])
		end
		car.body:Destroy()
		if p.car == car then
			p.car = nil
		end
	end)
end

-- opts (the guided first day): want = fuel type, target = litres, patient = never drives off wrong
-- fuel: the car pulls away, gets a few car-lengths down the lane, then BOOM — a charred, burning wreck
-- that sits on the road for a while and then disappears
function Cars.carExplode(p: Pump, car: Car)
	if car.gone then
		return
	end
	car.gone = true
	car.waiting = false
	local glow = car.body:FindFirstChild("WaitGlow")
	if glow then
		glow:Destroy()
	end
	task.spawn(function()
		local stop = car.body.Position
		-- sputters forward along the lane
		Cars.driveTo(car.body, stop + car.body.CFrame.LookVector * (FuelState.cfg.CarLaneRun * 0.8), 9)
		if not car.body.Parent then
			return
		end
		local at = car.body.Position
		local boom = Instance.new("Explosion")
		boom.Position = at
		boom.BlastRadius = 6
		boom.BlastPressure = 0 -- just the look: nobody gets flung or killed
		boom.DestroyJointRadiusPercent = 0
		boom.Parent = workspace
		Anim.sound(at, FuelState.cfg.Sfx.Boom, 0.9, 1, FuelState.folder)
		for _, d in car.body:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = Color3.fromRGB(30, 28, 26)
				d.Material = Enum.Material.Slate
			elseif d:IsA("SurfaceAppearance") or d:IsA("Decal") or d:IsA("Texture") then
				d:Destroy()
			end
		end
		local fire = Instance.new("Fire")
		fire.Size = 9
		fire.Heat = 12
		fire.Parent = car.body
		local smoke = Instance.new("Smoke")
		smoke.Size = 8
		smoke.RiseVelocity = 6
		smoke.Opacity = 0.35
		smoke.Color = Color3.fromRGB(40, 40, 40)
		smoke.Parent = car.body
		-- the pump is free again right away; the wreck burns on the road for a while
		if p.car == car then
			p.car = nil
		end
		task.wait(FuelState.cfg.WreckSeconds)
		fire.Enabled = false
		smoke.Enabled = false
		task.wait(2)
		car.body:Destroy()
	end)
end

return Cars
