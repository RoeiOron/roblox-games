--!strict
-- Guide: the tutorial's "go here" marker (server Tutorial sets GuideTarget / GuideText on your Player).
--   * a big bouncing arrow over the target, visible through walls, with what to do there and how far it is
--   * a glowing line on the ground from you to it
--   * a trail of glowing dots along the WALKABLE path (PathfindingService, through the doors), and an
--     arrow at the screen edge when the target is off-screen (new players arrive facing the saucer, not the store)
-- Nothing shows once the guided chain is over (no target).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local PathfindingService = game:GetService("PathfindingService")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil
end

local player = Players.LocalPlayer
local GREEN = Color3.fromRGB(90, 255, 110)

-- the arrow: an invisible anchor part with an always-on-top billboard
local anchor = Instance.new("Part")
anchor.Name = "GuideAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.new(0.2, 0.2, 0.2)
anchor.Parent = Workspace.CurrentCamera

local bb = Instance.new("BillboardGui")
bb.Name = "GuideArrow"
bb.AlwaysOnTop = true
bb.Size = UDim2.fromOffset(260, 130)
bb.StudsOffset = Vector3.new(0, 4, 0)
bb.LightInfluence = 0
bb.Enabled = false
bb.Adornee = anchor
bb.Parent = player:WaitForChild("PlayerGui")

local label = Instance.new("TextLabel")
label.BackgroundColor3 = Color3.fromRGB(20, 30, 20)
label.BackgroundTransparency = 0.2
label.Size = UDim2.new(1, 0, 0, 52)
label.TextScaled = true
label.TextWrapped = true
label.Font = Enum.Font.GothamBold
label.TextColor3 = Color3.new(1, 1, 1)
label.Text = ""
label.Parent = bb
local lc = Instance.new("UICorner")
lc.CornerRadius = UDim.new(0.25, 0)
lc.Parent = label
local ls = Instance.new("UIStroke")
ls.Color = GREEN
ls.Thickness = 2
ls.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
ls.Parent = label
local pad = Instance.new("UIPadding")
pad.PaddingLeft = UDim.new(0, 6)
pad.PaddingRight = UDim.new(0, 6)
pad.Parent = label

local arrow = Instance.new("TextLabel")
arrow.BackgroundTransparency = 1
arrow.AnchorPoint = Vector2.new(0.5, 0)
arrow.Position = UDim2.new(0.5, 0, 0, 54)
arrow.Size = UDim2.fromOffset(80, 70)
arrow.TextScaled = true
arrow.Font = Enum.Font.GothamBlack
arrow.TextColor3 = GREEN
arrow.TextStrokeTransparency = 0
arrow.Text = "▼"
arrow.Parent = bb

-- the line on the ground: a beam between two attachments
local a0 = Instance.new("Attachment")
a0.Parent = Workspace.Terrain
local a1 = Instance.new("Attachment")
a1.Parent = Workspace.Terrain
local beam = Instance.new("Beam")
beam.Attachment0 = a0
beam.Attachment1 = a1
beam.Width0, beam.Width1 = 0.6, 0.6
beam.Color = ColorSequence.new(GREEN)
beam.LightEmission = 1
beam.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.9),
	NumberSequenceKeypoint.new(0.15, 0.35),
	NumberSequenceKeypoint.new(1, 0.2),
})
beam.Texture = "rbxasset://textures/particles/sparkles_main.dds"
beam.TextureMode = Enum.TextureMode.Static
beam.TextureLength = 2
beam.TextureSpeed = 1.5
beam.FaceCamera = true
beam.Segments = 1
beam.Enabled = false
beam.Parent = Workspace.Terrain

-- path dots
local dotFolder = Instance.new("Folder")
dotFolder.Name = "GuideTrail"
dotFolder.Parent = Workspace.CurrentCamera
local dots: { BasePart } = {}
local function dot(i: number): BasePart
	local d = dots[i]
	if not d then
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.new(0.9, 0.9, 0.9)
		p.Material = Enum.Material.Neon
		p.Color = GREEN
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = dotFolder
		dots[i] = p
		d = p
	end
	return d
end
local trail: { Vector3 } = {} -- dot positions along the current path
local function hideDots(from: number)
	for k = from, #dots do
		dots[k].Transparency = 1
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function floorUnder(p: Vector3): Vector3
	local ignore: { Instance } = { dotFolder, anchor }
	if player.Character then
		table.insert(ignore, player.Character)
	end
	rayParams.FilterDescendantsInstances = ignore
	local hit = Workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, -30, 0), rayParams)
	return if hit then hit.Position else p
end

local path =
	PathfindingService:CreatePath({ AgentRadius = 1.6, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 3 })
local computing = false
local lastTarget: Vector3? = nil
local lastCompute = 0
-- when the target is inside the store and you are outside, the trail goes in through the FRONT door
-- (the customers' door), not around the building to the back exit
local station = Workspace:WaitForChild("Station", 30)
local upParams = RaycastParams.new()
upParams.FilterType = Enum.RaycastFilterType.Include
local function indoors(p: Vector3): boolean
	local b = station and station:FindFirstChild("Building")
	if not b then
		return false
	end
	upParams.FilterDescendantsInstances = { b }
	return Workspace:Raycast(p + Vector3.new(0, 0.5, 0), Vector3.new(0, 40, 0), upParams) ~= nil
end

local function legPoints(from: Vector3, to: Vector3, pts: { Vector3 }): boolean
	local ok = pcall(function()
		path:ComputeAsync(from, to)
	end)
	if not (ok and path.Status == Enum.PathStatus.Success) then
		return false
	end
	local wps = path:GetWaypoints()
	-- resample every ~3.5 studs so the dots are even
	local carry = 0
	for w = 2, #wps do
		local a, b = wps[w - 1].Position, wps[w].Position
		local seg = (b - a).Magnitude
		local t = 3.5 - carry
		while t <= seg do
			table.insert(pts, a:Lerp(b, t / seg) + Vector3.new(0, 0.5, 0))
			t += 3.5
		end
		carry = seg - (t - 3.5)
		if #pts >= 110 then
			break
		end
	end
	return true
end

-- an indoor target (the Alien Screen stands against the back wall): walk to a floor spot INSIDE the room next to it,
-- so the trail never ends outside behind the wall. Picked once per target (cached).
local approachFor: { [string]: Vector3 } = {}
local function approach(target: Vector3, start: Vector3, pts: { Vector3 }): boolean
	local key = string.format("%d,%d,%d", target.X, target.Y, target.Z)
	local known = approachFor[key]
	if known then
		return legPoints(start, known, pts)
	end
	local c = floorUnder(target)
	local cands: { Vector3 } = {}
	for k = 0, 7 do
		local ang = k / 8 * math.pi * 2
		local q = floorUnder(Vector3.new(c.X + math.cos(ang) * 5.5, target.Y, c.Z + math.sin(ang) * 5.5))
		if indoors(q) then
			table.insert(cands, q)
		end
	end
	table.sort(cands, function(x, y)
		return (x - start).Magnitude < (y - start).Magnitude
	end)
	for _, q in cands do
		local tmp: { Vector3 } = {}
		if legPoints(start, q, tmp) then
			approachFor[key] = q
			for _, p in tmp do
				table.insert(pts, p)
			end
			return true
		end
	end
	return false
end

local function recompute(from: Vector3, target: Vector3)
	if computing then
		return
	end
	computing = true
	lastCompute = os.clock()
	lastTarget = target
	task.spawn(function()
		local goal = floorUnder(target)
		local pts: { Vector3 } = {}
		local done = false
		if indoors(target) then
			local mk = station and station:FindFirstChild("Markers")
			local front = mk and mk:FindFirstChild("DoorOutside") :: BasePart?
			local inside = mk and mk:FindFirstChild("DoorInside") :: BasePart?
			local behind = front and inside and from.Z < inside.Position.Z - 50 and not indoors(from)
			if behind then
				-- starting behind the store (delivery truck): the back door is open, so walk straight in through it
				done = approach(target, from, pts)
				if not done then
					table.clear(pts)
				end
			end
			if done then
				-- (reached through the back door)
			elseif front and inside and not indoors(from) then
				-- outside: to the front door, straight through the doorway (the pathfinder won't take the porch step and
				-- would go round to the back exit), then on to the target from just inside
				local door = floorUnder(front.Position)
				local inner = floorUnder(inside.Position)
				done = legPoints(from, door, pts)
				if done then
					local d = (inner - door).Magnitude
					for t = 3.5, d, 3.5 do
						table.insert(pts, door:Lerp(inner, t / d) + Vector3.new(0, 0.5, 0))
					end
					done = approach(target, inner, pts)
				end
			else
				done = approach(target, from, pts)
			end
			if not done then
				table.clear(pts)
			end
		end
		if not done and not indoors(target) then
			-- from inside the store or behind it (delivery truck) to something out front (the pump): walk THROUGH the
			-- store and out of the front door, not around the building outside
			local mk = station and station:FindFirstChild("Markers")
			local front = mk and mk:FindFirstChild("DoorOutside") :: BasePart?
			local inside = mk and mk:FindFirstChild("DoorInside") :: BasePart?
			if
				front
				and inside
				and goal.Z > front.Position.Z - 6
				and (indoors(from) or (from.Z < inside.Position.Z - 50 and goal.Z > front.Position.Z))
			then
				-- (only for something out FRONT (the pump). Behind the store (the dumpster) the pathfinder walks out of the back door.)
				local door = floorUnder(front.Position)
				local inner = floorUnder(inside.Position)
				local tmp: { Vector3 } = {}
				if legPoints(from, inner, tmp) then
					for _, p in tmp do
						table.insert(pts, p)
					end
					local d = (door - inner).Magnitude
					for t = 3.5, d, 3.5 do
						table.insert(pts, inner:Lerp(door, t / d) + Vector3.new(0, 0.5, 0))
					end
					done = legPoints(door, goal, pts)
					if not done then
						table.clear(pts)
					end
				end
			end
		end
		if not done then
			legPoints(from, goal, pts)
		end
		trail = pts
		computing = false
	end)
end

-- off-screen pointer
local edgeGui = Instance.new("ScreenGui")
edgeGui.Name = "GuideEdge"
edgeGui.ResetOnSpawn = false
edgeGui.IgnoreGuiInset = true
edgeGui.DisplayOrder = 4
edgeGui.Parent = player:WaitForChild("PlayerGui")
local edge = Instance.new("Frame")
edge.AnchorPoint = Vector2.new(0.5, 0.5)
edge.Size = UDim2.fromOffset(70, 70)
edge.BackgroundColor3 = Color3.fromRGB(20, 30, 20)
edge.BackgroundTransparency = 0.25
edge.Visible = false
edge.Parent = edgeGui
local ec = Instance.new("UICorner")
ec.CornerRadius = UDim.new(1, 0)
ec.Parent = edge
local es = Instance.new("UIStroke")
es.Color = GREEN
es.Thickness = 3
es.Parent = edge
local edgeArrow = Instance.new("TextLabel")
edgeArrow.BackgroundTransparency = 1
edgeArrow.Size = UDim2.fromScale(1, 1)
edgeArrow.Font = Enum.Font.GothamBlack
edgeArrow.TextScaled = true
edgeArrow.TextColor3 = GREEN
edgeArrow.Text = "▶"
edgeArrow.Parent = edge
local edgeText = Instance.new("TextLabel")
edgeText.AnchorPoint = Vector2.new(0.5, 0)
edgeText.Position = UDim2.new(0.5, 0, 1, 4)
edgeText.Size = UDim2.fromOffset(150, 22)
edgeText.BackgroundTransparency = 1
edgeText.Font = Enum.Font.GothamBold
edgeText.TextScaled = true
edgeText.TextColor3 = Color3.new(1, 1, 1)
edgeText.TextStrokeTransparency = 0.3
edgeText.Parent = edge

RunService.RenderStepped:Connect(function()
	local target = player:GetAttribute("GuideTarget")
	local text = player:GetAttribute("GuideText")
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if typeof(target) ~= "Vector3" or not root then
		bb.Enabled = false
		beam.Enabled = false
		edge.Visible = false
		trail = {}
		hideDots(1)
		return
	end
	local t = os.clock()
	anchor.Position = target + Vector3.new(0, math.abs(math.sin(t * 3)) * 0.8, 0)
	local dist = (Vector3.new(target.X, root.Position.Y, target.Z) - root.Position).Magnitude
	local what = if type(text) == "string" then text else "Go here"
	label.Text = what .. (if dist > 8 then string.format("  ·  %dm", math.floor(dist)) else "")
	bb.Enabled = true
	local feet = root.Position - Vector3.new(0, 2.6, 0)
	-- the walkable path, refreshed every second or when the target moves
	if dist > 10 and (lastTarget == nil or (lastTarget - target).Magnitude > 2 or t - lastCompute > 1) then
		recompute(feet, target)
	end
	local shown = 0
	if dist > 6 and #trail > 0 then
		-- skip the dots already behind us (closest dot first)
		local start, best = 1, math.huge
		for k, p in trail do
			local d = (p - feet).Magnitude
			if d < best then
				start, best = k, d
			end
		end
		for k = start, #trail do
			shown += 1
			local d = dot(shown)
			local wave = (math.sin(t * 6 - k * 0.6) + 1) / 2
			d.Position = trail[k] + Vector3.new(0, wave * 0.35, 0)
			d.Transparency = 0.15 + (1 - wave) * 0.35
		end
	end
	hideDots(shown + 1)
	-- the straight line only when there is no path to draw
	beam.Enabled = dist > 6 and shown == 0
	a0.WorldPosition = feet
	a1.WorldPosition = Vector3.new(target.X, feet.Y, target.Z)
	-- screen-edge pointer when the target is off-screen
	local cam = Workspace.CurrentCamera
	local vp = cam.ViewportSize
	local sp, onScreen = cam:WorldToViewportPoint(target)
	if onScreen and sp.X > 0 and sp.X < vp.X and sp.Y > 0 and sp.Y < vp.Y then
		edge.Visible = false
	else
		local rel = cam.CFrame:PointToObjectSpace(target)
		local dir = Vector2.new(rel.X, -rel.Y)
		if dir.Magnitude < 0.01 then
			dir = Vector2.new(0, 1)
		end
		dir = dir.Unit
		local c = vp / 2
		local mx, my = 110, 150 -- clear of the HUD corners
		local k = math.min((c.X - mx) / math.max(math.abs(dir.X), 1e-3), (c.Y - my) / math.max(math.abs(dir.Y), 1e-3))
		local pos = c + dir * k
		edge.Position = UDim2.fromOffset(pos.X, pos.Y)
		edgeArrow.Rotation = math.deg(math.atan2(dir.Y, dir.X))
		edge.Size = UDim2.fromOffset(64 + math.abs(math.sin(t * 4)) * 10, 64 + math.abs(math.sin(t * 4)) * 10)
		edgeText.Text = string.format("%dm", math.floor(dist))
		edge.Visible = true
	end
end)

return nil
