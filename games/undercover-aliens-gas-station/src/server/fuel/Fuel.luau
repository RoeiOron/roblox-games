--!strict
-- The pumps as the rest of the game sees them: starts, ticks and answers questions about them.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local CarArt = require(script.Parent.CarArt)

local FuelState = require(script.Parent.FuelState)
type Session = FuelState.Session

type Pump = FuelState.Pump

local PumpScreens = require(script.Parent.PumpScreens)
local Hose = require(script.Parent.Hose)
local Cars = require(script.Parent.Cars)
local CarArrivals = require(script.Parent.CarArrivals)
local Pumping = require(script.Parent.Pumping)

local Fuel = {}

function Fuel.init(c: any, s: any, n: (Player?, string, string?) -> (), sus: (number) -> ())
	FuelState.cfg, FuelState.state, FuelState.notify, FuelState.onSuspicion = c, s, n, sus
	CarArt.init(c)
	FuelState.station = workspace:WaitForChild("Station")
	FuelState.folder = Instance.new("Folder")
	FuelState.folder.Name = "LiveFuel"
	FuelState.folder.Parent = FuelState.station
	FuelState.remote = Util.remote("Fuel")

	for _, m in FuelState.station.Pumps:GetChildren() do
		local i = m:GetAttribute("PumpIndex")
		if typeof(i) ~= "number" or not m:IsA("Model") then
			continue
		end
		local holster = m:FindFirstChild("Holster") :: BasePart
		local hAtt = Instance.new("Attachment")
		hAtt.Parent = holster
		local beam = Instance.new("Beam")
		beam.Attachment0 = hAtt
		beam.Width0, beam.Width1 = 0.25, 0.25
		beam.Color = ColorSequence.new(Color3.fromRGB(25, 25, 25))
		beam.CurveSize0, beam.CurveSize1 = -2, 2
		beam.FaceCamera = true
		beam.Enabled = false
		beam.Parent = holster
		local hp = Util.prompt(holster, "Take nozzle", "Pump " .. i, 0)
		hp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		local tankIndex = m:GetAttribute("TankIndex")
		local p: Pump = {
			index = i,
			tank = if typeof(tankIndex) == "number" then tankIndex else i,
			model = m,
			holster = holster,
			holsterAtt = hAtt,
			beam = beam,
			holsterPrompt = hp,
			car = nil,
			nozzleWith = nil,
			attached = false,
			session = nil,
		}
		FuelState.pumps[i] = p

		hp.Triggered:Connect(function(plr)
			local h = Carry.hands(plr)
			if h and h.kind == "Nozzle" then
				if h.pump ~= i then
					FuelState.notify(plr, "That nozzle belongs to pump " .. tostring(h.pump), "warn")
					return
				end
				Carry.set(plr, nil)
				p.nozzleWith = nil
				Hose.setHose(p, nil)
				hp.ActionText = "Take nozzle"
				return
			end
			if h then
				FuelState.notify(plr, "Your hands are full", "warn")
				return
			end
			if p.nozzleWith or p.attached then
				FuelState.notify(plr, "The nozzle is already in use", "warn")
				return
			end
			Carry.set(plr, { kind = "Nozzle", pump = i })
			p.nozzleWith = plr
			Hose.setHose(p, Hose.handAttachment(plr))
			hp.ActionText = "Hang up nozzle"
		end)

		-- side B of an island shares side A's tanks: only side A has the refill prompt
		if m:GetAttribute("SideB") then
			continue
		end
		local body = m:FindFirstChild("Body") :: BasePart
		local rp = Util.prompt(body, "Refill tank", "Pump " .. i, 1.0)
		rp.Name = "RefillPrompt"
		rp.UIOffset = Vector2.new(0, 60)
		-- E like everything else: only offered while holding a jerry can (client PromptFocus), so it never
		-- competes with the holster's E
		rp:SetAttribute("Needs", "Can")
		rp.GamepadKeyCode = Enum.KeyCode.ButtonY
		rp.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
		rp.Triggered:Connect(function(plr)
			local h = Carry.get(plr)
			if not h or h.kind ~= "Can" or not h.fuel then
				FuelState.notify(plr, "Bring a jerry can (order fuel on the Alien Screen)", "warn")
				return
			end
			local added = FuelState.state:pour(p.tank, h.fuel, FuelState.cfg.CanLitres)
			if added <= 0 then
				FuelState.notify(plr, "The " .. h.fuel .. " tank is already full", "warn")
				return
			end
			Carry.set(plr, nil)
			FuelState.notify(plr, string.format("Poured %dL of %s", math.floor(added), h.fuel), "ok")
			-- the can goes up to the pump, tips over and glugs it in; the pump screen updates when it's done
			task.spawn(function()
				local ok, err = pcall(FuelState.pourAnim, plr, h.fuel :: string, body)
				if not ok then
					warn("[Fuel] pour:", err)
				end
				PumpScreens.refreshScreens()
			end)
		end)
	end

	FuelState.remote.OnServerEvent:Connect(function(plr, req)
		if type(req) ~= "table" then
			return
		end
		-- stopping (release / detach) is never rate-limited: fast clicking used to drop the release and the pump kept running
		local stopping = (req.op == "hold" and req.on ~= true) or req.op == "detach"
		if not stopping and FuelState.limited(plr) then
			return
		end
		local p = FuelState.pumps[tonumber(req.pump) or 0]
		if not p or not p.session or p.session.player ~= plr then
			return
		end
		local s2 = p.session :: Session
		if req.op == "select" and type(req.ft) == "string" and FuelState.cfg.FuelInfo[req.ft] then
			local gc = p.car
			if gc and gc.guided and req.ft ~= gc.want then
				FuelState.notify(plr, "⛽ This driver wants " .. gc.want .. " — pick that one", "warn")
				return
			end
			s2.selected = req.ft
			s2.holding = false
		elseif req.op == "hold" then
			s2.holding = req.on == true and s2.selected ~= nil
		elseif req.op == "detach" then
			Pumping.detach(p, plr)
			return
		end
		Pumping.push(p)
	end)

	-- dropped nozzles (player left / respawned) go back to the holster
	Players.PlayerRemoving:Connect(function(plr)
		for _, p in FuelState.pumps do
			if p.session and p.session.player == plr then
				p.session.holding = false
			end
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		for _, p in FuelState.pumps do
			local s3 = p.session
			if s3 and s3.holding and s3.selected and p.car then
				local want = FuelState.state:fuelRate() * dt
				local got = FuelState.state:draw(p.tank, s3.selected, want)
				s3.dispensed += got
				-- no auto-stop at the line: you can overfuel (only the ordered litres are paid)
				if p.car.guided and not (s3 :: any).fullNoted and s3.dispensed >= p.car.target - 0.001 then
					(s3 :: any).fullNoted = true
					FuelState.notify(s3.player, "✅ Full! Now press DETACH", "ok")
				end
				if got > 0 and s3.selected ~= p.car.want then
					s3.wrong = true -- any other fuel in their tank counts, even if you switch back before detaching
				end
				if got <= 0 then
					s3.holding = false
					FuelState.notify(
						s3.player,
						"The " .. s3.selected .. " tank is EMPTY — pour in a jerry can",
						"warn"
					)
				end
			end
			local holder = p.nozzleWith
			if holder then
				local h = if holder.Parent then Carry.get(holder) else nil
				-- the hose is only so long: walk too far and the nozzle is yanked out of your hands, back to the pump
				local char = holder.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				if
					h
					and h.kind == "Nozzle"
					and root
					and (root.Position - p.holster.Position).Magnitude > FuelState.cfg.HoseLength
				then
					Carry.set(holder, nil)
					h = nil
					FuelState.notify(
						holder,
						"⛽ The hose only reaches so far — the nozzle snapped back to the pump",
						"warn"
					)
				end
				if not h or h.kind ~= "Nozzle" then
					p.nozzleWith = nil
					Hose.setHose(p, nil)
					p.holsterPrompt.ActionText = "Take nozzle"
				end
			end
		end
		FuelState.pushAcc += dt
		if FuelState.pushAcc >= 0.12 then
			FuelState.pushAcc = 0
			for _, p in FuelState.pumps do
				if p.session then
					Pumping.push(p)
				end
			end
		end
		FuelState.screenAcc += dt
		if FuelState.screenAcc >= 0.5 then
			FuelState.screenAcc = 0
			PumpScreens.refreshScreens()
		end
	end)

	PumpScreens.refreshScreens()
end

function Fuel.setActive(on: boolean)
	FuelState.active = on
	FuelState.acc = 0
	if not on then
		CarArrivals.clearTraffic()
		for _, p in FuelState.pumps do
			if p.session then
				Pumping.closeUi(p.session.player)
				p.session = nil
			end
			p.attached = false
			if not p.nozzleWith then
				Hose.setHose(p, nil)
			end
			if p.car then
				p.car.gone = true
				p.car.body:Destroy()
				p.car = nil
			end
		end
	end
end

function Fuel.tick(dt: number)
	if not FuelState.active then
		return
	end
	FuelState.acc += dt
	if FuelState.autoCars and FuelState.acc >= FuelState.state:spawnInterval(FuelState.cfg.CarInterval) then
		FuelState.acc = 0
		CarArrivals.spawnCar()
	end
	if os.clock() >= FuelState.trafficAt then
		FuelState.trafficAt = os.clock()
			+ FuelState.rng:NextNumber(FuelState.cfg.TrafficInterval[1], FuelState.cfg.TrafficInterval[2])
		if #FuelState.traffic < FuelState.cfg.TrafficMax then
			local ok, err = pcall(CarArrivals.spawnTraffic)
			if not ok then
				warn("[Fuel] traffic:", err)
			end
		end
	end
	local now = os.clock()
	for _, p in FuelState.pumps do
		local car = p.car
		if car and car.waiting and not p.attached and now > car.patienceEnds then
			car.bubble.Text = "😠 Too slow!"
			FuelState.notify(nil, "😠 A driver left without fuel", "warn")
			FuelState.state:addRep(FuelState.cfg.Rep.lostCar)
			Cars.carLeave(p, car)
		end
	end
end

-- the guided first day: no random cars; the tutorial sends its own
function Fuel.setAutoCars(on: boolean)
	FuelState.autoCars = on
end

function Fuel.spawnGuidedCar(want: string, target: number)
	CarArrivals.spawnCar({ want = want, target = target, patient = true })
end

-- cars anywhere on the forecourt (arriving, waiting, being served or leaving)
function Fuel.carsPresent(): number
	local n = 0
	for _, p in FuelState.pumps do
		if p.car then
			n += 1
		end
	end
	return n
end

-- the first waiting car (for guide arrows)
function Fuel.firstCar(): (BasePart?, BasePart?)
	for _, p in FuelState.pumps do
		if p.car and not p.car.gone then
			return p.car.body, p.holster
		end
	end
	return nil, nil
end

-- where the guide stands in the pump routine for this player: "take" / "attach" / "pump" / "hang" / nil
function Fuel.stepFor(plr: Player): string?
	for _, p in FuelState.pumps do
		if p.session and p.session.player == plr then
			return "pump"
		end
		if p.nozzleWith == plr then
			return if p.car and not p.attached and not p.car.gone then "attach" else "hang"
		end
	end
	return "take"
end

function Fuel.waitingCars(): number
	local n = 0
	for _, p in FuelState.pumps do
		if p.car and p.car.waiting and not p.attached then
			n += 1
		end
	end
	return n
end

Fuel.refreshScreens = PumpScreens.refreshScreens
Fuel.detach = Pumping.detach
Fuel.push = Pumping.push

return Fuel
