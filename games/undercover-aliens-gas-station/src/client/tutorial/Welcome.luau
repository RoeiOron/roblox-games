--!strict
-- Welcome: Dad's first message over the crashed saucer's radio (once per session, when you first step into
-- the store). Dark green framed pop-up with a live portrait of Dad (our own alien, built in a
-- ViewportFrame), a short briefing pointing at the objectives (top left) and the hints
-- (bottom left), and a Continue button. Shown when ArrivalCam fires ArrivalDone.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: this script only runs at the gas station
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local UI = require(script.Parent.Parent.ui.UI)
local player = Players.LocalPlayer

local BOLD = Font.new("rbxasset://fonts/families/Michroma.json", Enum.FontWeight.Bold)
local BODY = Font.new("rbxasset://fonts/families/Michroma.json", Enum.FontWeight.Regular)

local gui = UI.screen("Welcome", 20)
local dim = UI.make(
	"Frame",
	{ Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Visible = false },
	gui
)
local scale = UI.make("UIScale", {}, dim)

local panel = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(1000, 840),
		BackgroundColor3 = Color3.fromRGB(36, 46, 32),
	},
	dim
)
UI.make("UIStroke", { Thickness = 4, Color = Color3.fromRGB(70, 88, 62) }, panel)
-- faint horizontal scanlines
UI.make(
	"UIGradient",
	{
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 215, 200)),
		}),
	},
	panel
)

-- portrait
local frame = UI.make(
	"Frame",
	{
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 30),
		Size = UDim2.fromOffset(800, 440),
		BackgroundColor3 = Color3.fromRGB(30, 22, 60),
		ClipsDescendants = true,
	},
	panel
)
UI.make("UIStroke", { Thickness = 3, Color = Color3.fromRGB(140, 190, 125) }, frame)
UI.make(
	"UIGradient",
	{
		Rotation = 35,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 30, 110)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(90, 40, 150)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 60, 210)),
		}),
	},
	frame
)
local vp = UI.make(
	"ViewportFrame",
	{
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(150, 140, 190),
		LightColor = Color3.fromRGB(255, 240, 255),
		LightDirection = Vector3.new(-0.5, -0.6, -1),
	},
	frame
)
-- rings of the mothership hatch behind him
for i = 1, 3 do
	local ring = UI.make(
		"Frame",
		{
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.42, 0.62),
			Size = UDim2.fromOffset(180 + i * 150, 180 + i * 150),
			BackgroundTransparency = 1,
			ZIndex = 0,
		},
		frame
	)
	UI.corner(ring, 1)
	UI.make("UIStroke", { Thickness = 10, Color = Color3.fromRGB(120, 90, 200), Transparency = 0.55 + i * 0.1 }, ring)
end

local cam = Instance.new("Camera")
cam.FieldOfView = 34
cam.Parent = vp
vp.CurrentCamera = cam
local world = Instance.new("WorldModel")
world.Parent = vp

local SKIN = Color3.fromRGB(128, 196, 70)
local function part(name: string, size: Vector3, cf: CFrame, color: Color3, shape: string?, mat: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	if shape == "ball" then
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = world
	return p
end

-- Dad: big egg head, huge glossy eyes, toothy grin, bushy moustache, a dad cap,
-- one antenna with a blinking bulb, waving hand
local head = CFrame.new(0, 2.2, 0)
part("Head", Vector3.new(2.3, 2.9, 2.2), head, SKIN, "ball")
part("Neck", Vector3.new(0.6, 1.0, 0.6), CFrame.new(0, 0.6, 0.1), SKIN, "ball")
part("Torso", Vector3.new(2.4, 2.4, 1.4), CFrame.new(0, -0.9, 0.3), SKIN, "ball")
for _, s in { -1, 1 } do
	part(
		"Eye",
		Vector3.new(0.75, 1.05, 0.3),
		head * CFrame.new(s * 0.48, 0.15, -0.98) * CFrame.Angles(0, 0, math.rad(s * -22)),
		Color3.fromRGB(14, 12, 18),
		"ball",
		Enum.Material.Glass
	)
	part(
		"Shine",
		Vector3.new(0.18, 0.22, 0.1),
		head * CFrame.new(s * 0.42, 0.4, -1.13),
		Color3.fromRGB(255, 255, 255),
		"ball",
		Enum.Material.Neon
	)
end
part("Mouth", Vector3.new(0.9, 0.42, 0.2), head * CFrame.new(0, -0.75, -1.0), Color3.fromRGB(70, 20, 30), "ball")
part("Teeth", Vector3.new(0.7, 0.14, 0.1), head * CFrame.new(0, -0.64, -1.08), Color3.fromRGB(245, 240, 220))
-- cap
part(
	"Cap",
	Vector3.new(0.9, 2.3, 2.3),
	head * CFrame.new(0, 1.15, 0.05) * CFrame.Angles(0, 0, math.rad(90)),
	Color3.fromRGB(200, 60, 50),
	"cyl",
	Enum.Material.Fabric
)
part(
	"Brim",
	Vector3.new(1.4, 0.12, 0.9),
	head * CFrame.new(0, 0.72, -1.15) * CFrame.Angles(math.rad(-12), 0, 0),
	Color3.fromRGB(30, 34, 28),
	nil,
	Enum.Material.Fabric
)
part(
	"Moustache",
	Vector3.new(1.1, 0.26, 0.2),
	head * CFrame.new(0, -0.42, -1.12),
	Color3.fromRGB(70, 50, 30),
	"ball",
	Enum.Material.Fabric
)
-- antenna
part(
	"Antenna",
	Vector3.new(0.1, 1.2, 0.1),
	head * CFrame.new(0.55, 2.0, 0.1) * CFrame.Angles(0, 0, math.rad(-18)),
	Color3.fromRGB(90, 150, 60)
)
local bulb = part(
	"Bulb",
	Vector3.new(0.35, 0.35, 0.35),
	head * CFrame.new(0.75, 2.6, 0.1),
	Color3.fromRGB(255, 90, 210),
	"ball",
	Enum.Material.Neon
)
-- waving arm
local shoulder = CFrame.new(-1.15, -0.3, 0.1)
local arm = part(
	"Arm",
	Vector3.new(0.45, 2.0, 0.45),
	shoulder * CFrame.Angles(0, 0, math.rad(35)) * CFrame.new(0, 1, 0),
	SKIN,
	"ball"
)
local hand = part(
	"Hand",
	Vector3.new(0.7, 0.8, 0.3),
	shoulder * CFrame.Angles(0, 0, math.rad(35)) * CFrame.new(0, 2.1, 0),
	SKIN,
	"ball"
)
cam.CFrame = CFrame.lookAt(Vector3.new(0.6, 1.8, -8.2), Vector3.new(-0.2, 1.4, 0))

local text = UI.make("TextLabel", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 500),
	Size = UDim2.fromOffset(880, 220),
	BackgroundTransparency = 1,
	FontFace = BODY,
	TextSize = 24,
	TextWrapped = true,
	RichText = true,
	TextColor3 = Color3.fromRGB(225, 232, 220),
	LineHeight = 1.25,
	Text = "Kiddo! You're in! Good. Now, the saucer won't fix itself, so let's make some human money.\n\n<b>FOLLOW THE LIST</b> in the <b>top left of your screen</b>, step by step. Watch the messages and hints in the <b>bottom left</b> too. And keep that mask ON. Your mother is watching.",
}, panel)
local cont = UI.make(
	"TextButton",
	{
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.fromOffset(200, 54),
		BackgroundColor3 = Color3.fromRGB(86, 112, 74),
		FontFace = BODY,
		TextSize = 22,
		TextColor3 = Color3.fromRGB(200, 240, 190),
		Text = "Continue",
		AutoButtonColor = true,
	},
	panel
)
UI.make(
	"UIStroke",
	{ Thickness = 2, Color = Color3.fromRGB(150, 190, 130), ApplyStrokeMode = Enum.ApplyStrokeMode.Border },
	cont
)
UI.make(
	"UIGradient",
	{ Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(170, 190, 160)) },
	cont
)

local function rescale()
	local v = Workspace.CurrentCamera.ViewportSize
	scale.Scale = math.clamp(math.min(v.Y / 980, v.X / 1100), 0.35, 1.2)
	dim.Size = UDim2.fromOffset(v.X / scale.Scale, v.Y / scale.Scale)
end
Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
rescale()

local wave: RBXScriptConnection? = nil
local function show()
	dim.Visible = true
	dim.BackgroundTransparency = 1
	TweenService:Create(dim, TweenInfo.new(0.3), { BackgroundTransparency = 0.45 }):Play()
	panel.Position = UDim2.fromScale(0.5, 0.56)
	TweenService:Create(panel, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) })
		:Play()
	local t0 = os.clock()
	wave = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		local a = math.rad(35 + math.sin(t * 6) * 14)
		arm.CFrame = shoulder * CFrame.Angles(0, 0, a) * CFrame.new(0, 1, 0)
		hand.CFrame = shoulder
			* CFrame.Angles(0, 0, a)
			* CFrame.new(0, 2.1, 0)
			* CFrame.Angles(0, 0, math.sin(t * 6) * 0.2)
		bulb.Transparency = if math.floor(t * 2) % 2 == 0 then 0 else 0.6
	end)
end

cont.Activated:Connect(function()
	if wave then
		wave:Disconnect()
	end
	TweenService:Create(dim, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
	dim.Visible = false
end)

-- once per session, the first time you step inside the store (over Building.SalesFloor)
task.spawn(function()
	local floor = Workspace:WaitForChild("Station"):WaitForChild("Building"):WaitForChild("SalesFloor") :: BasePart
	while true do
		task.wait(0.25)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and not root.Anchored then
			local p = floor.CFrame:PointToObjectSpace(root.Position)
			if
				math.abs(p.X) < floor.Size.X / 2 - 0.5
				and math.abs(p.Z) < floor.Size.Z / 2 - 0.5
				and p.Y > 0
				and p.Y < 12
			then
				break
			end
		end
	end
	show()
end)

return nil
