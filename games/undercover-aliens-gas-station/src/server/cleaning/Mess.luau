--!strict
-- Mess: the everyday dirt of a gas station.
--   litter  cans, bottles, paper, cups, wrappers, burger boxes. Walk-ins drop some in the shop and on the
--           lot on their way out (more while the trash can is full), drivers toss some out by the pumps, and
--           every night the lot gets trashed. Pick pieces up into your trash bag (Config.TrashBagSize per
--           bag): Recycler = Alien Points, dumpster = just gone.
--   dirt    muddy shoe marks inside the front door, oil stains where cars stood. Scrub with a sponge boot.
--   stench  green clouds over a full trash can / dirty toilet (Alien turns them on and off).
-- While the store is open every piece of mess lying around slowly costs reputation.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)

local Mess = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local hasMop: (Player) -> boolean
local trashFull: () -> boolean
local station: any
local folder: Folder
local rng = Random.new()
local litter: { Model } = {}
local litterTaught = false -- Dad explains trash the first time some appears (once per server)
local dirt: { Model } = {}
local secAcc = 0

local FLOORS = { SalesFloor = true, Forecourt = true, BackLot = true, GarageFloor = true }

-- the floor under a point (shop floor, porch, forecourt, back lot); nil over shelves, the counter, pump
-- islands, cars, people
local function ground(pos: Vector3): Vector3?
	local skip: { Instance } = { folder }
	for _, n in { "LiveCustomers", "LiveFuel", "LiveAlien", "LiveStore" } do
		local f = station:FindFirstChild(n)
		if f then
			table.insert(skip, f)
		end
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(skip, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	local hit = workspace:Raycast(pos + Vector3.new(0, 4, 0), Vector3.new(0, -14, 0), params)
	if hit and (FLOORS[hit.Instance.Name] or (hit.Instance.Parent and hit.Instance.Parent.Name == "Porch")) then
		return hit.Position
	end
	return nil
end

local function part(
	m: Model,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material,
	shape: Enum.PartType?,
	extra: { [string]: any }?
): Part
	local props: { [string]: any } = {
		Name = name,
		Size = size,
		CFrame = cf,
		Color = color,
		Material = mat,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
	}
	if shape then
		props.Shape = shape
	end
	for k, v in extra or {} do
		props[k] = v
	end
	return Util.part(props, m)
end

local function sparkle(at: Vector3)
	local a = Util.part(
		{
			Name = "Sparkle",
			Size = Vector3.new(0.2, 0.2, 0.2),
			CFrame = CFrame.new(at + Vector3.new(0, 0.3, 0)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
		},
		folder
	)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 255, 230))
	e.LightEmission = 0.8
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(80, 80)
	e.Rate = 0
	e.Parent = a
	e:Emit(16)
	Debris:AddItem(a, 1.5)
end

local function forget(list: { Model }, m: Model)
	local i = table.find(list, m)
	if i then
		table.remove(list, i)
	end
end

-- Litter

local CAN_COLORS = {
	Color3.fromRGB(200, 40, 40),
	Color3.fromRGB(40, 110, 210),
	Color3.fromRGB(60, 170, 70),
	Color3.fromRGB(190, 190, 195),
}
local WRAP_COLORS = {
	Color3.fromRGB(240, 200, 40),
	Color3.fromRGB(240, 120, 30),
	Color3.fromRGB(220, 50, 60),
	Color3.fromRGB(150, 60, 180),
}
local KINDS = { "can", "can", "bottle", "paper", "paper", "cup", "wrapper", "box" }
local LITTER_SCALE = 1.4

local function pick<T>(t: { T }): T
	return t[rng:NextInteger(1, #t)]
end

-- Halloween event: costume junk instead of some of the usual trash. Lives in
-- server/events/halloween; if that folder or the event is gone this returns nil and nothing
-- changes.
local function hallow(): any?
	return if require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on()
		then require(script.Parent.Parent.events.halloween.HalloweenLitter)
		else nil
end

-- one piece lying at `at` (a floor point); returns the model and the part that carries the prompt
local function makeLitter(at: Vector3): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = "Litter"
	local base = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local kind = pick(KINDS)
	local main: BasePart
	local hl = hallow()
	if hl and rng:NextNumber() < 0.6 then
		main = hl.make(m, base, part, rng)
	elseif kind == "can" then
		-- crushed-ish soda can on its side
		main = part(
			m,
			"Can",
			Vector3.new(0.6, 0.32, 0.32),
			base * CFrame.new(0, 0.16, 0),
			pick(CAN_COLORS),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		part(
			m,
			"Rim",
			Vector3.new(0.04, 0.3, 0.3),
			base * CFrame.new(0.3, 0.16, 0),
			Color3.fromRGB(200, 200, 205),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
	elseif kind == "bottle" then
		main = part(
			m,
			"Bottle",
			Vector3.new(0.9, 0.34, 0.34),
			base * CFrame.new(0, 0.17, 0),
			Color3.fromRGB(175, 215, 235),
			Enum.Material.Glass,
			Enum.PartType.Cylinder,
			{ Transparency = 0.35 }
		)
		part(
			m,
			"Cap",
			Vector3.new(0.12, 0.18, 0.18),
			base * CFrame.new(0.5, 0.17, 0),
			Color3.fromRGB(30, 90, 200),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
	elseif kind == "paper" then
		main = part(
			m,
			"Paper",
			Vector3.new(0.5, 0.42, 0.48),
			base * CFrame.new(0, 0.2, 0) * CFrame.Angles(rng:NextNumber(0, 3), 0, rng:NextNumber(0, 3)),
			Color3.fromRGB(236, 232, 220),
			Enum.Material.Fabric
		)
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = Enum.MeshType.Sphere
		sm.Parent = main
	elseif kind == "cup" then
		-- coffee cup on its side
		main = part(
			m,
			"Cup",
			Vector3.new(0.6, 0.42, 0.42),
			base * CFrame.new(0, 0.21, 0),
			Color3.fromRGB(245, 245, 240),
			Enum.Material.SmoothPlastic,
			Enum.PartType.Cylinder
		)
		part(
			m,
			"Sleeve",
			Vector3.new(0.22, 0.44, 0.44),
			base * CFrame.new(0.05, 0.21, 0),
			Color3.fromRGB(150, 100, 60),
			Enum.Material.Cardboard,
			Enum.PartType.Cylinder
		)
	elseif kind == "wrapper" then
		main = part(
			m,
			"Wrapper",
			Vector3.new(0.75, 0.06, 0.5),
			base * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-8, 8))),
			pick(WRAP_COLORS),
			Enum.Material.Foil
		)
		part(
			m,
			"Crinkle",
			Vector3.new(0.4, 0.08, 0.35),
			base * CFrame.new(0.2, 0.09, 0.05) * CFrame.Angles(0, math.rad(30), math.rad(20)),
			Color3.fromRGB(230, 230, 230),
			Enum.Material.Foil
		)
	else
		-- styrofoam burger box, lid half open
		main = part(
			m,
			"BoxBase",
			Vector3.new(0.7, 0.25, 0.65),
			base * CFrame.new(0, 0.125, 0),
			Color3.fromRGB(246, 244, 236),
			Enum.Material.SmoothPlastic
		)
		part(
			m,
			"BoxLid",
			Vector3.new(0.7, 0.06, 0.65),
			base * CFrame.new(0, 0.42, 0.42) * CFrame.Angles(math.rad(-60), 0, 0),
			Color3.fromRGB(246, 244, 236),
			Enum.Material.SmoothPlastic
		)
	end
	m.PrimaryPart = main
	-- built life-size, then blown up a bit so it reads on a phone screen; scaled about the floor point
	m.WorldPivot = CFrame.new(at)
	m:ScaleTo(LITTER_SCALE)
	return m, main
end

local function pickUp(plr: Player, m: Model)
	if not m.Parent then
		return
	end
	local h = Carry.hands(plr)
	if h and h.kind ~= "Trash" then
		notify(plr, "Your hands are full", "warn")
		return
	end
	local units = if h then (h.units or cfg.TrashBagSize) else 0
	if units >= cfg.TrashBagSize then
		notify(plr, "🗑 Your trash bag is full — Recycler for " .. cfg.PointsName .. ", or the dumpster", "warn")
		return
	end
	forget(litter, m)
	m:Destroy()
	Util.tidy(plr)
	if h then
		h.units = units + 1
		Carry.refresh(plr)
	else
		Carry.set(plr, { kind = "Trash", units = 1 })
	end
end

-- the Vacuum game pass: every piece of litter within `range` of `from` flies into the nozzle; returns how many
function Mess.vacuum(plr: Player, from: Vector3, range: number): number
	local n = 0
	for _, m in table.clone(litter) do
		if m.Parent and (m:GetPivot().Position - from).Magnitude <= range then
			forget(litter, m)
			n += 1
			Util.tidy(plr)
			-- whoosh: shrink towards the player, then gone
			local start = m:GetPivot()
			task.spawn(function()
				for k = 1, 8 do
					if not m.Parent then
						return
					end
					m:PivotTo(start:Lerp(CFrame.new(from), k / 8))
					task.wait(0.03)
				end
				m:Destroy()
			end)
		end
	end
	return n
end

-- the closest piece of litter (guide arrows)
function Mess.nearestLitter(from: Vector3): Vector3?
	local best: Vector3? = nil
	local bd = math.huge
	for _, m in litter do
		if m.Parent then
			local p = m:GetPivot().Position
			local d = (p - from).Magnitude
			if d < bd then
				best, bd = p, d
			end
		end
	end
	return best
end

-- the guided first day: no trash or dirt until the trash lesson at the end of day 1 (Tutorial)
local paused = false
function Mess.setPaused(on: boolean)
	paused = on
end

-- force = the tutorial's own lesson trash (made even while paused)
function Mess.litterAt(pos: Vector3, spread: number?, force: boolean?): boolean
	if paused and not force then
		return false
	end
	if #litter >= cfg.MaxLitter then
		return false
	end
	local s = spread or 1
	local want = pos + Vector3.new(rng:NextNumber(-s, s), 0, rng:NextNumber(-s, s))
	-- never right at a pump: its "Pick up" prompt would steal the nozzle prompt. Push it out to the clear radius.
	local pumps = (folder.Parent :: any):FindFirstChild("Pumps")
	if pumps then
		for _, pm in pumps:GetChildren() do
			if pm:IsA("Model") then
				local c = pm:GetPivot().Position
				local flat = Vector3.new(want.X - c.X, 0, want.Z - c.Z)
				if flat.Magnitude < cfg.LitterPumpClear then
					local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(1, 0, 0)
					want = Vector3.new(c.X, want.Y, c.Z) + dir * (cfg.LitterPumpClear + rng:NextNumber(0, 1.5))
				end
			end
		end
	end
	local at = ground(want)
	if not at then
		return false
	end
	local m, main = makeLitter(at)
	m.Parent = folder
	table.insert(litter, m)
	if not litterTaught and notify and not force then
		litterTaught = true
		notify(
			nil,
			'👽 Dad: "Humans drop TRASH everywhere. Pick it up (E) into your bag, then put it in the trash analyzer in the back room and press its button: free Alien Points!"',
			"info"
		)
	end
	Util.prompt(main, "Pick up", "Trash", 0).Triggered:Connect(function(plr)
		pickUp(plr, m)
	end)
	return true
end

-- Dirt

local UP = CFrame.Angles(0, 0, math.pi / 2) -- part cylinder axis X -> up: a flat disc on the floor
local DIRT_GAP = 2.5 -- studs: no new mark this close to an existing one

local function makeDirt(at: Vector3, oil: boolean): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = if oil then "OilStain" else "Dirt"
	local color = if oil then Color3.fromRGB(28, 25, 24) else Color3.fromRGB(92, 66, 42)
	local mat = if oil then Enum.Material.SmoothPlastic else Enum.Material.Sand
	local extra = { Transparency = if oil then 0.1 else 0.2, Reflectance = if oil then 0.15 else 0 }
	local base = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0)
	local d = rng:NextNumber(2, 3)
	local main = part(
		m,
		"Smudge",
		Vector3.new(0.03, d, d * rng:NextNumber(0.6, 0.9)),
		base * CFrame.new(0, 0.02, 0) * UP,
		color,
		mat,
		Enum.PartType.Cylinder,
		extra
	)
	-- a few smaller blobs around it (each a hair higher so they don't flicker into each other)
	for i = 1, rng:NextInteger(2, 3) do
		local r = rng:NextNumber(0.6, 1.2)
		local off = Vector3.new(rng:NextNumber(-1.3, 1.3), 0.02 + i * 0.004, rng:NextNumber(-1.3, 1.3))
		part(m, "Blob", Vector3.new(0.03, r, r), base * CFrame.new(off) * UP, color, mat, Enum.PartType.Cylinder, extra)
	end
	if not oil then
		-- muddy footprints walking off it
		for i = 1, 4 do
			local side = if i % 2 == 0 then 0.35 else -0.35
			part(
				m,
				"Step",
				Vector3.new(0.03, 0.45, 0.85),
				base * CFrame.new(side, 0.035, -d / 2 - i * 0.9) * UP,
				color,
				mat,
				Enum.PartType.Cylinder,
				{ Transparency = 0.25 + i * 0.12 }
			)
		end
	end
	m.PrimaryPart = main
	return m, main
end

function Mess.dirtAt(pos: Vector3, oil: boolean?, spread: number?): boolean
	if paused then
		return false
	end
	if #dirt >= cfg.MaxDirt then
		return false
	end
	local s = spread or 1
	local at = ground(pos + Vector3.new(rng:NextNumber(-s, s), 0, rng:NextNumber(-s, s)))
	if not at then
		return false
	end
	for _, d in dirt do
		-- already a mark here: it just gets dirtier, no pile of overlapping blobs
		local q = d.PrimaryPart
		if q and (q.Position - at).Magnitude < DIRT_GAP then
			return false
		end
	end
	local m, main = makeDirt(at, oil == true)
	m.Parent = folder
	table.insert(dirt, m)
	local what = if oil then "Oil stain" else "Dirt"
	Util.prompt(main, "Scrub", what, 1.0).Triggered:Connect(function(plr)
		if not m.Parent or not hasMop(plr) then
			return
		end
		forget(dirt, m)
		sparkle(main.Position)
		m:Destroy()
	end)
	return true
end

-- Stench

-- green cloud over a part (full trash can, dirty toilet)
function Mess.stench(p: BasePart, on: boolean)
	local e = p:FindFirstChild("Stench") :: ParticleEmitter?
	if not e and on then
		local n = Instance.new("ParticleEmitter")
		n.Name = "Stench"
		n.Texture = "rbxasset://textures/particles/smoke_main.dds"
		n.Color = ColorSequence.new(Color3.fromRGB(130, 200, 60), Color3.fromRGB(90, 140, 40))
		n.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		})
		n.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) })
		n.Lifetime = NumberRange.new(2, 3)
		n.Speed = NumberRange.new(1, 1.8)
		n.SpreadAngle = Vector2.new(25, 25)
		n.LightEmission = 0.2
		n.Rate = 5
		n.RotSpeed = NumberRange.new(-20, 20)
		n.EmissionDirection = Enum.NormalId.Top
		n.Parent = p
		e = n
	end
	if e then
		e.Enabled = on
	end
end

-- Spawning

-- litter chances are doubled (Config.LitterFullCanMult) while the trash can is full
function Mess.litterMult(): number
	return if trashFull() then cfg.LitterFullCanMult else 1
end

-- a random point on the forecourt: near the shop front, around the pumps or anywhere on the lot
local function lotPoint(): Vector3
	local roll = rng:NextNumber()
	if roll < 0.35 then
		return Vector3.new(rng:NextNumber(-20, 20), 1, rng:NextNumber(4, 18)) -- walkway in front of the shop
	end
	if roll < 0.75 then
		local stops = {}
		for _, pm in station.Pumps:GetChildren() do
			local s = pm:FindFirstChild("CarStop")
			if s and s:IsA("BasePart") then
				table.insert(stops, s.Position)
			end
		end
		if #stops > 0 then
			local s = stops[rng:NextInteger(1, #stops)]
			return Vector3.new(s.X + rng:NextNumber(-8, 8), 1, s.Z + rng:NextNumber(-12, 12))
		end
	end
	return Vector3.new(rng:NextNumber(-45, 60), 1, rng:NextNumber(6, 80))
end

-- after closing: the lot is full of garbage and there's mud on the asphalt in front of the porch by morning
function Mess.overnight()
	local n = 0
	for _ = 1, cfg.OvernightLitter * 3 do
		if n >= cfg.OvernightLitter then
			break
		end
		if Mess.litterAt(lotPoint(), 0) then
			n += 1
		end
	end
	for _ = 1, cfg.OvernightDirt do
		Mess.dirtAt(Vector3.new(rng:NextNumber(-12, 12), 1, rng:NextNumber(15, 22)), false, 0)
	end
	if n > 0 then
		notify(nil, "🌙 Overnight the lot got trashed — pick it up before you open", "warn")
	end
end

-- Lifecycle

function Mess.init(c: any, s: any, n: (Player?, string, string?) -> (), mop: (Player) -> boolean, full: () -> boolean)
	cfg, state, notify, hasMop, trashFull = c, s, n, mop, full
	station = workspace:WaitForChild("Station")
	folder = Instance.new("Folder")
	folder.Name = "LiveMess"
	folder.Parent = station
end

-- opening hours: mess left lying around costs reputation (capped)
function Mess.tick(dt: number)
	secAcc += dt
	if secAcc < 1 then
		return
	end
	secAcc -= 1
	local perMin = #litter * cfg.Rep.litterPerMin + #dirt * cfg.Rep.dirtPerMin
	if perMin < 0 then
		state:addRep(math.max(cfg.Rep.messCapPerMin, perMin) / 60)
	end
end

function Mess.counts(): (number, number)
	return #litter, #dirt
end

return Mess
