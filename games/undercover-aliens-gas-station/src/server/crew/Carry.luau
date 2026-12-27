--!strict
-- Carry: each crew member can hold ONE thing (a product box, an empty box, a jerry can,
-- the pump nozzle, a sponge boot, a trash bag or the camera; a trash bag's `units` = pieces of litter in it).
-- Server-owned; the HUD reads the "CarryLabel" attribute, the camera UI "CarryKind".

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")

local ProductArt = require(script.Parent.Parent.store.ProductArt)

local Carry = {}

export type Held = {
	kind: "Box" | "EmptyBox" | "Can" | "Nozzle" | "Trash" | "Mop" | "Camera",
	slot: number?,
	product: string?,
	units: number?,
	fuel: string?,
	pump: number?,
	flash: boolean?, -- camera: Bang-Flash! fitted
}

local held: { [Player]: Held } = {}
local cfg: any
local lostHandler: ((Held) -> ())? = nil
local stockDropHandler: ((Held, CFrame) -> ())? = nil -- boxes / cans dropped on purpose become crates (Store)
local notifyFn: ((Player?, string, string?) -> ())? = nil
-- things put down on the floor (boots, the camera, trash bags...): model -> what it is
local dropped: { [Model]: Held } = {}

-- a player left or respawned while holding something: stock (boxes, cans) goes back to the delivery spot
local function lose(p: Player)
	local h = held[p]
	held[p] = nil
	if h and lostHandler and (h.kind == "Box" or h.kind == "Can") then
		lostHandler(h)
	end
end

-- both arms reach forward to hold a box / can / bag in front of the chest (rigs use
-- AnimationConstraint joints: rotate the shoulder's Attachment0; Motor6D rigs: C0).
local ARMS_FWD = CFrame.Angles(math.rad(80), 0, 0)
local function holdArms(char: Model, on: boolean)
	for _, side in { "Left", "Right" } do
		local arm = char:FindFirstChild(side .. "UpperArm")
		local joint = arm and arm:FindFirstChild(side .. "Shoulder")
		if joint and joint:IsA("Motor6D") then
			local base = joint:GetAttribute("BaseC0")
			if typeof(base) ~= "CFrame" then
				base = joint.C0
				joint:SetAttribute("BaseC0", base)
			end
			joint.C0 = if on then (base :: CFrame) * ARMS_FWD else base :: CFrame
		elseif joint and joint:IsA("AnimationConstraint") and joint.Attachment0 then
			local att = joint.Attachment0 :: Attachment
			local base = att:GetAttribute("BaseCF")
			if typeof(base) ~= "CFrame" then
				base = att.CFrame
				att:SetAttribute("BaseCF", base)
			end
			att.CFrame = if on then (base :: CFrame) * ARMS_FWD else base :: CFrame
		end
	end
end

local function weldModel(m: Model, root: BasePart, cf: CFrame)
	m:PivotTo(cf)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.Massless = true
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, d
			w.Parent = d
		end
	end
end

local function visual(plr: Player, h: Held?)
	local char = plr.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("Carried")
	if old then
		old:Destroy()
	end
	local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
	holdArms(char, h ~= nil and h.kind ~= "Nozzle") -- hands out in front whenever you hold something
	if not h or not root or h.kind == "Nozzle" then
		return -- the nozzle is drawn by the fuel system (hose beam)
	end
	if h.kind == "Box" or h.kind == "EmptyBox" then
		-- the open box with what's left in it, held in both hands in front of the chest
		local box =
			ProductArt.box(if h.kind == "Box" then h.product or "" else "", if h.kind == "Box" then h.units or 0 else 0)
		box.Name = "Carried"
		weldModel(box, root, root.CFrame * CFrame.new(0, 0.2, -1.55))
		box.Parent = char
		return
	end
	local p = Instance.new("Part")
	p.Name = "Carried"
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	if h.kind == "Box" or h.kind == "EmptyBox" then
		p.Size = Vector3.new(2, 1.4, 1.6)
		p.Material = Enum.Material.Cardboard
		p.Color = Color3.fromRGB(175, 135, 85)
		if h.kind == "Box" and h.product then
			local prod = cfg.Products[h.product]
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Back
			local f = Instance.new("TextLabel")
			f.Size = UDim2.fromScale(1, 0.45)
			f.Position = UDim2.fromScale(0, 0.3)
			f.BackgroundColor3 = prod.color
			f.TextScaled = true
			f.Font = Enum.Font.FredokaOne
			f.TextColor3 = Color3.new(1, 1, 1)
			f.Text = prod.name
			f.Parent = g
			g.Parent = p
		end
	elseif h.kind == "Mop" then
		-- a sponge boot (ServerStorage.Props.SpongeBoot) held out in front, sponge sole down
		p:Destroy()
		local tpl = ServerStorage:FindFirstChild("Props") and ServerStorage.Props:FindFirstChild("SpongeBoot")
		if not tpl then
			return
		end
		local boot = tpl:Clone() :: Model
		boot.Name = "Carried"
		boot:PivotTo(root.CFrame * CFrame.new(1.1, -0.9, -1.6))
		for _, d in boot:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = root, d
				w.Parent = d
			end
		end
		boot.Parent = char
		return
	elseif h.kind == "Camera" then
		-- the Polaroid (ServerStorage.Props.Camera) held up at the chest, lens forward; the flash dish only with
		-- Bang-Flash!
		p:Destroy()
		local tpl = ServerStorage:FindFirstChild("Props") and ServerStorage.Props:FindFirstChild("Camera")
		if not tpl then
			return
		end
		local cam = tpl:Clone() :: Model
		cam.Name = "Carried"
		local fl = cam:FindFirstChild("Flash")
		if fl and not h.flash then
			fl:Destroy()
		end
		cam:PivotTo(root.CFrame * CFrame.new(0.35, 0.55, -1.25))
		for _, d in cam:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanQuery = false
				d.Massless = true
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1 = root, d
				w.Parent = d
			end
		end
		cam.Parent = char
		return
	elseif h.kind == "Can" then
		-- the jerry can held in front by both hands, a little low (it's heavy)
		p:Destroy()
		local can = ProductArt.jerryCan(h.fuel or "87")
		can.Name = "Carried"
		weldModel(can, root, root.CFrame * CFrame.new(0, -0.35, -1.45))
		can.Parent = char
		return
	else -- Trash: the bag grows with what's in it
		local f = (h.units or cfg.TrashBagSize) / cfg.TrashBagSize
		p.Size = Vector3.new(0.9 + 0.7 * f, 1.0 + 0.8 * f, 0.9 + 0.7 * f)
		p.Material = Enum.Material.Plastic
		p.Color = Color3.fromRGB(25, 25, 28)
	end
	p.CFrame = root.CFrame * CFrame.new(0, 0, -1.7)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	p.Parent = char
end

local function labelFor(h: Held?): string
	if not h then
		return ""
	end
	if h.kind == "Box" then
		return string.format("📦 %s ×%d — stock a shelf", cfg.Products[h.product :: string].name, h.units or 0)
	elseif h.kind == "EmptyBox" then
		return "📦 Empty box — throw it in the dumpster"
	elseif h.kind == "Can" then
		return string.format("⛽ Jerry can (%s) — pour into a pump", cfg.FuelInfo[h.fuel :: string].name)
	elseif h.kind == "Nozzle" then
		return "⛽ Nozzle — attach to the car"
	elseif h.kind == "Mop" then
		return "🧽 Sponge boot — scrub goo & the toilet, then hang it back"
	elseif h.kind == "Camera" then
		return "📷 Camera — aim and shoot today's photo traits (G puts it away)"
	end
	return string.format(
		"🗑 Trash bag %d/%d — Recycler = %s, dumpster = gone",
		h.units or cfg.TrashBagSize,
		cfg.TrashBagSize,
		cfg.PointsName
	)
end

function Carry.init(config: any)
	cfg = config
	Players.PlayerRemoving:Connect(lose)
	local function hook(p: Player)
		p.CharacterAdded:Connect(function()
			lose(p)
			p:SetAttribute("CarryLabel", "")
			p:SetAttribute("CarryKind", "")
		end)
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
end

function Carry.onLost(fn: (Held) -> ())
	lostHandler = fn
end

function Carry.onStockDropped(fn: (Held, CFrame) -> ())
	stockDropHandler = fn
end

function Carry.setNotify(fn: (Player?, string, string?) -> ())
	notifyFn = fn
end

-- is a boot / the camera lying on the floor somewhere (so it isn't sent back to its hook)?
function Carry.isDropped(kind: string, slot: number?): boolean
	for _, h in dropped do
		if h.kind == kind and (slot == nil or h.slot == slot) then
			return true
		end
	end
	return false
end

-- send dropped things of a kind back (e.g. sponge boots return to the restroom every morning)
function Carry.clearDropped(kind: string)
	for m, h in dropped do
		if h.kind == kind then
			dropped[m] = nil
			m:Destroy()
		end
	end
end

-- who's holding a boot / the camera right now (nil = nobody)
function Carry.holderOf(kind: string, slot: number?): Player?
	for p, h in held do
		if h.kind == kind and (slot == nil or h.slot == slot) then
			return p
		end
	end
	return nil
end

-- put whatever you're holding down on the floor in front of you (key G / the Drop button).
-- Boxes and jerry cans become crates (Store); everything else lies there with a "Pick up" prompt.
function Carry.drop(plr: Player): boolean
	local h = held[plr]
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not h or not root or not char then
		return false
	end
	if h.kind == "Nozzle" then
		if notifyFn then
			notifyFn(plr, "Hang the nozzle back on its pump", "warn")
		end
		return false
	end
	if h.kind == "Camera" then
		-- the camera is a hotbar tool: "dropping" it just puts it back in the hotbar
		Carry.set(plr, nil)
		return true
	end
	-- the floor 2.5 studs in front
	local front = root.CFrame * CFrame.new(0, 0, -2.5)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(front.Position + Vector3.new(0, 2, 0), Vector3.new(0, -12, 0), params)
	local floorY = if hit then hit.Position.Y else root.Position.Y - 3
	local flat = CFrame.new(front.Position.X, floorY, front.Position.Z) * root.CFrame.Rotation
	Carry.set(plr, nil)
	if h.kind == "Box" or h.kind == "Can" or h.kind == "EmptyBox" then
		if h.kind ~= "EmptyBox" and stockDropHandler then
			stockDropHandler(h, flat)
			return true
		end
	end
	-- a loose item: rebuild what it looked like in hands, lying on the floor, with a pick-up prompt
	local fake = Instance.new("Model")
	fake.Name = "Dropped"
	local probe = Instance.new("Part")
	probe.Name = "Grab"
	probe.Size = Vector3.new(1.6, 1.2, 1.6)
	probe.Transparency = 1
	probe.Anchored = true
	probe.CanCollide = false
	probe.CFrame = flat * CFrame.new(0, 0.6, 0)
	probe.Parent = fake
	fake.PrimaryPart = probe
	local look = ServerStorage:FindFirstChild("Props")
	local src: Instance? = nil
	if h.kind == "Mop" then
		src = look and look:FindFirstChild("SpongeBoot")
	elseif h.kind == "Camera" then
		src = look and look:FindFirstChild("Camera")
	end
	if src then
		local copy = src:Clone() :: Model
		copy:PivotTo(flat * CFrame.new(0, copy:GetExtentsSize().Y / 2, 0))
		for _, d in copy:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
			end
		end
		if h.kind == "Camera" and not h.flash then
			local fl = copy:FindFirstChild("Flash")
			if fl then
				fl:Destroy()
			end
		end
		copy.Parent = fake
	else
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		if h.kind == "Trash" then
			local f = (h.units or cfg.TrashBagSize) / cfg.TrashBagSize
			p.Size = Vector3.new(0.9 + 0.7 * f, 1.0 + 0.8 * f, 0.9 + 0.7 * f)
			p.Color = Color3.fromRGB(25, 25, 28)
			p.Material = Enum.Material.Plastic
		else -- an empty box
			p.Size = Vector3.new(2, 1.2, 1.6)
			p.Color = Color3.fromRGB(175, 135, 85)
			p.Material = Enum.Material.Cardboard
		end
		p.CFrame = flat * CFrame.new(0, p.Size.Y / 2, 0)
		p.Parent = fake
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Pick up"
	prompt.ObjectText = labelFor(h):match("^[^—]+") or "Item"
	prompt.HoldDuration = 0.2
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = probe
	dropped[fake] = h
	prompt.Triggered:Connect(function(picker)
		if not fake.Parent then
			return
		end
		if Carry.hands(picker) then
			if notifyFn then
				notifyFn(picker, "Your hands are full", "warn")
			end
			return
		end
		dropped[fake] = nil
		fake:Destroy()
		Carry.set(picker, h)
	end)
	fake.Parent = workspace:FindFirstChild("Station") or workspace
	return true
end

-- every product box / jerry can in someone's hands (saved with the station)
function Carry.allStock(): { Held }
	local out = {}
	for _, h in held do
		if h.kind == "Box" or h.kind == "Can" then
			table.insert(out, h)
		end
	end
	return out
end

function Carry.get(plr: Player): Held?
	return held[plr]
end

-- what's in your hands when you go to pick something up: the camera doesn't count (it goes back in the
-- hotbar so you can take the new thing)
function Carry.hands(plr: Player): Held?
	local h = held[plr]
	if h and h.kind == "Camera" then
		Carry.set(plr, nil)
		return nil
	end
	return h
end

-- the camera is a hotbar Tool (Photo): holding anything else (or nothing) puts it back in the hotbar
local function unequipCamera(plr: Player)
	local char = plr.Character
	local tool = char and char:FindFirstChild("Camera")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if tool and tool:IsA("Tool") and hum then
		hum:UnequipTools()
	end
end

function Carry.set(plr: Player, h: Held?)
	held[plr] = h
	if not h or h.kind ~= "Camera" then
		unequipCamera(plr)
	end
	plr:SetAttribute("CarryLabel", labelFor(h))
	plr:SetAttribute("CarryKind", if h then h.kind else "")
	visual(plr, h)
end

-- refresh label/visual after mutating the held table (e.g. units changed)
function Carry.refresh(plr: Player)
	Carry.set(plr, held[plr])
end

return Carry
