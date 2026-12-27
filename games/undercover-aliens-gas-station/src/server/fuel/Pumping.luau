--!strict
-- Taking the nozzle, filling a car, and pouring a jerry can into a tank.

local RunService = game:GetService("RunService")
local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local ProductArt = require(script.Parent.Parent.store.ProductArt)
local Anim = require(script.Parent.Parent.util.Anim)

local FuelState = require(script.Parent.FuelState)
type Pump = FuelState.Pump

local Hose = require(script.Parent.Hose)
local Cars = require(script.Parent.Cars)

local Pumping = {}

-- UI push / detach

function Pumping.push(p: Pump)
	local s = p.session
	local car = p.car
	if not s or not car then
		return
	end
	local tanks = {}
	for _, ft in FuelState.cfg.FuelTypes do
		tanks[ft] = FuelState.state:tank(p.tank, ft)
	end
	FuelState.remote:FireClient(s.player, {
		open = true,
		pump = p.index,
		want = car.want,
		target = car.target,
		dispensed = s.dispensed,
		selected = s.selected,
		holding = s.holding,
		tanks = tanks,
		guided = car.guided == true,
	})
	car.bubble.Text = Cars.bubbleText(car, p)
end

function Pumping.closeUi(plr: Player)
	FuelState.remote:FireClient(plr, { open = false })
end

function Pumping.detach(p: Pump, plr: Player)
	local s = p.session
	local car = p.car
	if not p.attached or not s or not car then
		return
	end
	if car.guided and s.dispensed < car.target * 0.95 then
		FuelState.notify(
			plr,
			"⛽ Not yet! Pick " .. car.want .. " and HOLD to pump until the bar reaches the line",
			"warn"
		)
		return
	end
	if Carry.get(plr) then
		FuelState.notify(plr, "Free your hands to take the nozzle back", "warn")
		return
	end
	p.attached = false
	p.session = nil
	Pumping.closeUi(s.player)
	-- nozzle back in hand: it must be hung up on the holster
	Carry.set(plr, { kind = "Nozzle", pump = p.index })
	p.nozzleWith = plr
	Hose.setHose(p, Hose.handAttachment(plr))
	p.holsterPrompt.ActionText = "Hang up nozzle"

	local litres = s.dispensed
	if litres <= 0 then
		FuelState.notify(plr, "The driver drove off — you never pumped anything", "warn")
		FuelState.state:addRep(FuelState.cfg.Rep.lostCar)
		Cars.carLeave(p, car)
		return
	end
	if s.selected ~= car.want or s.wrong then
		car.bubble.Text = "💥 WRONG FUEL!"
		FuelState.notify(nil, "💥 Wrong fuel! The car made it a few metres and EXPLODED. No pay.", "warn")
		FuelState.state:addRep(FuelState.cfg.Rep.wrongFuel)
		FuelState.onSuspicion(FuelState.cfg.Incident.wrongFuel)
		task.delay(1.2, Cars.carExplode, p, car)
		return
	end
	local billed = math.min(litres, car.target)
	local pay = math.floor(billed * FuelState.cfg.FuelInfo[car.want].price + 0.5)
	if litres < car.target * 0.9 then
		car.bubble.Text = "☹ Not full..."
		FuelState.state:addRep(-1)
	else
		car.bubble.Text = "🙂 Thanks!"
		FuelState.state:addRep(FuelState.cfg.Rep.served)
	end
	-- the driver pays straight into the station's cash (nothing dropped on the floor)
	FuelState.state:earn(pay, "fuel")
	FuelState.notify(plr, "+" .. FuelState.cfg.fmt(pay) .. " fuel", "cash")
	task.delay(1.5, Cars.carLeave, p, car)
end

-- Init

-- Pouring a jerry can: it floats from your hands to the pump's side, tips its spout over the filler, a stream
-- of fuel glugs in, then it tips back and vanishes (the empty can goes back to the supplier)
FuelState.pourAnim = function(plr: Player, fuel: string, body: BasePart)
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local can = ProductArt.jerryCan(fuel)
	Anim.ghost(can)
	can.Name = "PouringCan"
	local start = root.CFrame * CFrame.new(0, -0.35, -1.45)
	can:PivotTo(start)
	can.Parent = FuelState.folder
	local bp = body.Position
	local flat = Vector3.new(root.Position.X - bp.X, 0, root.Position.Z - bp.Z)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else body.CFrame.LookVector
	-- the pump face towards you (its half-depth along dir), a bit to your right and below eye level so the
	-- third-person camera behind you sees the can instead of your head hiding it
	local reach = math.abs(dir:Dot(body.CFrame.RightVector)) * body.Size.X / 2
		+ math.abs(dir:Dot(body.CFrame.LookVector)) * body.Size.Z / 2
	local right = Vector3.yAxis:Cross(dir)
	local filler = bp + dir * (reach + 0.05) + right * 1.8 - Vector3.new(0, body.Size.Y * 0.15, 0)
	-- upright beside the pump with the spout side (+X) towards it
	local hover = CFrame.fromMatrix(filler + dir * 0.9 + Vector3.new(0, 0.9, 0), -dir, Vector3.yAxis)
	local tipped = hover * CFrame.Angles(0, 0, math.rad(-105))
	Anim.move(can, start, hover, 0.35, 0.4)
	Anim.move(can, hover, tipped, 0.3)
	-- the stream from the spout down into the filler
	local info = FuelState.cfg.FuelInfo[fuel]
	local spout = (tipped * CFrame.new(ProductArt.CanSize.X * 0.3, ProductArt.CanSize.Y * 0.4, 0)).Position
	local len = math.max((spout - filler).Magnitude, 0.3)
	local stream = Util.part(
		{
			Name = "FuelStream",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(len, 0.14, 0.14),
			Color = info and info.color or Color3.new(1, 0.6, 0),
			Material = Enum.Material.Glass,
			Transparency = 0.25,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CFrame = CFrame.lookAt((spout + filler) / 2, filler) * CFrame.Angles(0, math.rad(90), 0),
		},
		FuelState.folder
	)
	Anim.sound(filler, FuelState.cfg.Sfx.Pour, 0.6, 1, FuelState.folder)
	-- a little glug wobble while it pours
	local t0 = os.clock()
	while os.clock() - t0 < 1.1 and can.Parent do
		can:PivotTo(tipped * CFrame.Angles(0, 0, math.rad(math.sin((os.clock() - t0) * 18) * 4)))
		RunService.Heartbeat:Wait()
	end
	stream:Destroy()
	Anim.move(can, tipped, hover, 0.25)
	-- shrink away
	local t1 = os.clock()
	local s0 = can:GetScale()
	while os.clock() - t1 < 0.25 and can.Parent do
		can:ScaleTo(s0 * math.max(0.05, 1 - (os.clock() - t1) / 0.25))
		RunService.Heartbeat:Wait()
	end
	can:Destroy()
end

return Pumping
