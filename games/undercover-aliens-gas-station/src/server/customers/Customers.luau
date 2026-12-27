--!strict
-- Customers: walk-in humans, each one ugly and weird in its own way (Appearances). They may use the toilet,
-- pick 1–3 products off the shelves, queue at the counter and wait for the cashier (Register).
-- Unserved / out-of-stock customers hurt reputation. They also make a mess (Mess): muddy shoes inside
-- the door, litter in the shop and on the lot on their way out. On the way out they may pose by the Posing
-- Billboard or use the Photobooth (Photo).

local PathfindingService = game:GetService("PathfindingService")

local Util = require(script.Parent.Parent.util.Util)
local Store = require(script.Parent.Parent.store.Store)
local Register = require(script.Parent.Parent.register.Register)
local Weirdos = require(script.Parent.Appearances)
local Mess = require(script.Parent.Parent.cleaning.Mess)
local Photo = require(script.Parent.Parent.alien.Photos)

local Customers = {}

type Customer = {
	model: Model,
	hum: Humanoid,
	root: BasePart,
	basket: { string },
	state: "Walking" | "Queued" | "Leaving",
	patienceEnds: number,
	gone: boolean,
	paid: boolean?, -- checked out: the basket is theirs now
	payCard: boolean?, -- the very first guided customer: 1 item, pays by card (no change to count)
}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local hooks: { toiletUsed: () -> (), served: () -> () }
local station: any
local folder: Folder
local rng = Random.new()
local list: { Customer } = {}
local queue: { Customer } = {}
local active = false
local acc = 0
local budget: number? = nil -- the guided first day: only this many more customers today (nil = no limit)
local guidedSpawned = 0 -- guided customers sent so far today (the first one is the easy one)

-- one straight leg; true if the humanoid got there a customer pressed against a shelf corner used to
-- wait out the whole timeout (6 s, then a teleport). Now: no progress for STALL_SECS = stop. Within
-- STALL_NEAR studs counts as there; otherwise the leg failed.
local STALL_SECS = 0.8
local STALL_NEAR = 3
local function step(c: Customer, pos: Vector3, timeout: number): boolean
	local finished, reached = false, false
	local conn = c.hum.MoveToFinished:Connect(function(r)
		finished, reached = true, r
	end)
	c.hum:MoveTo(pos)
	local t0 = os.clock()
	local lastPos, lastMove = c.root.Position, t0
	while not finished and not c.gone and os.clock() - t0 < timeout do
		task.wait(0.1)
		local p = c.root.Position
		if (p - lastPos).Magnitude > 0.4 then
			lastPos, lastMove = p, os.clock()
		elseif os.clock() - lastMove > STALL_SECS then
			conn:Disconnect()
			return Vector3.new(pos.X - p.X, 0, pos.Z - p.Z).Magnitude < STALL_NEAR
		end
	end
	conn:Disconnect()
	return reached
end

-- walks around shelves and through doorways (pathfinding), straight line as a fallback
local function walkTo(c: Customer, pos: Vector3)
	if c.gone then
		return
	end
	local path =
		PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
	local ok = pcall(function()
		path:ComputeAsync(c.root.Position, pos)
	end)
	local reached = false
	if ok and path.Status == Enum.PathStatus.Success then
		local wps = path:GetWaypoints()
		reached = true
		local misses = 0
		for i = 2, #wps do
			if c.gone then
				return
			end
			if not step(c, wps[i].Position, 6) then
				-- one blocked waypoint: just head for the next one (two in a row: the unstick below)
				misses += 1
				if misses >= 2 or i == #wps then
					reached = false
					break
				end
			else
				misses = 0
			end
		end
	else
		reached = step(c, pos, 12)
	end
	if not reached and not c.gone and c.root.Parent then
		c.root.CFrame = CFrame.new(pos) -- unstick
	end
end

local function emote(c: Customer, text: string)
	if c.gone then
		return
	end
	local l = Util.billboard(c.root, "Emote", UDim2.fromScale(2.4, 1.4), Vector3.new(0, 3.6, 0), 60)
	l.Text = text
	task.delay(3, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

local function queueSpot(i: number): Vector3
	local q = station.Counter:FindFirstChild("Queue" .. math.min(i, 5)) :: BasePart
	return q.Position
end

-- a customer who leaves without paying puts the products back (they never walk off with your stock)
local function returnBasket(c: Customer)
	if c.paid then
		return
	end
	for _, product in c.basket do
		Store.putBack(product)
	end
	table.clear(c.basket)
end

local function despawn(c: Customer)
	returnBasket(c)
	c.gone = true
	local i = table.find(list, c)
	if i then
		table.remove(list, i)
	end
	c.model:Destroy()
end

local function reflowQueue()
	for i, q in queue do
		task.spawn(walkTo, q, queueSpot(i))
	end
	local front = queue[1]
	if front and not Register.busyWith(front) then
		task.spawn(function()
			walkTo(front, queueSpot(1))
			if not front.gone and queue[1] == front and Register.begin(front, front.basket) then
				-- at the counter now: the patience clock restarts for the checkout itself
				front.patienceEnds = os.clock() + (if budget then math.huge else cfg.CustomerPatience) -- day-1 customers wait for you
			end
		end)
	end
end

local function leave(c: Customer)
	if c.gone or c.state == "Leaving" then
		return
	end
	c.state = "Leaving"
	local qi = table.find(queue, c)
	if qi then
		table.remove(queue, qi)
		Register.abandon(c)
		reflowQueue()
	end
	returnBasket(c)
	task.spawn(function()
		local mk = station.Markers
		walkTo(c, mk.DoorInside.Position)
		walkTo(c, mk.DoorOutside.Position)
		-- a photo on the way out: pose by the billboard / the photobooth (Photo decides and reserves the spot)
		local spot, kind = Photo.visit(c.model)
		if spot and kind then
			walkTo(c, spot.Position)
			if c.gone then
				Photo.release(kind)
			else
				Photo.atSpot(c.model, c.root, spot, kind)
			end
		end
		if not c.gone and rng:NextNumber() < cfg.LitterOutsideChance * Mess.litterMult() * state:ramp().mess then
			Mess.litterAt(c.root.Position + Vector3.new(rng:NextNumber(-6, 6), 0, rng:NextNumber(1, 8)))
		end
		walkTo(c, mk.CustomerSpawn.Position)
		if not c.gone then
			despawn(c)
		end
	end)
end

local function makeHuman(): Model
	return Weirdos.make(rng)
end

local function spawnOne(first: boolean?)
	local model = makeHuman()
	if not active then
		model:Destroy()
		return
	end
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	hum.WalkSpeed = 11
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	model:PivotTo(CFrame.new(station.Markers.CustomerSpawn.Position))
	model.Parent = folder
	root:SetNetworkOwner(nil)
	Weirdos.animate(model) -- walk / idle like a person (needs to be in the world to load animations)
	local c: Customer = {
		model = model,
		hum = hum,
		root = root,
		basket = {},
		state = "Walking",
		patienceEnds = math.huge,
		gone = false,
		payCard = first == true,
	}
	table.insert(list, c)
	Photo.mark(model) -- red camera if they carry one of today's photo traits

	task.spawn(function()
		local mk = station.Markers
		walkTo(c, mk.DoorOutside.Position)
		-- (the shop bell rings by itself as anyone crosses the doorway: ShopBell.server)
		walkTo(c, mk.DoorInside.Position)
		if not c.gone and rng:NextNumber() < cfg.DirtChance * state:ramp().mess then
			Mess.dirtAt(c.root.Position, false, 2.5) -- muddy shoes
		end
		-- the guided day-1 customers come straight to the shelf and the register: it's the player's first
		-- minute
		local guided = budget ~= nil
		if not guided and rng:NextNumber() < cfg.ToiletChance * state:ramp().toilet then
			walkTo(c, station.Rooms.ToiletSpot.Position)
			task.wait(4)
			if c.gone then
				return
			end
			hooks.toiletUsed()
		end
		local range = if guided then cfg.TutorialItemsPerCustomer else cfg.ItemsPerCustomer
		local want = if c.payCard then 1 else rng:NextInteger(range[1], range[2])
		if not guided and state:level("PPC") > 0 and rng:NextNumber() < cfg.PPCExtraItemChance then
			want += 1 -- Price Propaganda Caster: the shop music talks them into one more thing
		end
		for _ = 1, want do
			if c.gone then
				return
			end
			local shelf = Store.pickShelf(rng)
			if not shelf then
				emote(c, "☹")
				notify(nil, "☹ A customer found the shelves empty", "warn")
				state:addRep(cfg.Rep.outOfStock)
				state.stats.notFound += 1
				break
			end
			walkTo(c, Store.shelfSpot(shelf) + Vector3.new(rng:NextNumber(-2, 2), 0, 0))
			task.wait(1)
			-- the price tag decides: fair = buy, expensive = maybe, too expensive = no
			local sl = state.shelves[shelf]
			local verdict = if sl and sl.product then state:priceVerdict(sl.product) else "ok"
			local buy = verdict == "ok"
				or verdict == "cheap"
				or (verdict == "expensive" and rng:NextNumber() < cfg.PriceExpensiveBuyChance)
			if verdict == "too" then
				emote(c, "😤 Too expensive!")
				state.stats.tooExpensive += 1
				state:addRep(-0.5)
			elseif verdict == "expensive" then
				emote(c, if buy then "💸 Pricey..." else "💸 Expensive!")
				if not buy then
					state.stats.tooExpensive += 1
				end
			elseif verdict == "cheap" and rng:NextNumber() < 0.4 then
				emote(c, "😃 Bargain!")
			end
			local got = if buy and not c.gone then Store.takeFrom(shelf) else nil
			if got then
				table.insert(c.basket, got)
			end
		end
		if c.gone then
			return
		end
		if rng:NextNumber() < cfg.LitterChance * Mess.litterMult() * state:ramp().mess then
			Mess.litterAt(c.root.Position, 1.5) -- a wrapper, an empty can...
		end
		if #c.basket == 0 then
			leave(c)
			return
		end
		table.insert(queue, c)
		c.state = "Queued"
		c.patienceEnds = os.clock() + (if budget then math.huge else cfg.CustomerPatience) -- day-1 customers wait for you
		reflowQueue()
	end)
end

-- Register finished with this customer
function Customers.served(c: any, happy: boolean)
	c.paid = true
	if happy then
		state:addRep(cfg.Rep.served)
		state.stats.customers += 1
		emote(c, "🙂")
	else
		emote(c, "☹")
	end
	hooks.served()
	leave(c)
end

function Customers.init(c: any, s: any, n: (Player?, string, string?) -> (), h: any)
	cfg, state, notify, hooks = c, s, n, h
	station = workspace:WaitForChild("Station")
	folder = Instance.new("Folder")
	folder.Name = "LiveCustomers"
	folder.Parent = station
end

function Customers.setActive(on: boolean)
	active = on
	-- the guided day's first customer comes right away: setBudget runs just before this and used to be
	-- undone here (acc = 0 meant a full 8 s with an open, empty store)
	acc = if budget then cfg.TutorialCustomerInterval else 0
	if not on then
		for _, c in table.clone(list) do
			Register.abandon(c)
			despawn(c)
		end
		queue = {}
	end
end

function Customers.tick(dt: number)
	if not active then
		return
	end
	acc += dt
	local interval = if budget then cfg.TutorialCustomerInterval else state:spawnInterval(cfg.CustomerInterval)
	if acc >= interval then
		acc = 0
		if #list < cfg.MaxCustomers and (budget == nil or (budget :: number) > 0) then
			local first = false
			if budget then
				budget = (budget :: number) - 1
				first = guidedSpawned == 0
				guidedSpawned += 1
			end
			task.spawn(spawnOne, first)
		end
	end
	local now = os.clock()
	for _, c in table.clone(queue) do
		if now > c.patienceEnds and not c.gone then
			emote(c, "😠")
			notify(nil, "😠 A customer gave up waiting at the register", "warn")
			state:addRep(cfg.Rep.lostCustomer)
			leave(c)
		end
	end
end

-- positions of humans (they notice goo)
function Customers.positions(): { Vector3 }
	local out = {}
	for _, c in list do
		if not c.gone then
			table.insert(out, c.root.Position)
		end
	end
	return out
end

-- where each human looks from (Alien: who can see goo)
function Customers.viewers(): { { eye: Vector3, look: Vector3, root: BasePart } }
	local out = {}
	for _, c in list do
		if not c.gone then
			table.insert(
				out,
				{ eye = c.root.Position + Vector3.new(0, 1.6, 0), look = c.root.CFrame.LookVector, root = c.root }
			)
		end
	end
	return out
end

-- the guided first day: n customers today, the first one right away (nil = back to normal)
function Customers.setBudget(n: number?)
	budget = n
	if n then
		guidedSpawned = 0
		acc = cfg.TutorialCustomerInterval
	end
end

-- customers still to come today + those in the station
function Customers.remaining(): number
	local alive = 0
	for _, c in list do
		if not c.gone then
			alive += 1
		end
	end
	return alive + (budget or 0)
end

function Customers.queueLength(): number
	return #queue
end

return Customers
