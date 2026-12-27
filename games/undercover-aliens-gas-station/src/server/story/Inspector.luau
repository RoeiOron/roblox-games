--!strict
-- Inspector: story chapter 2, "The Signal Answers".
-- Once the saucer is repaired (state.shipParts = Config.ShipPartsMax, Ship.luau) the next open day brings a
-- visitor: GALACTIC INSPECTOR ZORP, an alien in a terrible human disguise (trench coat, hat, an antenna poking
-- through it). He walks in, checks three things and grades the station with stars:
--   1. SHELVES  at least half of the open shelf spots have stock
--   2. FLOOR    at most 3 goo puddles / litter / dirt patches
--   3. HUMANS   the suspicion meter is below half
-- 2+ stars = PASSED: a reward and the cliffhanger (the station is approved as... an INVASION BASE).
-- Fewer = he comes back the next day. state.inspector = best stars (saved with the station; 0 = not passed).
-- Custom events: InspectorVisit (attempt #), InspectorPassed / InspectorFailed (stars).

local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")

local Util = require(script.Parent.Parent.util.Util)
local Weirdos = require(script.Parent.Parent.customers.Appearances)
local Funnel = require(script.Parent.Parent.analytics.Funnel)

local Inspector = {}

local ARRIVE_AFTER = 40 -- seconds after the store opens
local PASS = 2
local REWARD = { [2] = { cash = 25000, ap = 150 }, [3] = { cash = 50000, ap = 300 } }
local COAT = Color3.fromRGB(122, 98, 66)
local HAT = Color3.fromRGB(58, 52, 46)

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local deps: any
local station: any
local folder: Folder
local visitAt: number? = nil
local running = false
local current: Model? = nil
local attempts = 0

local function owner(): Player?
	return deps and deps.owner and deps.owner() or nil
end

local function bubble(root: BasePart, text: string, secs: number?)
	local old = root:FindFirstChild("InspectorSay")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(root, "InspectorSay", UDim2.fromScale(9, 1.8), Vector3.new(0, 6.6, 0), 80)
	l.Text = text
	task.delay(secs or 4, function()
		local g = l.Parent and l.Parent.Parent
		if g and g.Parent then
			g:Destroy()
		end
	end)
end

-- the avatar loader re-applies the description's skin colours once the rig is in the world: paint again after
local function repaint(model: Model, colors: { [string]: Color3 })
	local hum = model:FindFirstChildOfClass("Humanoid")
	local desc = hum and hum:FindFirstChildOfClass("HumanoidDescription")
	if desc then
		desc:Destroy()
	end
	for _ = 1, 3 do
		for n, c in colors do
			local p = model:FindFirstChild(n)
			if p and p:IsA("BasePart") then
				p.Color = c
				if p:IsA("MeshPart") and n == "Head" then
					p.TextureID = ""
				end
			end
		end
		task.wait(0.3)
	end
end

-- dress a human rig as the "inspector": coat colours, a hat with an antenna poking through, dark glasses, clipboard
local function dress(model: Model)
	for _, d in model:GetDescendants() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d:IsA("BodyColors") then
			d:Destroy()
		end
	end
	local coatParts = {
		"UpperTorso",
		"LowerTorso",
		"LeftUpperArm",
		"RightUpperArm",
		"LeftLowerArm",
		"RightLowerArm",
		"LeftUpperLeg",
		"RightUpperLeg",
	}
	for _, n in coatParts do
		local p = model:FindFirstChild(n) :: BasePart?
		if p then
			p.Color = COAT
		end
	end
	for _, n in { "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot" } do
		local p = model:FindFirstChild(n) :: BasePart?
		if p then
			p.Color = Color3.fromRGB(40, 40, 46)
		end
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	if head:IsA("MeshPart") then
		head.TextureID = "" -- the avatar's skin texture would hide the colour
	end
	head.Color = Color3.fromRGB(150, 205, 120) -- the "human" skin is a little too green
	for _, n in { "LeftHand", "RightHand" } do
		local p = model:FindFirstChild(n) :: BasePart?
		if p then
			p.Color = head.Color
		end
	end
	local function weld(p: BasePart)
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.CanQuery = false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = head, p
		w.Parent = p
		p.Parent = model
	end
	local top = head.CFrame * CFrame.new(0, head.Size.Y / 2, 0)
	weld(
		Util.part(
			{
				Name = "HatBrim",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.12, 2.4, 2.4),
				CFrame = top * CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Color = HAT,
				Material = Enum.Material.Fabric,
			},
			nil
		)
	)
	weld(
		Util.part(
			{
				Name = "HatCrown",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.75, 1.45, 1.45),
				CFrame = top * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Color = HAT,
				Material = Enum.Material.Fabric,
			},
			nil
		)
	)
	weld(
		Util.part(
			{
				Name = "HatBand",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.18, 1.5, 1.5),
				CFrame = top * CFrame.new(0, 0.16, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Color = Color3.fromRGB(160, 40, 40),
				Material = Enum.Material.Fabric,
			},
			nil
		)
	)
	-- the antennae poke right through the hat
	for _, sx in { -0.35, 0.35 } do
		weld(
			Util.part(
				{
					Name = "Antenna",
					Size = Vector3.new(0.1, 0.9, 0.1),
					CFrame = top * CFrame.new(sx, 1.15, 0) * CFrame.Angles(0, 0, math.rad(-sx * 30)),
					Color = Color3.fromRGB(110, 200, 90),
					Material = Enum.Material.SmoothPlastic,
				},
				nil
			)
		)
		local tip = Util.part(
			{
				Name = "AntennaTip",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(0.3, 0.3, 0.3),
				CFrame = top * CFrame.new(sx * 1.25, 1.62, 0),
				Color = Color3.fromRGB(120, 255, 90),
				Material = Enum.Material.Neon,
			},
			nil
		)
		weld(tip)
	end
	-- dark glasses
	-- Appearances draws the visible face on a "FaceHead" part (the real Head is hidden): glasses go on that one
	local fh = (model:FindFirstChild("FaceHead") :: BasePart?) or head
	fh.Color = Color3.fromRGB(150, 205, 120)
	local face = fh.CFrame * CFrame.new(0, fh.Size.Y * 0.1, -fh.Size.Z / 2 - 0.04)
	weld(
		Util.part(
			{
				Name = "Glasses",
				Size = Vector3.new(fh.Size.X * 0.82, fh.Size.Y * 0.2, 0.08),
				CFrame = face,
				Color = Color3.fromRGB(15, 15, 18),
				Material = Enum.Material.Glass,
				Reflectance = 0.3,
			},
			nil
		)
	)
	-- clipboard in the right hand
	local hand = model:FindFirstChild("RightHand") :: BasePart?
	if hand then
		local board = Util.part(
			{
				Name = "Clipboard",
				Size = Vector3.new(0.1, 1.3, 1),
				CFrame = hand.CFrame * CFrame.new(0.15, 0, -0.4),
				Color = Color3.fromRGB(150, 110, 60),
				Material = Enum.Material.Wood,
			},
			nil
		)
		board.Anchored, board.CanCollide, board.Massless, board.CanQuery = false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = hand, board
		w.Parent = board
		board.Parent = model
	end
	-- name tag
	local tag = Util.billboard(head, "InspectorTag", UDim2.fromScale(6, 1), Vector3.new(0, 3.1, 0), 120)
	tag.Text = "🕵️ INSPECTOR ZORP"
	tag.TextColor3 = Color3.fromRGB(255, 220, 90)
end

local function step(hum: Humanoid, pos: Vector3, timeout: number): boolean
	local finished, reached = false, false
	local conn = hum.MoveToFinished:Connect(function(r)
		finished, reached = true, r
	end)
	hum:MoveTo(pos)
	local t0 = os.clock()
	while not finished and os.clock() - t0 < timeout and hum.Parent do
		task.wait(0.1)
	end
	conn:Disconnect()
	return reached
end

local function walkTo(hum: Humanoid, root: BasePart, pos: Vector3)
	local path =
		PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
	local ok = pcall(function()
		path:ComputeAsync(root.Position, pos)
	end)
	local reached = false
	if ok and path.Status == Enum.PathStatus.Success then
		reached = true
		local wps = path:GetWaypoints()
		for i = 2, #wps do
			if not hum.Parent then
				return
			end
			if not step(hum, wps[i].Position, 6) then
				reached = false
				break
			end
		end
	else
		reached = step(hum, pos, 12)
	end
	if not reached and root.Parent then
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
	end
end

-- the three checks
local function shelvesOk(): (boolean, string)
	local open, stocked = 0, 0
	for k, slot in state.shelves do
		if state:slotOpen(k) then
			open += 1
			if slot.product and slot.units > 0 then
				stocked += 1
			end
		end
	end
	local frac = if open > 0 then stocked / open else 0
	if frac >= 0.5 then
		return true, string.format("✅ SHELVES: %d%% stocked. Very human.", math.floor(frac * 100))
	end
	return false, string.format("❌ SHELVES: only %d%% stocked! Humans LOVE full shelves.", math.floor(frac * 100))
end

local function floorOk(): (boolean, string)
	local c = deps.Alien.counts()
	local litter, dirt = deps.Mess.counts()
	local mess = (c.goo or 0) + (litter or 0) + (dirt or 0)
	if mess <= 3 then
		return true, "✅ FLOOR: clean enough to lick. (Don't.)"
	end
	return false, string.format("❌ FLOOR: %d messes! Is that... GOO?!", mess)
end

local function humansOk(): (boolean, string)
	local frac = state:suspicion() / cfg.SuspicionMax
	if frac < 0.5 then
		return true, "✅ HUMANS: calm. They suspect nothing."
	end
	return false, "❌ HUMANS: they are staring at you. Suspicious!"
end

local function stars(n: number): string
	return string.rep("⭐", n) .. string.rep("☆", 3 - n)
end

local function finish(got: number)
	local plr = owner()
	if got >= PASS then
		local r = REWARD[got] or REWARD[PASS]
		state.cash += r.cash
		state.ap += r.ap
		state.inspector = math.max(state.inspector or 0, got)
		state.dirty = true
		Funnel.event(plr, "InspectorPassed", got)
		notify(
			nil,
			string.format(
				"🕵️ INSPECTION PASSED %s  +%s and +%d %s!",
				stars(got),
				cfg.fmt(r.cash),
				r.ap,
				cfg.PointsName
			),
			"win"
		)
		task.delay(4, function()
			notify(
				nil,
				"👽 Dad: \"Kiddo... that was no inspector. That was ZORP from the GALACTIC FLEET. He just stamped your station: 'APPROVED — FUTURE INVASION BASE'. ...Your mother is going to kill me.\"",
				"info"
			)
		end)
		task.delay(11, function()
			notify(
				nil,
				"👽 Dad: \"Earth has water, gas stations and humans who never look up. The Fleet wants it. And who knows the humans best? US. You're not just a cashier anymore, kiddo: you're our SPY.\"",
				"info"
			)
		end)
		task.delay(19, function()
			notify(
				nil,
				"🛰 COMING SOON — OPERATION EARTH: explore the town and secretly spy on human facilities for the invasion. Keep the humans happy until then!",
				"upgrade"
			)
		end)
	else
		Funnel.event(plr, "InspectorFailed", got)
		notify(
			nil,
			string.format("🕵️ INSPECTION FAILED %s  Zorp wants at least %d stars.", stars(got), PASS),
			"warn"
		)
		task.delay(4, function()
			notify(
				nil,
				'👽 Dad: "He\'ll be back TOMORROW. Fill those shelves, scrub the goo, keep the humans calm. We get one more try!"',
				"info"
			)
		end)
	end
end

local function visit()
	running = true
	attempts += 1
	Funnel.event(owner(), "InspectorVisit", attempts)
	local ok, err = pcall(function()
		local model = Weirdos.make(Random.new())
		model.Name = "InspectorZorp"
		dress(model)
		local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
		hum.WalkSpeed = 9
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		local mk = station.Markers
		model:PivotTo(CFrame.new(mk.CustomerSpawn.Position + Vector3.new(0, 3, 0)))
		model.Parent = folder
		root:SetNetworkOwner(nil)
		Weirdos.animate(model)
		local green, dark = Color3.fromRGB(150, 205, 120), Color3.fromRGB(40, 40, 46)
		task.spawn(repaint, model, {
			Head = green,
			FaceHead = green,
			LeftHand = green,
			RightHand = green,
			UpperTorso = COAT,
			LowerTorso = COAT,
			LeftUpperArm = COAT,
			RightUpperArm = COAT,
			LeftLowerArm = COAT,
			RightLowerArm = COAT,
			LeftUpperLeg = COAT,
			RightUpperLeg = COAT,
			LeftLowerLeg = dark,
			RightLowerLeg = dark,
			LeftFoot = dark,
			RightFoot = dark,
		})
		current = model
		notify(nil, "🕵️ INSPECTOR ZORP has arrived! Look busy. Look HUMAN.", "upgrade")
		bubble(root, "Greetings, fellow HUMAN workers.", 4)
		walkTo(hum, root, mk.DoorOutside.Position)
		walkTo(hum, root, mk.DoorInside.Position)
		if state.phase ~= "Day" then
			return
		end
		local got = 0
		-- 1. shelves
		local shelf = station.Shelves:FindFirstChild("Shelf1")
		local spot = shelf and shelf:FindFirstChild("CustomerSpot") :: BasePart?
		if spot then
			walkTo(hum, root, spot.Position)
		end
		bubble(root, "📋 Hmm. Inspecting the SHELVES...", 2.5)
		task.wait(2.5)
		local okS, textS = shelvesOk()
		got += if okS then 1 else 0
		bubble(root, textS, 4)
		notify(nil, "🕵️ " .. textS, if okS then "ok" else "warn")
		task.wait(3)
		-- 2. floor (a little wander around the shop)
		walkTo(hum, root, mk.DoorInside.Position + Vector3.new(6, 0, -12))
		bubble(root, "📋 Now the FLOOR...", 2.5)
		task.wait(2.5)
		local okF, textF = floorOk()
		got += if okF then 1 else 0
		bubble(root, textF, 4)
		notify(nil, "🕵️ " .. textF, if okF then "ok" else "warn")
		task.wait(3)
		-- 3. the humans, from the counter
		local q = station.Counter:FindFirstChild("Queue1") :: BasePart?
		if q then
			walkTo(hum, root, q.Position + Vector3.new(3, 0, 2))
		end
		bubble(root, "📋 And the HUMANS... do they suspect?", 2.5)
		task.wait(2.5)
		local okH, textH = humansOk()
		got += if okH then 1 else 0
		bubble(root, textH, 4)
		notify(nil, "🕵️ " .. textH, if okH then "ok" else "warn")
		task.wait(3)
		bubble(root, "VERDICT: " .. stars(got), 5)
		finish(got)
		task.wait(2)
		walkTo(hum, root, mk.DoorInside.Position)
		walkTo(hum, root, mk.DoorOutside.Position)
		walkTo(hum, root, mk.CustomerSpawn.Position)
	end)
	if not ok then
		warn("[Inspector] visit failed:", err)
	end
	if current then
		current:Destroy()
		current = nil
	end
	running = false
end

function Inspector.due(): boolean
	return state ~= nil and state.shipParts >= cfg.ShipPartsMax and (state.inspector or 0) < PASS
end

-- Station.startDay
function Inspector.onStartDay()
	if not Inspector.due() then
		visitAt = nil
		return
	end
	visitAt = os.clock() + ARRIVE_AFTER
	if attempts == 0 then
		notify(
			nil,
			'👽 Dad: "Kiddo, the signal was answered... by a GALACTIC INSPECTOR. He\'s coming TODAY to check you blend in. Full shelves, clean floor, calm humans. Do NOT embarrass me."',
			"info"
		)
	end
	notify(nil, "🕵️ INSPECTION TODAY: keep the shelves stocked, the floor clean and the humans calm!", "upgrade")
end

-- Station.endDay: no visit at night
function Inspector.onEndDay()
	visitAt = nil
	if current then
		current:Destroy()
		current = nil
	end
end

local wasDue = false
function Inspector.tick(_dt: number)
	-- the ship was finished NOW: during the day the inspector is on his way right away; at night Dad says
	-- he comes at tomorrow's opening
	local dueNow = Inspector.due()
	if dueNow and not wasDue and not running then
		if state.phase == "Day" and not visitAt then
			visitAt = os.clock() + ARRIVE_AFTER
			if attempts == 0 then
				notify(
					nil,
					'👽 Dad: "The signal was answered... by a GALACTIC INSPECTOR. He lands in a minute to check you blend in. Full shelves, clean floor, calm humans. Do NOT embarrass me."',
					"info"
				)
			end
			notify(
				nil,
				"🕵️ INSPECTOR COMING: keep the shelves stocked, the floor clean and the humans calm!",
				"upgrade"
			)
		elseif state.phase ~= "Day" then
			notify(
				nil,
				'👽 Dad: "Someone answered the signal: a GALACTIC INSPECTOR. He comes tomorrow when you open the store. Stock the shelves and clean up tonight!"',
				"info"
			)
		end
	end
	wasDue = dueNow
	if visitAt and not Inspector.due() then
		visitAt = nil -- passed in the meantime (e.g. a Studio test visit)
	end
	if visitAt and not running and os.clock() >= visitAt and state.phase == "Day" then
		visitAt = nil
		task.spawn(visit)
	end
end

-- Studio tests: start a visit right now
function Inspector.debugVisit()
	if not running then
		task.spawn(visit)
	end
end

function Inspector.init(c: any, s: any, n: (Player?, string, string?) -> (), d: any)
	cfg, state, notify, deps = c, s, n, d
	station = workspace:WaitForChild("Station")
	folder = Instance.new("Folder")
	folder.Name = "LiveInspector"
	folder.Parent = station
	local _ = Players
	wasDue = Inspector.due() -- already finished in an earlier session: no "just now" announcement
end

return Inspector
