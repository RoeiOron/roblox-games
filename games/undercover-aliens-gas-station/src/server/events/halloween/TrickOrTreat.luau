--!strict
-- TrickOrTreat: little kids in costumes walk up to the shop door at night-time. Press E to hand out a treat and they pay
-- you back in candy. Ignore them and they wander off sad. Original costume kids built from parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end
if not require(ReplicatedStorage.Shared.halloween.HalloweenConfig).on() then
	return nil
end
local Players = game:GetService("Players")
local Candy = require(script.Parent.Candy)
local Util = require(script.Parent.Parent.Parent.util.Util)
local station = workspace:WaitForChild("Station")
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "HalloweenKids"
folder.Parent = station

local function groundY(x: number, z: number): number
	-- kids now walk into the shop too: skip people, cars, crates and see-through decor so a kid never
	-- stands on a customer's head or a cobweb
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
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = skip
	rp.RespectCanCollide = true
	local hit = workspace:Raycast(Vector3.new(x, 6, z), Vector3.new(0, -20, 0), rp)
	return if hit then hit.Position.Y else 0.2
end

local function part(
	m: Model,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	shape: Enum.PartType?,
	mat: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end

-- kid at the origin, feet on y = 0, about 4.5 studs tall, facing -Z; returns the model and the part the prompt sits on
local function makeKid(kind: string): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = "TrickOrTreater"
	local o = CFrame.new()
	local UP = CFrame.Angles(0, 0, math.pi / 2)
	local B, Ball, Cyl = nil, Enum.PartType.Ball, Enum.PartType.Cylinder
	local skin = Color3.fromRGB(240, 196, 160)
	local dark = Color3.fromRGB(28, 24, 40)
	local body: BasePart
	local function limbs(sleeve: Color3, pants: Color3)
		for _, s in { -1, 1 } do
			part(m, Vector3.new(0.6, 1.2, 0.65), o * CFrame.new(s * 0.4, 0.75, 0), pants)
			part(m, Vector3.new(0.7, 0.35, 0.95), o * CFrame.new(s * 0.4, 0.17, -0.12), dark)
			part(m, Vector3.new(0.5, 1.2, 0.5), o * CFrame.new(s * 1.0, 2.0, 0) * CFrame.Angles(0, 0, s * 0.18), sleeve)
			part(m, Vector3.new(0.45, 0.45, 0.45), o * CFrame.new(s * 1.1, 1.35, 0), skin, Ball)
		end
	end
	local function face(y: number, z: number)
		for _, s in { -1, 1 } do
			part(
				m,
				Vector3.new(0.3, 0.38, 0.2),
				o * CFrame.new(s * 0.34, y + 0.1, z),
				Color3.fromRGB(255, 255, 255),
				Ball
			)
			part(m, Vector3.new(0.16, 0.2, 0.16), o * CFrame.new(s * 0.34, y + 0.08, z - 0.08), dark, Ball)
			part(
				m,
				Vector3.new(0.28, 0.24, 0.14),
				o * CFrame.new(s * 0.52, y - 0.28, z + 0.06),
				Color3.fromRGB(255, 150, 150),
				Ball
			)
		end
		part(m, Vector3.new(0.5, 0.12, 0.12), o * CFrame.new(0, y - 0.35, z), Color3.fromRGB(150, 50, 60))
	end
	if kind == "ghost" then
		local white = Color3.fromRGB(238, 240, 250)
		part(m, Vector3.new(0.7, 0.35, 0.95), o * CFrame.new(-0.4, 0.17, -0.12), dark)
		part(m, Vector3.new(0.7, 0.35, 0.95), o * CFrame.new(0.4, 0.17, -0.12), dark)
		body = part(m, Vector3.new(2.6, 2.6, 2.6), o * CFrame.new(0, 1.9, 0) * UP, white, Cyl, Enum.Material.Fabric)
		part(m, Vector3.new(2.6, 2.6, 2.6), o * CFrame.new(0, 3.2, 0), white, Ball, Enum.Material.Fabric)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			part(
				m,
				Vector3.new(0.9, 0.9, 0.9),
				o * CFrame.new(math.cos(a) * 1.15, 0.55, math.sin(a) * 1.15),
				white,
				Ball,
				Enum.Material.Fabric
			)
		end
		for _, s in { -1, 1 } do
			part(m, Vector3.new(0.55, 0.85, 0.3), o * CFrame.new(s * 0.55, 3.3, -1.22), dark, Ball)
			part(
				m,
				Vector3.new(0.45, 0.45, 0.45),
				o * CFrame.new(s * 1.45, 2.0, -0.3),
				white,
				Ball,
				Enum.Material.Fabric
			)
		end
		part(m, Vector3.new(0.5, 0.55, 0.3), o * CFrame.new(0, 2.5, -1.25), dark, Ball)
	elseif kind == "pumpkin" then
		local orange, rib = Color3.fromRGB(245, 125, 20), Color3.fromRGB(200, 85, 10)
		limbs(Color3.fromRGB(245, 125, 20), Color3.fromRGB(60, 50, 30))
		body = part(m, Vector3.new(2.5, 2.1, 2.3), o * CFrame.new(0, 2.15, 0), orange, Ball)
		for _, a in { -60, -30, 0, 30, 60 } do
			part(
				m,
				Vector3.new(0.12, 2.15, 2.35),
				o * CFrame.new(0, 2.15, 0) * CFrame.Angles(0, math.rad(a), 0),
				rib,
				Ball
			)
		end
		part(m, Vector3.new(1.5, 1.5, 1.5), o * CFrame.new(0, 3.85, 0), skin, Ball)
		face(3.9, -0.7)
		part(m, Vector3.new(1.75, 0.8, 1.75), o * CFrame.new(0, 4.55, 0.05), orange, Ball)
		part(
			m,
			Vector3.new(0.3, 0.55, 0.3),
			o * CFrame.new(0, 5.05, 0.05) * CFrame.Angles(0, 0, 0.2),
			Color3.fromRGB(80, 140, 40)
		)
		part(
			m,
			Vector3.new(0.7, 0.18, 0.4),
			o * CFrame.new(0.4, 4.95, 0.05) * CFrame.Angles(0, 0, -0.5),
			Color3.fromRGB(80, 160, 50)
		)
	else -- witch
		local purple, hat = Color3.fromRGB(110, 50, 165), Color3.fromRGB(26, 20, 38)
		limbs(purple, Color3.fromRGB(40, 30, 50))
		body = part(m, Vector3.new(2.1, 2.6, 2.6), o * CFrame.new(0, 1.7, 0) * UP, purple, Cyl, Enum.Material.Fabric)
		part(m, Vector3.new(1.4, 1.9, 1.9), o * CFrame.new(0, 3.2, 0) * UP, purple, Cyl, Enum.Material.Fabric)
		part(m, Vector3.new(1.5, 1.5, 1.5), o * CFrame.new(0, 3.85, 0), Color3.fromRGB(150, 205, 100), Ball)
		face(3.9, -0.7)
		part(m, Vector3.new(0.18, 3.0, 3.0), o * CFrame.new(0, 4.5, 0) * UP, hat, Cyl, Enum.Material.Fabric)
		part(m, Vector3.new(1.3, 1.5, 1.5), o * CFrame.new(0, 5.2, 0) * UP, hat, Cyl, Enum.Material.Fabric)
		part(
			m,
			Vector3.new(0.5, 1.6, 1.6),
			o * CFrame.new(0, 4.75, 0) * UP,
			Color3.fromRGB(245, 125, 20),
			Cyl,
			Enum.Material.Fabric
		)
		part(
			m,
			Vector3.new(1.0, 0.8, 0.8),
			o * CFrame.new(0.3, 6.1, 0) * UP * CFrame.Angles(math.rad(-14), 0, 0),
			hat,
			Cyl,
			Enum.Material.Fabric
		)
	end
	-- the candy bucket: a little pumpkin pail with a glowing treat inside
	local pail = part(m, Vector3.new(0.9, 0.9, 0.9), o * CFrame.new(1.7, 1.2, -0.8), Color3.fromRGB(255, 140, 30), Ball)
	part(
		m,
		Vector3.new(0.5, 0.5, 0.5),
		o * CFrame.new(1.7, 1.55, -0.8),
		Color3.fromRGB(255, 220, 120),
		Ball,
		Enum.Material.Neon
	)
	local glow = Instance.new("PointLight")
	glow.Name = "LED"
	glow.Color = Color3.fromRGB(255, 170, 70)
	glow.Range = 14
	glow.Brightness = 1.2
	glow.Parent = pail
	m.PrimaryPart = body
	-- pivot = the origin the kid was built around (feet at y = 0, upright): the ghost and witch kids
	-- walked around lying on their side and every kid was sunk ~2 studs (the pivot was the body's centre)
	body.PivotOffset = body.CFrame:ToObjectSpace(CFrame.new())
	return m, body
end

local function say(adornee: BasePart, text: string)
	local old = adornee:FindFirstChild("Say")
	if old then
		old:Destroy()
	end
	local b = Instance.new("BillboardGui")
	b.Name = "Say"
	b.Size = UDim2.fromOffset(240, 46)
	b.StudsOffset = Vector3.new(0, 5.6, 0)
	b.AlwaysOnTop = true
	b.MaxDistance = 70
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundColor3 = Color3.fromRGB(30, 20, 45)
	l.BackgroundTransparency = 0.2
	l.TextColor3 = Color3.fromRGB(255, 190, 80)
	l.TextScaled = true
	l.Font = Enum.Font.GothamBlack
	l.Text = text
	l.Parent = b
	Instance.new("UICorner", l).CornerRadius = UDim.new(0.3, 0)
	b.Parent = adornee
end

local KINDS = { "ghost", "pumpkin", "witch" }
local active = 0

-- kids are now Roblox-style characters (the same rigs as the customers, kid-sized) wearing the
-- Halloween masks. The old parts-built kids above stay as the fallback if an avatar fails to load.
local SS = game:GetService("ServerStorage")
local Weirdos = require(script.Parent.Parent.Parent.customers.Appearances) :: any
local MaskArt = require(script.Parent.HalloweenMasks) :: any
local KID_SCALE = 0.72
local CHIN_Y = -0.65 -- same constants as AlienAvatar: the alien head's chin relative to the Head centre
local KID_MASKS = {
	"pumpkin",
	"ghost",
	"skeleton",
	"mummy",
	"witch",
	"blackcat",
	"bat",
	"spider",
	"zombie",
	"vampire",
	"werewolf",
	"frankenstein",
	"clown",
	"devil",
}
local ANIM_IDLE, ANIM_WALK = "rbxassetid://507766666", "rbxassetid://507777826"
local moveFn: { [Model]: (boolean, number?) -> () } = {}

local function makeRigKid(): (Model?, BasePart?)
	local m = Weirdos.make(rng) :: Model
	m.Name = "TrickOrTreater"
	for _, d in m:GetDescendants() do
		if d:IsA("Accessory") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	local head = m:FindFirstChild("Head") :: BasePart?
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or not head or not root then
		m:Destroy()
		return nil, nil
	end
	local fh = m:FindFirstChild("FaceHead")
	local skin = if fh and fh:IsA("BasePart") then fh.Color else head.Color
	if fh then
		fh:Destroy()
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.AutoRotate = false
	m:ScaleTo(KID_SCALE)
	m.PrimaryPart = root
	m:PivotTo(CFrame.new(0, 20, 0))
	-- the real head is hidden under the mask head
	head.Transparency = 1
	for _, d in head:GetChildren() do
		if d:IsA("Decal") then
			d:Destroy()
		end
	end
	local alien = SS:FindFirstChild("AvatarParts") and (SS.AvatarParts :: any):FindFirstChild("AlienHead") :: BasePart?
	local headH = if alien then alien.Size.Y else 2.6
	local centre = head.CFrame * CFrame.new(0, (CHIN_Y + headH / 2) * KID_SCALE, -0.05 * KID_SCALE)
	local function stick(p: BasePart, cf: CFrame, to: BasePart)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
		p.CFrame = cf
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = to, p
		w.Parent = p
		p.Parent = m
	end
	if alien then
		local h = alien:Clone()
		h.Size = alien.Size * KID_SCALE
		local mesh = h:FindFirstChildOfClass("SpecialMesh")
		if mesh then
			mesh.Scale *= KID_SCALE
		end
		h.Color = skin
		h.Name = "KidHead"
		stick(h, centre, head)
	end
	for _ = 1, 4 do
		local ok, built = pcall(function()
			return MaskArt.build(KID_MASKS[rng:NextInteger(1, #KID_MASKS)])
		end)
		if ok and built then
			for _, p in built :: { BasePart } do
				local rel = p.CFrame
				p.Size = p.Size * KID_SCALE
				stick(p, centre * CFrame.new(rel.Position * KID_SCALE) * rel.Rotation, head)
				p.Name = "KidMask"
			end
			break
		end
	end
	-- the candy bucket in the right hand: a little pumpkin pail with a glowing treat
	local hand = (m:FindFirstChild("RightHand") or m:FindFirstChild("RightLowerArm") or root) :: BasePart
	local pail = Instance.new("Part")
	pail.Shape = Enum.PartType.Ball
	pail.Size = Vector3.one * 0.9 * KID_SCALE * 1.3
	pail.Color = Color3.fromRGB(255, 140, 30)
	pail.Material = Enum.Material.SmoothPlastic
	stick(pail, hand.CFrame * CFrame.new(0, -0.55 * KID_SCALE, -0.25 * KID_SCALE), hand)
	local treat = Instance.new("Part")
	treat.Shape = Enum.PartType.Ball
	treat.Size = Vector3.one * 0.5 * KID_SCALE * 1.3
	treat.Color = Color3.fromRGB(255, 220, 120)
	treat.Material = Enum.Material.Neon
	stick(treat, pail.CFrame * CFrame.new(0, 0.3 * KID_SCALE, 0), pail)
	local glow = Instance.new("PointLight")
	glow.Name = "LED"
	glow.Color = Color3.fromRGB(255, 170, 70)
	glow.Range = 14
	glow.Brightness = 1.2
	glow.Parent = pail
	-- standing on the ground at the origin, facing -Z, pivot = the origin (like the old kids)
	local cf, size = m:GetBoundingBox()
	m:PivotTo(m:GetPivot() + Vector3.new(0, size.Y / 2 - cf.Position.Y, 0))
	root.PivotOffset = root.CFrame:ToObjectSpace(CFrame.new())
	-- only the root is held in place; the limbs are free so the idle / walk animations can move them
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = d == root
		end
	end
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local function load(id: string, prio: Enum.AnimationPriority): AnimationTrack?
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, track = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if not ok then
			return nil
		end
		(track :: AnimationTrack).Priority = prio;
		(track :: AnimationTrack).Looped = true
		return track
	end
	local idle = load(ANIM_IDLE, Enum.AnimationPriority.Idle)
	local walkT = load(ANIM_WALK, Enum.AnimationPriority.Movement)
	if idle then
		idle:Play(0.2)
	end
	moveFn[m] = function(moving: boolean, speed: number?)
		if not walkT then
			return
		end
		if moving then
			if not walkT.IsPlaying then
				walkT:Play(0.2)
			end
			walkT:AdjustSpeed(0.55 * (speed or 7.5) / 7.5) -- legs keep up when it runs round you
		elseif walkT.IsPlaying then
			walkT:Stop(0.25)
		end
	end
	return m, root
end

-- kids walk like customers: around the pumps and shelves and through the shop door (pathfinding).
-- Positions are flat (y = 0); groundY puts the feet on the floor.
local PathfindingService = game:GetService("PathfindingService")
local AGENT = { AgentRadius = 1.3, AgentHeight = 4, AgentCanJump = false, WaypointSpacing = 4 }
local FOLLOW_RANGE = 120 -- studs: the kid goes after the nearest player closer than this
local FOLLOW_GAP = 4.5 -- studs: stops this far from the player (close enough for the prompt)
local FOLLOW_SPEED = 7.5
local FRONT = CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1)) -- facing the shop
-- the kid's spot is IN FRONT of the player's face, FACE_GAP studs out along where they look. Turn away
-- and it runs round you to get in front again.
local FACE_GAP = 3.2
local FACE_SPEED = 11
local FACE_SETTLE = 0.6 -- stops this close to the spot
local FACE_MOVE = 1.6 -- and only sets off again once the spot is this far away (no twitching as you look around a bit)
local PESTER = {
	"Hey! Over here! 🎃",
	"Don't ignore me!",
	"TRICK OR TREAT!!",
	"Candy pleeease 🍬",
	"I can see you! 👀",
	"Trick or treat or ELSE!",
}

-- flat waypoints from -> to, or nil when there's no way there
local function route(from: Vector3, to: Vector3): { Vector3 }?
	local path = PathfindingService:CreatePath(AGENT)
	local ok = pcall(function()
		path:ComputeAsync(
			Vector3.new(from.X, groundY(from.X, from.Z) + 2, from.Z),
			Vector3.new(to.X, groundY(to.X, to.Z) + 2, to.Z)
		)
	end)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return nil
	end
	local pts = {}
	for i, w in path:GetWaypoints() do
		local p = Vector3.new(w.Position.X, 0, w.Position.Z)
		if i > 1 and (p - Vector3.new(from.X, 0, from.Z)).Magnitude > 1 then
			table.insert(pts, p)
		end
	end
	return pts
end

-- the flat spot in front of this player's face, or nil when that's inside a wall / shelf / the counter
local function faceSpot(root: BasePart): Vector3?
	local look = root.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude < 0.1 then
		return nil
	end
	flat = flat.Unit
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
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = skip
	rp.RespectCanCollide = true
	if workspace:Raycast(root.Position, flat * (FACE_GAP + 1.3), rp) then
		return nil
	end
	local s = root.Position + flat * FACE_GAP
	return Vector3.new(s.X, 0, s.Z)
end

-- walking straight from `from` to `to` would go through the player standing at `p`: a point to step round them
local function aroundPlayer(from: Vector3, to: Vector3, p: Vector3): Vector3?
	local ab = to - from
	if ab.Magnitude < 0.5 or (from - p).Magnitude > 10 then
		return nil
	end
	local t = math.clamp((p - from):Dot(ab) / ab:Dot(ab), 0, 1)
	if t < 0.05 or t > 0.95 then
		return nil
	end
	local closest = from + ab * t
	local side = closest - p
	if side.Magnitude >= 2.2 then
		return nil
	end
	if side.Magnitude < 0.1 then
		side = Vector3.new(-ab.Z, 0, ab.X)
	end
	return p + side.Unit * 3.2
end

-- the kid stands at the flat point `pos`, feet on the floor
local function place(m: Model, pos: Vector3, face: CFrame, moving: boolean, speed: number?)
	local mvf = moveFn[m]
	if mvf then
		mvf(moving, speed)
	end
	-- (the old parts-built kids have no walk animation: they hop)
	local hop = if mvf
		then 0
		else math.abs(math.sin(os.clock() * (if moving then 7 else 3))) * (if moving then 0.45 else 0.25)
	m:PivotTo(CFrame.new(pos.X, groundY(pos.X, pos.Z) + hop, pos.Z) * face)
end

-- moves `dist` studs along the waypoints (eating the ones reached); returns the new point and the walking direction
local function advance(pos: Vector3, pts: { Vector3 }, dist: number): (Vector3, CFrame?)
	local face: CFrame? = nil
	while dist > 0 and #pts > 0 do
		local d = pts[1] - pos
		if d.Magnitude > 0.05 then
			face = CFrame.lookAt(Vector3.zero, d)
		end
		if d.Magnitude <= dist then
			pos = pts[1]
			dist -= d.Magnitude
			table.remove(pts, 1)
		else
			pos += d.Unit * dist
			dist = 0
		end
	end
	return pos, face
end

-- walk all the way from `pos` to `to` (straight line if there's no path); returns where the kid ended up
local function travel(m: Model, pos: Vector3, to: Vector3, speed: number): Vector3
	local pts = route(pos, to) or { Vector3.new(to.X, 0, to.Z) }
	local face = FRONT
	while #pts > 0 and m.Parent do
		local dt = math.min(task.wait(), 0.1)
		local f: CFrame?
		pos, f = advance(pos, pts, speed * dt)
		face = f or face
		place(m, pos, face, true)
	end
	place(m, pos, face, false)
	return pos
end

local function visit()
	active += 1
	local kind = KINDS[rng:NextInteger(1, #KINDS)]
	local rigM, rigBody = nil, nil
	local okRig, a, b = pcall(makeRigKid)
	if okRig and a and b then
		rigM, rigBody = a, b
	end
	local m: Model, body: BasePart
	if rigM and rigBody then
		m, body = rigM, rigBody
	else
		m, body = makeKid(kind)
	end
	m.Parent = folder
	local start = Vector3.new(rng:NextNumber(52, 66), 0, rng:NextNumber(46, 60))
	-- wait on the porch right beside the shop door (the doorway is x -3..3 at z 0.7; the old spot was out
	-- in the yard at z 24, 23 studs from the door)
	local door =
		Vector3.new((if rng:NextNumber() < 0.5 then -1 else 1) * rng:NextNumber(4.5, 6.5), 0, rng:NextNumber(4, 6))
	place(m, start, FRONT, false)
	local pos = travel(m, start, door, 7)
	if not m.Parent then
		active -= 1
		return
	end
	say(body, "🎃 Trick or treat!")
	local got = false
	local prompt = Util.prompt(body, "Give a treat", "Trick-or-treater", 0)
	prompt.Triggered:Connect(function(plr)
		if got then
			return
		end
		got = true
		local n = if rng:NextNumber() < 0.12 then 6 else rng:NextInteger(1, 3)
		Candy.add(plr, n)
		say(body, if n >= 6 then "WOW a full-size bar! +6 🍬" else string.format("Thanks! +%d 🍬", n))
		prompt:Destroy()
	end)
	-- the kid FOLLOWS the nearest player until given a treat (gives up after 2 minutes). anywhere: out
	-- front, into the shop, round the shelves (pathfinding, re-planned while the player moves). it stands
	-- IN FRONT of your face, and runs round you when you turn away (faceSpot); beside you when the spot in
	-- front is a wall. Nobody around: back to the spot by the door, facing the shop.
	local t0 = os.clock()
	local lastSay = t0
	local face = FRONT
	local pts: { Vector3 } = {}
	local planning = false
	local planAt = 0
	local settled = false
	local lastSpot: Vector3? = nil
	local pestered = true -- once per chase (not on the way up from the door)
	local idleSince = 0
	while not got and os.clock() - t0 < 120 and m.Parent do
		local dt = math.min(task.wait(), 0.1)
		local target: BasePart? = nil
		local best = FOLLOW_RANGE
		for _, plr in Players:GetPlayers() do
			local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				local d = (Vector3.new(root.Position.X, 0, root.Position.Z) - pos).Magnitude
				if d < best then
					best, target = d, root
				end
			end
		end
		local goal, settleAt, moveAt, speed = door, 0.3, 0.3, FOLLOW_SPEED
		local tp: Vector3? = nil
		if target then
			tp = Vector3.new(target.Position.X, 0, target.Position.Z)
			local spot = faceSpot(target)
			if spot then
				goal, settleAt, moveAt, speed = spot, FACE_SETTLE, FACE_MOVE, FACE_SPEED
			else
				goal, settleAt, moveAt = tp :: Vector3, FOLLOW_GAP, FOLLOW_GAP + 1
			end
		end
		local dist = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z).Magnitude
		if settled and dist > moveAt then
			settled, pestered = false, false
		end
		-- you turned away: it runs round to get back in your face, and complains once per chase (checked all the way,
		-- because the spot slides round gradually as you turn)
		if
			not settled
			and not pestered
			and tp
			and lastSpot
			and (goal - lastSpot :: Vector3).Magnitude > 4
			and os.clock() - lastSay > 3
		then
			pestered, lastSay = true, os.clock()
			say(body, PESTER[rng:NextInteger(1, #PESTER)])
		end
		local moving = false
		if settled or dist <= settleAt then
			if not settled then
				settled, lastSpot = true, goal
				table.clear(pts)
			end
			if tp then
				local toP = (tp :: Vector3) - pos
				if toP.Magnitude > 0.1 then
					face = CFrame.lookAt(Vector3.zero, toP)
				end
			else
				face = FRONT
			end
		else
			if not planning and os.clock() >= planAt then
				planning, planAt = true, os.clock() + 0.4
				local from, to, around = pos, goal, tp
				task.spawn(function()
					local okR, rr = pcall(route, from, to)
					local r = if okR and rr and #rr > 0 then rr else nil
					if not r and from.Z > 2 and to.Z > 2 then
						r = { Vector3.new(to.X, 0, to.Z) } -- both out front: the yard is open
					elseif not r and to.Z < 0.7 then
						-- the player is in a room kids can't reach (a side wing): wait just inside the shop door
						local mk = station:FindFirstChild("Markers")
						local inside = mk and mk:FindFirstChild("DoorInside") :: BasePart?
						if inside then
							r = route(from, inside.Position + Vector3.new(4, 0, -2))
						end
					end
					-- never straight through the player: step round them
					local detour = if r and around then aroundPlayer(from, to, around) else nil
					if detour then
						r = { detour, Vector3.new(to.X, 0, to.Z) }
					end
					pts = r or {}
					planning = false
				end)
			end
			local newPos, f = advance(pos, pts, speed * dt)
			moving = newPos ~= pos
			pos = newPos
			face = f or face
			-- arrived: at the spot, or at the end of the path close enough to it (pathfinding snaps its last waypoint a
			-- little off the exact spot, and the kid used to keep re-planning there without ever settling)
			local left = Vector3.new(goal.X - pos.X, 0, goal.Z - pos.Z).Magnitude
			if left <= settleAt or (not moving and left <= moveAt) then
				table.clear(pts)
				settled, lastSpot = true, goal
			end
			-- failsafe: never stand still while the spot is away (no path came back): walk straight at it, round you
			if moving or settled then
				idleSince = os.clock()
			elseif os.clock() - idleSince > 0.6 and not planning and #pts == 0 then
				idleSince = os.clock()
				local detour = if tp then aroundPlayer(pos, goal, tp :: Vector3) else nil
				pts = if detour then { detour, Vector3.new(goal.X, 0, goal.Z) } else { Vector3.new(goal.X, 0, goal.Z) }
			end
			if not moving and tp then
				local toP = (tp :: Vector3) - pos
				if toP.Magnitude > 0.1 then
					face = CFrame.lookAt(Vector3.zero, toP)
				end
			end
		end
		place(m, pos, face, moving, speed)
		if os.clock() - lastSay > 9 then
			lastSay = os.clock()
			say(body, "🎃 Trick or treat!")
		end
	end
	if not got then
		say(body, "Boo… 😢")
		prompt:Destroy()
		task.wait(1.2)
	else
		task.wait(1.6)
	end
	travel(m, pos, start, 8)
	m:Destroy()
	active -= 1
end

-- Studio tests: ServerStorage.KidCmd:Fire() sends a kid right away
if game:GetService("RunService"):IsStudio() then
	local ev = Instance.new("BindableEvent")
	ev.Name = "KidCmd"
	ev.Event:Connect(function()
		if active < 1 then
			task.spawn(visit)
		end
	end)
	ev.Parent = SS
end

task.spawn(function()
	task.wait(40)
	while true do
		task.wait(rng:NextNumber(70, 140))
		if #Players:GetPlayers() > 0 and active < 1 then
			task.spawn(visit)
		end
	end
end)

return nil
