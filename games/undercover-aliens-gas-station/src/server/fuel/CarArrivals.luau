--!strict
-- Sends in cars that want fuel, and traffic that only passes.

local TweenService = game:GetService("TweenService")
local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local CarArt = require(script.Parent.CarArt)

local FuelState = require(script.Parent.FuelState)
type Car = FuelState.Car

local Hose = require(script.Parent.Hose)
local Cars = require(script.Parent.Cars)
local Pumping = require(script.Parent.Pumping)

local CarArrivals = {}

function CarArrivals.spawnCar(opts: { want: string?, target: number?, patient: boolean? }?)
	local free = {}
	for i = 1, FuelState.state:pumpCount() do
		local p = FuelState.pumps[i]
		if p and not p.car then
			table.insert(free, p)
		end
	end
	if #free == 0 then
		return
	end
	local p = free[FuelState.rng:NextInteger(1, #free)]
	local body, port = Cars.makeCar()
	local mk = FuelState.station.Markers
	-- CarStop: where the car parks, LookVector = the way it drives along the pump
	local stopPart = p.model:FindFirstChild("CarStop") :: BasePart
	local stop = stopPart.Position
	local entry = stop - stopPart.CFrame.LookVector * FuelState.cfg.CarLaneRun
	body.CFrame = CFrame.new(Cars.onGround(mk.CarSpawn.Position)) * CFrame.Angles(0, math.rad(-90), 0)
	body.Parent = FuelState.folder
	local bubble = Util.billboard(body, "Bubble", UDim2.fromScale(6, 1.8), Vector3.new(0, 5, 0), 90)
	-- a red outline so a car that needs fuel stands out
	local outline = Instance.new("UIStroke")
	outline.Color = Color3.fromRGB(220, 30, 30)
	outline.Thickness = 3
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Parent = bubble.Parent
	local car: Car = {
		body = body,
		pump = p.index,
		want = if opts and opts.want then opts.want else Cars.pickFuel(),
		target = if opts and opts.target
			then opts.target
			else FuelState.rng:NextInteger(FuelState.cfg.CarRequest[1], FuelState.cfg.CarRequest[2]),
		waiting = false,
		patienceEnds = math.huge,
		gone = false,
		bubble = bubble,
		port = port,
		guided = opts ~= nil and opts.patient == true,
	}
	bubble.Text = Cars.bubbleText(car, p)
	p.car = car

	-- the car prompt: attach / detach the nozzle
	local cp = Util.prompt(body, "Attach nozzle", "Car", 0.3)
	cp.GamepadKeyCode = Enum.KeyCode.ButtonX
	cp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	cp.Enabled = false
	cp.Triggered:Connect(function(plr)
		if car.gone or not car.waiting then
			return
		end
		if p.attached then
			Pumping.detach(p, plr)
			return
		end
		local h = Carry.get(plr)
		if not h or h.kind ~= "Nozzle" or h.pump ~= p.index then
			FuelState.notify(plr, "Take the nozzle from this car's pump first", "warn")
			return
		end
		Carry.set(plr, nil)
		p.nozzleWith = nil
		p.attached = true
		Hose.setHose(p, car.port)
		p.session = { player = plr, selected = nil, dispensed = 0, holding = false }
		cp.ActionText = "Detach nozzle"
		Pumping.push(p)
	end)

	task.spawn(function()
		-- along the road, down into the forecourt behind the pump, then pull up alongside it
		for _, leg in { { Vector3.new(entry.X, stop.Y, mk.CarSpawn.Position.Z), 60 }, { entry, 22 }, { stop, 14 } } do
			Cars.driveTo(body, leg[1], leg[2])
			if car.gone then
				return
			end
		end
		car.waiting = true
		car.patienceEnds = if opts and opts.patient then math.huge else os.clock() + FuelState.cfg.CarPatience
		cp.Enabled = true
		-- the waiting car glows so you can spot which pump needs you
		local hl = Instance.new("Highlight")
		hl.Name = "WaitGlow"
		hl.FillColor = Color3.fromRGB(255, 200, 40)
		hl.FillTransparency = 0.75
		hl.OutlineColor = Color3.fromRGB(255, 220, 60)
		hl.DepthMode = Enum.HighlightDepthMode.Occluded
		hl.Parent = body
	end)
end

-- Passing traffic
-- scenery: cars drive by on the road both ways and never stop (near lane = the way fuel customers come in)

function CarArrivals.spawnTraffic()
	local mk = FuelState.station.Markers
	local a, b = mk.CarSpawn.Position, mk.CarExit.Position
	local dirX = if b.X >= a.X then 1 else -1
	local roadZ, y = a.Z, a.Y
	local away = if roadZ >= mk.DoorOutside.Position.Z then 1 else -1 -- the far lane is away from the shop
	local x0, x1 = a.X - dirX * FuelState.cfg.TrafficOverrun, b.X + dirX * FuelState.cfg.TrafficOverrun
	local from, to
	if FuelState.rng:NextNumber() < 0.5 then
		from, to = Vector3.new(x0, y, roadZ), Vector3.new(x1, y, roadZ)
	else
		-- the other lane is the shop-side half of the road (the old sign put it off the road, on the grass)
		local z = roadZ - away * FuelState.cfg.TrafficLaneGap
		from, to = Vector3.new(x1, y, z), Vector3.new(x0, y, z)
	end
	from, to = Cars.onGround(from), Cars.onGround(to)
	local body = CarArt.make(FuelState.rng, true)
	body.Name = "Traffic"
	body.CFrame = CFrame.lookAt(from, to)
	body.Parent = FuelState.folder
	table.insert(FuelState.traffic, body)
	local tw = TweenService:Create(
		body,
		TweenInfo.new((to - from).Magnitude / FuelState.cfg.TrafficSpeed, Enum.EasingStyle.Linear),
		{ CFrame = CFrame.lookAt(to, to + (to - from).Unit) }
	)
	tw.Completed:Connect(function()
		local i = table.find(FuelState.traffic, body)
		if i then
			table.remove(FuelState.traffic, i)
		end
		body:Destroy()
	end)
	tw:Play()
end

function CarArrivals.clearTraffic()
	for _, body in FuelState.traffic do
		body:Destroy()
	end
	table.clear(FuelState.traffic)
end

return CarArrivals
