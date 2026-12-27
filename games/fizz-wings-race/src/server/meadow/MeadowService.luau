--!strict
-- SKY MEADOW BOMBS: inside the meadow every player carries a "Fizz Bomb" Tool. Equip it (it shows in
-- the hand), HOLD to aim (the client draws the flight path), LET GO to throw it - also while flying.
-- The bomb is smaller and explodes the moment it touches anything solid (buildings, islands, trees,
-- ground). A blast breaks nearby scenery, makes buildings collapse (MeadowCollapse) and shoves nearby
-- players (no damage). Every Config.Flight.Meadow.Bombs.ResetSeconds (UTC clock, same for every
-- server) everything comes back and everyone still inside is moved to the meadow's start. The next
-- reset time is the ReplicatedStorage attribute "MeadowResetAt" (the client shows the countdown).
-- Numbers: settings/worlds/Bombs (tool, throw, collapse) and Config.Flight.Meadow.Bombs (blast, knockback, reset).
-- Ground and Walls never break, so nobody can fall out of the map.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config: any = require(ReplicatedStorage.Shared.settings)
local BO: any = require(ReplicatedStorage.Shared.settings.worlds.Bombs)
local BombPhysics = require(ReplicatedStorage.Shared.logic.BombPhysics)
local RemoteService = require(script.Parent.Parent.net.RemoteService)
local MeadowCollapse = require(script.Parent.MeadowCollapse)
local TelemetryService = require(script.Parent.Parent.analytics.TelemetryService)

local MeadowService = { Priority = 40 }

local B: any = Config.Flight.Meadow.Bombs
local zone: any = Config.HubFly.SpeedZones[1]
for _, z in ipairs(Config.HubFly.SpeedZones) do
	if z.Name == "Meadow" then
		zone = z -- the Sky Meadow box by name (a Lobby speed zone now comes first)
	end
end

type Gone = { part: BasePart, parent: Instance }
type Bomb = { part: BasePart, owner: Player, born: number, last: Vector3 }

local gone: { Gone } = {}
local bombs: { Bomb } = {}
local lastThrow: { [Player]: number } = {}
local lastOnTop: { [Player]: number } = {} -- when the player was last on / above the island floor (catchFallers)
local alive: { [Player]: number } = {}
local bombFolder: Folder
local debrisFolder: Folder
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = false

local function inMeadow(position: Vector3): boolean
	return position.X >= zone.Min.X
		and position.X <= zone.Max.X
		and position.Y >= zone.Min.Y
		and position.Y <= zone.Max.Y
		and position.Z >= zone.Min.Z
		and position.Z <= zone.Max.Z
end

local function meadowModel(): Instance?
	local courses = workspace:FindFirstChild("FlightCourses")
	return courses and courses:FindFirstChild("SkyMeadow")
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- The bomb (held and flying): one small dark ball with a glowing fuse tip
local function bombPart(name: string): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * BO.Size
	p.Color = BO.Color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	return p
end

local function addSpark(parent: Instance, handle: BasePart): Part
	local spark = Instance.new("Part")
	spark.Name = "Spark"
	spark.Shape = Enum.PartType.Ball
	spark.Size = Vector3.one * BO.Size * 0.32
	spark.Color = BO.SparkColor
	spark.Material = Enum.Material.Neon
	spark.CanCollide = false
	spark.CanTouch = false
	spark.CanQuery = false
	spark.CastShadow = false
	spark.Massless = true
	spark.CFrame = handle.CFrame * CFrame.new(0, BO.Size * 0.55, 0)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = handle
	weld.Part1 = spark
	weld.Parent = spark
	spark.Parent = parent
	return spark
end

local function makeTool(): Tool
	local tool = Instance.new("Tool")
	tool.Name = BO.ToolName
	tool.ToolTip = BO.ToolTip
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.GripPos = BO.GripPos
	tool:SetAttribute("FizzBomb", true)
	local handle = bombPart("Handle")
	handle.Massless = true
	handle.Parent = tool
	addSpark(tool, handle)
	return tool
end

local function findTool(player: Player): Tool?
	local character = player.Character
	local inHand = character and character:FindFirstChild(BO.ToolName)
	if inHand and inHand:IsA("Tool") then
		return inHand
	end
	local backpack = player:FindFirstChildOfClass("Backpack")
	local stored = backpack and backpack:FindFirstChild(BO.ToolName)
	if stored and stored:IsA("Tool") then
		return stored
	end
	return nil
end

local function heldTool(player: Player): Tool?
	local character = player.Character
	local inHand = character and character:FindFirstChild(BO.ToolName)
	if inHand and inHand:IsA("Tool") then
		return inHand
	end
	return nil
end

local function refreshFilter()
	local list: { Instance } = { bombFolder, debrisFolder }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(list, player.Character)
		end
	end
	rayParams.FilterDescendantsInstances = list
end

-- gives the tool inside the meadow, takes it outside
local function syncTools()
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		local inside = root ~= nil and inMeadow(root.Position)
		local tool = findTool(player)
		if inside and not tool then
			local backpack = player:FindFirstChildOfClass("Backpack")
			if backpack then
				makeTool().Parent = backpack
				TelemetryService.Milestone(player, "FirstMeadowVisit")
			end
		elseif not inside and tool then
			tool:Destroy()
		end
	end
	refreshFilter()
end

-- Blast
local function breakScenery(position: Vector3)
	local meadow = meadowModel()
	if not meadow then
		return
	end
	local candidates: { BasePart } = {}
	local seen: { [BasePart]: boolean } = {}
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { meadow }
	for _, part in ipairs(workspace:GetPartBoundsInRadius(position, B.Radius, params)) do
		seen[part] = true
		table.insert(candidates, part)
	end
	for _, part in ipairs(BombPhysics.Near(position, B.Radius)) do
		if not seen[part] then
			seen[part] = true
			table.insert(candidates, part)
		end
	end
	local broken, pieces = 0, 0
	for _, part in ipairs(candidates) do
		if broken >= B.MaxPartsPerBlast then
			break
		end
		if
			part.Anchored
			and part.Size.Magnitude <= B.MaxPartMagnitude
			and part:IsDescendantOf(meadow)
			and not MeadowCollapse.IsStructurePart(part)
		then
			local top: Instance = part
			while top.Parent and top.Parent ~= meadow do
				top = top.Parent
			end
			local farFloor = top.Name == "Ground"
				and Vector2.new(part.Position.X - position.X, part.Position.Z - position.Z).Magnitude
					> B.GroundBreakRadius
			if not B.Excluded[top.Name] and not BO.Excluded[top.Name] and not farFloor then
				if pieces < B.DebrisPieces then
					pieces += 1
					local chunk = part:Clone()
					chunk:ClearAllChildren()
					chunk.Anchored = false
					chunk.CanCollide = false
					chunk.CanQuery = false
					chunk.Parent = debrisFolder
					local away = part.Position - position
					local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
					chunk.AssemblyLinearVelocity = dir * B.DebrisSpeed + Vector3.new(0, B.DebrisSpeed * 0.5, 0)
					chunk.AssemblyAngularVelocity =
						Vector3.new(math.random() * 10 - 5, math.random() * 10 - 5, math.random() * 10 - 5)
					Debris:AddItem(chunk, B.DebrisSeconds)
				end
				table.insert(gone, { part = part, parent = part.Parent :: Instance })
				part.Parent = nil
				broken += 1
			end
		end
	end
end

local function explode(position: Vector3)
	local blast = Instance.new("Explosion")
	blast.Position = position
	blast.BlastPressure = 0
	blast.BlastRadius = B.Radius * 0.5
	blast.DestroyJointRadiusPercent = 0
	blast.Parent = workspace

	MeadowCollapse.Blast(position, nil) -- buildings fall
	breakScenery(position) -- everything else breaks part by part

	-- shove players (the thrower too: bomb jumping is part of the fun)
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if root and (root.Position - position).Magnitude <= B.Radius * B.PlayerReach and inMeadow(root.Position) then
			local away = root.Position - position
			local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
			root.AssemblyLinearVelocity = dir * B.Knockback + Vector3.new(0, B.Lift, 0)
			local humanoid = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.PlatformStand = true
				task.delay(B.StunSeconds, function()
					if humanoid.Parent then
						humanoid.PlatformStand = false
					end
				end)
			end
		end
	end
end

-- Throw
local function throwBomb(player: Player, direction: any)
	if typeof(direction) ~= "Vector3" then
		return
	end
	local length = direction.Magnitude
	if length ~= length or length < 0.9 or length > 1.1 then
		return
	end
	local root = rootOf(player)
	local tool = heldTool(player)
	if not root or not tool or not inMeadow(root.Position) then
		return
	end
	local now = os.clock()
	if now - (lastThrow[player] or -math.huge) < BO.Cooldown * 0.9 or (alive[player] or 0) >= BO.MaxAlivePerPlayer then
		return
	end
	lastThrow[player] = now
	alive[player] = (alive[player] or 0) + 1
	TelemetryService.Milestone(player, "FirstBombThrown")

	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local origin = if handle then handle.Position else root.Position + Vector3.yAxis * 1.5
	if (origin - root.Position).Magnitude > 12 then
		origin = root.Position + Vector3.yAxis * 1.5
	end
	local throwerVelocity = root.AssemblyLinearVelocity
	if throwerVelocity.Magnitude > 400 then
		throwerVelocity = throwerVelocity.Unit * 400
	end
	local velocity = BombPhysics.Velocity(direction.Unit, throwerVelocity)

	local bomb = bombPart("MeadowBomb")
	bomb.Position = origin
	local spark = addSpark(bomb, bomb)
	local top = Instance.new("Attachment")
	top.Position = Vector3.new(0, BO.Size * 0.5, 0)
	top.Parent = bomb
	local bottom = Instance.new("Attachment")
	bottom.Position = Vector3.new(0, -BO.Size * 0.5, 0)
	bottom.Parent = bomb
	local trail = Instance.new("Trail")
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 0.35
	trail.LightEmission = 0.8
	trail.Color = ColorSequence.new(BO.SparkColor)
	trail.Transparency = NumberSequence.new(0.2, 1)
	trail.Parent = bomb
	bomb.Parent = bombFolder
	local force = Instance.new("VectorForce")
	force.Attachment0 = top
	force.RelativeTo = Enum.ActuatorRelativeTo.World
	force.ApplyAtCenterOfMass = true
	force.Force = Vector3.new(0, bomb.AssemblyMass * workspace.Gravity * (1 - BO.GravityScale), 0)
	force.Parent = bomb
	pcall(function()
		bomb:SetNetworkOwner(nil)
	end)
	bomb.AssemblyLinearVelocity = velocity
	table.insert(bombs, { part = bomb, owner = player, born = now, last = origin })
	spark.Name = "Spark"

	-- the bomb in the hand is "used": hidden until the cooldown is over
	if handle then
		local hidden: { BasePart } = {}
		for _, d in ipairs(tool:GetDescendants()) do
			if d:IsA("BasePart") then
				d.Transparency = 1
				table.insert(hidden, d)
			end
		end
		task.delay(BO.Cooldown, function()
			for _, d in ipairs(hidden) do
				if d.Parent then
					d.Transparency = 0
				end
			end
		end)
	end
end

local function blow(index: number, position: Vector3)
	local bomb = bombs[index]
	table.remove(bombs, index)
	bomb.part:Destroy()
	alive[bomb.owner] = math.max(0, (alive[bomb.owner] or 1) - 1)
	explode(position)
end

local function stepBombs()
	local now = os.clock()
	for i = #bombs, 1, -1 do
		local bomb = bombs[i]
		if not bomb.part.Parent then
			table.remove(bombs, i)
			alive[bomb.owner] = math.max(0, (alive[bomb.owner] or 1) - 1)
		else
			local position = bomb.part.Position
			if now - bomb.born > BO.Fuse or position.Y < BO.KillY then
				blow(i, position)
			else
				local hit = BombPhysics.Segment(bomb.last, position, rayParams)
				if hit then
					blow(i, hit)
				else
					bomb.last = position
				end
			end
		end
	end
end

-- Reset
local function sendToBridge(root: BasePart)
	local character = root.Parent :: Model
	character:PivotTo(B.ResetTo * CFrame.new((math.random() * 2 - 1) * 14, 0, 0))
	root.AssemblyLinearVelocity = Vector3.zero
end

-- the floor breaks now: whoever falls through a hole is caught and put back on the bridge
local function catchFallers()
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if root then
			local p = root.Position
			-- a player FLYING / GLIDING (attr HubFlying) may go under the island; only a plain faller (or anyone
			-- below FlyVoidY) is caught
			local flying = player:GetAttribute("HubFlying") == true -- set by FlightService (HubFly remote)
			-- a plain player INSIDE the island's body (VoidY.. IslandBottomY = fell through a hole) is caught;
			-- below the island (clouds, the underside) everyone is free down to FlyVoidY only someone who was on
			-- the island a moment ago and is inside its core (80 studs from every edge) fell through a hole;
			-- stepping off the side edge / dropping from the air is free
			local inBox = p.X >= zone.Min.X and p.X <= zone.Max.X and p.Z >= zone.Min.Z and p.Z <= zone.Max.Z
			if inBox and p.Y >= B.VoidY then
				lastOnTop[player] = os.clock()
			end
			local inCore = p.X >= zone.Min.X + 80
				and p.X <= zone.Max.X - 80
				and p.Z >= zone.Min.Z + 80
				and p.Z <= zone.Max.Z - 80
			local recent = os.clock() - (lastOnTop[player] or -math.huge) < 1.5
			local inBody = not flying and inCore and recent and p.Y < B.VoidY and p.Y > (B.IslandBottomY or -45)
			if
				(inBody or p.Y < (B.FlyVoidY or -300))
				and p.X >= zone.Min.X
				and p.X <= zone.Max.X
				and p.Z >= zone.Min.Z
				and p.Z <= zone.Max.Z
			then
				sendToBridge(root)
			end
		end
	end
end

-- PLAY BOUNDS (Config.HubFly.Bounds): flying / walking off the lobby or the Sky Meadow puts you back
-- on its edge
local function enforceBounds()
	local BD = Config.HubFly.Bounds
	if not BD then
		return
	end
	local outer = BD.Outer
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if not root or root.Anchored then
			continue
		end
		local p = root.Position
		if
			p.X < outer.Min.X
			or p.X > outer.Max.X
			or p.Y < outer.Min.Y
			or p.Y > outer.Max.Y
			or p.Z < outer.Min.Z
			or p.Z > outer.Max.Z
		then
			continue -- somewhere else (a level, the race, the tutorial map ...)
		end
		local nearest, nearestD = nil, math.huge
		local inside = false
		for _, area in ipairs(BD.Areas) do
			local dx = math.max(area.Min.X - p.X, 0, p.X - area.Max.X)
			local dz = math.max(area.Min.Y - p.Z, 0, p.Z - area.Max.Y)
			local d = math.sqrt(dx * dx + dz * dz)
			if d <= BD.Margin then
				inside = true
				if area.Return == "Bridge" and BD.VoidY and p.Y < BD.VoidY and player.Character then
					-- fell off the bridge: straight back onto the deck, at the same point along it
					local deck = BD.BridgeDeck
					player.Character:PivotTo(
						CFrame.new(deck.X, deck.Y, math.clamp(p.Z, deck.MinZ, deck.MaxZ))
							* (root.CFrame - root.CFrame.Position)
					)
					root.AssemblyLinearVelocity = Vector3.zero
				end
				break
			end
			if d < nearestD then
				nearest, nearestD = area, d
			end
		end
		if inside or not nearest then
			continue
		end
		local character = player.Character
		if not character then
			continue
		end
		if p.Y < 1 then
			local back = if nearest.Return == "Lobby" then Config.Flight.Tunnels.LobbyArrive else B.ResetTo
			character:PivotTo(back)
		else
			local x = math.clamp(p.X, nearest.Min.X + BD.Inset, nearest.Max.X - BD.Inset)
			local z = math.clamp(p.Z, nearest.Min.Y + BD.Inset, nearest.Max.Y - BD.Inset)
			character:PivotTo(CFrame.new(Vector3.new(x, p.Y, z)) * (root.CFrame - root.CFrame.Position))
		end
		root.AssemblyLinearVelocity = Vector3.zero
	end
end

local function rebuild()
	for _, entry in ipairs(gone) do
		if entry.parent.Parent then
			entry.part.Parent = entry.parent
		end
	end
	table.clear(gone)
	MeadowCollapse.Reset()
	BombPhysics.Rebuild()
	bombFolder:ClearAllChildren()
	debrisFolder:ClearAllChildren()
	table.clear(bombs)
	table.clear(alive)
	-- everyone still inside goes back to the Meadow bridge
	for _, player in ipairs(Players:GetPlayers()) do
		local root = rootOf(player)
		if root and inMeadow(root.Position) then
			sendToBridge(root)
		end
	end
	RemoteService.FireAll("Notify", B.Ui.Rebuilt, "Good")
end

function MeadowService:Init()
	bombFolder = Instance.new("Folder")
	bombFolder.Name = "MeadowBombs"
	bombFolder.Parent = workspace
	debrisFolder = Instance.new("Folder")
	debrisFolder.Name = "MeadowDebris"
	debrisFolder.Parent = workspace
end

function MeadowService:Start()
	BombPhysics.Rebuild()
	RemoteService.Connect("ThrowBomb", throwBomb)
	Players.PlayerRemoving:Connect(function(player: Player)
		lastThrow[player] = nil
		alive[player] = nil
	end)
	RunService.Heartbeat:Connect(function()
		if #bombs > 0 then
			stepBombs()
		end
	end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			catchFallers()
			local ok, err = pcall(enforceBounds)
			if not ok then
				warn(`[MeadowService] bounds: {err}`)
			end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(BO.PollSeconds)
			local ok, err = pcall(syncTools)
			if not ok then
				warn(`[MeadowService] syncTools failed: {err}`)
			end
		end
	end)
	local cycle: number = B.ResetSeconds
	task.spawn(function()
		local nextReset = (math.floor(os.time() / cycle) + 1) * cycle
		ReplicatedStorage:SetAttribute("MeadowResetAt", nextReset)
		while true do
			task.wait(1)
			if os.time() >= nextReset then
				rebuild()
				nextReset = (math.floor(os.time() / cycle) + 1) * cycle
				ReplicatedStorage:SetAttribute("MeadowResetAt", nextReset)
			end
		end
	end)
end

return MeadowService
