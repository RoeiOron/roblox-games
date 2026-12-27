--!strict
-- Lab: the HUMAN RESEARCH LAB across the road (map: Workspace.Station.Lab). Locked until Invasion
-- Stage 1 (state.stage1 = 1, from Missions). Then, whenever the store is CLOSED, the gate slides open
-- and the raid is on: 3 TOP SECRET files (booth, lab desk, by the specimen tank) to grab while
--   * 2 guards patrol (yard + inside), each with a red view cone on the ground: in it, in sight = SPOTTED
--   * a searchlight sweeps the yard: standing in its circle = SPOTTED
-- Spotted = thrown out to the driveway (no other penalty), sneak back in. Files taken are saved (state.labTaken).
-- All 3 = the mission row "raid" (Missions) finishes -> the chapter's finale (Missions.done -> deps.onRaidDone).
-- Open/close follows the store: the guards only exist while the raid is on.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Util = require(script.Parent.Parent.util.Util)
local Weirdos = require(script.Parent.Parent.customers.Appearances)

local Lab = {}

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local deps: any
local lab: Model? = nil
local rng = Random.new()

local X0, X1, Z0, Z1 = -30, 60, 116, 172 -- the fence
local VIEW = 15 -- studs a guard sees
local SPOT_R = 6 -- searchlight circle radius
local GRACE = 2.5 -- seconds after being thrown out

type Guard = {
	model: Model,
	hum: Humanoid,
	root: BasePart,
	points: { Vector3 },
	idx: number,
	pauseUntil: number,
	movingSince: number,
	bubbleUntil: number,
}

local active = false
local guards: { Guard } = {}
local graceUntil: { [Player]: number } = {}
local sweepT = 0
local detectAcc = 0
local alarmUntil = 0
local folder: Folder? = nil

local function inside(p: Vector3): boolean
	return p.X > X0 and p.X < X1 and p.Z > Z0 and p.Z < Z1
end

local function taken(): { number }
	if type(state.labTaken) ~= "table" then
		state.labTaken = {}
	end
	return state.labTaken
end

function Lab.filesTaken(): number
	return #taken()
end

local function raidOn(): boolean
	return (state.stage1 or 0) == 1 and state.phase ~= "Day"
end

-- Guards

local NAVY = Color3.fromRGB(28, 38, 72)

local function cone(root: BasePart, model: Model)
	-- three flat red slabs in front of the guard's feet, widening with distance (it matches the detection test)
	local steps = { { 0.6, 5, 3.4 }, { 5.6, 5, 6.4 }, { 10.6, 4.4, 9.6 } } -- start, length, width
	for _, s in steps do
		local p = Instance.new("Part")
		p.Name = "ViewCone"
		p.Size = Vector3.new(s[3], 0.08, s[2])
		p.CFrame = root.CFrame * CFrame.new(0, -2.85, -(s[1] + s[2] / 2))
		p.Color = Color3.fromRGB(255, 40, 40)
		p.Material = Enum.Material.Neon
		p.Transparency = 0.72
		p.Anchored = false
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = root, p
		w.Parent = p
		p.Parent = model
	end
end

local function dress(m: Model)
	for _, d in m:GetDescendants() do
		if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d:IsA("BodyColors") then
			d:Destroy()
		elseif
			d:IsA("BasePart")
			and (d.Name:find("Torso") or d.Name:find("Arm") or d.Name:find("Leg") or d.Name:find("Foot"))
		then
			d.Color = NAVY
		end
	end
	local head = m:FindFirstChild("Head") :: BasePart?
	if head then
		-- a security cap
		local cap = Instance.new("Part")
		cap.Name = "Cap"
		cap.Shape = Enum.PartType.Cylinder
		cap.Size = Vector3.new(0.5, head.Size.X * 1.05, head.Size.X * 1.05)
		cap.CFrame = head.CFrame * CFrame.new(0, head.Size.Y * 0.42, 0) * CFrame.Angles(0, 0, math.rad(90))
		cap.Color = NAVY
		local brim = Instance.new("Part")
		brim.Name = "Brim"
		brim.Size = Vector3.new(head.Size.X * 0.9, 0.12, 0.7)
		brim.CFrame = head.CFrame * CFrame.new(0, head.Size.Y * 0.25, -head.Size.Z * 0.55)
		brim.Color = Color3.fromRGB(15, 18, 30)
		for _, p in { cap, brim } do
			p.Anchored = false
			p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = head, p
			w.Parent = p
			p.Parent = m
		end
		-- flashlight
		local fl = Instance.new("SpotLight")
		fl.Angle = 50
		fl.Range = VIEW
		fl.Brightness = 3
		fl.Color = Color3.fromRGB(255, 245, 210)
		fl.Face = Enum.NormalId.Front
		fl.Parent = head
	end
	local tag = Util.billboard(
		m:FindFirstChild("HumanoidRootPart") :: BasePart,
		"Tag",
		UDim2.fromScale(4, 0.9),
		Vector3.new(0, 4.4, 0),
		70
	)
	tag.Text = "👮 SECURITY"
end

local function spawnGuard(prefix: string): Guard?
	local wp = (lab :: any).Waypoints
	local points = {}
	for i = 1, 4 do
		local p = wp:FindFirstChild(prefix .. i) :: BasePart?
		if p then
			table.insert(points, p.Position)
		end
	end
	if #points < 2 then
		return nil
	end
	local ok, m = pcall(Weirdos.make, rng)
	if not ok or not m then
		return nil
	end
	local model = m :: Model
	model.Name = "Guard"
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart
	if not hum or not root then
		model:Destroy()
		return nil
	end
	dress(model)
	hum.WalkSpeed = 7
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	model:PivotTo(CFrame.lookAt(points[1] + Vector3.new(0, 1, 0), points[2] + Vector3.new(0, 1, 0)))
	cone(root, model)
	model.Parent = folder
	root:SetNetworkOwner(nil)
	pcall(Weirdos.animate, model)
	return {
		model = model,
		hum = hum,
		root = root,
		points = points,
		idx = 2,
		pauseUntil = 0,
		movingSince = os.clock(),
		bubbleUntil = 0,
	}
end

local function stepGuard(g: Guard)
	if os.clock() < g.pauseUntil then
		return
	end
	local target = g.points[g.idx]
	local flat = Vector3.new(target.X - g.root.Position.X, 0, target.Z - g.root.Position.Z)
	if flat.Magnitude < 2 or os.clock() - g.movingSince > 14 then
		-- at a corner: stop and look around for a moment (that's your chance), then on to the next one
		g.idx = g.idx % #g.points + 1
		g.pauseUntil = os.clock() + rng:NextNumber(1.2, 2.4)
		g.movingSince = os.clock() + 2.4
		g.hum:MoveTo(g.root.Position)
		return
	end
	g.hum:MoveTo(target)
end

local function removeGuards()
	for _, g in guards do
		g.model:Destroy()
	end
	table.clear(guards)
end

-- Gate, files, searchlight

local function setGate(open: boolean)
	local l = (lab :: any):FindFirstChild("GateL") :: BasePart?
	local r = (lab :: any):FindFirstChild("GateR") :: BasePart?
	if not l or not r then
		return
	end
	local y, z = l.Position.Y, l.Position.Z
	local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
	TweenService:Create(l, info, { CFrame = CFrame.new(if open then 1.5 else 10.5, y, z) }):Play()
	TweenService:Create(r, info, { CFrame = CFrame.new(if open then 28.5 else 19.5, y, z) }):Play()
end

local function showFile(f: BasePart, on: boolean)
	f.Transparency = if on then 0 else 1
	for _, d in f:GetDescendants() do
		if d:IsA("Light") or d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			(d :: any).Enabled = on
		end
	end
	local p = f:FindFirstChild("GrabPrompt") :: ProximityPrompt?
	if p then
		p.Enabled = on
	end
end

local function refreshFiles()
	local files = (lab :: any):FindFirstChild("Files")
	if not files then
		return
	end
	for _, f in files:GetChildren() do
		if f:IsA("BasePart") then
			showFile(f, active and not table.find(taken(), f:GetAttribute("Index") :: number))
		end
	end
end

local function spotPart(): BasePart?
	return (lab :: any):FindFirstChild("SearchSpot") :: BasePart?
end

local function sweep(dt: number)
	local spot = spotPart()
	if not spot then
		return
	end
	sweepT += dt
	-- slow enough to dodge: at most ~8 studs/s across the yard (players walk at 25)
	local x = 17 + 40 * math.sin(sweepT * 2 * math.pi / 30)
	local z = 128 + 6 * math.sin(sweepT * 2 * math.pi / 9)
	spot.CFrame = CFrame.new(x, 0.55, z) * CFrame.Angles(0, 0, math.rad(90))
	local tower = (lab :: any):FindFirstChild("SearchTower")
	local lens = tower and tower:FindFirstChild("Lens") :: BasePart?
	local lamp = tower and tower:FindFirstChild("Lamp") :: BasePart?
	if lens and lamp then
		local aim = CFrame.lookAt(lamp.Position, Vector3.new(x, 0.5, z))
		lamp.CFrame = aim
		lens.CFrame = aim * CFrame.new(0, 0, -1.2)
	end
end

local function alarm(on: boolean)
	local b = (lab :: any):FindFirstChild("Building")
	local light = b and b:FindFirstChild("AlarmLight") :: BasePart?
	if light then
		light.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		light.Color = if on then Color3.fromRGB(255, 40, 30) else Color3.fromRGB(120, 20, 20)
		local glow = light:FindFirstChild("Glow") :: PointLight?
		if glow then
			glow.Enabled = on
		end
	end
end

-- Catching

local function bubble(at: BasePart, text: string)
	local old = at:FindFirstChild("Shout")
	if old then
		old:Destroy()
	end
	local l = Util.billboard(at, "Shout", UDim2.fromScale(6, 1.4), Vector3.new(0, 6, 0), 90)
	l.Text = text
	task.delay(2.5, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

local function caught(plr: Player, by: string, guardRoot: BasePart?)
	graceUntil[plr] = os.clock() + GRACE
	alarmUntil = os.clock() + 3
	if guardRoot then
		bubble(guardRoot, "🚨 INTRUDER!")
	end
	local spot = (lab :: any):FindFirstChild("CaughtSpot") :: BasePart?
	local root = Util.rootOf(plr)
	if spot and root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(spot.Position + Vector3.new(rng:NextNumber(-4, 4), 0, 0))
			* CFrame.Angles(0, math.pi, 0)
	end
	notify(
		plr,
		string.format("🚨 SPOTTED by the %s! You got thrown out. Stay out of the red light and sneak back in.", by),
		"warn"
	)
	pcall(deps.funnel, "LabCaught", #taken())
end

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude

local function sees(g: Guard, root: BasePart, char: Model): boolean
	local v = Vector3.new(root.Position.X - g.root.Position.X, 0, root.Position.Z - g.root.Position.Z)
	local d = v.Magnitude
	if d < 2.6 then
		return true -- bumped right into them
	end
	if d > VIEW then
		return false
	end
	local look = Vector3.new(g.root.CFrame.LookVector.X, 0, g.root.CFrame.LookVector.Z)
	if look.Magnitude < 0.1 then
		return false
	end
	look = look.Unit
	local ahead = v:Dot(look)
	local side = (v - look * ahead).Magnitude
	if ahead <= 0 or side > 1.7 + ahead * 0.22 then
		return false
	end
	-- walls and shelves block the view
	losParams.FilterDescendantsInstances = { g.model, char, folder :: Folder }
	local from = g.root.Position + Vector3.new(0, 1.5, 0)
	local to = root.Position + Vector3.new(0, 1, 0)
	return workspace:Raycast(from, to - from, losParams) == nil
end

local function detect()
	local spot = spotPart()
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local root = Util.rootOf(plr)
		if char and root and inside(root.Position) and os.clock() >= (graceUntil[plr] or 0) then
			local got = false
			for _, g in guards do
				if g.model.Parent and sees(g, root, char) then
					caught(plr, "guard", g.root)
					got = true
					break
				end
			end
			if not got and spot then
				local flat = Vector3.new(root.Position.X - spot.Position.X, 0, root.Position.Z - spot.Position.Z)
				if flat.Magnitude < SPOT_R and root.Position.Z < 141 then
					caught(plr, "searchlight", nil)
				end
			end
		end
	end
end

-- Raid on / off

local function setActive(on: boolean)
	if on == active then
		return
	end
	active = on
	setGate(on)
	local spot = spotPart()
	if spot then
		spot.Transparency = if on then 0.55 else 1
	end
	local tower = (lab :: any):FindFirstChild("SearchTower")
	local beam = tower and tower:FindFirstChild("Beam", true) :: SpotLight?
	if beam then
		beam.Enabled = on
	end
	if on then
		for _, prefix in { "A", "B" } do
			local g = spawnGuard(prefix)
			if g then
				table.insert(guards, g)
			end
		end
		notify(
			nil,
			"🌙 The LAB gate is open! Sneak in across the road and grab the 3 TOP SECRET files. Stay out of the guards' red light and the searchlight!",
			"info"
		)
	else
		removeGuards()
		alarm(false)
		-- the gate shuts: nobody stays locked in the yard
		local out = (lab :: any):FindFirstChild("CaughtSpot") :: BasePart?
		for _, plr in Players:GetPlayers() do
			local root = Util.rootOf(plr)
			if out and root and inside(root.Position) then
				root.CFrame = CFrame.new(out.Position + Vector3.new(rng:NextNumber(-4, 4), 0, 0))
					* CFrame.Angles(0, math.pi, 0)
			end
		end
	end
	refreshFiles()
end

-- the guide arrow while the raid is on (Tutorial asks when there's no tutorial step)
function Lab.guideFor(plr: Player): (Vector3?, string?)
	if not active then
		return nil, nil
	end
	local root = Util.rootOf(plr)
	if not root then
		return nil, nil
	end
	if not inside(root.Position) then
		return Vector3.new(15, 2, 118), "🌙 Raid the lab: sneak in and steal the TOP SECRET files"
	end
	local best: Vector3? = nil
	local bd = math.huge
	local files = (lab :: any):FindFirstChild("Files")
	for _, f in (files and files:GetChildren() or {}) do
		if f:IsA("BasePart") and f.Transparency < 1 then
			local d = (f.Position - root.Position).Magnitude
			if d < bd then
				best, bd = f.Position, d
			end
		end
	end
	if best then
		return best, "📁 Grab the file. Keep out of the red light!"
	end
	return nil, nil
end

function Lab.tick(dt: number)
	if not lab or not state then
		return
	end
	setActive(raidOn())
	if not active then
		return
	end
	sweep(dt)
	for _, g in guards do
		stepGuard(g)
	end
	detectAcc += dt
	if detectAcc >= 0.15 then
		detectAcc = 0
		detect()
	end
	local on = os.clock() < alarmUntil and math.floor(os.clock() * 4) % 2 == 0
	alarm(on)
end

-- the chapter is done: shut the lab (Missions calls this when the 3rd file is in)
function Lab.finish()
	setActive(false)
end

function Lab.init(c: any, s: any, n: (Player?, string, string?) -> (), d: any)
	cfg, state, notify, deps = c, s, n, d
	lab = workspace:WaitForChild("Station"):FindFirstChild("Lab") :: Model?
	if not lab then
		warn("[Lab] Workspace.Station.Lab is missing")
		return
	end
	local f = Instance.new("Folder")
	f.Name = "LiveLab"
	f.Parent = workspace:WaitForChild("Station")
	folder = f
	-- grab prompts on the files
	local files = (lab :: any):FindFirstChild("Files")
	for _, file in (files and files:GetChildren() or {}) do
		if file:IsA("BasePart") then
			local p = Util.prompt(file, "Grab file", "📁 TOP SECRET", 0.8)
			p.Name = "GrabPrompt"
			p.Triggered:Connect(function(plr: Player)
				local i = file:GetAttribute("Index") :: number
				if not active or table.find(taken(), i) then
					return
				end
				table.insert(taken(), i)
				state.dirty = true
				showFile(file, false)
				local n = #taken()
				notify(nil, string.format("📁 %s stole a TOP SECRET file! (%d/3)", plr.DisplayName, n), "ok")
				pcall(deps.funnel, "LabFile", n)
				deps.Objectives.event("raidfile")
			end)
		end
	end
	setGate(false)
	refreshFiles()
	Players.PlayerRemoving:Connect(function(plr)
		graceUntil[plr] = nil
	end)
	local _ = cfg
end

return Lab
