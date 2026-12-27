--!strict
-- The truck that brings an order, and the crates it leaves.

local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local ProductArt = require(script.Parent.ProductArt)

local StoreState = require(script.Parent.StoreState)

local DeliveryTruck = {}

-- Delivery

-- the delivery truck: a cardboard box truck that backs up to the back door, opens its rear doors and
-- WAITS there until every box has been carried off. Local frame: -Z = front (cab), +Z = the open rear;
-- the cargo floor is FLOOR_Y studs above the ground.
local CARGO_W, CARGO_H, CARGO_L = 7.6, 6.4, 11.5
local FLOOR_Y = 2.2
local TRUCK_SLOTS = 12

local function makeTruck(): Model
	local m = Instance.new("Model")
	m.Name = "DeliveryTruck"
	local CARD = Color3.fromRGB(190, 146, 92)
	local DARK = Color3.fromRGB(150, 110, 66)
	local root = Util.part(
		{ Name = "Root", Size = Vector3.new(1, 1, 1), Transparency = 1, CanCollide = false, CFrame = CFrame.new() },
		m
	)
	m.PrimaryPart = root
	local function add(name: string, size: Vector3, cf: CFrame, props: { [string]: any }?): BasePart
		local t: { [string]: any } = {
			Name = name,
			Size = size,
			Color = CARD,
			Material = Enum.Material.Cardboard,
			CFrame = cf,
			CanCollide = true,
		}
		for k, v in props or {} do
			t[k] = v
		end
		return Util.part(t, m)
	end
	local y0 = FLOOR_Y
	-- cargo box: floor, roof, side walls, front wall; the rear is open
	add("Floor", Vector3.new(CARGO_W, 0.3, CARGO_L), CFrame.new(0, y0 - 0.15, 0), { Color = DARK })
	add("Roof", Vector3.new(CARGO_W, 0.3, CARGO_L), CFrame.new(0, y0 + CARGO_H + 0.15, 0))
	local left = add("WallL", Vector3.new(0.3, CARGO_H, CARGO_L), CFrame.new(-CARGO_W / 2 + 0.15, y0 + CARGO_H / 2, 0))
	local right = add("WallR", Vector3.new(0.3, CARGO_H, CARGO_L), CFrame.new(CARGO_W / 2 - 0.15, y0 + CARGO_H / 2, 0))
	add("WallF", Vector3.new(CARGO_W, CARGO_H, 0.3), CFrame.new(0, y0 + CARGO_H / 2, -CARGO_L / 2 + 0.15))
	-- rear doors swung wide open against the sides
	for i = -1, 1, 2 do
		local hinge = Vector3.new(i * CARGO_W / 2, y0 + CARGO_H / 2, CARGO_L / 2)
		add(
			"Door",
			Vector3.new(CARGO_W / 2 - 0.1, CARGO_H - 0.2, 0.2),
			CFrame.new(hinge) * CFrame.Angles(0, math.rad(i * -100), 0) * CFrame.new(-i * (CARGO_W / 4), 0, 0.1),
			{ Color = DARK }
		)
	end
	-- cab
	local cabL = 4.2
	local cab = add("Cab", Vector3.new(CARGO_W - 0.4, 4.6, cabL), CFrame.new(0, y0 + 1.9, -CARGO_L / 2 - cabL / 2))
	add("Hood", Vector3.new(CARGO_W - 0.4, 2.2, 1.6), CFrame.new(0, y0 + 0.6, -CARGO_L / 2 - cabL - 0.8))
	add(
		"Windshield",
		Vector3.new(CARGO_W - 1.4, 1.8, 0.15),
		CFrame.new(0, y0 + 3.2, -CARGO_L / 2 - cabL - 0.02),
		{ Color = Color3.fromRGB(120, 255, 140), Material = Enum.Material.Neon, Transparency = 0.2 }
	)
	add(
		"Bumper",
		Vector3.new(CARGO_W, 0.6, 0.6),
		CFrame.new(0, y0 - 0.5, -CARGO_L / 2 - cabL - 1.6),
		{ Color = Color3.fromRGB(70, 70, 74), Material = Enum.Material.Metal }
	)
	-- wheels (cardboard truck, real rubber)
	for _, z in { -CARGO_L / 2 - cabL + 1.4, CARGO_L / 2 - 2.2 } do
		for i = -1, 1, 2 do
			add(
				"Wheel",
				Vector3.new(0.9, 2.4, 2.4),
				CFrame.new(i * (CARGO_W / 2 - 0.2), 1.2, z),
				{
					Shape = Enum.PartType.Cylinder,
					Color = Color3.fromRGB(25, 25, 28),
					Material = Enum.Material.SmoothPlastic,
				}
			)
		end
	end
	-- (no ramp: the boxes are grabbed from the open rear, and the loose board looked like junk)
	-- "TOTALLY NORMAL DELIVERIES" drawn on both sides
	for _, side in { left, right } do
		local g = Instance.new("SurfaceGui")
		g.Face = if side == left then Enum.NormalId.Left else Enum.NormalId.Right
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(0.9, 0.5)
		t.Position = UDim2.fromScale(0.05, 0.25)
		t.TextScaled = true
		t.Font = Enum.Font.PermanentMarker
		t.Text = "📦 TOTALLY NORMAL\nDELIVERIES CO."
		t.TextColor3 = Color3.fromRGB(60, 40, 20)
		t.Parent = g
		g.Parent = side
	end
	-- lights so the truck reads in the dark: two headlights (real beams), red tail lights, orange LED strips along the box
	local function glow(name: string, size: Vector3, cf: CFrame, color: Color3): BasePart
		return add(
			name,
			size,
			cf,
			{ Color = color, Material = Enum.Material.Neon, CanCollide = false, CastShadow = false }
		)
	end
	local frontZ = -CARGO_L / 2 - cabL - 1.62
	for i = -1, 1, 2 do
		local hl = glow(
			"Headlight",
			Vector3.new(1.1, 0.8, 0.2),
			CFrame.new(i * 2.3, y0 + 0.7, frontZ),
			Color3.fromRGB(255, 244, 200)
		)
		local beam = Instance.new("SpotLight")
		beam.Face = Enum.NormalId.Front
		beam.Range = 45
		beam.Angle = 65
		beam.Brightness = 4
		beam.Color = Color3.fromRGB(255, 240, 200)
		beam.Parent = hl
		local tail = glow(
			"Taillight",
			Vector3.new(0.8, 0.7, 0.2),
			CFrame.new(i * (CARGO_W / 2 - 0.5), y0 + 0.5, CARGO_L / 2 + 0.1),
			Color3.fromRGB(255, 40, 40)
		)
		local tl = Instance.new("PointLight")
		tl.Range = 10
		tl.Brightness = 1.5
		tl.Color = Color3.fromRGB(255, 50, 50)
		tl.Parent = tail
	end
	local LED = Color3.fromRGB(255, 140, 30)
	for i = -1, 1, 2 do
		for _, y in { y0 + 0.3, y0 + CARGO_H - 0.1 } do
			local strip = glow(
				"LedStrip",
				Vector3.new(0.12, 0.22, CARGO_L - 0.4),
				CFrame.new(i * (CARGO_W / 2 + 0.07), y, 0),
				LED
			)
			if y == y0 + 0.3 then
				local pl = Instance.new("PointLight")
				pl.Range = 14
				pl.Brightness = 1.4
				pl.Color = LED
				pl.Parent = strip
			end
		end
	end
	glow("LedRoof", Vector3.new(CARGO_W - 0.6, 0.12, 0.22), CFrame.new(0, y0 + CARGO_H + 0.33, -CARGO_L / 2 + 0.4), LED)
	local _ = cab
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
		end
	end
	return m
end

-- where truck slot k (1..12) sits, in the truck's frame: 3 across, 4 deep from the rear
local function slotOffset(k: number): CFrame
	local col, row = (k - 1) % 3, (k - 1) // 3
	return CFrame.new(-2.4 + col * 2.4, FLOOR_Y + ProductArt.BoxSize.Y / 2, CARGO_L / 2 - 1.4 - row * 2.6)
end

local MAX_GROUND_CRATES = 48

-- the next free spot in the delivery grid (4 wide, rows going back), so new crates never land on old ones
local function nextCrateSpot(): (Vector3?, number?)
	local drop = (StoreState.station :: any).Props.DeliveryDrop.Position
	local taken: { [number]: boolean } = {}
	local n = 0
	for _, c in StoreState.liveFolder:GetChildren() do
		if c.Name == "Crate" then
			n += 1
			local k = c:GetAttribute("Spot")
			if type(k) == "number" then
				taken[k] = true
			end
		end
	end
	if n >= MAX_GROUND_CRATES then
		return nil
	end
	for k = 1, MAX_GROUND_CRATES do
		if not taken[k] then
			local col, row = (k - 1) % 4, (k - 1) // 4
			return drop + Vector3.new(-3 + col * 2, 0, -3 + row * 2.2), k
		end
	end
	return nil
end

local truck: Model? = nil

function DeliveryTruck.spawnCrate(item: any, truckSlot: number?, at: CFrame?)
	local pos, spot
	local rot = CFrame.new()
	if at then
		-- put down by a player: right there on the floor (at = floor point + facing)
		pos = at.Position + Vector3.new(0, 0.45, 0)
		rot = at.Rotation
	elseif truckSlot and truck then
		rot = (truck :: Model):GetPivot().Rotation
		pos = ((truck :: Model):GetPivot() * slotOffset(truckSlot)).Position
			- Vector3.new(0, ProductArt.BoxSize.Y / 2 - 0.45, 0)
	else
		pos, spot = nextCrateSpot()
	end
	if not pos then
		StoreState.notify(
			nil,
			"📦 No room left at the back door — some stock was lost. Shelve your crates!",
			"warn"
		)
		return
	end
	local crate: Instance
	if item.kind == "Box" then
		local prod = StoreState.cfg.Products[item.product]
		local units = math.clamp(math.floor(tonumber(item.units) or prod.perBox), 1, prod.perBox)
		-- an open cardboard box with the products inside
		local box = ProductArt.box(item.product, units)
		box.Name = "Crate"
		box:PivotTo(CFrame.new(pos + Vector3.new(0, ProductArt.BoxSize.Y / 2 - 0.45, 0)) * rot)
		local core = box.PrimaryPart :: BasePart
		core.CanCollide = true
		core.CanQuery = true
		box.Parent = StoreState.liveFolder
		crate = box
		crate:SetAttribute("Spot", spot)
		crate:SetAttribute("TruckSlot", truckSlot)
		crate:SetAttribute("Kind", "Box")
		crate:SetAttribute("Product", item.product)
		crate:SetAttribute("Units", units)
		Util.prompt(core, "Pick up", prod.name .. " (" .. units .. ")", 0.3).Triggered:Connect(function(plr)
			if not crate.Parent then
				return
			end
			if Carry.hands(plr) then
				StoreState.notify(plr, "Your hands are full", "warn")
				return
			end
			Carry.set(plr, { kind = "Box", product = item.product, units = units })
			crate:Destroy()
		end)
	else
		local info = StoreState.cfg.FuelInfo[item.fuel]
		-- a proper jerry can in the fuel's colour (ProductArt.jerryCan)
		local can = ProductArt.jerryCan(item.fuel)
		can.Name = "Crate"
		can:PivotTo(CFrame.new(pos + Vector3.new(0, 0.3, 0)) * rot)
		local core = can.PrimaryPart :: BasePart
		core.CanCollide = true
		core.CanQuery = true
		can.Parent = StoreState.liveFolder
		crate = can
		crate:SetAttribute("Spot", spot)
		crate:SetAttribute("TruckSlot", truckSlot)
		crate:SetAttribute("Kind", "Can")
		crate:SetAttribute("Fuel", item.fuel)
		Util.prompt(core, "Pick up", "Jerry can " .. info.name, 0.3).Triggered:Connect(function(plr)
			if not crate.Parent then
				return
			end
			if Carry.hands(plr) then
				StoreState.notify(plr, "Your hands are full", "warn")
				return
			end
			Carry.set(plr, { kind = "Can", fuel = item.fuel })
			crate:Destroy()
		end)
	end
end

local function freeTruckSlots(): { number }
	local used: { [number]: boolean } = {}
	for _, c in StoreState.liveFolder:GetChildren() do
		local k = c:GetAttribute("TruckSlot")
		if c.Name == "Crate" and type(k) == "number" then
			used[k] = true
		end
	end
	local free = {}
	for k = 1, TRUCK_SLOTS do
		if not used[k] then
			table.insert(free, k)
		end
	end
	return free
end

-- move every ready order item into a free truck slot; returns how many were loaded
local function loadTruck(): number
	local n = 0
	local free = freeTruckSlots()
	while #StoreState.deliveryQueue > 0 and #free > 0 do
		local order = StoreState.deliveryQueue[1]
		if os.clock() < order.readyAt then
			break
		end
		local item = table.remove(order.items, 1)
		if item then
			DeliveryTruck.spawnCrate(item, table.remove(free, 1))
			n += 1
		end
		if #order.items == 0 then
			table.remove(StoreState.deliveryQueue, 1)
		end
	end
	return n
end

local function moveTruck(m: Model, to: CFrame, speed: number)
	local from = m:GetPivot()
	local dist = (from.Position - to.Position).Magnitude
	local dur = math.max(0.3, dist / speed)
	local t0 = os.clock()
	while os.clock() - t0 < dur do
		local a = math.clamp((os.clock() - t0) / dur, 0, 1)
		a = a * a * (3 - 2 * a)
		m:PivotTo(from:Lerp(to, a))
		task.wait()
	end
	m:PivotTo(to)
end

local function showRamp(t: Model, on: boolean)
	local r = t:FindFirstChild("Ramp") :: BasePart?
	if r then
		r.Transparency = if on then 0 else 1
		r.CanCollide = on
	end
end

local function runVan()
	if StoreState.vanBusy then
		return
	end
	StoreState.vanBusy = true
	local ok, err = pcall(function()
		while #StoreState.deliveryQueue > 0 do
			while os.clock() < StoreState.deliveryQueue[1].readyAt do
				task.wait(0.5)
			end
			local mk = (StoreState.station :: any).Markers
			local spawn: Vector3 = mk.VanSpawn.Position
			local drop: Vector3 = (StoreState.station :: any).Props.DeliveryDrop.Position
			local y = drop.Y - 0.6 -- the truck's pivot sits on the ground
			-- park with the open rear facing the back door: backDir points from the door out towards the service road
			local stop = mk:FindFirstChild("VanStop") :: BasePart?
			local away = if stop
				then Vector3.new(stop.Position.X - drop.X, 0, stop.Position.Z - drop.Z)
				else Vector3.new(0, 0, -1)
			local backDir = if away.Magnitude > 0.1 then away.Unit else Vector3.new(0, 0, -1)
			local parkPos = Vector3.new(drop.X, y, drop.Z) + backDir * (CARGO_L / 2 + 5)
			local park = CFrame.lookAt(parkPos, parkPos + backDir)
			local ahead = park * CFrame.new(0, 0, -16)
			-- route: main road -> service road -> in front of the parking spot, then reverse in
			local route = { Vector3.new(spawn.X, y, spawn.Z) }
			for _, n in { "VanTurn", "VanBack" } do
				local m2 = mk:FindFirstChild(n) :: BasePart?
				if m2 then
					table.insert(route, Vector3.new(m2.Position.X, y, m2.Position.Z))
				end
			end
			table.insert(route, ahead.Position)
			local t = makeTruck()
			truck = t
			t:PivotTo(CFrame.lookAt(route[1], route[2]))
			t.Parent = StoreState.liveFolder
			for k = 2, #route do
				local a2, b2 = route[k - 1], route[k]
				local onRoad = math.abs(a2.Z - spawn.Z) < 1 and math.abs(b2.Z - spawn.Z) < 1
				t:PivotTo(CFrame.lookAt(a2, b2))
				moveTruck(
					t,
					CFrame.lookAt(b2, b2 + (b2 - a2)),
					if onRoad then StoreState.cfg.VanSpeedRoad else StoreState.cfg.VanSpeedLane
				)
			end
			t:PivotTo(ahead) -- line up, then back into the spot
			moveTruck(t, park, StoreState.cfg.VanSpeedReverse)
			showRamp(t, true)
			loadTruck()
			StoreState.notify(nil, "🚚 The delivery truck is out back — carry the boxes in", "ok")
			-- wait (loading later orders into free slots) until it's empty and nothing else is due
			while true do
				task.wait(1)
				loadTruck()
				if #freeTruckSlots() == TRUCK_SLOTS and #StoreState.deliveryQueue == 0 then
					break
				end
			end
			task.wait(1.5)
			showRamp(t, false)
			moveTruck(t, ahead, StoreState.cfg.VanSpeedReverse)
			local back = {}
			for k = #route - 1, 1, -1 do
				table.insert(back, route[k])
			end
			table.insert(back, Vector3.new(-spawn.X, y, spawn.Z))
			local at = ahead.Position
			for _, b2 in back do
				t:PivotTo(CFrame.lookAt(at, b2))
				moveTruck(t, CFrame.lookAt(b2, b2 + (b2 - at)), StoreState.cfg.VanSpeedLeave)
				at = b2
			end
			t:Destroy()
			truck = nil
		end
	end)
	if not ok then
		-- never strand a paid order: anything still queued lands at the back door
		warn("[Store] delivery truck failed:", err)
		if truck then
			(truck :: Model):Destroy()
			truck = nil
		end
		for _, c in StoreState.liveFolder:GetChildren() do
			if c.Name == "Crate" and c:GetAttribute("TruckSlot") then
				c:SetAttribute("TruckSlot", nil)
			end
		end
		while #StoreState.deliveryQueue > 0 do
			for _, item in table.remove(StoreState.deliveryQueue, 1).items do
				DeliveryTruck.spawnCrate(item)
			end
		end
	end
	StoreState.vanBusy = false
end

-- paid-for stock that isn't on a shelf: queued orders, the van, crates on the ground, boxes in hands
function DeliveryTruck.pendingItems(): { any }
	local out = {}
	for _, order in StoreState.deliveryQueue do
		for _, it in order.items do
			table.insert(out, it)
		end
	end
	for _, c in StoreState.liveFolder:GetChildren() do
		if c.Name == "Crate" then
			if c:GetAttribute("Kind") == "Box" then
				table.insert(
					out,
					{ kind = "Box", product = c:GetAttribute("Product"), units = c:GetAttribute("Units") }
				)
			elseif c:GetAttribute("Kind") == "Can" then
				table.insert(out, { kind = "Can", fuel = c:GetAttribute("Fuel") })
			end
		end
	end
	for _, h in Carry.allStock() do
		if h.kind == "Box" then
			table.insert(out, { kind = "Box", product = h.product, units = h.units })
		else
			table.insert(out, { kind = "Can", fuel = h.fuel })
		end
	end
	return out
end

-- a saved station's leftover stock waits at the back door again
function DeliveryTruck.restore(items: { any })
	for _, it in items do
		DeliveryTruck.spawnCrate(it)
	end
	if #items > 0 then
		StoreState.notify(
			nil,
			string.format(
				"📦 %d crate%s from last time are waiting at the back door",
				#items,
				if #items == 1 then "" else "s"
			),
			"info"
		)
	end
end

-- items: list of { kind = "Box", product } / { kind = "Can", fuel } (one entry per crate)
function DeliveryTruck.deliver(items: { any })
	table.insert(
		StoreState.deliveryQueue,
		{ items = table.clone(items), readyAt = os.clock() + StoreState.cfg.DeliveryDelay }
	)
	task.spawn(runVan)
end

return DeliveryTruck
