--!strict
-- Starting and stopping a climb, and staying on the bark.

local Players = game:GetService("Players")
local ClientEvents = require(script.Parent.Parent.ClientEvents)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local ClimbFlag = require(script.Parent.Parent.hud.ClimbFlag)
local ActionBars = require(script.Parent.Parent.hud.ActionBars)
local GoalTracker = require(script.Parent.Parent.hud.GoalTracker)
local TreeAnimation = require(script.Parent.Parent.tree.TreeAnimation)

local Climbing: any = {}

task.spawn(function()
	local plots = workspace:WaitForChild("SkyTreePlots")
	for _, plot in plots:GetChildren() do
		TreeAnimation.watchPlotTrees(plot)
	end
	plots.ChildAdded:Connect(TreeAnimation.watchPlotTrees)
end)

-- CLIMBING: walk into a trunk and keep holding forward.
--   forward = climb up · back = climb down · left/right = move around the trunk
--   jump = let go
-- Movement input in world space. Humanoid.MoveDirection works on PC, mobile and gamepad;
-- the WASD fallback keeps working while the humanoid is in the Physics state.
function Climbing.moveInput(hum: Humanoid): Vector3
	-- Studio-only test input (lets automated tests "hold a direction")
	local debugMove = RunService:IsStudio() and player:GetAttribute("DebugMove")
	if typeof(debugMove) == "Vector3" and debugMove.Magnitude > 0 then
		return debugMove.Unit
	end
	local md = hum.MoveDirection
	if md.Magnitude > 0.1 then
		return md
	end
	local f = (UserInputService:IsKeyDown(Enum.KeyCode.W) and 1 or 0)
		- (UserInputService:IsKeyDown(Enum.KeyCode.S) and 1 or 0)
	local r = (UserInputService:IsKeyDown(Enum.KeyCode.D) and 1 or 0)
		- (UserInputService:IsKeyDown(Enum.KeyCode.A) and 1 or 0)
	if f == 0 and r == 0 then
		return Vector3.zero
	end
	local look = camera.CFrame.LookVector
	local right = camera.CFrame.RightVector
	local v = Vector3.new(look.X, 0, look.Z).Unit * f + Vector3.new(right.X, 0, right.Z).Unit * r
	return v.Magnitude > 0 and v.Unit or Vector3.zero
end

-- (`climbing` is declared at the top so the HUD can switch bars)
Climbing.climbPlot = nil :: Model?
Climbing.linear = nil :: LinearVelocity?
Climbing.align = nil :: AlignOrientation?
Climbing.climbTrack = nil :: AnimationTrack?
Climbing.jumpRequested = false
Climbing.lastStop = 0 -- short cooldown after letting go, so we don't instantly re-grab
UserInputService.JumpRequest:Connect(function()
	Climbing.jumpRequested = true
	if GoalTracker.fetchTarget then
		GoalTracker.stopFetch()
	end -- jumping cancels an auto fetch
end)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
-- Default group: the ray hits trunk planks AND roots (roots are TreeDecor, which
-- collides with Default but not with Climber)

local function setCharacterGroup(character: Model, group: string)
	for _, p in character:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = group
		end
	end
end

-- FALL THROUGH BRANCHES: in the AIR you stay in the Climber group, so letting go / jumping off a tree
-- never lands you on a branch, a root or a sky prop on the way down. Back on the ground and clear of
-- every branch = Default again. (Not near the World Tree: its bark + roots are TreeDecor too, and
-- those you still land on.)
local airGroup = false -- true = in the air with the Climber group (see the Heartbeat below)
local function nearWorldTree(pos: Vector3): boolean
	local world = workspace:FindFirstChild("World")
	local wt = world and world:FindFirstChild("WorldTree")
	local c = wt and wt:GetAttribute("Center")
	if typeof(c) ~= "Vector3" then
		return false
	end
	return Vector3.new(pos.X - c.X, 0, pos.Z - c.Z).Magnitude < (wt:GetAttribute("ExitRadius") or 38) + 25
end

function Climbing.stopClimbing(pushOut: boolean?)
	if not ClimbFlag.climbing then
		return
	end
	ClimbFlag.climbing = false
	player:SetAttribute("ClimbingNow", false) -- (local only: Dive reads it)
	ActionBars.updateMode()
	Climbing.lastStop = os.clock()
	local character = player.Character
	if Climbing.linear then
		Climbing.linear:Destroy()
		Climbing.linear = nil
	end
	if Climbing.align then
		Climbing.align:Destroy()
		Climbing.align = nil
	end
	if Climbing.climbTrack then
		Climbing.climbTrack:Stop(0.2)
	end -- keep the track for next time (no leak)
	if character then
		local hum = character:FindFirstChildOfClass("Humanoid")
		local root = character:FindFirstChild("HumanoidRootPart")
		-- let go in the air (on a plot tree): keep passing through branches until you land
		local worldTree = Climbing.climbPlot and Climbing.climbPlot.Parent ~= workspace:FindFirstChild("SkyTreePlots")
		if
			hum
			and root
			and not worldTree
			and not nearWorldTree(root.Position)
			and hum.FloorMaterial == Enum.Material.Air
		then
			airGroup = true
			setCharacterGroup(character, "Faller") -- through branches, but you land on the Sky / Space floors
		else
			setCharacterGroup(character, "Default")
		end
		if hum then
			hum.AutoRotate = true
		end
		if pushOut and root and Climbing.climbPlot then
			local c = Climbing.climbPlot:GetAttribute("Center")
			local out = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Unit
			root.AssemblyLinearVelocity = out * 28 + Vector3.new(0, 30, 0)
		end
	end
	Climbing.climbPlot = nil
end

-- Other scripts can let go of the trunk first (e.g. Teleport to Sell in QuickSell),
-- otherwise the climbing movers would keep pushing you after the teleport.
do
	local stopEvent = ClientEvents.get("StopClimbing")

	stopEvent.Event:Connect(function()
		Climbing.stopClimbing(false)
	end)
end
-- the server says "let go" right before it sends you down from a floor you haven't unlocked
-- (LayerService), so the climbing movers don't keep pushing you after the move
task.spawn(function()
	local stopRemote = remotes:WaitForChild("StopClimb", 60)
	if stopRemote then
		stopRemote.OnClientEvent:Connect(function()
			Climbing.stopClimbing(false)
		end)
	end
end)

function Climbing.startClimbing(plot: Model)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return
	end
	ClimbFlag.climbing = true
	player:SetAttribute("ClimbingNow", true) -- (local only: Dive reads it)
	ActionBars.updateMode()
	Climbing.climbPlot = plot
	airGroup = false -- climbing owns the group now
	setCharacterGroup(character, "Climber")
	hum.AutoRotate = false

	local att = root:FindFirstChild("ClimbAttachment") or Instance.new("Attachment")
	att.Name = "ClimbAttachment"
	att.Parent = root
	Climbing.linear = Instance.new("LinearVelocity")
	Climbing.linear.Attachment0 = att
	Climbing.linear.MaxForce = math.huge
	Climbing.linear.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	Climbing.linear.RelativeTo = Enum.ActuatorRelativeTo.World
	Climbing.linear.VectorVelocity = Vector3.zero
	Climbing.linear.Parent = root
	Climbing.align = Instance.new("AlignOrientation")
	Climbing.align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Climbing.align.Attachment0 = att
	Climbing.align.RigidityEnabled = true
	Climbing.align.Parent = root

	-- Roblox's public default climb animation, loaded ONCE per character and reused
	-- (loading a new track every climb leaks tracks until Roblox refuses to play any)
	if not Climbing.climbTrack then
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			local anim = Instance.new("Animation")
			anim.AnimationId = hum.RigType == Enum.HumanoidRigType.R15 and "rbxassetid://507765644"
				or "rbxassetid://180436334"
			local ok, track = pcall(function()
				return animator:LoadAnimation(anim)
			end)
			if ok and track then
				track.Priority = Enum.AnimationPriority.Action
				track.Looped = true
				Climbing.climbTrack = track
			end
		end
	end
	if Climbing.climbTrack then
		Climbing.climbTrack:Play(0.15)
	end
end

-- FALL THROUGH BRANCHES (see airGroup above): in the air = Faller, landed + clear = Default
do
	local clearParams = OverlapParams.new()
	clearParams.FilterType = Enum.RaycastFilterType.Exclude
	local lastCheck = 0
	RunService.Heartbeat:Connect(function()
		if ClimbFlag.climbing or player:GetAttribute("DivingNow") then
			return
		end -- (a dive owns the group: Dive)
		local character = player.Character
		local hum = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not (hum and root) or hum.Health <= 0 then
			airGroup = false
			return
		end
		if hum.FloorMaterial == Enum.Material.Air then
			if not airGroup and not nearWorldTree(root.Position) then
				airGroup = true
				setCharacterGroup(character, "Faller")
			end
		elseif airGroup and os.clock() - lastCheck > 0.15 then
			lastCheck = os.clock()
			-- landed: switch back only when no branch / root is around us (no pop-out fling)
			clearParams.FilterDescendantsInstances = { character }
			for _, p in workspace:GetPartBoundsInBox(root.CFrame, Vector3.new(5, 7, 5), clearParams) do
				if p.CanCollide and p.CollisionGroup == "TreeDecor" then
					return
				end
			end
			airGroup = false
			setCharacterGroup(character, "Default")
		end
	end)
	player.CharacterAdded:Connect(function()
		airGroup = false
	end)
end

return Climbing
