--!strict
-- Sky Meadow bombs, client side: the server gives a "Fizz Bomb" Tool inside the meadow. G (or the
-- touch bomb button) holds / puts away the bomb; with it in the hand: HOLD the click / touch to aim -
-- a dotted trail shows where it will fly and where it blows - and LET GO to throw it (works while
-- flying too). The last WarnSeconds before the meadow rebuilds count down in the toasts. Numbers:
-- settings/worlds/Bombs, Config.Flight.Meadow.Bombs.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local BO: any = require(ReplicatedStorage.Shared.settings.worlds.Bombs)
local BombPhysics = require(ReplicatedStorage.Shared.logic.BombPhysics)
local PopupController = require(script.Parent.Parent.ui.PopupController)

local MeadowBombController = { Priority = 70 }

local B: any = Config.Flight.Meadow.Bombs
local P: any = BO.Preview
local zone: any = Config.HubFly.SpeedZones[1]
for _, z in ipairs(Config.HubFly.SpeedZones) do
	if z.Name == "Meadow" then
		zone = z -- the Sky Meadow box by name (a Lobby speed zone now comes first)
	end
end
local ACTION = "ToggleBomb"
local localPlayer = Players.LocalPlayer

local bound = false
local wasInside = false
local autoTool: Tool? = nil -- the bomb already put in the hand for this visit
local titleGui: ScreenGui? = nil
local hinted = false
local equipHinted = false
local aiming = false
local lastThrow = -math.huge
local frames = 0
local hooked: { [Instance]: boolean } = {}

local previewFolder: Folder? = nil
local dots: { Part } = {}
local marker: Part? = nil
local ring: Part? = nil
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

-- Helpers
local function rootPart(): BasePart?
	local character = localPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function inMeadow(): boolean
	local root = rootPart()
	if not root then
		return false
	end
	local p = root.Position
	return p.X >= zone.Min.X
		and p.X <= zone.Max.X
		and p.Y >= zone.Min.Y
		and p.Y <= zone.Max.Y
		and p.Z >= zone.Min.Z
		and p.Z <= zone.Max.Z
end

local function findTool(): Tool?
	local character = localPlayer.Character
	local held = character and character:FindFirstChild(BO.ToolName)
	if held and held:IsA("Tool") then
		return held
	end
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	local stored = backpack and backpack:FindFirstChild(BO.ToolName)
	if stored and stored:IsA("Tool") then
		return stored
	end
	return nil
end

local function heldTool(): Tool?
	local tool = findTool()
	local character = localPlayer.Character
	if tool and character and tool.Parent == character then
		return tool
	end
	return nil
end

-- the title: shown while you are inside the meadow (top of the screen, the middle stays free)
local function setTitle(show: boolean)
	if show and not titleGui then
		local STYLE: any = Config.UiStyle
		local gui = Instance.new("ScreenGui")
		gui.Name = "BombTitle"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 20
		local label = Instance.new("TextLabel")
		label.Name = "Title"
		label.AnchorPoint = Vector2.new(0.5, 0)
		label.Position = UDim2.new(0.5, 0, 0, 150)
		label.Size = UDim2.new(0, 560, 0, 46)
		label.BackgroundTransparency = 1
		label.FontFace = Font.new(STYLE.Font)
		label.TextColor3 = STYLE.TextColor
		label.TextScaled = true
		label.Text = BO.Ui.Title
		local limit = Instance.new("UITextSizeConstraint")
		limit.MaxTextSize = 34
		limit.Parent = label
		local stroke = Instance.new("UIStroke")
		stroke.Color = STYLE.StrokeColor
		stroke.Thickness = STYLE.StrokeThickness
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = localPlayer:WaitForChild("PlayerGui")
		-- scale with the HUD (never above 1): on a phone the title was as wide as the screen
		local fitScale = Instance.new("UIScale")
		fitScale.Parent = label
		local function fit()
			local ok, hud: any = pcall(require, script.Parent.HudController)
			local s = math.min(1, if ok and hud and hud.ScaleFor then hud.ScaleFor(gui.AbsoluteSize) else 1)
			fitScale.Scale = s
			label.Position = UDim2.new(0.5, 0, 0, 150 * s)
		end
		fit()
		gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
		titleGui = gui
	end
	if titleGui then
		titleGui.Enabled = show
	end
end

local function toggleEquip()
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = findTool()
	if not humanoid or not tool or humanoid.Health <= 0 then
		return
	end
	if tool.Parent == character then
		humanoid:UnequipTools()
	else
		humanoid:EquipTool(tool)
	end
end

-- Aim preview
local function ensurePreview()
	if previewFolder and previewFolder.Parent then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "BombPreview"
	folder.Parent = workspace
	previewFolder = folder
	local function ball(size: number, color: Color3): Part
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * size
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = folder
		return p
	end
	table.clear(dots)
	for _ = 1, P.Dots do
		table.insert(dots, ball(P.DotSize, P.Color))
	end
	marker = ball(P.MarkerSize, P.HitColor)
	local disc = Instance.new("Part")
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.15, P.RingSize, P.RingSize)
	disc.Color = P.HitColor
	disc.Material = Enum.Material.Neon
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanTouch = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Transparency = 1
	disc.Parent = folder
	ring = disc
end

local function hidePreview()
	for _, dot in ipairs(dots) do
		dot.Transparency = 1
	end
	if marker then
		marker.Transparency = 1
	end
	if ring then
		ring.Transparency = 1
	end
end

local function refreshFilter()
	local list: { Instance } = {}
	if previewFolder then
		table.insert(list, previewFolder)
	end
	for _, name in ipairs({ "MeadowBombs", "MeadowDebris" }) do
		local folder = workspace:FindFirstChild(name)
		if folder then
			table.insert(list, folder)
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

local function aimOrigin(tool: Tool): Vector3
	local handle = tool:FindFirstChild("Handle")
	if handle and handle:IsA("BasePart") then
		return handle.Position
	end
	local root = rootPart()
	return if root then root.Position + Vector3.yAxis * 1.5 else Vector3.zero
end

-- unit direction from the hand toward whatever the pointer (or the screen centre on touch / gamepad) points at
local function aimDirection(origin: Vector3): Vector3
	local camera = workspace.CurrentCamera
	if not camera then
		return Vector3.zAxis
	end
	local at: Vector2
	if UserInputService.MouseEnabled and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
		at = UserInputService:GetMouseLocation()
	else
		at = camera.ViewportSize / 2
	end
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local target = ray.Origin + ray.Direction * BO.AimRange
	local toTarget = target - origin
	return if toTarget.Magnitude > 1e-3 then toTarget.Unit else ray.Direction
end

local function aimNow(): (Vector3?, Vector3?)
	local tool = heldTool()
	local root = rootPart()
	if not tool or not root then
		return nil, nil
	end
	local origin = aimOrigin(tool)
	return origin, aimDirection(origin)
end

local function updatePreview()
	local origin, dir = aimNow()
	local root = rootPart()
	if not origin or not dir or not root then
		hidePreview()
		return
	end
	local velocity = BombPhysics.Velocity(dir, root.AssemblyLinearVelocity)
	local hitT, hitPos, hitNormal = BombPhysics.Trace(origin, velocity, rayParams, 0.1, P.MaxSeconds)
	local tEnd = hitT or P.MaxSeconds
	for i, dot in ipairs(dots) do
		local t = P.StartSeconds + (i - 1) * P.DotSeconds
		if t < tEnd then
			dot.Position = BombPhysics.PositionAt(origin, velocity, t)
			dot.Transparency = 0.1 + 0.55 * (i / #dots)
		else
			dot.Transparency = 1
		end
	end
	if marker and ring then
		if hitPos and hitNormal then
			marker.Position = hitPos
			marker.Transparency = 0.1
			ring.CFrame = CFrame.lookAt(hitPos, hitPos + hitNormal) * CFrame.Angles(0, math.rad(90), 0)
			ring.Transparency = 0.65
		else
			marker.Transparency = 1
			ring.Transparency = 1
		end
	end
end

-- Aim and throw
local function startAim()
	if aiming or not heldTool() then
		return
	end
	aiming = true
	ensurePreview()
	refreshFilter()
	frames = 0
	updatePreview()
end

local function stopAim()
	aiming = false
	hidePreview()
end

local function releaseAim()
	if not aiming then
		return
	end
	local origin, dir = aimNow()
	stopAim()
	if not origin or not dir then
		return
	end
	local now = os.clock()
	if now - lastThrow < BO.Cooldown * 0.9 then
		return
	end
	lastThrow = now;
	(ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("ThrowBomb") :: RemoteEvent):FireServer(dir)
end

local function hookTool(tool: Instance)
	if hooked[tool] or not tool:IsA("Tool") or tool.Name ~= BO.ToolName then
		return
	end
	hooked[tool] = true
	tool.Activated:Connect(startAim)
	tool.Deactivated:Connect(releaseAim)
	tool.Unequipped:Connect(stopAim)
	equipHinted = true
end

local function scanTools()
	local backpack = localPlayer:FindFirstChildOfClass("Backpack")
	for _, container in ipairs({ backpack, localPlayer.Character }) do
		if container then
			for _, child in ipairs(container:GetChildren()) do
				hookTool(child)
			end
		end
	end
end

local function onToggle(_: string, state: Enum.UserInputState)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Pass
	end
	if aiming then
		stopAim()
	end
	toggleEquip()
	return Enum.ContextActionResult.Sink
end

local function setBound(want: boolean)
	if want == bound then
		return
	end
	bound = want
	if want then
		ContextActionService:BindAction(ACTION, onToggle, true, BO.Ui.Key)
		ContextActionService:SetTitle(ACTION, BO.Ui.Button)
		ContextActionService:SetPosition(ACTION, UDim2.new(0.74, 0, 0.56, 0))
		hinted = true
	else
		ContextActionService:UnbindAction(ACTION)
		stopAim()
		local humanoid = localPlayer.Character and localPlayer.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid:UnequipTools()
		end
	end
end

function MeadowBombController:Init() end

function MeadowBombController:Start()
	RunService.RenderStepped:Connect(function()
		if not aiming then
			return
		end
		if not heldTool() then
			stopAim()
			return
		end
		frames += 1
		if frames % P.EveryFrames == 0 then
			if frames % 60 == 0 then
				refreshFilter()
			end
			updatePreview()
		end
	end)
	task.spawn(function()
		local lastShown = -1
		while true do
			task.wait(0.5)
			local inside = inMeadow()
			setBound(inside)
			setTitle(inside)
			if inside then
				scanTools()
				local tool = findTool()
				local character = localPlayer.Character
				local humanoid = character and character:FindFirstChildOfClass("Humanoid")
				if tool and tool ~= autoTool and humanoid and humanoid.Health > 0 then
					autoTool = tool -- once per bomb tool: G still puts it away
					if tool.Parent ~= character then
						humanoid:EquipTool(tool)
					end
				end
			elseif wasInside then
				autoTool = nil
			end
			wasInside = inside
			local resetAt = ReplicatedStorage:GetAttribute("MeadowResetAt")
			if inside and type(resetAt) == "number" then
				local left = math.ceil(resetAt - os.time())
				if left > 0 and left <= B.WarnSeconds and left ~= lastShown then
					lastShown = left
					PopupController.Toast(string.gsub(B.Ui.Warn, "{s}", tostring(left)), "LevelUp")
				elseif left > B.WarnSeconds then
					lastShown = -1
				end
			end
		end
	end)
end

return MeadowBombController
