--!strict
-- PhotoCamera: the camera (Photo.luau on the server)
--   holding the camera     today's 3 photo traits top-left (✓ when done)
--   aiming                 hold right-click (PC) or tap (mobile): first person, zoomed in, viewfinder corners,
--                          the human you're aiming at + their traits (green = on today's list), and an eye over
--                          every human: red = they can see you right now, grey = they can't, = posing (safe)
--   shooting               click (PC) or (mobile) while aiming; white flash on screen
-- Kept to the edges: the centre of the screen only has a small reticle while aiming.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings) :: any
local UI = require(script.Parent.UI)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local StateRemote = Remotes:WaitForChild("State") :: RemoteEvent
local PhotoRemote = Remotes:WaitForChild("Photo") :: RemoteEvent

local player = Players.LocalPlayer
local station = Workspace:WaitForChild("Station")
local gui = UI.screen("CameraUI", 2)
local WHITE = Color3.new(1, 1, 1)
local GREEN = Color3.fromRGB(120, 235, 120)

-- root in 1080p units (like the HUD)
local root = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)
local scale = UI.make("UIScale", {}, root)
local function rescale()
	local v = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(v.Y / 1080, 0.5, 1.3)
	root.Size = UDim2.fromOffset(v.X / scale.Scale, v.Y / scale.Scale)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local function label(props: { [string]: any }, parent: Instance): TextLabel
	local l = UI.make("TextLabel", {
		BackgroundTransparency = 1,
		FontFace = UI.FACE,
		TextColor3 = WHITE,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextStrokeTransparency = 0.6,
	}, parent)
	for k, v in props do
		(l :: any)[k] = v
	end
	return l
end

-- today's photos (top-left, under the objective)
local panel = UI.make(
	"Frame",
	{
		Position = UDim2.fromOffset(24, 360),
		Size = UDim2.fromOffset(440, 196),
		BackgroundColor3 = Color3.fromRGB(20, 24, 30),
		BackgroundTransparency = 0.25,
		Visible = false,
	},
	root
)
UI.corner(panel, 0.08)
label(
	{
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.fromOffset(410, 34),
		Text = "📷 TODAY'S PHOTOS",
		TextSize = 26,
		TextColor3 = UI.ALIEN,
	},
	panel
)
type Row = { swatch: Frame, text: TextLabel, check: TextLabel }
local rows: { Row } = {}
for i = 1, 3 do
	local y = 44 + (i - 1) * 40
	local sw = UI.make(
		"Frame",
		{ Position = UDim2.fromOffset(18, y + 6), Size = UDim2.fromOffset(24, 24), BackgroundColor3 = WHITE },
		panel
	)
	UI.corner(sw, 1)
	UI.make("UIStroke", { Thickness = 2, Color = WHITE, Transparency = 0.3 }, sw)
	local t = label({ Position = UDim2.fromOffset(54, y), Size = UDim2.fromOffset(310, 36), Text = "" }, panel)
	local c = label(
		{
			Position = UDim2.fromOffset(380, y),
			Size = UDim2.fromOffset(40, 36),
			Text = "",
			TextColor3 = GREEN,
			TextXAlignment = Enum.TextXAlignment.Center,
		},
		panel
	)
	rows[i] = { swatch = sw, text = t, check = c }
end
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local hint = label(
	{
		Position = UDim2.fromOffset(16, 166),
		Size = UDim2.fromOffset(410, 24),
		TextSize = 18,
		TextColor3 = Color3.fromRGB(200, 200, 200),
		Text = if touch
			then "🎯 aim · 📸 shoot · red 👁 = they see you"
			else "Hold right-click to aim · click to shoot · red 👁 = they see you",
	},
	panel
)

-- mobile buttons (right edge)
local aimBtn = UI.button("🎯", Color3.fromRGB(40, 60, 80), root, 52)
aimBtn.AnchorPoint = Vector2.new(1, 0.5)
aimBtn.Position = UDim2.new(1, -40, 0.5, -20)
aimBtn.Size = UDim2.fromOffset(120, 120)
aimBtn.Visible = false
local shootBtn = UI.button("📸", Color3.fromRGB(200, 50, 50), root, 64)
shootBtn.AnchorPoint = Vector2.new(1, 0.5)
shootBtn.Position = UDim2.new(1, -40, 0.5, 130)
shootBtn.Size = UDim2.fromOffset(150, 150)
shootBtn.Visible = false

-- viewfinder
local finder = UI.make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, root)
-- corners at 34-66% across, 24-84% down: clear of the objective (top-left) and money / meters (top-right)
for _, c in { { 0.34, 0.24, 1, 1 }, { 0.66, 0.24, -1, 1 }, { 0.34, 0.84, 1, -1 }, { 0.66, 0.84, -1, -1 } } do
	local x, y, sx, sy = c[1], c[2], c[3], c[4]
	UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(if sx > 0 then 0 else 1, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(70, 6),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
		},
		finder
	)
	UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, if sy > 0 then 0 else 1),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(6, 70),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
		},
		finder
	)
end
local reticle = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 1,
	},
	finder
)
UI.corner(reticle, 1)
local reticleStroke = UI.make("UIStroke", { Thickness = 3, Color = WHITE }, reticle)
local rec = label(
	{
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(0.66, -14, 0.24, 14),
		Size = UDim2.fromOffset(200, 34),
		TextXAlignment = Enum.TextXAlignment.Right,
		Text = "● PHOTO",
		TextColor3 = Color3.fromRGB(255, 80, 70),
	},
	finder
)
local info = label(
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.86),
		Size = UDim2.fromOffset(900, 40),
		TextXAlignment = Enum.TextXAlignment.Center,
		RichText = true,
		Text = "",
	},
	finder
)

local flash = UI.make(
	"Frame",
	{
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 50,
	},
	gui
)

-- eye icons over the humans (only while aiming): client-only BillboardGuis parented to each human's head
local eyeOf: { [Model]: BillboardGui } = {}
local function clearEyes()
	for _, g in eyeOf do
		g:Destroy()
	end
	table.clear(eyeOf)
end

local function eyeFor(m: Model, head: BasePart): BillboardGui
	local g = eyeOf[m]
	if g and g.Parent then
		return g
	end
	g = UI.make(
		"BillboardGui",
		{
			Name = "CameraEye",
			Adornee = head,
			Size = UDim2.fromOffset(44, 44),
			StudsOffset = Vector3.new(0, 2.6, 0),
			AlwaysOnTop = true,
			MaxDistance = 80,
		},
		head
	)
	local bg = UI.make(
		"TextLabel",
		{
			Name = "Icon",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(120, 120, 120),
			Text = "👁",
			TextScaled = true,
			FontFace = UI.FACE,
		},
		g
	)
	UI.corner(bg, 1)
	eyeOf[m] = g :: BillboardGui
	return g :: BillboardGui
end

-- state
local photo: { [string]: any } = { tasks = {}, owned = false }
local holding = false
local aiming = false
local target: Model? = nil
local lastShot = 0
local normalFov = 70
local flashOwned = false

local function liveFolder(): Instance?
	return station:FindFirstChild("LiveCustomers")
end

local function headOf(m: Instance): BasePart?
	return (m:FindFirstChild("FaceHead") or m:FindFirstChild("Head")) :: BasePart?
end

local function refreshPanel()
	panel.Visible = holding and photo.owned == true
	for i, r in rows do
		local t = photo.tasks and photo.tasks[i]
		r.swatch.Visible = t ~= nil
		if t then
			r.swatch.BackgroundColor3 = Config.TraitColors[t.color] or WHITE
			r.text.Text = t.text
			r.text.TextTransparency = if t.done then 0.45 else 0
			r.check.Text = if t.done then "✓" else ""
		else
			r.text.Text = if i == 1 then "Open the store for today's list" else ""
			r.check.Text = ""
		end
	end
end

local function setAim(on: boolean)
	if on == aiming then
		return
	end
	if on and not (holding and photo.owned) then
		return
	end
	aiming = on
	local cam = Workspace.CurrentCamera
	if on then
		normalFov = cam.FieldOfView
		player.CameraMode = Enum.CameraMode.LockFirstPerson
		TweenService:Create(cam, TweenInfo.new(0.2), { FieldOfView = Config.PhotoAimFov }):Play()
	else
		player.CameraMode = Enum.CameraMode.Classic
		TweenService:Create(cam, TweenInfo.new(0.2), { FieldOfView = normalFov }):Play()
		-- pull the camera back out of first person
		local minZoom = player.CameraMinZoomDistance
		player.CameraMinZoomDistance = 10
		task.delay(0.05, function()
			player.CameraMinZoomDistance = minZoom
		end)
		clearEyes()
		target = nil
	end
	finder.Visible = on
	shootBtn.Visible = on and touch
	aimBtn.Text = if on then "✖" else "🎯"
end

local function refreshHolding()
	holding = player:GetAttribute("CarryKind") == "Camera"
	aimBtn.Visible = holding and touch and photo.owned == true
	if not holding then
		setAim(false)
	end
	refreshPanel()
end

local function shoot()
	if not aiming or os.clock() - lastShot < Config.PhotoCooldown then
		return
	end
	lastShot = os.clock()
	PhotoRemote:FireServer({ op = "shoot", target = target, look = Workspace.CurrentCamera.CFrame.LookVector })
	flash.BackgroundTransparency = if flashOwned then 0.05 else 0.45
	TweenService:Create(flash, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

-- can this human see me? (the same test the server uses: range, view cone, line of sight)
local function seesMe(m: Model, myHead: BasePart): boolean
	local r = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r then
		return false
	end
	local eye = r.Position + Vector3.new(0, 1.6, 0)
	local to = myHead.Position - eye
	if to.Magnitude > Config.GooSightRadius then
		return false
	end
	local flat = Vector3.new(to.X, 0, to.Z)
	local lk = Vector3.new(r.CFrame.LookVector.X, 0, r.CFrame.LookVector.Z)
	if
		flat.Magnitude > 2
		and lk.Magnitude > 0.1
		and math.deg(math.acos(math.clamp(flat.Unit:Dot(lk.Unit), -1, 1))) > Config.GooSightHalfAngle
	then
		return false
	end
	local skip: { Instance } = { player.Character :: Instance }
	for _, n in { "LiveCustomers", "LiveMess" } do
		local f = station:FindFirstChild(n)
		if f then
			table.insert(skip, f)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	return Workspace:Raycast(eye, to, params) == nil
end

local function traitLine(m: Model): string
	local parts = {}
	for _, k in { { "hair", "Hair", "Hair" }, { "top", "Top", "Top" }, { "bottom", "Bottom", "Pants" } } do
		local c = m:GetAttribute(k[2])
		if type(c) == "string" then
			local want = false
			for _, t in photo.tasks or {} do
				if not t.done and t.kind == k[1] and t.color == c then
					want = true
				end
			end
			local s = k[3] .. ": " .. c
			table.insert(parts, if want then '<font color="#78EB78">' .. s .. " ✓</font>" else s)
		end
	end
	return table.concat(parts, "   ·   ")
end

-- every frame while aiming: pick the human nearest the reticle; 10× a second: the eyes
local eyeAcc = 0
RunService.RenderStepped:Connect(function(dt)
	if not aiming then
		return
	end
	local cam = Workspace.CurrentCamera
	local live = liveFolder()
	local best: Model?, bestAng = nil, math.huge
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance }
	for _, m in (if live then live:GetChildren() else {}) do
		local head = m:IsA("Model") and headOf(m)
		if head then
			local v = head.Position - cam.CFrame.Position
			if v.Magnitude <= Config.PhotoRange then
				local ang = math.deg(math.acos(math.clamp(cam.CFrame.LookVector:Dot(v.Unit), -1, 1)))
				if ang <= Config.PhotoMaxAngle and ang < bestAng then
					local hit = Workspace:Raycast(cam.CFrame.Position, v, params)
					if not hit or hit.Instance:IsDescendantOf(m) then
						best, bestAng = m :: Model, ang
					end
				end
			end
		end
	end
	target = best
	if best then
		reticleStroke.Color = GREEN
		info.Text = traitLine(best)
	else
		reticleStroke.Color = WHITE
		info.Text = "aim at a human"
	end
	eyeAcc += dt
	if eyeAcc < 0.1 then
		return
	end
	eyeAcc = 0
	local myHead = player.Character and player.Character:FindFirstChild("Head") :: BasePart?
	local seen: { [Model]: boolean } = {}
	for _, m in (if live then live:GetChildren() else {}) do
		local head = m:IsA("Model") and headOf(m)
		if head and myHead then
			local mm = m :: Model
			seen[mm] = true
			local g = eyeFor(mm, head)
			local icon = g:FindFirstChild("Icon") :: TextLabel
			if mm:GetAttribute("Posing") or mm:GetAttribute("InBooth") then
				icon.Text, icon.BackgroundColor3 = "😁", Color3.fromRGB(60, 170, 80)
			elseif seesMe(mm, myHead) then
				icon.Text, icon.BackgroundColor3 = "👁", Color3.fromRGB(220, 50, 45)
			else
				icon.Text, icon.BackgroundColor3 = "👁", Color3.fromRGB(110, 110, 115)
			end
		end
	end
	for m, g in eyeOf do
		if not seen[m] then
			g:Destroy()
			eyeOf[m] = nil
		end
	end
end)

-- input
aimBtn.Activated:Connect(function()
	setAim(not aiming)
end)
shootBtn.Activated:Connect(shoot)
UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		if holding then
			setAim(true)
		end
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not processed and aiming then
		shoot()
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 and not touch then
		setAim(false)
	end
end)

player:GetAttributeChangedSignal("CarryKind"):Connect(refreshHolding)
player.CharacterAdded:Connect(function()
	setAim(false)
	refreshHolding()
end)
StateRemote.OnClientEvent:Connect(function(s: { [string]: any })
	if type(s.photo) == "table" then
		photo = s.photo
	end
	flashOwned = type(s.upgrades) == "table" and (s.upgrades.BangFlash or 0) > 0
	rec.Text = if flashOwned then "● PHOTO ⚡" else "● PHOTO"
	aimBtn.Visible = holding and touch and photo.owned == true
	refreshPanel()
end)
refreshHolding()

return nil
