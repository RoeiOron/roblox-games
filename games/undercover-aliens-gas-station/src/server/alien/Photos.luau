--!strict
-- Photo: the Camera photo line of the Alien Skill Tree
--   Camera 450      every crew member gets a camera in their hotbar (a Tool; the pegboard is decoration). Every morning there are 3 photo tasks: a
--                   human with a given hair, top and bottom colour (Appearances tags each customer). A photo of a human
--                   with an open trait pays PhotoPay + a framing bonus (centred, close), once per trait and day.
--                   Customers with an open trait get a red over their head. Any human who sees the shutter:
--                   +10 suspicion (Incident.photoSeen), they frown, -3 reputation.
--   Posing Billboard 1,250 (+10 base)   leaving customers sometimes stop and pose by the sign; a posing human is
--                   happy to be photographed (never a witness)
--   Photobooth 3,200 (+20 base)          leaving customers with an open trait use the green-screen booth, which
--                   completes that trait by itself
--   Bang-Flash! 4,000                    a flash on the camera: PhotoFlashMult x the pay (a perfect shot = 135)
-- Client side: client/PhotoCamera (aim, shutter, eye icons, today's list). Numbers: Config (Photo*, Pose*, Booth*).

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)
local Weirdos = require(script.Parent.Parent.customers.Appearances)

local Photo = {}

export type Task = { kind: string, color: string, done: boolean }
type Viewer = { eye: Vector3, look: Vector3, root: BasePart }

local cfg: any
local state: any
local notify: (Player?, string, string?) -> ()
local onSuspicion: (number) -> ()
local viewers: () -> { Viewer }
local station: any
local rng = Random.new()
local tasks: { Task } = {}
local lastShot: { [Player]: number } = {}
local holder: Player? = nil
local peg: Model? = nil
local pegFlash: Model? = nil
local prompt: ProximityPrompt? = nil
local poseBusy = false
local boothBusy = false

local KIND_ATTR = { hair = "Hair", top = "Top", bottom = "Bottom" }
local KIND_WORD = { hair = "hair", top = "top", bottom = "pants" }
local ORDER = { "hair", "top", "bottom" }
local SHUTTER = "rbxassetid://17208312548" -- Roblox GUI - Camera Shutter

local function cap(s: string): string
	return string.upper(string.sub(s, 1, 1)) .. string.sub(s, 2)
end

function Photo.taskText(t: Task): string
	return cap(t.color) .. " " .. KIND_WORD[t.kind]
end

local function upgradable(name: string): Model?
	local up = station:FindFirstChild("Upgradables")
	local hidden = ServerStorage:FindFirstChild("HiddenUpgradables")
	return (up and up:FindFirstChild(name) or hidden and hidden:FindFirstChild(name)) :: Model?
end

-- can a human at `eye` looking along `look` see `point`? in range, in their view cone, nothing solid in between
local function canSee(eye: Vector3, look: Vector3, point: Vector3, ignore: { Instance }): boolean
	local to = point - eye
	if to.Magnitude > cfg.GooSightRadius then
		return false
	end
	local flat = Vector3.new(to.X, 0, to.Z)
	local lk = Vector3.new(look.X, 0, look.Z)
	if flat.Magnitude > 2 and lk.Magnitude > 0.1 then
		if math.deg(math.acos(math.clamp(flat.Unit:Dot(lk.Unit), -1, 1))) > cfg.GooSightHalfAngle then
			return false
		end
	end
	local skip = table.clone(ignore)
	for _, n in { "LiveCustomers", "LiveMess" } do
		local f = station:FindFirstChild(n)
		if f then
			table.insert(skip, f)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	return workspace:Raycast(eye, to, params) == nil
end

local function emote(root: BasePart, text: string, secs: number)
	local l = Util.billboard(root, "Emote", UDim2.fromScale(2.4, 1.4), Vector3.new(0, 3.6, 0), 60)
	l.Text = text
	task.delay(secs, function()
		local g = l.Parent and l.Parent.Parent
		if g then
			g:Destroy()
		end
	end)
end

-- red camera over customers who still carry one of today's open traits (only once the Camera is owned)
local function wanted(model: Model): boolean
	for _, t in tasks do
		if not t.done and model:GetAttribute(KIND_ATTR[t.kind]) == t.color then
			return true
		end
	end
	return false
end

function Photo.mark(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local old = root:FindFirstChild("PhotoMark")
	local want = state:level("Camera") > 0 and wanted(model)
	if want and not old then
		local g = Instance.new("BillboardGui")
		g.Name = "PhotoMark"
		g.Size = UDim2.fromScale(1.6, 1.6)
		g.StudsOffset = Vector3.new(0, 5.2, 0)
		g.MaxDistance = 90
		g.AlwaysOnTop = true
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundColor3 = Color3.fromRGB(220, 40, 40)
		t.TextScaled = true
		t.Font = Enum.Font.FredokaOne
		t.Text = "📷"
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = t
		t.Parent = g
		g.Parent = root
	elseif not want and old then
		old:Destroy()
	end
end

local function refreshMarks()
	local f = station:FindFirstChild("LiveCustomers")
	for _, m in (if f then f:GetChildren() else {}) do
		if m:IsA("Model") then
			Photo.mark(m)
		end
	end
end

-- a fresh list every morning: one hair, one top and one bottom colour, picked by how common they are
function Photo.newDay()
	local odds = Weirdos.traitOdds()
	tasks = {}
	for i = 1, math.min(cfg.PhotoTraits, #ORDER) do
		local kind = ORDER[i]
		local total = 0
		for _, p in odds[kind] do
			total += p
		end
		local r = rng:NextNumber() * total
		local pickC = "black"
		for c, p in odds[kind] do
			r -= p
			if r <= 0 then
				pickC = c
				break
			end
		end
		table.insert(tasks, { kind = kind, color = pickC, done = false })
	end
	refreshMarks()
end

-- the photo of `model` completes every open task it matches; each pays `payEach`; returns what was completed
local function complete(model: Model, payEach: number): { string }
	local got = {}
	for _, t in tasks do
		if not t.done and model:GetAttribute(KIND_ATTR[t.kind]) == t.color then
			t.done = true
			state:addAp(payEach)
			table.insert(got, Photo.taskText(t))
		end
	end
	if #got > 0 then
		refreshMarks()
	end
	return got
end

local function allDone(): boolean
	for _, t in tasks do
		if not t.done then
			return false
		end
	end
	return #tasks > 0
end

-- camera on the pegboard
local function showPeg(on: boolean)
	local models: { Instance } = {}
	local pc = peg and peg:FindFirstChild("PegCamera")
	if pc then
		table.insert(models, pc)
	end
	if pegFlash then
		table.insert(models, pegFlash)
	end
	for _, m in models do
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				if d:GetAttribute("BaseT") == nil then
					d:SetAttribute("BaseT", d.Transparency)
				end
				d.Transparency = if on then d:GetAttribute("BaseT") :: number else 1
			end
		end
	end
	if prompt then
		prompt.ActionText = if on then "Take camera" else "Hang up camera"
	end
end

local function flashFx(plr: Player, big: boolean)
	local char = plr.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = SHUTTER
	s.Volume = 0.8
	s.RollOffMaxDistance = 60
	s.Parent = head
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
	local carried = char:FindFirstChild("Carried")
	local light = carried and carried:FindFirstChild("FlashLight", true) :: PointLight?
	if big and light then
		light.Brightness = 10
		task.delay(0.15, function()
			if light.Parent then
				light.Brightness = 0
			end
		end)
	end
end

local function shoot(plr: Player, msg: any)
	local h = Carry.get(plr)
	if not h or h.kind ~= "Camera" or state:level("Camera") == 0 then
		return
	end
	local now = os.clock()
	-- a little slack under the client's cooldown so network jitter never eats a shot the player saw flash
	if now - (lastShot[plr] or 0) < cfg.PhotoCooldown - 0.2 then
		return
	end
	lastShot[plr] = now
	local look = msg.look
	if
		typeof(look) ~= "Vector3"
		or look.X ~= look.X
		or look.Y ~= look.Y
		or look.Z ~= look.Z
		or look.Magnitude < 0.5
		or look.Magnitude > 1.5
	then
		return
	end
	look = look.Unit
	local char = plr.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	if not char or not head then
		return
	end
	local eye = head.Position
	local flash = state:level("BangFlash") > 0
	flashFx(plr, flash)

	-- anyone (not posing, not in the booth) who sees the shutter: one incident per photo
	local seen = 0
	for _, v in viewers() do
		local m = v.root.Parent
		if
			m
			and not m:GetAttribute("Posing")
			and not m:GetAttribute("InBooth")
			and canSee(v.eye, v.look, eye, { char })
		then
			seen += 1
			emote(v.root, "😨", 3)
		end
	end
	if seen > 0 then
		state:addRep(cfg.Rep.alienSeen)
		notify(nil, string.format("👁 A human saw the camera! +%d suspicion", cfg.Incident.photoSeen), "warn")
		onSuspicion(cfg.Incident.photoSeen)
	end

	-- the picture
	local target = msg.target
	local live = station:FindFirstChild("LiveCustomers")
	if typeof(target) ~= "Instance" or not target:IsA("Model") or target.Parent ~= live then
		notify(plr, "📸 Nobody in the picture", "info")
		return
	end
	local tHead = (target:FindFirstChild("FaceHead") or target:FindFirstChild("Head")) :: BasePart?
	if not tHead then
		return
	end
	local to = tHead.Position - eye
	local dist = to.Magnitude
	if dist > cfg.PhotoRange then
		notify(plr, "📸 Too far away — get closer", "warn")
		return
	end
	local ang = math.deg(math.acos(math.clamp(look:Dot(to.Unit), -1, 1)))
	if ang > cfg.PhotoMaxAngle + 6 then
		notify(plr, "📸 Missed — aim at the human", "warn")
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(eye, to, params)
	if hit and not hit.Instance:IsDescendantOf(target) then
		notify(plr, "📸 Something's in the way", "warn")
		return
	end
	local framing = 0.5 * (1 - math.clamp(ang / cfg.PhotoMaxAngle, 0, 1))
		+ 0.5 * math.clamp((cfg.PhotoRange - dist) / (cfg.PhotoRange - 6), 0, 1)
	local pay =
		math.floor((cfg.PhotoPay + cfg.PhotoFramingBonus * framing) * (if flash then cfg.PhotoFlashMult else 1) + 0.5)
	local got = complete(target, pay)
	if #got == 0 then
		notify(plr, "📸 Nice shot — but nobody on today's list", "info")
		return
	end
	notify(nil, string.format("📸 %s! +%d %s", table.concat(got, ", "), pay * #got, cfg.PointsName), "ap")
	if allDone() then
		notify(nil, "📷 All of today's photos are done!", "ok")
	end
end

-- leaving customers: pose by the billboard / use the photobooth
-- where (if anywhere) this leaving customer goes for a photo: returns the spot and the kind of visit
function Photo.visit(model: Model): (BasePart?, string?)
	if state:level("Photobooth") > 0 and not boothBusy and wanted(model) and rng:NextNumber() < cfg.BoothChance then
		local b = upgradable("Photobooth")
		local spot = b and b:FindFirstChild("BoothSpot") :: BasePart?
		if spot and b and b:IsDescendantOf(workspace) then
			boothBusy = true
			return spot, "booth"
		end
	end
	if state:level("Billboard") > 0 and not poseBusy and rng:NextNumber() < cfg.PoseChance then
		local b = upgradable("PosingBillboard")
		local spot = b and b:FindFirstChild("PoseSpot") :: BasePart?
		if spot and b and b:IsDescendantOf(workspace) then
			poseBusy = true
			return spot, "pose"
		end
	end
	return nil, nil
end

-- the customer never got there (the day ended): the spot is free again
function Photo.release(kind: string)
	if kind == "pose" then
		poseBusy = false
	else
		boothBusy = false
	end
end

-- both arms up (cheering pose); returns the function that lowers them again. Rigs use AnimationConstraint joints
-- (rotate Attachment0) or Motor6D (rotate C0), as in Register's raiseArm
local UP = CFrame.Angles(math.rad(165), 0, 0)
local function armsUp(model: Model): () -> ()
	local undo = {}
	for _, side in { "Left", "Right" } do
		local arm = model:FindFirstChild(side .. "UpperArm")
		local joint = arm and arm:FindFirstChild(side .. "Shoulder")
		if joint and joint:IsA("Motor6D") then
			local c0 = joint.C0
			joint.C0 = c0 * UP
			table.insert(undo, function()
				if joint.Parent then
					joint.C0 = c0
				end
			end)
		elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 then
			local att = joint.Attachment0 :: Attachment
			local cf = att.CFrame
			att.CFrame = cf * UP
			table.insert(undo, function()
				if att.Parent then
					att.CFrame = cf
				end
			end)
		end
	end
	return function()
		for _, f in undo do
			f()
		end
	end
end

-- the customer has reached the spot; blocks for the length of the visit
function Photo.atSpot(model: Model, root: BasePart, spot: BasePart, kind: string)
	local alive = function()
		return model.Parent ~= nil and root.Parent ~= nil
	end
	if alive() then
		root.CFrame = CFrame.new(root.Position) * spot.CFrame.Rotation
	end
	if kind == "pose" then
		if alive() then
			model:SetAttribute("Posing", true)
			local lower = armsUp(model)
			emote(root, "😁📸", cfg.PoseTime)
			task.wait(cfg.PoseTime)
			lower()
			if model.Parent then
				model:SetAttribute("Posing", nil)
			end
		end
		poseBusy = false
	else
		if alive() then
			model:SetAttribute("InBooth", true)
			task.wait(cfg.BoothTime * 0.5)
			local b = upgradable("Photobooth")
			local light = b and b:FindFirstChild("BoothFlash", true) :: PointLight?
			if light and alive() then
				light.Brightness = 12
				task.delay(0.2, function()
					light.Brightness = 0
				end)
				local got = complete(model, cfg.PhotoPay)
				if #got > 0 then
					notify(
						nil,
						string.format(
							"📸 The Photobooth got %s! +%d %s",
							table.concat(got, ", "),
							cfg.PhotoPay * #got,
							cfg.PointsName
						),
						"ap"
					)
					if allDone() then
						notify(nil, "📷 All of today's photos are done!", "ok")
					end
				end
			end
			task.wait(cfg.BoothTime * 0.5)
			if model.Parent then
				model:SetAttribute("InBooth", nil)
			end
		end
		boothBusy = false
	end
end

-- the state the clients show (today's list)
function Photo.snapshot(): { [string]: any }
	local list = {}
	for _, t in tasks do
		table.insert(list, { kind = t.kind, color = t.color, done = t.done, text = Photo.taskText(t) })
	end
	return { tasks = list, owned = state:level("Camera") > 0, holder = if holder then holder.Name else nil }
end

-- Studio tests: make today's tasks exactly this customer's traits (DevCmd "photo")
function Photo.debugFrom(model: Model)
	tasks = {}
	for _, kind in ORDER do
		local c = model:GetAttribute(KIND_ATTR[kind])
		if type(c) == "string" then
			table.insert(tasks, { kind = kind, color = c, done = false })
		end
	end
	refreshMarks()
end

function Photo.init(c: any, s: any, n: (Player?, string, string?) -> (), sus: (number) -> (), v: () -> { Viewer })
	cfg, state, notify, onSuspicion, viewers = c, s, n, sus, v
	station = workspace:WaitForChild("Station")
	peg = upgradable("CameraPeg")
	pegFlash = upgradable("CameraPegFlash")
	-- the camera is a hotbar tool: once the Camera research is bought, every crew member gets their own (it
	-- can't be dropped or removed; re-given after a respawn). Equipping it = holding the camera (Carry kind
	-- "Camera"); unequipping, G / Drop or picking anything else up puts it back in the hotbar. The peg in the
	-- alien room just shows the camera as decoration.
	local told: { [Player]: boolean } = {}
	local function toolOf(plr: Player): Tool?
		local char = plr.Character
		local t = char and char:FindFirstChild("Camera")
		if t and t:IsA("Tool") then
			return t
		end
		local bp = plr:FindFirstChildOfClass("Backpack")
		local b = bp and bp:FindFirstChild("Camera")
		return if b and b:IsA("Tool") then b else nil
	end
	local function giveTool(plr: Player)
		local bp = plr:FindFirstChildOfClass("Backpack")
		if not bp then
			return
		end
		local t = Instance.new("Tool")
		t.Name = "Camera"
		t.ToolTip = "📷 Photograph today's traits"
		t.RequiresHandle = false
		t.CanBeDropped = false
		t.ManualActivationOnly = true
		t.Equipped:Connect(function()
			local h = Carry.get(plr)
			if h and h.kind ~= "Camera" then
				notify(plr, "Your hands are full — drop it first (G)", "warn")
				task.defer(function()
					local hum = plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
					if hum then
						hum:UnequipTools()
					end
				end)
				return
			end
			Carry.set(plr, { kind = "Camera", flash = state:level("BangFlash") > 0 })
			if not told[plr] then
				told[plr] = true
				notify(plr, "📷 Hold right-click (or tap 🎯) to aim, click (📸) to shoot", "info")
			end
		end)
		t.Unequipped:Connect(function()
			local h = Carry.get(plr)
			if h and h.kind == "Camera" then
				Carry.set(plr, nil)
			end
		end)
		t.Parent = bp
	end
	task.spawn(function()
		while true do
			local owned = state:level("Camera") > 0
			for _, plr in Players:GetPlayers() do
				local t = toolOf(plr)
				if owned and not t and plr.Character then
					giveTool(plr)
				elseif not owned and t then
					t:Destroy()
				end
			end
			task.wait(1)
		end
	end)
	if peg then
		showPeg(true)
	end
	Util.remote("Photo").OnServerEvent:Connect(function(plr, msg)
		if type(msg) == "table" and msg.op == "shoot" then
			shoot(plr, msg)
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		lastShot[p] = nil
		told[p] = nil
	end)
end

return Photo
