--!strict
-- Intro: the story cutscene for brand-new players. Server Arrival sends {stage="intro"} and waits; we
-- answer {stage="introDone"} and the server puts the player next to the crashed saucer.
--   1  space: YOUR alien cruises home in the family saucer
--   2  an asteroid smashes into it — MAYDAY, it spins down toward Earth
--   3  the real gas station: the saucer crashes behind it (Station.CrashSite, hidden until the impact)
--   4  Dad on the saucer radio: "you crashed it — run that human gas station and earn money to FIX THE SHIP"
--   5  the paper disguise; 6  the SUS METER (if it fills, you're caught); 7  title card
-- Space scenes are built locally far above the map; lighting + HUD are restored afterwards.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- runs in BOTH modes: new players see it in the lobby the second they join (server LobbyIntro), then
-- stay there
local inLobby = require(ReplicatedStorage.Shared.logic.Mode).get() == "Lobby"

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")

local UI = require(script.Parent.Parent.ui.UI)
local Config = require(ReplicatedStorage.Shared.settings) :: any
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Arrival", 30) :: RemoteEvent
if not remote then
	return nil
end

local O = Vector3.new(0, 3000, 6000) -- the set, far from the map

local skipped = false
local playing = false

local camTween: Tween? = nil
local function tw(
	obj: Instance,
	t: number,
	props: { [string]: any },
	style: Enum.EasingStyle?,
	dir: Enum.EasingDirection?
): Tween
	local x = TweenService:Create(
		obj,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.InOut),
		props
	)
	if obj == workspace.CurrentCamera then
		if camTween then
			camTween:Cancel() -- a new camera move always wins over the last shot's slow pan
		end
		camTween = x
	end
	x:Play()
	return x
end
-- a hard cut: stop any camera pan first
local function cut(cf: CFrame)
	if camTween then
		camTween:Cancel()
		camTween = nil
	end
	workspace.CurrentCamera.CFrame = cf
end

-- waits that end early on Skip
local function wait(t: number)
	local t0 = os.clock()
	while os.clock() - t0 < t and not skipped do
		task.wait()
	end
end

local function sfx(id: any, vol: number?, pitch: number?)
	if not id then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://" .. tostring(id)
	s.Volume = vol or 0.6
	s.PlaybackSpeed = pitch or 1
	s.Parent = SoundService
	s:Play()
	task.delay(12, function()
		if s.Parent then
			s:Destroy()
		end
	end)
end

-- parts
local set: Folder = nil :: any
local function part(size: Vector3, cf: CFrame, color: Color3, shape: string?, mat: Enum.Material?, tr: number?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "egg" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = set
	return p
end
local function light(at: Vector3, color: Color3, range: number, bright: number): PointLight
	local a = part(Vector3.new(0.2, 0.2, 0.2), CFrame.new(at), color, nil, nil, 1)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = bright
	l.Shadows = false
	l.Parent = a
	return l
end

-- a small flying saucer (local parts), returns its parts and their offsets from `at`
local function saucer(at: CFrame, scale: number): ({ Part }, { CFrame })
	local ps = {
		part(
			Vector3.new(1.2, 10, 10) * scale,
			at * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(150, 156, 168),
			"cyl",
			Enum.Material.DiamondPlate
		),
		part(
			Vector3.new(0.5, 10.8, 10.8) * scale,
			at * CFrame.new(0, -0.1 * scale, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromRGB(90, 94, 104),
			"cyl",
			Enum.Material.Metal
		),
		part(
			Vector3.new(4.6, 4.6, 4.6) * scale,
			at * CFrame.new(0, 0.7 * scale, 0),
			Color3.fromRGB(120, 230, 255),
			"ball",
			Enum.Material.Glass,
			0.35
		),
	}
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		table.insert(
			ps,
			part(
				Vector3.new(0.5, 0.5, 0.5) * scale,
				at * CFrame.new(math.cos(a) * 4.9 * scale, 0, math.sin(a) * 4.9 * scale),
				Color3.fromRGB(255, 210, 80),
				"ball",
				Enum.Material.Neon
			)
		)
	end
	local offs = {}
	for i, p in ps do
		offs[i] = at:ToObjectSpace(p.CFrame)
	end
	return ps, offs
end
local function moveAll(ps: { Part }, offs: { CFrame }, at: CFrame)
	for i, p in ps do
		p.CFrame = at * offs[i]
	end
end

-- a still copy of YOUR alien (mask hidden until the disguise scene)
local function actorCopy(): (Model?, { Instance })
	local char = player.Character
	if not char then
		return nil, {}
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, c = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not c then
		return nil, {}
	end
	local m = c :: Model
	local mask = {}
	for _, d in m:GetDescendants() do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("BillboardGui") or d:IsA("Tool") or d:IsA("Sound") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			if d.Name == "PaperMask" or d.Name == "Tape" then
				table.insert(mask, d)
			end
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
	m.Parent = set
	return m, mask
end
local function showMask(mask: { Instance }, on: boolean)
	for _, p in mask do
		if p:IsA("BasePart") then
			p.Transparency = if on then 0 else 1
			local g = p:FindFirstChildOfClass("SurfaceGui")
			if g then
				g.Enabled = on
			end
		end
	end
end

-- UI
local gui = UI.screen("Intro", 50)
gui.IgnoreGuiInset = true
gui.Enabled = false
local fade = UI.make(
	"Frame",
	{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0, ZIndex = 20 },
	gui
)
local botBar = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.fromScale(1, 0.2),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BorderSizePixel = 0,
		ZIndex = 5,
	},
	gui
)
UI.make(
	"Frame",
	{ Size = UDim2.fromScale(1, 0.11), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, ZIndex = 5 },
	gui
)
local speaker = UI.make(
	"TextLabel",
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.02),
		Size = UDim2.fromScale(0.8, 0.22),
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextScaled = true,
		TextColor3 = UI.ALIEN,
		Text = "",
		ZIndex = 6,
	},
	botBar
)
local caption = UI.make(
	"TextLabel",
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.26),
		Size = UDim2.fromScale(0.86, 0.62),
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextScaled = true,
		TextWrapped = true,
		TextColor3 = UI.WHITE,
		Text = "",
		ZIndex = 6,
	},
	botBar
)
UI.make("UITextSizeConstraint", { MaxTextSize = 40 }, caption)
UI.make("UITextSizeConstraint", { MaxTextSize = 30 }, speaker)
local skip = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 14),
		Size = UDim2.fromOffset(130, 46),
		BackgroundColor3 = Color3.fromRGB(40, 40, 46),
		TextColor3 = UI.WHITE,
		FontFace = UI.FACE,
		TextSize = 24,
		Text = "SKIP ⏭",
		AutoButtonColor = true,
		ZIndex = 30,
	},
	gui
)
UI.corner(skip, 0.3)
skip.Activated:Connect(function()
	skipped = true
end)
local title = UI.make(
	"TextLabel",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.8, 0.3),
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextScaled = true,
		TextColor3 = UI.ALIEN,
		TextStrokeColor3 = Color3.fromRGB(10, 40, 10),
		Text = "👽 UNDERCOVER ALIENS\n⛽ GAS STATION",
		TextTransparency = 1,
		TextStrokeTransparency = 1,
		ZIndex = 25,
	},
	gui
)

-- the sus meter, drawn big for scene 4
local sus = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromScale(0.5, 0.11),
		BackgroundColor3 = Color3.fromRGB(20, 20, 26),
		BackgroundTransparency = 0.15,
		Visible = false,
		ZIndex = 8,
	},
	gui
)
UI.corner(sus, 0.25)
UI.make("UIStroke", { Thickness = 4, Color = UI.WHITE }, sus)
UI.make(
	"TextLabel",
	{ Size = UDim2.fromScale(0.2, 1), BackgroundTransparency = 1, TextScaled = true, Text = "👁", ZIndex = 9 },
	sus
)
local track = UI.make(
	"Frame",
	{
		Position = UDim2.fromScale(0.2, 0.3),
		Size = UDim2.fromScale(0.75, 0.4),
		BackgroundColor3 = Color3.fromRGB(60, 60, 70),
		ZIndex = 9,
	},
	sus
)
UI.corner(track, 1)
local fill = UI.make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.GREEN, ZIndex = 10 }, track)
UI.corner(fill, 1)
UI.make(
	"TextLabel",
	{
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0, -6),
		Size = UDim2.fromScale(1, 0.6),
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextScaled = true,
		TextColor3 = UI.WHITE,
		TextStrokeTransparency = 0.2,
		Text = "SUS METER",
		ZIndex = 9,
	},
	sus
)

local function say(who: string, text: string)
	speaker.Text = who
	caption.Text = text
	caption.MaxVisibleGraphemes = 0
	local n = utf8.len(text) or #text
	task.spawn(function()
		local t0 = os.clock()
		while caption.Text == text and not skipped do
			local k = math.floor((os.clock() - t0) * 45)
			if k >= n then
				break
			end
			caption.MaxVisibleGraphemes = k
			task.wait()
		end
		caption.MaxVisibleGraphemes = -1
	end)
end
local function fadeTo(a: number, t: number)
	tw(fade, t, { BackgroundTransparency = a })
	wait(t)
end

-- saved state while the intro runs
local saved: { [string]: any } = {}
local hiddenGuis: { ScreenGui } = {}
local function hideWorld()
	saved.clock = Lighting.ClockTime
	saved.bright = Lighting.Brightness
	saved.amb = Lighting.OutdoorAmbient
	saved.ambient = Lighting.Ambient
	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	if atm then
		saved.atm, saved.atmDensity = atm, atm.Density
		atm.Density = 0
	end
	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		saved.dof, saved.dofOn = dof, dof.Enabled
		dof.Enabled = false
	end
	Lighting.ClockTime = 0
	Lighting.Brightness = 1
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 60, 110)
	Lighting.Ambient = Color3.fromRGB(60, 50, 90)
	for _, g in player.PlayerGui:GetChildren() do
		if g:IsA("ScreenGui") and g ~= gui and g.Enabled then
			g.Enabled = false
			table.insert(hiddenGuis, g)
		end
	end
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
	end)
end
local lightBack = false
-- lightOnly: back to daylight mid-film (the crash happens on the real map); the HUD stays hidden
local function restoreWorld(lightOnly: boolean?)
	if lightBack then
		if lightOnly then
			return
		end
	else
		lightBack = true
		Lighting.ClockTime = saved.clock
		Lighting.Brightness = saved.bright
		Lighting.OutdoorAmbient = saved.amb
		Lighting.Ambient = saved.ambient
		if saved.atm then
			saved.atm.Density = saved.atmDensity
		end
		if saved.dof then
			saved.dof.Enabled = saved.dofOn
		end
		if lightOnly then
			return
		end
	end
	for _, g in hiddenGuis do
		g.Enabled = true
	end
	table.clear(hiddenGuis)
	pcall(function()
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.All, true)
	end)
end

-- the film
local function shake(base: CFrame, t: number, k: number)
	local t0 = os.clock()
	while os.clock() - t0 < t and not skipped do
		local f = (1 - (os.clock() - t0) / t) * k
		camera.CFrame = base * CFrame.new((math.random() - 0.5) * f, (math.random() - 0.5) * f, 0)
		task.wait()
	end
	camera.CFrame = base
end

local wreckRestore: (() -> ())? = nil -- switches the real wreck back on (set by film, also used if the film dies)

local function film()
	camera.CameraType = Enum.CameraType.Scriptable
	local station = workspace:WaitForChild("Station", 25) -- streams in (the lobby server brings it out just for the film)
	if not station then
		error("gas station map did not arrive")
	end
	local site = station:FindFirstChild("CrashSite")
	local spawnMk = site and site:FindFirstChild("CrashSpawn") :: BasePart?
	local crashAt = if site and site:FindFirstChild("Dome")
		then (site :: any).Dome.Position
		else Vector3.new(78, 3, -50)
	local stand = CFrame.lookAt(Vector3.new(70, 0.5, -36), Vector3.new(84, 0.5, -26))
	local _ = spawnMk
	-- hide the real wreck until the impact the map streams in: wreck parts that arrive AFTER the film
	-- started used to show up before the crash, so we also hide whatever streams in later, until the
	-- impact
	local wreck: { [BasePart]: boolean } = {}
	local emitters: { ParticleEmitter } = {}
	local extras: { Instance } = {} -- billboards and lights of the wreck / the ship part
	local function hide(d: Instance)
		if d:IsA("BasePart") then
			wreck[d] = true
			d.LocalTransparencyModifier = 1
		elseif d:IsA("ParticleEmitter") and d.Enabled then
			d.Enabled = false
			table.insert(emitters, d)
		elseif (d:IsA("BillboardGui") or d:IsA("PointLight")) and d.Enabled then
			d.Enabled = false
			table.insert(extras, d)
		end
	end
	local watchers: { RBXScriptConnection } = {}
	local function watch(s: Instance)
		for _, d in s:GetDescendants() do
			hide(d)
		end
		table.insert(watchers, s.DescendantAdded:Connect(hide))
	end
	if site then
		watch(site)
	end
	table.insert(
		watchers,
		station.ChildAdded:Connect(function(c)
			if c.Name == "CrashSite" then
				watch(c)
			end
		end)
	)
	local function showWreck()
		for _, w in watchers do
			w:Disconnect()
		end
		table.clear(watchers)
		for p in wreck do
			p.LocalTransparencyModifier = 0
		end
		for _, e in emitters do
			e.Enabled = true
		end
		for _, x in extras do
			(x :: any).Enabled = true
		end
	end
	wreckRestore = showWreck

	-- 1. SPACE: cruising home in the family saucer
	local S = CFrame.new(O)
	-- Earth, far below (ReplicatedStorage.IntroAssets.Earth: textured land, water and clouds)
	local earthSrc = ReplicatedStorage:FindFirstChild("IntroAssets")
		and ReplicatedStorage.IntroAssets:FindFirstChild("Earth")
	if earthSrc then
		local earth = earthSrc:Clone() :: Model
		earth:ScaleTo(earth:GetScale() * 420 / 70)
		earth:PivotTo(S * CFrame.new(300, -230, 180) * CFrame.Angles(0.35, 2.2, 0)) -- behind the saucer in the opening shot
		earth.Parent = set
	else
		part(Vector3.new(420, 420, 420), S * CFrame.new(-60, -330, 260), Color3.fromRGB(55, 120, 225), "ball")
	end
	light(S.Position + Vector3.new(80, 60, -60), Color3.fromRGB(255, 245, 230), 300, 3) -- the Sun's glow
	local ship, shipOff = saucer(S, 2)
	local actor, mask = actorCopy()
	showMask(mask, false)
	local function place(cf: CFrame)
		if actor then
			local _, size = actor:GetBoundingBox()
			actor:PivotTo(cf * CFrame.new(0, size.Y / 2, 0))
		end
	end
	local function shipAt(cf: CFrame)
		moveAll(ship, shipOff, cf)
		place(cf * CFrame.new(0, -1.6, 0)) -- the pilot, head up in the glass dome
	end
	shipAt(S)
	local path = function(t: number): CFrame
		return S * CFrame.new(0, math.sin(t * 2) * 0.6, t * 9) * CFrame.Angles(0, math.sin(t) * 0.1, 0)
	end
	cut(CFrame.lookAt(S.Position + Vector3.new(-26, 8, -10), S.Position + Vector3.new(0, 2, 6)))
	fadeTo(1, 0.6)
	say("", "A young alien cruises home in the family saucer… 🛸🎶")
	local t0 = os.clock()
	while os.clock() - t0 < 2.4 and not skipped do
		local t = os.clock() - t0
		local cf = path(t)
		shipAt(cf)
		cut(CFrame.lookAt(cf.Position + Vector3.new(-26, 8, -10), cf.Position + Vector3.new(0, 2, 6)))
		task.wait()
	end

	-- 2. THE ASTEROID
	local hitT = 2.4 + 2.0
	local hitAt = path(hitT)
	local ROCK = Color3.fromRGB(110, 98, 88)
	local rockSrc = ReplicatedStorage:FindFirstChild("IntroAssets")
		and ReplicatedStorage.IntroAssets:FindFirstChild("Asteroid")
	local rockPart: BasePart
	if rockSrc then
		rockPart = rockSrc:Clone() :: BasePart
		local k = 20 / math.max(rockPart.Size.X, rockPart.Size.Y, rockPart.Size.Z)
		rockPart.Size *= k
		rockPart.Parent = set
	else
		rockPart = part(Vector3.new(16, 16, 16), CFrame.new(), ROCK, "ball", Enum.Material.Slate)
	end
	local rock = { { p = rockPart, off = Vector3.zero } }
	local tail = part(Vector3.new(1, 1, 1), CFrame.new(), Color3.new(1, 1, 1), nil, nil, 1)
	local tf = Instance.new("Fire")
	tf.Size = 16
	tf.Heat = 6
	tf.Color = Color3.fromRGB(255, 140, 50)
	tf.SecondaryColor = Color3.fromRGB(255, 220, 120)
	tf.Parent = tail
	local rockFrom = hitAt.Position + Vector3.new(160, 40, 90)
	local function rockAt(pos: Vector3, spin: number)
		local cf = CFrame.new(pos) * CFrame.Angles(spin, spin * 0.7, 0)
		for _, r in rock do
			r.p.CFrame = cf * CFrame.new(r.off)
		end
		tail.CFrame = CFrame.lookAt(pos, rockFrom)
	end
	say("", "…wait. What's THAT?! ☄️")
	t0 = os.clock()
	while os.clock() - t0 < 2.0 and not skipped do
		local t = os.clock() - t0
		local cf = path(2.4 + t)
		shipAt(cf)
		local a = t / 2.0
		rockAt(rockFrom:Lerp(hitAt.Position + Vector3.new(4, 1, 2), a), t * 2)
		cut(CFrame.lookAt(cf.Position + Vector3.new(-34, 14, -22), cf.Position:Lerp(rockFrom, 0.25 * (1 - a))))
		task.wait()
	end
	-- impact
	for _, r in rock do
		r.p:Destroy()
	end
	tail:Destroy()
	local boom = Instance.new("Explosion")
	boom.BlastPressure = 0
	boom.BlastRadius = 0
	boom.DestroyJointRadiusPercent = 0
	boom.Position = hitAt.Position + Vector3.new(4, 1, 2)
	boom.Parent = set
	sfx((Config.Sfx or {}).Boom, 0.8, 0.9)
	local chunks = {}
	for i = 1, 10 do
		local c = part(
			Vector3.new(1.5, 1.5, 1.5) * (0.6 + (i % 4) * 0.4),
			CFrame.new(boom.Position),
			ROCK,
			"ball",
			Enum.Material.Slate
		)
		table.insert(
			chunks,
			{ p = c, v = Vector3.new(math.random() - 0.3, math.random() - 0.5, math.random() - 0.5).Unit * (30 + i * 4) }
		)
	end
	local smoke = part(Vector3.new(1, 1, 1), hitAt, Color3.new(0, 0, 0), nil, nil, 1)
	local sm = Instance.new("Smoke")
	sm.Size = 7
	sm.RiseVelocity = 0
	sm.Color = Color3.fromRGB(50, 50, 50)
	sm.Parent = smoke
	local sf = Instance.new("Fire")
	sf.Size = 6
	sf.Parent = smoke

	-- 3. MAYDAY: spinning down toward Earth
	say("", "💥 MAYDAY! MAYDAY! The saucer is going down!")
	local downFrom = hitAt
	t0 = os.clock()
	while os.clock() - t0 < 2.0 and not skipped do
		local t = os.clock() - t0
		local cf = downFrom
			* CFrame.new(-t * 6, -t * t * 9, t * 14)
			* CFrame.Angles(math.sin(t * 9) * 0.5, t * 7, math.cos(t * 8) * 0.4)
		shipAt(cf)
		smoke.CFrame = cf * CFrame.new(3, 0, 3)
		for _, c in chunks do
			c.p.CFrame = c.p.CFrame + c.v / 60
		end
		local base = CFrame.lookAt(cf.Position + Vector3.new(-30, 18 - t * 3, -26), cf.Position)
		local k = math.max(0, 1.2 - t) * 1.6
		cut(base * CFrame.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0))
		task.wait()
	end
	if actor then
		actor.Parent = nil -- off to the real map
	end
	fadeTo(0, 0.3)

	-- 3. CRASH behind the gas station (the real map, in daylight)
	restoreWorld(true)
	local eye = Vector3.new(96, 7, -12) -- open ground east of the building: the station wall on the left, the crash site in the middle
	cut(CFrame.lookAt(eye, crashAt + Vector3.new(0, 6, 0)))
	local startAt = CFrame.new(crashAt + Vector3.new(60, 150, -90))
	local fall, fallOff = saucer(startAt, 2.1)
	local trail = part(Vector3.new(1, 1, 1), startAt, Color3.new(1, 1, 1), nil, nil, 1)
	local fl = Instance.new("Fire")
	fl.Size = 14
	fl.Heat = 20
	fl.Parent = trail
	fadeTo(1, 0.3)
	say("", "")
	t0 = os.clock()
	local dur = 1.6
	while os.clock() - t0 < dur and not skipped do
		local a = (os.clock() - t0) / dur
		local cf = startAt:Lerp(CFrame.new(crashAt), a * a) * CFrame.Angles(a * 3, a * 8, a * 2)
		moveAll(fall, fallOff, cf)
		trail.CFrame = cf
		cut(CFrame.lookAt(eye, cf.Position:Lerp(crashAt, 0.5) + Vector3.new(0, 4, 0)))
		task.wait()
	end
	for _, p in fall do
		p:Destroy()
	end
	trail:Destroy()
	local ex = Instance.new("Explosion")
	ex.BlastPressure = 0
	ex.BlastRadius = 0
	ex.DestroyJointRadiusPercent = 0
	ex.Position = crashAt
	ex.Parent = set
	sfx((Config.Sfx or {}).Boom, 0.7, 1)
	showWreck()
	say("", "💥 CRASH!")
	shake(CFrame.lookAt(eye, crashAt + Vector3.new(0, 4, 0)), 0.7, 2.5)
	wait(0.3)

	-- 4. DAD on the radio
	if actor then
		actor.Parent = set
	end
	place(stand)
	local face = if actor then actor:FindFirstChild("Head") :: BasePart? else nil
	local fp = (if face then face.Position else stand.Position + Vector3.new(0, 4.5, 0)) + Vector3.new(0, 0.6, 0)
	local front = stand.LookVector
	local side = front:Cross(Vector3.new(0, 1, 0))
	cut(CFrame.lookAt(Vector3.new(84, 7, -26), (fp + crashAt) / 2))
	tw(camera, 3.2, { CFrame = CFrame.lookAt(fp + front * 8 + Vector3.new(0, 1.2, 0), fp) }, Enum.EasingStyle.Sine)
	say("📡 DAD (on the saucer radio)", "Kiddo, you CRASHED the saucer?! 😩 Fixing it will cost a LOT of money.")
	wait(3.2)

	-- 5. the gas station
	local door = station:FindFirstChild("Markers") and (station :: any).Markers:FindFirstChild("DoorOutside")
	local shop = if door then door.Position else Vector3.new(0, 3, 16)
	cut(CFrame.lookAt(Vector3.new(85, 20, 40), shop + Vector3.new(5, 5, -6)))
	tw(
		camera,
		3.4,
		{ CFrame = CFrame.lookAt(Vector3.new(78, 15, 34), shop + Vector3.new(5, 5, -6)) },
		Enum.EasingStyle.Sine
	)
	say("📡 DAD", "Get a job at that human GAS STATION. Earn the money and FIX THE SHIP!")
	wait(3.4)

	-- 6. disguise + sus meter in one shot
	cut(CFrame.lookAt(fp + front * 6 + Vector3.new(0, 0.4, 0), fp))
	tw(
		camera,
		4.4,
		{ CFrame = CFrame.lookAt(fp + front * 10 + side * 3 + Vector3.new(0, 2, 0), fp) },
		Enum.EasingStyle.Sine
	)
	say("📡 DAD", "Wear a disguise and ACT HUMAN. If the humans get SUS… you're CAUGHT! 👀")
	wait(0.6)
	showMask(mask, true)
	sfx((Config.Sfx or {}).Place, 0.8, 0.8)
	sus.Visible = true
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = UI.GREEN
	tw(
		fill,
		2.2,
		{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.RED },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	wait(2.4)
	if not skipped then
		sus.Rotation = 4
		wait(0.1)
		sus.Rotation = -4
		wait(0.1)
		sus.Rotation = 0
	end
	wait(0.6)
	sus.Visible = false

	-- 8. title card over the station
	say("", "")
	speaker.Text = ""
	cut(CFrame.lookAt(Vector3.new(0, 18, 128), shop + Vector3.new(0, 6, 0)))
	tw(
		camera,
		3.5,
		{ CFrame = CFrame.lookAt(Vector3.new(0, 13, 110), shop + Vector3.new(0, 6, 0)) },
		Enum.EasingStyle.Sine
	)
	tw(title, 0.6, { TextTransparency = 0, TextStrokeTransparency = 0 })
	wait(1.8)
	tw(title, 0.4, { TextTransparency = 1, TextStrokeTransparency = 1 })
	fadeTo(0, 0.4)
	showWreck()
end

local function play()
	if playing then
		return
	end
	playing = true
	skipped = false
	set = Instance.new("Folder")
	set.Name = "IntroSet"
	set.Parent = workspace.CurrentCamera
	gui.Enabled = true
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 0
	lightBack = false
	hideWorld()
	local ok, err = pcall(film)
	-- never leave the real wreck hidden
	if wreckRestore then
		wreckRestore()
		wreckRestore = nil
	end
	local site = workspace:FindFirstChild("Station") and workspace.Station:FindFirstChild("CrashSite")
	if site then
		for _, d in site:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			elseif d:IsA("ParticleEmitter") then
				d.Enabled = true
			end
		end
	end
	if not ok then
		warn("[Intro]", err)
	end
	-- back to the game: the server puts us next to the wreck (ArrivalCam hands the camera back)
	remote:FireServer({ stage = "introDone", skipped = skipped })
	set:Destroy()
	restoreWorld()
	if inLobby then
		-- no ArrivalCam in the lobby: hand the camera back ourselves
		camera.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			camera.CameraSubject = hum
		end
	end
	sus.Visible = false
	speaker.Text, caption.Text = "", ""
	title.TextTransparency, title.TextStrokeTransparency = 1, 1
	fade.BackgroundColor3 = Color3.new(0, 0, 0)
	fade.BackgroundTransparency = 0
	task.wait(0.4)
	tw(fade, 0.8, { BackgroundTransparency = 1 })
	task.wait(0.85)
	gui.Enabled = false
	playing = false
end

remote.OnClientEvent:Connect(function(msg: any)
	if type(msg) == "table" and msg.stage == "intro" then
		task.spawn(play)
	end
end)
if inLobby then
	remote:FireServer({ stage = "ready" }) -- the lobby server waits for this before it starts the film
end

return nil
