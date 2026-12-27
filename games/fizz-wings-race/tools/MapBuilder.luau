--!strict
-- Run from the Command Bar
--   require(script.Parent.MapBuilder).Build()
-- Safe to re-run (deletes Generated first), fixed random seed (Config.Map.Seed). Every number and
-- label comes from Shared.Config; kit pieces from ServerStorage.MapKit.
-- Step 2b: zone set pieces + the Moon come from tools/Scenery (zone.Scene in Config).

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local Scenery = require(script.Parent.Scenery)

local MAP = Config.Map
local PLAZA = MAP.Plaza
local COLORS = MAP.Colors
local LABELS = Config.MapLabels
local TAGS = Config.Tags
local STYLE = Config.UiStyle

local MapBuilder = {}

-- Helpers
type Flags = { collide: boolean, touch: boolean, query: boolean }

local SOLID: Flags = { collide = true, touch = false, query = true } -- floors, walls, stands
local DECOR: Flags = { collide = false, touch = false, query = false } -- signs, trees, markers
local TRIGGER: Flags = { collide = false, touch = true, query = true } -- invisible touch/overlap volumes
local PAD: Flags = { collide = true, touch = true, query = true } -- launch pads (stand on + touch)

local function applyFlags(p: BasePart, f: Flags)
	p.Anchored = true
	p.CanCollide = f.collide
	p.CanTouch = f.touch
	p.CanQuery = f.query
end

local function flagsAll(root: Instance, f: Flags)
	if root:IsA("BasePart") then
		applyFlags(root, f)
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			applyFlags(d, f)
		end
	end
end

-- The default look is the LegoKit stud plastic (Plastic + Studs on every face), like the
-- lobby, the caves and the meadow (SmoothPlastic made the plaza and the lane the only flat-looking
-- places). Physics stay SmoothPlastic's.
local STUD_FACES = { "TopSurface", "BottomSurface", "LeftSurface", "RightSurface", "FrontSurface", "BackSurface" }
local SMOOTH_PHYSICS = PhysicalProperties.new(Enum.Material.SmoothPlastic)
local function studify(p: BasePart)
	p.Material = Enum.Material.Plastic
	for _, face in ipairs(STUD_FACES) do
		(p :: any)[face] = Enum.SurfaceType.Studs
	end
	p.CustomPhysicalProperties = SMOOTH_PHYSICS
end

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	flags: Flags,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	if material then
		p.Material = material
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
	else
		studify(p)
	end
	applyFlags(p, flags)
	p.Parent = parent
	return p
end

local function invisibleTrigger(parent: Instance, name: string, size: Vector3, cframe: CFrame): Part
	local p = part(parent, name, size, cframe, Color3.new(1, 1, 1), TRIGGER)
	p.Transparency = 1
	p.CastShadow = false
	return p
end

local function tag(inst: Instance, tagName: string, attributes: { [string]: any }?)
	CollectionService:AddTag(inst, tagName)
	if attributes then
		for key, value in pairs(attributes) do
			inst:SetAttribute(key, value)
		end
	end
end

local function kit(name: string): Model
	local source = ServerStorage:WaitForChild("MapKit"):FindFirstChild(name)
	assert(source and source:IsA("Model"), `[MapBuilder] ServerStorage.MapKit.{name} is missing`)
	return source :: Model
end

local function newModel(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	return m
end

-- Moves a model so its bounding-box bottom-center sits at `position`, turned `yaw` degrees around Y.
local function placeModel(model: Model, position: Vector3, yaw: number?)
	local bbCF, bbSize = model:GetBoundingBox()
	local pivotOffset = bbCF:ToObjectSpace(model:GetPivot())
	local center = position + Vector3.new(0, bbSize.Y / 2, 0)
	local target = CFrame.new(center) * CFrame.Angles(0, math.rad(yaw or 0), 0) * bbCF.Rotation
	model:PivotTo(target * pivotOffset)
end

local function styleLabel(label: TextLabel)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new(STYLE.Font)
	label.TextColor3 = STYLE.TextColor
	label.TextScaled = true
	local stroke = Instance.new("UIStroke")
	stroke.Color = STYLE.StrokeColor
	stroke.Thickness = STYLE.StrokeThickness
	stroke.Parent = label
end

-- One TextLabel per line, stacked to fill the parent. weights = relative line heights.
local function addLines(parent: Instance, lines: { string }, weights: { number }?)
	local total = 0
	for i = 1, #lines do
		total += if weights then weights[i] else 1
	end
	local y = 0
	for i, text in ipairs(lines) do
		local h = (if weights then weights[i] else 1) / total
		local label = Instance.new("TextLabel")
		label.Name = "Line" .. i
		label.Size = UDim2.fromScale(0.94, h * 0.9)
		label.Position = UDim2.fromScale(0.03, y + h * 0.05)
		label.Text = text
		styleLabel(label)
		label.Parent = parent
		y += h
	end
end

-- pixelsPerStud: TextScaled caps at 100 px, so big signs need fewer pixels per stud to fill up.
local function surfaceText(
	board: BasePart,
	face: Enum.NormalId,
	lines: { string },
	weights: { number }?,
	pixelsPerStud: number?
): SurfaceGui
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Label"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = pixelsPerStud or 30
	gui.LightInfluence = 0
	gui.MaxDistance = MAP.SignMaxDistance
	gui.Parent = board
	addLines(gui, lines, weights)
	return gui
end

local function billboard(
	adornee: BasePart,
	size: Vector2,
	offsetY: number,
	lines: { string },
	weights: { number }?
): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(size.X, size.Y) -- studs
	gui.StudsOffsetWorldSpace = Vector3.new(0, offsetY, 0)
	gui.MaxDistance = MAP.LabelMaxDistance
	gui.LightInfluence = 0
	gui.Adornee = adornee
	gui.Parent = adornee
	addLines(gui, lines, weights)
	return gui
end

-- Sets TextLabel.Text by name inside a kit model's existing BillboardGui (keeps my HUD style).
local function setKitText(root: Instance, labelName: string, text: string, occurrence: number?)
	local seen = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") and d.Name == labelName then
			seen += 1
			if seen == (occurrence or 1) then
				d.Text = text
				return
			end
		end
	end
	warn(`[MapBuilder] {root.Name}: no TextLabel "{labelName}" #{occurrence or 1}`)
end

local function stripPrompts(root: Instance)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			d:Destroy()
		end
	end
end

-- Lane (launch start, zones, walls, trees, scenery, portal, moon)
local function buildPortal(parent: Instance, targetWorldId: number, targetWorld: any, base: Vector3)
	local portal = newModel("Portal" .. targetWorldId)
	local cf = CFrame.lookAt(base, base - Vector3.zAxis) -- faces back down the lane
	for side = -1, 1, 2 do
		part(portal, "Pillar", Vector3.new(6, 40, 6), cf * CFrame.new(side * 18, 20, 0), COLORS.PortalFrame, SOLID)
	end
	part(portal, "Top", Vector3.new(42, 6, 6), cf * CFrame.new(0, 43, 0), COLORS.PortalFrame, SOLID)
	local gate = part(
		portal,
		"Gate",
		Vector3.new(30, 37, 1),
		cf * CFrame.new(0, 18.5, 0),
		COLORS.Portal,
		TRIGGER,
		Enum.Material.Neon
	)
	gate.Transparency = 0.35
	gate.CastShadow = false
	tag(gate, TAGS.Portal, { WorldId = targetWorldId })

	local requirement = Format.Number(targetWorld.UnlockFizz)
	local status = if targetWorld.Built
		then string.format(LABELS.PortalUnlock, requirement)
		else string.format(LABELS.PortalLocked, requirement)
	local sign = part(portal, "Sign", Vector3.new(44, 12, 1), cf * CFrame.new(0, 53, 0), COLORS.Sign, DECOR)
	surfaceText(sign, Enum.NormalId.Front, { string.upper(targetWorld.Name), status }, { 1.2, 1 }, 15)
	portal.Parent = parent
end

local function buildLane(generated: Model, worldId: number, world: any, origin: Vector3)
	local lane = newModel("Lane" .. worldId)
	local L = Config.Launch.ZoneLength
	local W = Config.Launch.LaneWidth
	local groundY = MAP.GroundY
	local floorY = groundY - MAP.FloorThickness / 2
	local laneLength = #world.Zones * L
	local zStart = origin.Z - MAP.LaunchPlatformDepth
	local zLaneEnd = origin.Z + laneLength
	local zEnd = zLaneEnd + MAP.EndPlatformDepth

	-- Zones: colored floor + start stripe + floating sign ("ZONE 4 · SCHOOL · 5K m")
	local zones = newModel("Zones")
	for i, zone in ipairs(world.Zones) do
		local z0 = origin.Z + (i - 1) * L
		local floor = part(
			zones,
			"Zone" .. i,
			Vector3.new(W, MAP.FloorThickness, L),
			CFrame.new(origin.X, floorY, z0 + L / 2),
			zone.Color,
			SOLID
		)
		tag(floor, TAGS.Zone, { ZoneIndex = i, WorldId = worldId })
		if i > 1 then
			part(
				zones,
				"Stripe" .. i,
				Vector3.new(W, 0.2, 1.5),
				CFrame.new(origin.X, groundY + 0.1, z0),
				COLORS.ZoneStripe,
				DECOR
			)
		end
		-- left / right in turn and only read up close
		local stagger = (if i % 2 == 0 then 1 else -1) * MAP.ZoneSignStagger
		local signPos = Vector3.new(origin.X + stagger, groundY + MAP.ZoneSignHeight, z0 + 1)
		local sign = part(
			zones,
			"Sign" .. i,
			MAP.ZoneSignSize,
			CFrame.lookAt(signPos, signPos - Vector3.zAxis),
			zone.Color,
			DECOR
		)
		sign.CastShadow = false
		local zoneText = surfaceText(sign, Enum.NormalId.Front, {
			string.format(LABELS.Zone, i, string.upper(zone.Place or ""), Format.Number(zone.Threshold)),
		}, nil, 15)
		zoneText.MaxDistance = MAP.ZoneSignDistance
	end
	zones.Parent = lane

	-- Launch start: platform + pads (launches go +Z)
	local start = newModel("LaunchStart")
	part(
		start,
		"Platform",
		Vector3.new(W, MAP.FloorThickness, MAP.LaunchPlatformDepth),
		CFrame.new(origin.X, floorY, origin.Z - MAP.LaunchPlatformDepth / 2),
		COLORS.LaunchPlatform,
		SOLID
	)
	-- Walkway from the lobby's cliff opening to the platform, at ground level (the lobby base floor is lower there)
	local connectorDepth = MAP.ConnectorBackDepth - MAP.LaunchPlatformDepth
	part(
		start,
		"Walkway",
		Vector3.new(W, MAP.FloorThickness, connectorDepth),
		CFrame.new(origin.X, floorY, zStart - connectorDepth / 2),
		COLORS.Grass,
		SOLID
	)
	local padCount = Config.Launch.PadCount
	for i = 1, padCount do
		local size = MAP.LaunchPadSize
		local x = origin.X + (i - (padCount + 1) / 2) * Config.Launch.PadSpacing
		local center = Vector3.new(x, groundY + size.Y / 2, origin.Z + MAP.LaunchPadOffsetZ)
		-- Turned so the Top-face "LAUNCH" text reads left-to-right when walking toward +Z
		local pad =
			part(start, "LaunchPad" .. i, size, CFrame.lookAt(center, center - Vector3.xAxis), COLORS.LaunchPad, PAD)
		tag(pad, TAGS.LaunchPad, { PadIndex = i, WorldId = worldId })
		surfaceText(pad, Enum.NormalId.Top, { LABELS.LaunchPad })
	end
	start.Parent = lane

	part(
		lane,
		"EndPlatform",
		Vector3.new(W, MAP.FloorThickness, MAP.EndPlatformDepth),
		CFrame.new(origin.X, floorY, zLaneEnd + MAP.EndPlatformDepth / 2),
		COLORS.LaunchPlatform,
		SOLID
	)
	lane.Parent = generated
	task.wait()

	-- Side walls (drips face the lane) + end wall. Every other segment swaps its two dirt
	-- tones, so the walls read as the lobby's checker cliff instead of two long flat stripes.
	local function checker(seg: Instance)
		local cliffs = {}
		for _, d in ipairs(seg:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Cliff" then
				table.insert(cliffs, d)
			end
		end
		if #cliffs == 2 then
			cliffs[1].Color, cliffs[2].Color = cliffs[2].Color, cliffs[1].Color
		end
	end
	local wallSource = kit("WallSegment")
	local _, kitSize = wallSource:GetBoundingBox()
	local thickness, segLength = kitSize.X, kitSize.Z
	local zWalls = origin.Z - MAP.WallsBackDepth
	local count = math.ceil((zEnd - zWalls) / segLength)
	for side = -1, 1, 2 do
		local walls = newModel(if side < 0 then "WallLeft" else "WallRight")
		local x = origin.X + side * (W / 2 + thickness / 2)
		for i = 1, count do
			local seg = wallSource:Clone()
			seg.Name = "WallSegment"
			placeModel(
				seg,
				Vector3.new(x, groundY - MAP.WallSink, zWalls + (i - 0.5) * segLength),
				if side < 0 then 0 else 180
			)
			if i % 2 == 0 then
				checker(seg)
			end
			flagsAll(seg, SOLID)
			seg.Parent = walls
		end
		walls.Parent = lane
		task.wait()
	end
	local endWall = newModel("WallEnd")
	local endCount = math.ceil((W + 2 * thickness) / segLength)
	for i = 1, endCount do
		local seg = wallSource:Clone()
		seg.Name = "WallSegment"
		local x = origin.X - endCount * segLength / 2 + (i - 0.5) * segLength
		placeModel(seg, Vector3.new(x, groundY - MAP.WallSink, zEnd + thickness / 2), 90)
		if i % 2 == 0 then
			checker(seg)
		end
		flagsAll(seg, SOLID)
		seg.Parent = endWall
	end
	endWall.Parent = lane

	-- Grass outside the walls + trees (trees start past the scenery band, Config.Map.TreeInner)
	local outside = newModel("Outside")
	local grassLength = zEnd + thickness - zStart
	for side = -1, 1, 2 do
		part(
			outside,
			"Grass",
			Vector3.new(MAP.GrassWidth, MAP.FloorThickness, grassLength),
			CFrame.new(origin.X + side * (W / 2 + MAP.GrassWidth / 2), floorY, zStart + grassLength / 2),
			COLORS.Grass,
			SOLID
		)
	end
	local treeSource = kit("Tree")
	local rng = Random.new(MAP.Seed + worldId)
	local inner = W / 2 + thickness + MAP.TreeInner
	local outer = W / 2 + MAP.GrassWidth - 10
	local z = zStart + MAP.TreeSpacing / 2
	while z < zEnd do
		for side = -1, 1, 2 do
			local tree = treeSource:Clone()
			for _, t in ipairs(CollectionService:GetTags(tree)) do
				CollectionService:RemoveTag(tree, t) -- the +1 Fat "Breakable" tag
			end
			local position = Vector3.new(
				origin.X + side * rng:NextNumber(inner, outer),
				groundY,
				z + rng:NextNumber(-1, 1) * MAP.TreeSpacing / 3
			)
			placeModel(tree, position, rng:NextNumber(0, 360))
			flagsAll(tree, DECOR)
			tree.Parent = outside
		end
		z += MAP.TreeSpacing
	end
	outside.Parent = lane
	task.wait()

	-- Zone scenery: 2-4 blocky set pieces per zone (Tools/Scenery)
	local scenery = newModel("Scenery")
	for i, zone in ipairs(world.Zones) do
		if zone.Scene then
			local z0 = origin.Z + (i - 1) * L
			Scenery.BuildZone(zone.Scene, {
				parent = scenery,
				cx = origin.X,
				z0 = z0,
				zc = z0 + L / 2,
				L = L,
				W = W,
				thickness = thickness,
				gy = groundY,
			})
		end
		task.wait()
	end
	scenery.Parent = lane

	-- Portal to the next world at the lane end + the giant Moon behind it
	local nextWorld = Config.Worlds[worldId + 1]
	if nextWorld then
		buildPortal(lane, worldId + 1, nextWorld, Vector3.new(origin.X, groundY, zLaneEnd + MAP.EndPlatformDepth / 2))
		Scenery.BuildMoon(lane, Vector3.new(origin.X, groundY, zLaneEnd), nextWorld)
	end
end

-- Spawn plaza
local function buildBottlePads(plaza: Model)
	local folder = newModel("BottlePads")
	local cfg = PLAZA.BottlePads
	local template = kit("PadTemplate")
	for i, bottle in ipairs(Config.Bottles) do
		if bottle.Event then
			continue -- event bottles are bought in the event shop, never on a pad
		end
		local col = (i - 1) % cfg.Columns
		local row = (i - 1) // cfg.Columns
		local pos = cfg.Origin + Vector3.new(col * cfg.StepX, 0, row * cfg.StepZ)
		local pad = template:Clone()
		pad.Name = "BottlePad" .. i
		placeModel(pad, Vector3.new(pos.X, MAP.GroundY, pos.Z), cfg.Yaw)
		flagsAll(pad, SOLID)
		pad:SetAttribute("BottleIndex", i)

		setKitText(pad, "TextLabel", tostring(i)) -- number on the pad
		setKitText(pad, "Title", string.format(LABELS.BottleName, bottle.Name))
		setKitText(pad, "Per", string.format("x%.3g Fizz", 1.5 ^ (i - 1))) -- bottle = Fizz multiplier, x1.5 per tier (FizzPadsConfig.BottleMult); the pad sets the base)
		setKitText(
			pad,
			"Status",
			if bottle.Price > 0
				then string.format(LABELS.BottlePrice, Format.Number(bottle.Price))
				else LABELS.BottleFree
		)
		-- the floating label shows only near its pad
		for _, d in ipairs(pad:GetDescendants()) do
			if d:IsA("BillboardGui") then
				d.MaxDistance = cfg.LabelDistance
			end
		end

		local trigger =
			invisibleTrigger(pad, "Trigger", Vector3.new(16, 6, 16), CFrame.new(pos.X, MAP.GroundY + 3, pos.Z))
		tag(trigger, TAGS.BottlePad, { BottleIndex = i })
		pad.Parent = folder
	end
	folder.Parent = plaza
end

local function buildEggStands(plaza: Model)
	local folder = newModel("EggStands")
	local eggModels = ServerStorage:FindFirstChild("EggModels")
	for i, egg in ipairs(Config.Eggs) do
		if egg.Event then
			continue -- event eggs get their stand from the event (HalloweenKit) while it is on
		end
		local pos = PLAZA.EggStands[i]
		if not pos then
			warn(`[MapBuilder] No Config.Map.Plaza.EggStands[{i}] for {egg.Id}`)
			continue
		end
		local stand = newModel("EggStand_" .. egg.Id)
		local base = part(
			stand,
			"Base",
			Vector3.new(14, 2, 14),
			CFrame.new(pos + Vector3.new(0, MAP.GroundY + 1, 0)),
			COLORS.EggStandTrim,
			SOLID
		)
		part(
			stand,
			"Step",
			Vector3.new(11, 1, 11),
			CFrame.new(pos + Vector3.new(0, MAP.GroundY + 2.5, 0)),
			COLORS.EggStand,
			SOLID
		)
		part(
			stand,
			"Pedestal",
			Vector3.new(6, 4, 6),
			CFrame.new(pos + Vector3.new(0, MAP.GroundY + 5, 0)),
			COLORS.EggStandTrim,
			SOLID
		)
		tag(base, TAGS.EggStand, { EggId = egg.Id })

		local top = MAP.GroundY + 7
		local source = eggModels and eggModels:FindFirstChild(egg.Id)
		if source and source:IsA("Model") then
			local display = source:Clone()
			display.Name = "Egg"
			display:ScaleTo(MAP.EggScale)
			placeModel(display, Vector3.new(pos.X, top, pos.Z), 0)
			flagsAll(display, DECOR)
			local _, eggSize = display:GetBoundingBox()
			top += eggSize.Y
			display.Parent = stand
		else
			warn(`[MapBuilder] ServerStorage.EggModels.{egg.Id} is missing (run ModelForge)`)
		end

		local lines = { string.format(LABELS.EggTitle, egg.Name, Format.Number(egg.Price)) }
		local weights = { 1.4 }
		for _, entry in ipairs(egg.Odds) do
			local pet = Config.Pets[entry.Pet]
			table.insert(
				lines,
				string.format(
					LABELS.EggOdds,
					pet and pet.Name or entry.Pet,
					Format.Chance(entry.Chance),
					Format.Percent(pet and pet.Bonus or 0)
				)
			)
			table.insert(weights, 1)
		end
		billboard(base, Vector2.new(13, #lines * 1.6), top - (MAP.GroundY + 1) + #lines * 0.8 + 1, lines, weights)
		stand.Parent = folder
	end
	folder.Parent = plaza
end

local function buildLeaderboards(plaza: Model)
	local folder = newModel("Leaderboards")
	local size = PLAZA.LeaderboardSize
	local legHeight = PLAZA.LeaderboardLegHeight
	for i, boardType in ipairs(Config.Leaderboards.Order) do
		local def = Config.Leaderboards.Boards[boardType]
		local pos = PLAZA.Leaderboards[i]
		if not def or not pos then
			warn(`[MapBuilder] Leaderboard {boardType}: missing Boards entry or Plaza.Leaderboards[{i}]`)
			continue
		end
		local model = newModel("Leaderboard_" .. boardType)
		local center = pos + Vector3.new(0, MAP.GroundY + legHeight + size.Y / 2, 0)
		local cf = CFrame.lookAt(center, center + PLAZA.LeaderboardFacing)
		local board = part(model, "Board", size, cf, COLORS.Leaderboard, SOLID)
		tag(board, TAGS.Leaderboard, { BoardType = boardType })
		for side = -1, 1, 2 do
			part(
				model,
				"Leg",
				Vector3.new(1.5, legHeight + 1, 1.5),
				cf * CFrame.new(side * (size.X / 2 - 2), -size.Y / 2 - legHeight / 2 + 0.5, 0),
				COLORS.LeaderboardLegs,
				SOLID
			)
		end

		local gui = Instance.new("SurfaceGui")
		gui.Name = "Board"
		gui.Face = Enum.NormalId.Front
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 30
		gui.LightInfluence = 0
		gui.Parent = board

		local title = Instance.new("TextLabel")
		title.Name = "Title"
		title.Size = UDim2.fromScale(0.94, 0.11)
		title.Position = UDim2.fromScale(0.03, 0.01)
		title.Text = def.Title
		styleLabel(title)
		title.Parent = gui

		local top = Config.Leaderboards.Top
		local rowHeight = 0.86 / top
		for r = 1, top do
			local row = Instance.new("Frame")
			row.Name = "Row" .. r
			row.BackgroundTransparency = if r % 2 == 0 then 0.85 else 0.92
			row.BackgroundColor3 = Color3.new(1, 1, 1)
			row.BorderSizePixel = 0
			row.Size = UDim2.fromScale(0.94, rowHeight * 0.92)
			row.Position = UDim2.fromScale(0.03, 0.13 + (r - 1) * rowHeight)
			row.Parent = gui
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, STYLE.CornerRadius)
			corner.Parent = row

			local rank = Instance.new("TextLabel")
			rank.Name = "Rank"
			rank.Size = UDim2.fromScale(0.12, 0.8)
			rank.Position = UDim2.fromScale(0.01, 0.1)
			rank.Text = "#" .. r
			styleLabel(rank)
			rank.Parent = row

			local avatar = Instance.new("ImageLabel")
			avatar.Name = "Avatar"
			avatar.BackgroundTransparency = 1
			avatar.Size = UDim2.fromScale(0.1, 0.9)
			avatar.Position = UDim2.fromScale(0.14, 0.05)
			avatar.Image = ""
			avatar.ScaleType = Enum.ScaleType.Fit
			avatar.Parent = row

			local name = Instance.new("TextLabel")
			name.Name = "PlayerName"
			name.Size = UDim2.fromScale(0.44, 0.7)
			name.Position = UDim2.fromScale(0.26, 0.15)
			name.Text = LABELS.LeaderboardEmpty
			name.TextXAlignment = Enum.TextXAlignment.Left
			styleLabel(name)
			name.Parent = row

			local value = Instance.new("TextLabel")
			value.Name = "Value"
			value.Size = UDim2.fromScale(0.28, 0.7)
			value.Position = UDim2.fromScale(0.71, 0.15)
			value.Text = ""
			value.TextXAlignment = Enum.TextXAlignment.Right
			styleLabel(value)
			value.Parent = row
		end
		model.Parent = folder
	end
	folder.Parent = plaza
end

local function buildFountains(plaza: Model)
	local folder = newModel("Fountains")
	local template = kit("FountainTemplate")
	for i, passName in ipairs(Config.FountainOrder) do
		local pass = Config.Passes[passName]
		local pos = PLAZA.Fountains[i]
		if not pass or not pos then
			warn(`[MapBuilder] Fountain {passName}: missing Passes entry or Plaza.Fountains[{i}]`)
			continue
		end
		local display = template:Clone()
		display.Name = "Fountain_" .. passName
		placeModel(display, Vector3.new(pos.X, MAP.GroundY, pos.Z), PLAZA.FountainYaw)
		flagsAll(display, SOLID)
		stripPrompts(display)
		display:SetAttribute("PassName", passName)
		setKitText(display, "Title", pass.Name)
		setKitText(display, "Mult", string.format(LABELS.FountainMult, Format.Mult(pass.FountainMult)))
		setKitText(display, "Status", string.format(LABELS.Price, Format.Comma(pass.Price)))

		local _, size = display:GetBoundingBox()
		local trigger = invisibleTrigger(
			display,
			"Trigger",
			Vector3.new(size.X, 8, size.Z),
			CFrame.new(pos.X, MAP.GroundY + 4, pos.Z)
		)
		tag(trigger, TAGS.FountainDisplay, { PassName = passName })
		display.Parent = folder
	end
	folder.Parent = plaza
end

local function buildTitanStatue(plaza: Model)
	local statue = kit("TitanStatue"):Clone()
	placeModel(statue, Vector3.new(PLAZA.TitanStatue.X, MAP.GroundY, PLAZA.TitanStatue.Z), PLAZA.TitanYaw)
	flagsAll(statue, SOLID)
	stripPrompts(statue)
	setKitText(statue, "TextLabel", LABELS.TitanTitle, 1)
	setKitText(statue, "TextLabel", string.format(LABELS.Price, Format.Comma(Config.Passes.TitanBundle.Price)), 2)
	local bbCF, size = statue:GetBoundingBox()
	local trigger = invisibleTrigger(
		statue,
		"Trigger",
		Vector3.new(size.X, 10, size.Z),
		CFrame.new(bbCF.X, MAP.GroundY + 5, bbCF.Z)
	)
	tag(trigger, TAGS.TitanStatue)
	statue.Parent = plaza
end

local function buildShakeZone(plaza: Model)
	local model = newModel("ShakeZone")
	local pos = PLAZA.SodaMachine + Vector3.new(0, MAP.GroundY, 0)
	local facing = PLAZA.SodaMachineFacing.Unit
	local cf = CFrame.lookAt(pos, pos + facing) -- front of the machine = -Z in this local space
	local red, trim = COLORS.SodaMachine, COLORS.SodaMachineTrim
	local dark = Color3.fromRGB(30, 30, 40)

	-- Machine body (24 x 34 x 14) sitting on the ground
	part(model, "Body", Vector3.new(24, 34, 14), cf * CFrame.new(0, 17, 0), red, SOLID)
	part(model, "Cap", Vector3.new(25, 3, 15), cf * CFrame.new(0, 35.5, 0), trim, SOLID)
	part(model, "Base", Vector3.new(25, 2, 15), cf * CFrame.new(0, 1, 0), trim, SOLID)
	part(
		model,
		"WindowBack",
		Vector3.new(14, 18, 0.4),
		cf * CFrame.new(-3, 19, -7.1),
		Color3.fromRGB(240, 245, 255),
		DECOR
	)
	local window = part(
		model,
		"Window",
		Vector3.new(14, 18, 0.3),
		cf * CFrame.new(-3, 19, -8.5),
		Color3.fromRGB(170, 230, 255),
		DECOR,
		Enum.Material.Glass
	)
	window.Transparency = 0.6
	for side = -1, 1, 2 do
		part(model, "WindowFrame", Vector3.new(0.8, 18.8, 1.8), cf * CFrame.new(-3 + side * 7.2, 19, -7.9), trim, DECOR)
	end
	for side = -1, 1, 2 do
		part(model, "WindowFrame", Vector3.new(15.2, 0.8, 1.8), cf * CFrame.new(-3, 19 + side * 9.2, -7.9), trim, DECOR)
	end
	local canColors = {}
	for _, zone in ipairs(Config.Worlds[1].Zones) do
		table.insert(canColors, zone.Color)
	end
	for row = 0, 2 do
		for col = 0, 3 do
			local color = canColors[(row * 4 + col) % #canColors + 1]
			part(
				model,
				"Can",
				Vector3.new(2, 3.5, 1),
				cf * CFrame.new(-8.4 + col * 3.6, 13 + row * 5.5, -7.8),
				color,
				DECOR
			)
		end
	end
	part(model, "Panel", Vector3.new(5, 14, 0.6), cf * CFrame.new(8.5, 22, -7.2), dark, DECOR)
	for b = 0, 3 do
		part(
			model,
			"Button",
			Vector3.new(2.4, 1.4, 0.4),
			cf * CFrame.new(8.5, 26.5 - b * 2.6, -7.6),
			canColors[b + 1],
			DECOR,
			Enum.Material.Neon
		)
	end
	part(model, "CoinSlot", Vector3.new(1.2, 2.5, 0.4), cf * CFrame.new(8.5, 13, -7.6), Color3.new(0, 0, 0), DECOR)
	part(model, "Dispenser", Vector3.new(14, 5, 0.6), cf * CFrame.new(-3, 5.5, -7.2), dark, DECOR)
	local sign = part(
		model,
		"Sign",
		Vector3.new(22, 5, 0.6),
		cf * CFrame.new(0, 31.4, -7.4),
		Color3.fromRGB(255, 255, 255),
		DECOR
	)
	surfaceText(sign, Enum.NormalId.Front, {
		LABELS.ShakeZoneTitle,
		string.format(
			LABELS.ShakeZone,
			Format.Mult(Config.Shake.ShakeZoneFizzMult),
			Format.Mult(Config.Shake.ShakeZoneXpPerShake / Config.Shake.XpPerShake)
		),
	}, { 1.3, 1 })

	-- Zone volume in front of the machine
	local zoneSize = PLAZA.ShakeZoneSize
	local zoneCenter = pos + facing * (7 + zoneSize.Z / 2 + 1)
	local zoneCF = CFrame.lookAt(zoneCenter, zoneCenter + facing)
	local floor = part(
		model,
		"ZoneFloor",
		Vector3.new(zoneSize.X, 0.2, zoneSize.Z),
		zoneCF + Vector3.new(0, 0.1, 0),
		COLORS.ShakeZoneFloor,
		DECOR
	)
	floor.Transparency = 0.3
	floor.CastShadow = false
	local zone = invisibleTrigger(model, "Zone", zoneSize, zoneCF + Vector3.new(0, zoneSize.Y / 2, 0))
	tag(zone, TAGS.ShakeZone)
	model.Parent = plaza
end

local function buildSpawnPoints(generated: Model)
	local folder = newModel("SpawnPoints")
	for key, name in pairs(Config.SpawnPoints) do
		local cf = PLAZA.SpawnPoints[key]
		if not cf then
			warn(`[MapBuilder] No Config.Map.Plaza.SpawnPoints.{key}`)
			continue
		end
		local marker = part(
			folder,
			name,
			Vector3.new(4, 1, 4),
			cf + Vector3.new(0, MAP.GroundY + 0.5, 0),
			Color3.new(1, 1, 1),
			DECOR
		)
		marker.Transparency = 1
		marker.CastShadow = false
		tag(marker, TAGS.SpawnPoint, { Name = name })
	end
	folder.Parent = generated
end

-- Entry point
function MapBuilder.Build()
	local started = os.clock()
	local map = Workspace:FindFirstChild("Map")
	if not map then
		map = Instance.new("Folder");
		(map :: Folder).Name = "Map"
		(map :: Folder).Parent = Workspace
	end
	local old = (map :: Instance):FindFirstChild("Generated")
	if old then
		old:Destroy()
	end

	local generated = Instance.new("Model")
	generated.Name = "Generated"
	generated.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	generated.Parent = map

	for worldId, world in pairs(Config.Worlds) do
		if world.Built then
			local origin = MAP.LaneOrigins[worldId]
			if origin then
				buildLane(generated, worldId, world, origin)
			else
				warn(`[MapBuilder] World {worldId} is Built but has no Config.Map.LaneOrigins[{worldId}]`)
			end
		end
	end

	local plaza = newModel("Plaza")
	buildBottlePads(plaza)
	buildEggStands(plaza)
	buildLeaderboards(plaza)
	buildFountains(plaza)
	buildTitanStatue(plaza)
	buildShakeZone(plaza)
	plaza.Parent = generated
	task.wait()
	buildSpawnPoints(generated)
	require(script.Parent.LaneProps).Build() -- Lego trees / houses / towers in the flight corridor (a launch breaks them)

	local parts = 0
	for _, d in ipairs(generated:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	local message =
		string.format("[MapBuilder] Built Workspace.Map.Generated: %d parts in %.1fs", parts, os.clock() - started)
	print(message)
	return message
end

return MapBuilder
