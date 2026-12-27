--!strict
-- FreezeRay: a limited-edition gadget bought once with Robux (Developer Product, 400 R$) and kept
-- forever. Equip it, aim at another player and click: they are frozen solid in an ice block for
-- FREEZE_TIME seconds, then the block shatters. 45 s cooldown. Pure trolling: nobody is hurt and
-- nothing in the station depends on it. Works in the lobby and in stations.
--   FreezeRay.PRODUCT   = Developer Product id (0 = not on sale yet; in Studio the button just grants it)
--   FreezeRay.buy(plr)  = prompts the purchase (called by the shop)
--   FreezeRay.owns(plr) / FreezeRay.grant(plr)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local TweenService = game:GetService("TweenService")

local FreezeRay = {}
FreezeRay.PRODUCT = 3721989482 -- paste the Developer Product id of the 400 R$ "Freeze Ray" here
FreezeRay.PRICE = 400

local COOLDOWN = 45 -- seconds between hits
local MISS_COOLDOWN = 3 -- a shot into thin air
local FREEZE_TIME = 5 -- seconds in the ice
local RANGE = 70
local IMMUNE = 10 -- seconds a thawed player can't be frozen again

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("AlienPerks_v1")
end)
local owned: { [Player]: boolean } = {}
local loaded: { [Player]: boolean } = {}
local lastFire: { [Player]: number } = {}
local frozen: { [Player]: boolean } = {}
local immune: { [Player]: number } = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

-- the gun
local ICE = rgb(150, 220, 255)
local CYAN = rgb(110, 235, 255)
local STEEL = rgb(60, 70, 85)
local WHITE = rgb(236, 245, 255)

local function buildGun(): Tool
	local tool = Instance.new("Tool")
	tool.Name = "Freeze Ray"
	tool.ToolTip = "❄ Freeze a friend in ice (45 s cooldown)"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.GripPos = Vector3.new(0, -0.1, 0)
	tool:SetAttribute("FreezeRay", true)

	local handle: Part
	local function part(
		name: string,
		size: Vector3,
		cf: CFrame,
		color: Color3,
		mat: Enum.Material?,
		shape: Enum.PartType?,
		tr: number?
	): Part
		local p = Instance.new("Part")
		p.Name = name
		if shape then
			p.Shape = shape
		end
		p.Size, p.Color = size, color
		p.Material = mat or Enum.Material.SmoothPlastic
		p.Transparency = tr or 0
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if handle then
			p.CFrame = handle.CFrame * cf
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = handle, p
			w.Parent = p
		end
		p.Parent = tool
		return p
	end
	local ALONG_Z = CFrame.Angles(0, math.rad(90), 0) -- cylinder axis X -> Z

	-- grip (the Handle): dark rubber with finger ridges and a power-cell base
	handle = part("Handle", Vector3.new(0.55, 1.2, 0.7), CFrame.new(), rgb(30, 38, 52), Enum.Material.SmoothPlastic)
	for i = 0, 2 do
		part("Ridge", Vector3.new(0.6, 0.1, 0.74), CFrame.new(0, -0.3 + i * 0.28, 0), rgb(18, 22, 32))
	end
	part("GripBase", Vector3.new(0.7, 0.18, 0.85), CFrame.new(0, -0.65, 0), STEEL, Enum.Material.Metal)
	part("CellLight", Vector3.new(0.3, 0.06, 0.4), CFrame.new(0, -0.74, 0), CYAN, Enum.Material.Neon)

	-- receiver: white armoured body with a cyan racing stripe and panel lines
	part("Receiver", Vector3.new(0.9, 1.05, 2.5), CFrame.new(0, 1.0, -0.55), WHITE, Enum.Material.Metal)
	part("Stripe", Vector3.new(0.94, 0.14, 2.3), CFrame.new(0, 0.82, -0.55), CYAN, Enum.Material.Neon)
	part("PanelA", Vector3.new(0.95, 0.06, 0.06), CFrame.new(0, 1.25, -0.2), STEEL)
	part("PanelB", Vector3.new(0.95, 0.06, 0.06), CFrame.new(0, 1.25, -1.0), STEEL)
	part(
		"Trigger",
		Vector3.new(0.18, 0.4, 0.14),
		CFrame.new(0, 0.38, -0.45),
		rgb(255, 80, 70),
		Enum.Material.SmoothPlastic
	)
	part("Guard", Vector3.new(0.14, 0.12, 0.8), CFrame.new(0, 0.2, -0.75), STEEL, Enum.Material.Metal)

	-- the crystal chamber on top: a glass tube along the body with a glowing core, steel end caps and floating flakes
	part(
		"Chamber",
		Vector3.new(1.9, 0.7, 0.7),
		CFrame.new(0, 1.85, -0.5) * ALONG_Z,
		ICE,
		Enum.Material.Glass,
		Enum.PartType.Cylinder,
		0.35
	)
	part(
		"Core",
		Vector3.new(1.7, 0.34, 0.34),
		CFrame.new(0, 1.85, -0.5) * ALONG_Z,
		CYAN,
		Enum.Material.Neon,
		Enum.PartType.Cylinder,
		0.1
	)
	for _, z in { 0.5, -1.5 } do
		part(
			"Cap",
			Vector3.new(0.22, 0.86, 0.86),
			CFrame.new(0, 1.85, z) * ALONG_Z,
			STEEL,
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
	end
	for i = 0, 3 do
		part(
			"Flake",
			Vector3.new(0.14, 0.14, 0.14),
			CFrame.new(0.15 * ((i % 2) * 2 - 1), 1.85 + 0.12 * (i % 3 - 1), -0.1 - i * 0.35)
				* CFrame.Angles(math.rad(45), math.rad(45), 0),
			WHITE,
			Enum.Material.Neon
		)
	end
	part("Brace", Vector3.new(0.5, 0.5, 0.18), CFrame.new(0, 1.55, -0.5), STEEL, Enum.Material.Metal)

	-- side power cells with glowing windows
	for _, sx in { -1, 1 } do
		part("Cell", Vector3.new(0.28, 0.5, 1.0), CFrame.new(sx * 0.58, 0.95, -0.4), STEEL, Enum.Material.Metal)
		part("CellGlow", Vector3.new(0.1, 0.3, 0.7), CFrame.new(sx * 0.7, 0.95, -0.4), CYAN, Enum.Material.Neon)
		for k = 0, 2 do
			part("Vent", Vector3.new(0.06, 0.4, 0.1), CFrame.new(sx * 0.47, 1.15, -1.45 + k * 0.2), rgb(25, 32, 45))
		end
	end

	-- barrel: steel tube with three glowing coil rings, a flared emitter and an ice crystal at the tip
	part(
		"Barrel",
		Vector3.new(1.9, 0.4, 0.4),
		CFrame.new(0, 1.0, -2.75) * ALONG_Z,
		STEEL,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	for i = 0, 2 do
		part(
			"Coil",
			Vector3.new(0.16, 0.78, 0.78),
			CFrame.new(0, 1.0, -2.2 - i * 0.55) * ALONG_Z,
			rgb(40, 50, 65),
			Enum.Material.Metal,
			Enum.PartType.Cylinder
		)
		part(
			"CoilGlow",
			Vector3.new(0.06, 0.82, 0.82),
			CFrame.new(0, 1.0, -2.2 - i * 0.55) * ALONG_Z,
			CYAN,
			Enum.Material.Neon,
			Enum.PartType.Cylinder,
			0.15
		)
	end
	part(
		"Emitter",
		Vector3.new(0.35, 1.0, 1.0),
		CFrame.new(0, 1.0, -3.8) * ALONG_Z,
		WHITE,
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	part(
		"EmitterRing",
		Vector3.new(0.1, 1.08, 1.08),
		CFrame.new(0, 1.0, -3.98) * ALONG_Z,
		CYAN,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	local tip = part(
		"Crystal",
		Vector3.new(0.5, 0.5, 0.5),
		CFrame.new(0, 1.0, -4.05) * CFrame.Angles(math.rad(45), math.rad(45), math.rad(20)),
		rgb(200, 245, 255),
		Enum.Material.Neon
	)
	part(
		"CrystalSmall",
		Vector3.new(0.28, 0.28, 0.28),
		CFrame.new(0.28, 1.2, -3.95) * CFrame.Angles(math.rad(30), math.rad(60), 0),
		CYAN,
		Enum.Material.Neon
	)

	-- scope on the rear, with a lens
	part("ScopeBase", Vector3.new(0.4, 0.22, 0.9), CFrame.new(0, 2.35, 0.2), STEEL, Enum.Material.Metal)
	part(
		"Scope",
		Vector3.new(0.9, 0.34, 0.34),
		CFrame.new(0, 2.55, 0.2) * ALONG_Z,
		rgb(30, 38, 52),
		Enum.Material.Metal,
		Enum.PartType.Cylinder
	)
	part(
		"Lens",
		Vector3.new(0.06, 0.28, 0.28),
		CFrame.new(0, 2.55, -0.28) * ALONG_Z,
		rgb(255, 120, 110),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)

	-- frost: ice chunks clinging to the metal and icicles hanging under the barrel
	for i, p in { Vector3.new(0.5, 1.5, -1.2), Vector3.new(-0.5, 1.55, -0.2), Vector3.new(0.3, 1.0, -1.9) } do
		part(
			"Frost",
			Vector3.new(0.3 + i * 0.05, 0.22, 0.4),
			CFrame.new(p) * CFrame.Angles(math.rad(10 * i), math.rad(25 * i), math.rad(8)),
			rgb(235, 250, 255),
			Enum.Material.Ice,
			nil,
			0.1
		)
	end
	for i = 0, 3 do
		local len = 0.4 + (i % 2) * 0.25
		part(
			"Icicle",
			Vector3.new(0.1, len, 0.1),
			CFrame.new(0, 0.7 - len / 2, -2.2 - i * 0.45),
			rgb(215, 245, 255),
			Enum.Material.Ice,
			nil,
			0.2
		)
	end

	-- effects: icy glow, cold mist leaking from the chamber, snow at the muzzle
	local core = tool:FindFirstChild("Core") :: Part
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = CYAN, 9, 1.4
	light.Parent = core
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(rgb(200, 240, 255))
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
	mist.Size = NumberSequence.new(0.5, 1.4)
	mist.Lifetime = NumberRange.new(0.8, 1.4)
	mist.Rate = 6
	mist.Speed = NumberRange.new(0.5, 1.2)
	mist.SpreadAngle = Vector2.new(40, 40)
	mist.Parent = tool:FindFirstChild("Cap")
	local snow = Instance.new("ParticleEmitter")
	snow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	snow.Color = ColorSequence.new(rgb(230, 250, 255))
	snow.LightEmission = 1
	snow.Size = NumberSequence.new(0.22, 0)
	snow.Lifetime = NumberRange.new(0.5, 0.9)
	snow.Rate = 10
	snow.Speed = NumberRange.new(1, 3)
	snow.SpreadAngle = Vector2.new(180, 180)
	snow.Parent = tip
	local att = Instance.new("Attachment")
	att.Name = "Muzzle"
	att.Position = Vector3.new(0, 0, -0.3)
	att.Parent = tip
	return tool
end

-- the ice block
local function shatter(at: Vector3)
	for _ = 1, 16 do
		local s = Instance.new("Part")
		s.Size = Vector3.new(0.4 + math.random() * 0.6, 0.4 + math.random() * 0.6, 0.4 + math.random() * 0.6)
		s.Material = Enum.Material.Ice
		s.Color = ICE
		s.Transparency = 0.25
		s.CanCollide = false
		s.CFrame = CFrame.new(at + Vector3.new(math.random(-2, 2), math.random(0, 6), math.random(-2, 2)))
			* CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		s.AssemblyLinearVelocity = Vector3.new(math.random(-22, 22), math.random(8, 26), math.random(-22, 22))
		s.Parent = workspace
		Debris:AddItem(s, 2)
	end
end

local function freeze(victim: Player, shooter: Player)
	local char = victim.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not char or not hum or not root or frozen[victim] then
		return
	end
	frozen[victim] = true
	local animator = hum:FindFirstChildOfClass("Animator")
	if animator then
		for _, t in animator:GetPlayingAnimationTracks() do
			t:AdjustSpeed(0)
		end
	end
	local oldSpeed, oldJump = hum.WalkSpeed, hum.JumpPower
	hum.WalkSpeed, hum.JumpPower = 0, 0
	root.AssemblyLinearVelocity = Vector3.zero
	root.Anchored = true
	local pos = root.Position
	local block = Instance.new("Model")
	block.Name = "IceBlock"
	local function ice(name: string, size: Vector3, cf: CFrame, tr: number, color: Color3?)
		local p = Instance.new("Part")
		p.Name = name
		p.Size, p.CFrame = size, cf
		p.Material = Enum.Material.Ice
		p.Color = color or ICE
		p.Transparency = tr
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = block
		return p
	end
	ice("Block", Vector3.new(6.2, 8.2, 6.2), CFrame.new(pos + Vector3.new(0, 0.3, 0)), 0.4)
	ice("Core", Vector3.new(5.4, 7.4, 5.4), CFrame.new(pos + Vector3.new(0, 0.3, 0)), 0.55, rgb(190, 235, 255))
	ice(
		"Cap",
		Vector3.new(5.0, 0.8, 5.0),
		CFrame.new(pos + Vector3.new(0, 4.5, 0)) * CFrame.Angles(0, math.rad(20), 0),
		0.35,
		rgb(225, 248, 255)
	)
	for i = 1, 7 do
		local a = i / 7 * math.pi * 2
		local h = 2 + (i % 3)
		ice(
			"Spike",
			Vector3.new(0.8, h, 0.8),
			CFrame.new(pos + Vector3.new(math.cos(a) * 3.6, -3.4 + h / 2, math.sin(a) * 3.6))
				* CFrame.Angles(math.rad(math.sin(a) * -18), 0, math.rad(math.cos(a) * 18)),
			0.3,
			rgb(210, 242, 255)
		)
	end
	local glowP = block:FindFirstChild("Core") :: Part
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = CYAN, 14, 1.2
	l.Parent = glowP
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(rgb(220, 250, 255))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new(0.35, 0)
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Rate = 18
	pe.Speed = NumberRange.new(1, 3)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Parent = glowP
	block.Parent = workspace
	local _ = shooter
	task.delay(FREEZE_TIME, function()
		frozen[victim] = nil
		immune[victim] = os.clock() + IMMUNE
		if block.Parent then
			shatter(pos)
			block:Destroy()
		end
		if root.Parent then
			root.Anchored = false
		end
		if hum.Parent then
			hum.WalkSpeed, hum.JumpPower = oldSpeed, oldJump
		end
		local an = hum:FindFirstChildOfClass("Animator")
		if an then
			for _, t in an:GetPlayingAnimationTracks() do
				t:AdjustSpeed(1)
			end
		end
	end)
	-- left / reset while frozen: never leave an ice block behind
	victim.CharacterRemoving:Once(function()
		frozen[victim] = nil
		if block.Parent then
			block:Destroy()
		end
	end)
end

-- firing
local function beam(from: Vector3, to: Vector3)
	local d = (to - from).Magnitude
	local p = Instance.new("Part")
	p.Name = "FreezeBeam"
	p.Size = Vector3.new(0.35, 0.35, d)
	p.CFrame = CFrame.lookAt((from + to) / 2, to)
	p.Material = Enum.Material.Neon
	p.Color = CYAN
	p.Transparency = 0.2
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Parent = workspace
	TweenService:Create(p, TweenInfo.new(0.35), { Transparency = 1, Size = Vector3.new(0.05, 0.05, d) }):Play()
	Debris:AddItem(p, 0.5)
end

local function fire(plr: Player, tool: Tool)
	local now = os.clock()
	local ready = (lastFire[plr] or -1e9)
	if now < ready then
		return
	end
	local char = plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local tip = tool:FindFirstChild("Crystal") :: BasePart?
	if not char or not root then
		return
	end
	local origin = if tip then tip.Position else root.Position
	local look = root.CFrame.LookVector
	local best: Player? = nil
	local bestScore = 0.9 -- alignment threshold (cos of ~25 degrees)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	for _, other in Players:GetPlayers() do
		local oc = other.Character
		local oroot = oc and oc:FindFirstChild("HumanoidRootPart") :: BasePart?
		if other ~= plr and oc and oroot and not frozen[other] and (immune[other] or 0) < now then
			local to = oroot.Position - root.Position
			local dist = to.Magnitude
			if dist <= RANGE and dist > 0.5 then
				local dot = to.Unit:Dot(look)
				if dot > bestScore then
					rp.FilterDescendantsInstances = { char, oc }
					local wall = workspace:Raycast(origin, oroot.Position - origin, rp)
					if not wall then
						best, bestScore = other, dot
					end
				end
			end
		end
	end
	if not best then
		lastFire[plr] = now + MISS_COOLDOWN
		beam(origin, origin + look * 40)
		return
	end
	lastFire[plr] = now + COOLDOWN
	local broot = (best.Character :: Model):FindFirstChild("HumanoidRootPart") :: BasePart
	beam(origin, broot.Position)
	freeze(best, plr)
	-- hotbar countdown in the tool's name
	task.spawn(function()
		while tool.Parent and os.clock() < (lastFire[plr] or 0) do
			tool.Name = string.format("Freeze Ray (%ds)", math.ceil((lastFire[plr] :: number) - os.clock()))
			task.wait(0.5)
		end
		tool.Name = "Freeze Ray"
	end)
end

-- ownership
local function hasTool(plr: Player): boolean
	for _, c in { plr:FindFirstChildOfClass("Backpack"), plr.Character } do
		if c then
			for _, t in c:GetChildren() do
				if t:IsA("Tool") and t:GetAttribute("FreezeRay") then
					return true
				end
			end
		end
	end
	return false
end

local function giveTool(plr: Player)
	local bp = plr:FindFirstChildOfClass("Backpack")
	if not bp or hasTool(plr) then
		return
	end
	local tool = buildGun()
	tool.Activated:Connect(function()
		fire(plr, tool)
	end)
	tool.Parent = bp
end

function FreezeRay.owns(plr: Player): boolean
	return owned[plr] == true
end

local function save(plr: Player)
	if not store then
		return
	end
	pcall(function()
		(store :: DataStore):UpdateAsync(tostring(plr.UserId), function(old)
			local t = if type(old) == "table" then old else {}
			t.freeze = true
			return t
		end)
	end)
end

function FreezeRay.grant(plr: Player): boolean
	owned[plr] = true
	plr:SetAttribute("OwnsFreezeRay", true)
	save(plr)
	giveTool(plr)
	return true
end

function FreezeRay.buy(plr: Player): string?
	if owned[plr] then
		return "You already own the Freeze Ray!"
	end
	if FreezeRay.PRODUCT ~= 0 then
		MarketplaceService:PromptProductPurchase(plr, FreezeRay.PRODUCT)
		return nil
	end
	if RunService:IsStudio() then
		FreezeRay.grant(plr) -- testing in Studio before the product exists
		return nil
	end
	return "The Freeze Ray is coming very soon!"
end

-- Studio tests only: freeze that player right now
function FreezeRay.debugFreeze(plr: Player)
	if RunService:IsStudio() then
		freeze(plr, plr)
	end
end

local started = false
function FreezeRay.init()
	if started then
		return
	end
	started = true
	local function onPlayer(plr: Player)
		task.spawn(function()
			local has = false
			if workspace:GetAttribute("StudioFreezeRay") == true and RunService:IsStudio() then
				has = true
			elseif store then
				local ok, data = pcall(function()
					return (store :: DataStore):GetAsync(tostring(plr.UserId))
				end)
				has = ok and type(data) == "table" and data.freeze == true
			end
			loaded[plr] = true
			if has then
				owned[plr] = true
				plr:SetAttribute("OwnsFreezeRay", true)
				giveTool(plr)
			end
		end)
		plr.CharacterAdded:Connect(function()
			task.wait(0.6)
			if owned[plr] then
				giveTool(plr)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		owned[p], loaded[p], lastFire[p], frozen[p], immune[p] = nil, nil, nil, nil, nil
	end)
	if FreezeRay.PRODUCT ~= 0 then
		local LookService = require(script.Parent.Parent.crew.Looks) :: any
		LookService.onReceipt(FreezeRay.PRODUCT, function(info: any)
			local plr = Players:GetPlayerByUserId(info.PlayerId)
			if not plr then
				return Enum.ProductPurchaseDecision.NotProcessedYet
			end
			FreezeRay.grant(plr)
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end)
	end
end

return FreezeRay
