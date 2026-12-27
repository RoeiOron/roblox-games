--!strict
-- The goo an alien leaves behind, who sees it, and the recycler it goes into.

local Players = game:GetService("Players")
local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
export type Viewer = { eye: Vector3, look: Vector3, root: BasePart }

-- sponge boots on the restroom wall (Rooms.MopRack: Mop1/Mop2 boot models + MopSlot1/MopSlot2 prompt anchors)
type MopSlot = { model: Model, prompt: ProximityPrompt, holder: Player? }

local GooState = require(script.Parent.GooState)
local Recycler = require(script.Parent.Recycler)
local GooPiles = require(script.Parent.GooPiles)

local Alien = {}

function Alien.init(c: any, s: any, n: (Player?, string, string?) -> (), sus: (number) -> (), v: () -> { Viewer })
	GooState.cfg, GooState.state, GooState.notify, GooState.onSuspicion, GooState.viewers = c, s, n, sus, v
	GooState.station = workspace:WaitForChild("Station")
	GooState.folder = Instance.new("Folder")
	GooState.folder.Name = "LiveAlien"
	GooState.folder.Parent = GooState.station

	-- trash can by the door (map marker Props.TrashSpot) — off for now (Config.TrashCanEnabled)
	if GooState.cfg.TrashCanEnabled then
		local spot = (GooState.station :: any).Props:FindFirstChild("TrashSpot") :: BasePart?
		local canPos = if spot then spot.Position else Vector3.new(7, 3.3, -2)
		local can = Util.part(
			{
				Name = "TrashCan",
				Size = Vector3.new(1.6, 2.6, 1.6),
				Color = Color3.fromRGB(60, 60, 64),
				Material = Enum.Material.Metal,
				CFrame = CFrame.new(canPos),
			},
			GooState.folder
		)
		GooState.trashCan = can
		GooState.trashLabel = Util.billboard(can, "Fill", UDim2.fromScale(3, 0.9), Vector3.new(0, 2.4, 0), 40)
		Util.prompt(can, "Take trash bag", "Trash can", 0.5).Triggered:Connect(function(plr)
			if GooState.trashFill < 100 then
				GooState.notify(plr, "The trash can isn't full yet", "warn")
				return
			end
			if Carry.hands(plr) then
				GooState.notify(plr, "Your hands are full", "warn")
				return
			end
			GooState.trashFill = 0
			Carry.set(plr, { kind = "Trash", units = GooState.cfg.TrashBagSize })
			GooState.refreshLabels()
		end)
	end

	-- recycler in the alien room: drop trash in and it sits inside the open bin, press the big button to
	-- analyse it all -> Alien Points (no suspicion: nobody sees it in the alien room)
	Recycler.buildRecycler(GooState.station.Rooms.Recycler)

	-- toilet
	local toilet = GooState.station.Rooms.Toilet
	GooState.toiletPart = toilet
	GooState.toiletLabel = Util.billboard(toilet, "Dirt", UDim2.fromScale(4, 0.9), Vector3.new(0, 3, 0), 40)
	Util.prompt(toilet, "Scrub toilet", "Toilet", 2.0).Triggered:Connect(function(plr)
		if GooState.toiletDirt < 5 then
			GooState.notify(plr, "Already sparkling", "ok")
			return
		end
		if not GooState.hasMop(plr) then
			return
		end
		GooState.toiletDirt = 0
		GooState.notify(plr, "Toilet cleaned", "ok")
		Util.tidy(plr)
		GooState.refreshLabels()
	end)

	-- sponge boots: take one off its knob, hang it back on any empty knob
	local rack = (GooState.station :: any).Rooms:FindFirstChild("MopRack")
	if rack then
		for k = 1, 2 do
			local model = rack:FindFirstChild("Mop" .. k) :: Model?
			local anchor = rack:FindFirstChild("MopSlot" .. k) :: BasePart?
			if model and anchor then
				local prompt = Util.prompt(anchor, "Take sponge boot", "Sponge boot", 0.2)
				GooState.mops[k] = { model = model, prompt = prompt, holder = nil }
				prompt.Triggered:Connect(function(plr)
					local m = GooState.mops[k]
					local h = Carry.hands(plr)
					if m.holder == nil then
						if h then
							GooState.notify(
								plr,
								if h.kind == "Mop" then "You already have a sponge boot" else "Your hands are full",
								"warn"
							)
							return
						end
						Carry.set(plr, { kind = "Mop", slot = k })
						m.holder = plr
						GooState.showMop(k, false)
					elseif h and h.kind == "Mop" then
						Carry.set(plr, nil)
						GooState.showMop(h.slot or k, true)
					else
						GooState.notify(plr, "Someone's using this sponge boot", "warn")
					end
				end)
			end
		end
		-- a boot whose holder put it down some other way (respawned, left the game) goes back on its knob
		task.spawn(function()
			while true do
				task.wait(1)
				for k, m in GooState.mops do
					if m.holder then
						-- still out if someone holds it (maybe after picking it up off the floor) or it lies on the floor
						local who = Carry.holderOf("Mop", k)
						if who then
							m.holder = who
						elseif not Carry.isDropped("Mop", k) then
							GooState.showMop(k, true)
						end
					end
				end
			end
		end)
	end

	Players.PlayerRemoving:Connect(function(p)
		GooState.walked[p] = nil
	end)
	GooState.refreshLabels()
end

-- the trash can is full: humans litter twice as much (Mess)
-- the "Leave No Trace" quest needs goo to scrub: if there's none on the floor, leak a puddle next to a crew member
-- (or in front of the counter) so the quest can always be finished
function Alien.ensureGoo()
	if #GooState.goo > 0 or not GooState.station then
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { GooState.station }
	local function floorAt(p: Vector3): Vector3?
		local ray = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -12, 0), params)
		return if ray then ray.Position + Vector3.new(0, 0.08, 0) else nil
	end
	local spot: Vector3? = nil
	local who: Player? = nil
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			-- a little in front of them, so they see it appear
			spot = floorAt(root.Position + root.CFrame.LookVector * 4) or floorAt(root.Position)
			if spot then
				who = plr
				break
			end
		end
	end
	if not spot then
		local counter = GooState.station:FindFirstChild("Counter") :: Model?
		if counter then
			spot = floorAt(counter:GetPivot().Position + Vector3.new(0, 0, 5))
		end
	end
	if spot then
		GooPiles.spawnGoo(spot)
		GooState.notify(who, "🟢 You leaked goo! Grab a sponge boot in the restroom and scrub it up", "warn")
	end
end

-- the Vacuum empties into the analyzer: returns how many pieces fit (the rest stay in the vacuum)
function Alien.depositPieces(plr: Player, pieces: number): number
	local fit = math.clamp(Recycler.MAX_IN_RECYCLER - Recycler.recycler.pieces, 0, pieces)
	if fit <= 0 then
		GooState.notify(plr, "The analyzer is full — press its button first", "warn")
		return 0
	end
	if Recycler.recycler.pieces == 0 then
		Recycler.setLid(true)
	end
	Recycler.recycler.pieces += fit
	for _ = 1, math.min(fit, 24) do
		Recycler.addPieceVisual()
	end
	GooState.notify(
		plr,
		string.format(
			"🗑 %d piece%s in the analyzer — press the button to analyse",
			Recycler.recycler.pieces,
			if Recycler.recycler.pieces == 1 then "" else "s"
		),
		"info"
	)
	return fit
end

-- where the analyzer stands (the Vacuum empties near it)
function Alien.analyzerPos(): Vector3?
	local r = GooState.station and (GooState.station :: any).Rooms:FindFirstChild("Recycler")
	return if r then r.Position else nil
end

-- pieces waiting inside the analyzer (the trash quest's stuck check in Tutorial)
function Alien.recyclerPieces(): number
	return Recycler.recycler.pieces
end

function Alien.setLeakPaused(on: boolean)
	GooState.leakPaused = on
end

-- the closest goo puddle (guide arrows)
function Alien.nearestGoo(from: Vector3): BasePart?
	local best: BasePart? = nil
	local bd = math.huge
	for _, g in GooState.goo do
		if g.Parent then
			local d = (g.Position - from).Magnitude
			if d < bd then
				best, bd = g, d
			end
		end
	end
	return best
end

function Alien.trashFull(): boolean
	return GooState.trashFill >= 100
end

Alien.hasMop = GooState.hasMop

function Alien.toiletUsed()
	GooState.toiletDirt = math.min(100, GooState.toiletDirt + GooState.cfg.ToiletDirtyPerUse)
	GooState.refreshLabels()
end

function Alien.customerServed()
	if not GooState.cfg.TrashCanEnabled then
		return
	end
	GooState.trashFill = math.min(100, GooState.trashFill + GooState.cfg.TrashPerCustomer)
	GooState.refreshLabels()
end

function Alien.setActive(on: boolean)
	GooState.active = on
	GooState.walked = {}
	if not on then
		for _, g in GooState.goo do
			g:Destroy()
		end
		GooState.goo = {}
	end
end

-- can this human see that puddle? in range, inside their view cone, and nothing solid in between
local function sees(v: Viewer, g: BasePart): boolean
	local to = g.Position - v.eye
	if to.Magnitude > GooState.cfg.GooSightRadius then
		return false
	end
	local flat = Vector3.new(to.X, 0, to.Z)
	local look = Vector3.new(v.look.X, 0, v.look.Z)
	if flat.Magnitude > 2 and look.Magnitude > 0.1 then
		local cos = math.clamp(flat.Unit:Dot(look.Unit), -1, 1)
		if math.deg(math.acos(cos)) > GooState.cfg.GooSightHalfAngle then
			return false
		end
	end
	local skip: { Instance } = {}
	for _, n in { "LiveCustomers", "LiveMess" } do
		local f = GooState.station:FindFirstChild(n)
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
	local hit = workspace:Raycast(v.eye, to, params)
	return hit == nil or hit.Instance == g
end

local function frown(root: BasePart)
	local l = Util.billboard(root, "Emote", UDim2.fromScale(2.4, 1.4), Vector3.new(0, 3.6, 0), 60)
	l.Text = "😨"
	task.delay(3, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

function Alien.tick(dt: number)
	if not GooState.active then
		return
	end
	-- goo leaks as aliens walk, only onto the station
	for _, plr in Players:GetPlayers() do
		local root = Util.rootOf(plr)
		if root then
			local p = root.Position
			local w = GooState.walked[plr]
			if not w then
				w = { last = p, dist = 0, leakAt = GooState.state:gooDistance() * GooState.rng:NextNumber(0.4, 1) }
				GooState.walked[plr] = w
			end
			local step = Vector3.new(p.X - w.last.X, 0, p.Z - w.last.Z).Magnitude
			w.last = p
			if step < GooState.cfg.GooMaxStep then
				w.dist += step
			end
			if w.dist >= w.leakAt and GooState.leakPaused then
				w.dist = 0 -- the guided first day: no goo until the goo lesson (Tutorial)
			end
			if w.dist >= w.leakAt then
				w.dist = 0
				w.leakAt = GooState.state:gooDistance() * GooState.rng:NextNumber(0.7, 1.3)
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
				params.FilterDescendantsInstances = { plr.Character :: Instance }
				local ray = workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
				if ray and ray.Instance and ray.Instance:IsDescendantOf(GooState.station) then
					GooPiles.spawnGoo(ray.Position + Vector3.new(0, 0.08, 0))
					GooState.notify(plr, "🟢 You leaked goo! Clean it before a human sees it", "warn")
					if not GooState.gooTaught then
						GooState.gooTaught = true
						GooState.notify(
							nil,
							'👽 Dad: "That green puddle is GOO — we leak it when we walk around. If a human sees it, suspicion goes up. Grab a sponge boot from the restroom wall and scrub it (E)."',
							"info"
						)
					end
				end
			end
		end
	end

	GooState.secAcc += dt
	if GooState.secAcc < 1 then
		return
	end
	GooState.secAcc -= 1
	-- goo sightings: the first human to see a puddle frowns and it costs suspicion once (+5) and a little
	-- reputation; the puddle stays (and stays seen) until it's scrubbed
	local vs = GooState.viewers()
	for _, g in GooState.goo do
		if not g:GetAttribute("Seen") then
			for _, v in vs do
				if sees(v, g) then
					g:SetAttribute("Seen", true)
					frown(v.root)
					GooState.state:addRep(GooState.cfg.Rep.alienSeen)
					GooState.notify(
						nil,
						string.format("👁 A human saw alien goo! +%d suspicion", GooState.cfg.Incident.gooSeen),
						"warn"
					)
					GooState.onSuspicion(GooState.cfg.Incident.gooSeen)
					break
				end
			end
		end
	end
	-- a dirty toilet drains reputation
	if GooState.toiletDirt >= 50 then
		GooState.state:addRep(GooState.cfg.Rep.dirtyToiletPerMin / 60)
	end
	-- incidents fade on their own
	GooState.state:calm(1)
end

function Alien.counts(): { [string]: number }
	return { goo = #GooState.goo, trash = GooState.trashFill, toilet = GooState.toiletDirt }
end

return Alien
