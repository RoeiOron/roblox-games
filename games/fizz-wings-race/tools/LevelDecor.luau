--!strict
-- The in-place fixes to the BUILT levels and hubs that came out of the independent
-- review (6.3/10: dark "navy on navy" caves, no landmarks, every hub showing "1 2 3", flat red neon
-- rectangles in the tomb, grey cube stacks under the bed, smooth plastic in the toy room). Nothing has
-- to be rebuilt; every step only touches what still has the old look (safe to re-run). The brighter
-- cave light itself is Config.Lighting.Areas (client AreaLookController).
--   require(game.ServerStorage.Tools.LevelDecor).Run()   -> a report (Edit, Command Bar)
-- Steps:
--   GlobalDigits   the big neon number over each cave mouth in the hubs = the level's Portal Line number (W2 4 5 6, W3 7 8 9)
--   TombLights     Level 6's torch-orange neon light rows -> warm studded bricks (Config.Flight.LevelDecor.TombLight)
--   UnderBedToys   Level 8's grey dust stalactites / stalagmites -> lost toy bricks in toy colours
--   ToyRoomStuds   Level 9's big smooth plastic parts (floor, walls, bed, shelves) -> stud plastic, same physics
--   Strata         the rock bricks of levels and hubs in value bands by height (Caves.Themes.<Theme>.Bands)
--   ColorSwaps     exact colour swaps per level (flat neon light rows -> pale studded bricks, the tomb's strata -> gold)
--   LineLights     a few soft PointLights over each level's race line in its colour
--   ThinCrystals   fewer neon crystals high on the World 1 hub's walls (LevelDecor.ThinCrystals)
--   HubDrips       the hubs' dripstone pieces -> Backups (they read as floating debris)
--   DigitBacks     dark plates behind the hubs' big neon numbers on light walls
--   Pillars        the levels' columns in their own two tones; L8's roof pieces in the roof's colours
--   Plaza          the old plaza's purple rug in sky blue with a white border
--   LaneGantry     a launch gantry (towers, beam, lamps) over the launch lane's pads
--   ToyMobiles     Level 9's ceiling mobile on strings (hub, arms, strings), its cloud rebuilt puffy
--   WallProps      medium themed props against the cave walls along the line (mine frames, mushrooms, fossils, barrels, tomb
--                  sconces, toy blocks, pencils), clear of the rings, the line, the columns and the landmark
--                  plates), beside the flight line in the middle half where it has room and is seen from the line (spot()), or
--                  across the line to fly under (ColaArch); decoration only (no collision, no queries):
--                  Workspace.FlightCourses.<Id>.Landmark

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local CaveShape = require(ReplicatedStorage.Shared.logic.CaveShape)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local K: any = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local LP: any = F.LevelDecor
local WHITE = Color3.new(1, 1, 1)

local LevelDecor = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function key(c: Color3): string
	return string.format(
		"%d,%d,%d",
		math.floor(c.R * 255 + 0.5),
		math.floor(c.G * 255 + 0.5),
		math.floor(c.B * 255 + 0.5)
	)
end

local function courses(): Instance?
	return Workspace:FindFirstChild("FlightCourses")
end

local function backups(name: string): Instance
	local b = ServerStorage:FindFirstChild("Backups")
	if not b then
		local f = Instance.new("Folder")
		f.Name = "Backups"
		f.Parent = ServerStorage
		b = f
	end
	local sub = (b :: Instance):FindFirstChild(name)
	if not sub then
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = b
		sub = f
	end
	return sub :: Instance
end

-- GlobalDigits
function LevelDecor.GlobalDigits(): string
	local root = courses()
	local CaveBuilder: any = require(script.Parent.CaveBuilder)
	local moved, built = 0, 0
	for worldId, world in pairs(F.Worlds) do
		local hub = root and root:FindFirstChild(worldId)
		if not hub or type(world.Platforms) ~= "table" then
			continue
		end
		for i, pl in ipairs(world.Platforms) do
			local num = PortalLayout.NumberOf(pl.Level) or i
			if num == i then
				continue -- World 1: the local and the line number are the same
			end
			local done = hub:FindFirstChild("Digit_" .. num, true)
			if done and done:GetAttribute("LineNumber") then
				continue
			end
			local old = hub:FindFirstChild("Digit_" .. i, true)
			if old and not old:GetAttribute("LineNumber") then
				old.Name = worldId .. "_Digit_" .. i
				old.Parent = backups("LooksPass2_Digits")
				moved += 1
			end
			local face: Vector3 = pl.Face
			local numAt = (pl.Mouth or pl.Pad) + face * 12 + Vector3.new(0, 36, 0)
			CaveBuilder.BigDigit(hub, tostring(num), CFrame.lookAt(numAt, numAt - face), 4, pl.Color)
			local made = hub:FindFirstChild("Digit_" .. num)
			if made then
				made:SetAttribute("LineNumber", true)
				built += 1
			end
		end
	end
	return `GlobalDigits: {built} numbers rebuilt, {moved} old ones -> Backups.LooksPass2_Digits`
end

-- TombLights / UnderBedToys / ToyRoomStuds
function LevelDecor.TombLights(): string
	local root = courses()
	local level = root and root:FindFirstChild("L6")
	if not level then
		return "TombLights: no L6"
	end
	local n = 0
	for _, d in ipairs(level:GetDescendants()) do
		if d:IsA("BasePart") and d.Material == Enum.Material.Neon and key(d.Color) == "140,72,22" then
			d.Material = Enum.Material.Plastic
			d.Color = LP.TombLight
			K.Stud(d)
			n += 1
		end
	end
	return `TombLights: {n} light rows -> studded bricks`
end

function LevelDecor.UnderBedToys(): string
	local root = courses()
	local level = root and root:FindFirstChild("L8")
	if not level then
		return "UnderBedToys: no L8"
	end
	local dust = { ["150,146,160"] = true, ["120,116,134"] = true }
	local rng = Random.new(808)
	local n = 0
	for _, d in ipairs(level:GetDescendants()) do
		if d:IsA("BasePart") and d.Name == "Drip" and dust[key(d.Color)] then
			d.Color = LP.ToyBricks[rng:NextInteger(1, #LP.ToyBricks)]
			K.Stud(d)
			n += 1
		end
	end
	return `UnderBedToys: {n} dust stacks -> toy bricks`
end

function LevelDecor.ToyRoomStuds(): string
	local root = courses()
	local level = root and root:FindFirstChild("L9")
	if not level then
		return "ToyRoomStuds: no L9"
	end
	local phys = PhysicalProperties.new(Enum.Material.SmoothPlastic)
	local n = 0
	for _, d in ipairs(level:GetDescendants()) do
		if
			d:IsA("Part")
			and d.Shape == Enum.PartType.Block
			and d.Material == Enum.Material.SmoothPlastic
			and d.Transparency < 0.3
		then
			local s = d.Size
			if
				math.max(s.X, s.Y, s.Z) >= LP.StudMinSize
				and math.min(s.X, s.Y, s.Z) >= 0.8
				and #d:GetChildren() == 0
			then
				if not d.CustomPhysicalProperties then
					d.CustomPhysicalProperties = phys
				end
				K.Stud(d)
				n += 1
			end
		end
	end
	return `ToyRoomStuds: {n} parts`
end

-- Landmarks
local function deco(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?): Part
	return K.Deco(
		parent,
		{
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = if neon then Enum.Material.Neon else nil,
			CastShadow = not neon,
		}
	)
end

local function cylinder(parent: Instance, name: string, length: number, d: number, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Size = Vector3.new(length, d, d)
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	return p
end

-- every part of a cloned model: decoration only
local function decorate(m: Instance)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") then
			(d :: any).Enabled = false
		end
	end
end

-- big letters on faces of a part (the toy blocks' ABC, FIZZ on the bottles and cans)
local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
local function letters(part: BasePart, text: string, faces: { Enum.NormalId }, color: Color3, pps: number)
	for _, faceId in ipairs(faces) do
		local sg = Instance.new("SurfaceGui")
		sg.Face = faceId
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = pps
		sg.LightInfluence = 0.4
		sg.MaxDistance = 400
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(0.86, 0.8)
		l.Position = UDim2.fromScale(0.07, 0.1)
		l.Font = K.Font
		l.TextScaled = true
		l.Text = text
		l.TextColor3 = color
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.Color = K.Palette.Ink
		st.Parent = l
		l.Parent = sg
		sg.Parent = part
	end
end

-- base: on the floor, -Z (LookVector) = toward the flight line. ctx: height (the size to build to: the cave's half height x Grow,
-- capped by the free height there), free (floor to ceiling there), wall (line to side wall), length (ColaArch: wall to wall)
local BUILD: { [string]: (Model, CFrame, any, any) -> () } = {
	-- L1: a giant green Lego soda bottle leaning toward the line, cap off, pouring a glowing stream onto the cave floor
	BrickBottle = function(m: Model, base: CFrame, spec: any, ctx: any)
		local s = math.clamp(ctx.height / 38, 0.9, 1.3)
		local green, dark, red = rgb(64, 176, 96), rgb(44, 136, 74), rgb(228, 52, 52)
		-- (-X rotation (Tilt): the top leans toward -Z, the line; +Z rotation (Lean): it leans along the line,
		-- toward -X). The lean goes the way you fly
		local lean = math.rad(spec.Lean or 0)
		if ctx.forward then
			lean = if base:VectorToObjectSpace(ctx.forward).X > 0 then -lean else lean
		end
		local axis = base * CFrame.Angles(-math.rad(spec.Tilt or 0), 0, lean)
		local function at(y: number): CFrame
			return axis * CFrame.new(0, y * s, 0)
		end
		deco(m, "Mound", Vector3.new(19, 5, 17) * s, base * CFrame.new(0, 2 * s, 0), rgb(104, 114, 140))
		deco(m, "Body", Vector3.new(12, 18, 12) * s, at(11), green)
		local band = deco(m, "Label", Vector3.new(12.6, 7, 12.6) * s, at(11), WHITE)
		letters(band, "FIZZ", SIDES, red, 6)
		deco(m, "Shoulder", Vector3.new(9, 4, 9) * s, at(22), green)
		deco(m, "Neck", Vector3.new(5, 8, 5) * s, at(28), dark)
		deco(m, "Lip", Vector3.new(6.2, 1.4, 6.2) * s, at(32.7), dark)
		-- the cap lies on the floor beside it
		local _ = red
		-- the pour: from the mouth down to the floor, and a splash of stud bricks where it lands
		local mouth = at(33.6).Position
		local floorY = base.Position.Y + LP.FloorSink
		local len = math.max(2, mouth.Y - floorY)
		deco(
			m,
			"Pour",
			Vector3.new(3 * s, len, 3 * s),
			CFrame.new(mouth.X, floorY + len / 2, mouth.Z),
			rgb(90, 232, 255),
			true
		)
		local foot = CFrame.new(mouth.X, floorY, mouth.Z) * base.Rotation
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.4
			deco(
				m,
				"Splash",
				Vector3.new(3, 1.6, 3) * s,
				foot * CFrame.new(math.cos(a) * 4 * s, 0.8 * s, math.sin(a) * 4 * s) * CFrame.Angles(0, a, 0),
				rgb(150, 236, 255)
			)
		end
	end,
	-- L3: a giant Lego cola bottle wedged across the cave over the line, bottom end in the left wall, cap against the right one:
	-- you fly under it. base = its centre, +X along the bottle (toward the cap), -Z = the way you fly
	ColaArch = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local cola, red, capC = rgb(96, 50, 30), rgb(222, 48, 48), rgb(244, 244, 244)
		local L = ctx.length
		local body = L - 15 -- shoulder 4 + neck 8 + cap 3
		local x0 = -L / 2
		deco(m, "Body", Vector3.new(body, 12, 12), base * CFrame.new(x0 + body / 2, 0, 0), cola)
		local band = deco(
			m,
			"Label",
			Vector3.new(math.min(30, body * 0.42), 12.8, 12.8),
			base * CFrame.new(x0 + body * 0.58, 0, 0),
			red
		)
		letters(band, "FIZZ", { Enum.NormalId.Back, Enum.NormalId.Bottom, Enum.NormalId.Front }, WHITE, 6)
		deco(m, "Shoulder", Vector3.new(4, 9, 9), base * CFrame.new(x0 + body + 2, 0, 0), cola)
		deco(m, "Neck", Vector3.new(8, 5, 5), base * CFrame.new(x0 + body + 8, 0, 0), cola)
		deco(m, "Cap", Vector3.new(3, 6.6, 6.6), base * CFrame.new(x0 + body + 13.5, 0, 0), capC)
		-- fizz bubbles leaking from under the cap
		for k = 1, 4 do
			deco(
				m,
				"Bubble",
				Vector3.new(1.6, 1.6, 1.6) * (1 + k * 0.2),
				base * CFrame.new(x0 + body + 12 - k * 1.5, -5 - k * 3.2, (k % 2) * 2 - 1),
				rgb(236, 250, 255)
			)
		end
	end,
	-- L4: two giant Lego soda cans (red, a white FIZZ band, silver rims and a pull tab): one standing, one
	-- on its side. Pixel-round
	BrickCan = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local s = math.clamp(ctx.height / 36, 0.9, 1.25)
		local red, silver = rgb(222, 44, 44), rgb(204, 210, 220)
		-- one round layer: strips 2 studs deep across the can, from y0 up h (cf = the can's bottom centre, Y = its axis)
		local function layer(cf: CFrame, r: number, y0: number, h: number, color: Color3, name: string): { BasePart }
			local parts: { BasePart } = {}
			local n = math.max(3, math.floor(r + 0.5))
			local w = 2 * r / n
			for i = 0, n - 1 do
				local z = -r + w * (i + 0.5)
				local half = math.sqrt(math.max(0, r * r - z * z))
				table.insert(
					parts,
					deco(m, name, Vector3.new(half * 2, h, w), cf * CFrame.new(0, y0 + h / 2, z), color)
				)
			end
			return parts
		end
		local function can(cf: CFrame, k: number)
			local r, h = 8 * k, 24 * k
			local rim = 1.2 * k
			layer(cf, r * 0.94, 0, rim, silver, "Rim")
			layer(cf, r, rim, h * 0.3 - rim, red, "Can")
			local band = layer(cf, r + 0.3, h * 0.3, h * 0.36, WHITE, "Label")
			layer(cf, r, h * 0.66, h * 0.34 - rim, red, "Can")
			layer(cf, r * 0.94, h - rim, rim, silver, "Rim")
			-- the label's front-most and back-most strips carry the word (flat faces toward the line and away from
			-- it) a flat label plate in front of the band
			local plate =
				deco(m, "LabelPlate", Vector3.new(r * 1.1, h * 0.3, 0.4), cf * CFrame.new(0, h * 0.48, -r - 0.5), WHITE)
			letters(plate, "FIZZ", { Enum.NormalId.Front }, red, 6)
			local _ = band
			deco(m, "Tab", Vector3.new(3, 0.6, 4.4) * k, cf * CFrame.new(0, h + 0.3 * k, -r * 0.35), silver)
		end
		can(base * CFrame.new(-5 * s, LP.FloorSink, 2 * s), s)
		-- the second can lies on its side (its axis across the line), resting on the floor
		local k2 = s * 0.72
		can(
			base
				* CFrame.new(17 * s, LP.FloorSink + 8 * k2, -6 * s)
				* CFrame.Angles(0, 0, math.rad(90))
				* CFrame.new(0, -12 * k2, 0),
			k2
		)
	end,
	-- L6: a stepped sandstone pyramid (6 tiers) with a gold cap, a gold-framed dark doorway facing the line and a blue band
	Pyramid = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local B = math.clamp(ctx.height * 0.95, 32, 2 * (ctx.foot or 20)) -- base side
		local th = B / 7 -- tier height
		-- white limestone casing, a gold cap
		local sandA, sandB, gold, blue = rgb(248, 242, 224), rgb(232, 224, 200), rgb(255, 205, 50), rgb(40, 96, 190)
		for i = 0, 5 do
			local side = B * (1 - i / 7)
			local deep = if i == 0 then 4 else 0
			deco(
				m,
				"Tier",
				Vector3.new(side, th + deep, side),
				base * CFrame.new(0, LP.FloorSink + th * (i + 0.5) - deep / 2, 0),
				if i == 0 then rgb(214, 186, 132) elseif i % 2 == 0 then sandA else sandB
			)
		end
		deco(m, "Cap", Vector3.new(B / 7, th * 1.3, B / 7), base * CFrame.new(0, LP.FloorSink + th * 6.65, 0), gold)
		local front = -B / 2 - 0.3
		deco(
			m,
			"Door",
			Vector3.new(B * 0.17, th * 1.7, 1),
			base * CFrame.new(0, LP.FloorSink + th * 0.85, front),
			rgb(56, 38, 26)
		)
		deco(
			m,
			"DoorFrame",
			Vector3.new(B * 0.25, th * 0.4, 1.4),
			base * CFrame.new(0, LP.FloorSink + th * 1.9, front - 0.1),
			gold
		)
		for sx = -1, 1, 2 do
			deco(
				m,
				"DoorPost",
				Vector3.new(th * 0.4, th * 1.7, 1.4),
				base * CFrame.new(sx * B * 0.105, LP.FloorSink + th * 0.85, front - 0.1),
				gold
			)
		end
		-- a band of blue / gold blocks round the second tier, on all four sides
		local side2 = B * (1 - 1 / 7)
		for f = 0, 3 do
			local face = base * CFrame.Angles(0, f * math.pi / 2, 0)
			for k = 0, 5 do
				deco(
					m,
					"Glyph",
					Vector3.new(side2 / 7, th * 0.4, 1),
					face
						* CFrame.new(
							-side2 / 2 + side2 / 7 * (k + 0.5) + side2 / 14,
							LP.FloorSink + th * 1.5,
							-side2 / 2 - 0.4
						),
					if k % 2 == 0 then blue else gold
				)
			end
		end
	end,
	Bottle = function(m: Model, base: CFrame, spec: any, _ctx: any)
		local src = ServerStorage:FindFirstChild("BottleModels")
		local template = src and src:FindFirstChild(spec.Model)
		if not (template and template:IsA("Model")) then
			return
		end
		local b = template:Clone()
		decorate(b)
		b:ScaleTo(spec.Scale)
		local box, size = b:GetBoundingBox()
		local fromPivot = b:GetPivot():ToObjectSpace(box) -- where the box centre sits relative to the model's pivot
		-- stand it on its base, tilt it (+Z = away from the flight line; Yaw 90 = along the line), sink the bottom fifth
		local tilt = math.rad(spec.Tilt)
		local up = size.Y / 2 - size.Y * 0.2
		local centre = base
			* CFrame.Angles(0, math.rad(spec.Yaw or 0), 0)
			* CFrame.new(0, 0, 3)
			* CFrame.Angles(tilt, 0, 0)
			* CFrame.new(0, up, 0)
		b:PivotTo(centre * fromPivot:Inverse())
		b.Parent = m
		-- a puddle of soda + a few crystals of foam round the foot
		deco(
			m,
			"Puddle",
			Vector3.new(size.X * 2.6, 0.4, size.X * 2.2),
			base * CFrame.new(0, 0.2 + LP.FloorSink, -1),
			rgb(120, 200, 255)
		)
		for k = -1, 1, 2 do
			deco(
				m,
				"Foam",
				Vector3.new(2.4, 2.4, 2.4),
				base * CFrame.new(k * size.X * 0.9, 1.2 + LP.FloorSink, -2) * CFrame.Angles(0, 0.4 * k, 0),
				WHITE
			)
		end
	end,
	Crystals = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local height: number = ctx.height
		local colors = { rgb(90, 232, 255), rgb(196, 110, 255), rgb(255, 120, 220) }
		local rng = Random.new(2)
		deco(m, "Rock", Vector3.new(24, 4, 16), base * CFrame.new(0, 2, 0), rgb(88, 96, 126))
		for k = 1, 6 do
			local h = math.clamp(height * rng:NextNumber(0.35, 0.8), 10, 46)
			local w = h * 0.18 + 1.5
			local at = base
				* CFrame.new(rng:NextNumber(-7, 7), 3 + h / 2 - 1, rng:NextNumber(-4, 4))
				* CFrame.Angles(rng:NextNumber(-0.35, 0.35), rng:NextNumber(0, 3), rng:NextNumber(-0.35, 0.35))
			local color = colors[(k - 1) % #colors + 1]
			-- a see-through Lego "trans" crystal with a pointed tip round a thin glowing core
			K.Deco(
				m,
				{
					Name = "Crystal",
					Size = Vector3.new(w, h, w),
					CFrame = at,
					Color = color,
					Material = Enum.Material.Glass,
					Transparency = LP.CrystalGlass,
				}
			)
			K.Deco(
				m,
				{
					Name = "Tip",
					Size = Vector3.new(w, w, w) * 0.72,
					CFrame = at * CFrame.new(0, h / 2, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)),
					Color = color,
					Material = Enum.Material.Glass,
					Transparency = LP.CrystalGlass,
				}
			)
			deco(m, "Core", Vector3.new(w * 0.3, h * 0.8, w * 0.3), at, color, true)
		end
	end,
	Cactus = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local height: number = ctx.height
		local green, dark = rgb(84, 170, 72), rgb(64, 140, 56)
		local h = math.clamp(height * 1.15, 30, 64)
		local t = h / 4.6 -- trunk width
		deco(m, "Trunk", Vector3.new(t, h, t), base * CFrame.new(0, h / 2, 0), green)
		for s = -1, 1, 2 do
			deco(m, "Arm", Vector3.new(t * 1.2, t * 0.66, t * 0.66), base * CFrame.new(s * t * 0.9, h * 0.45, 0), dark)
			deco(
				m,
				"Arm",
				Vector3.new(t * 0.66, h * 0.35, t * 0.66),
				base * CFrame.new(s * t * 1.3, h * 0.45 + h * 0.175 - t * 0.3, 0),
				green
			)
		end
		deco(
			m,
			"Flower",
			Vector3.new(t * 0.5, t * 0.35, t * 0.5),
			base * CFrame.new(0, h + t * 0.17, 0),
			rgb(255, 120, 160)
		)
		for k = 0, 3 do -- spines
			deco(
				m,
				"Spine",
				Vector3.new(0.5, 0.5, 1.6),
				base * CFrame.new((k - 1.5) * t * 0.25, h * (0.25 + 0.15 * k), -t / 2 - 0.6),
				rgb(250, 240, 200)
			)
		end
		deco(m, "Sand", Vector3.new(t * 2.6, 2, t * 2), base * CFrame.new(0, 1, 0), rgb(236, 210, 150))
	end,
	Sarcophagus = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local height: number = ctx.height
		local gold, blue, face = rgb(240, 190, 60), rgb(40, 90, 180), rgb(214, 170, 110)
		local h = math.clamp(height * 0.75, 22, 44)
		local w = h * 0.36
		local cf = base * CFrame.new(0, h / 2, 0)
		deco(m, "Body", Vector3.new(w, h, w * 0.6), cf, gold)
		deco(m, "Head", Vector3.new(w * 1.1, h * 0.26, w * 0.66), cf * CFrame.new(0, h * 0.3, 0), blue)
		deco(m, "Face", Vector3.new(w * 0.6, h * 0.18, 0.6), cf * CFrame.new(0, h * 0.3, -w * 0.33 - 0.2), face)
		for s = -1, 1, 2 do
			deco(
				m,
				"Eye",
				Vector3.new(w * 0.12, w * 0.07, 0.4),
				cf * CFrame.new(s * w * 0.13, h * 0.33, -w * 0.33 - 0.5),
				rgb(30, 26, 36)
			)
		end
		for k = 0, 3 do -- striped body
			deco(
				m,
				"Stripe",
				Vector3.new(w + 0.2, h * 0.04, w * 0.6 + 0.2),
				cf * CFrame.new(0, -h * 0.1 - k * h * 0.09, 0),
				blue
			)
		end
		deco(
			m,
			"Arms",
			Vector3.new(w * 0.9, h * 0.08, 0.8),
			cf * CFrame.new(0, h * 0.08, -w * 0.3 - 0.3) * CFrame.Angles(0, 0, 0.35),
			blue
		)
		deco(
			m,
			"Arms",
			Vector3.new(w * 0.9, h * 0.08, 0.8),
			cf * CFrame.new(0, h * 0.08, -w * 0.3 - 0.4) * CFrame.Angles(0, 0, -0.35),
			gold
		)
		deco(m, "Plinth", Vector3.new(w * 1.8, 2, w * 1.4), base * CFrame.new(0, 1, 0), rgb(198, 160, 100))
	end,
	-- L7: a tower of four big toy blocks (red / blue / yellow / green, white letters A B C D), each turned
	-- a bit against the one below
	Blocks = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local u = math.clamp(math.min(ctx.free * 0.21, ctx.height / 2.6), 11, 17) -- one block's side
		-- the bottom block stands on the highest floor under its corners (on the stepped floor one sank in)
		local y0 = -math.huge
		for _, c in ipairs({ { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { 0, 0 } }) do
			local p = (base * CFrame.new(c[1] * u * 0.45, 0, c[2] * u * 0.45)).Position
			y0 = math.max(y0, ctx.ground(p) - base.Position.Y)
		end
		local specs: { { Letter: string, Color: Color3, Turn: number } } = {
			{ Letter = "A", Color = rgb(228, 52, 52), Turn = 0.12 },
			{ Letter = "B", Color = rgb(40, 104, 230), Turn = -0.2 },
			{ Letter = "C", Color = rgb(255, 196, 24), Turn = 0.28 },
			{ Letter = "D", Color = rgb(70, 190, 90), Turn = -0.1 },
		}
		for i, b in ipairs(specs) do
			local at = base * CFrame.new((i % 2 - 0.5) * u * 0.08, y0 + u * (i - 0.5), 0) * CFrame.Angles(0, b.Turn, 0)
			local cube = deco(m, "Block", Vector3.new(u, u, u), at, b.Color)
			letters(cube, b.Letter, SIDES, WHITE, 12)
		end
	end,
	-- L3 (Dripstone Deep): a giant cola bottle hanging upside down from the roof like a dripstone, its open mouth dripping a
	-- glowing stream of cola into a puddle on the floor. base = on the floor under it (ctx.free = floor to roof)
	HangingBottle = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local cola, red, glow = rgb(96, 50, 30), rgb(222, 48, 48), rgb(255, 150, 60)
		local s = math.clamp((ctx.free - 16) / 34, 0.7, 1.5)
		local roof = base * CFrame.new(0, LP.FloorSink + ctx.free + 3, 0) -- 3 studs into the rock
		local function at(y: number): CFrame -- y = studs below the roof (scaled)
			return roof * CFrame.new(0, -y * s, 0)
		end
		deco(m, "Body", Vector3.new(12, 20, 12) * s, at(10), cola)
		local band = deco(m, "Label", Vector3.new(12.6, 7, 12.6) * s, at(11), red)
		-- (the letters are upside down on an upside-down bottle: the label reads FIZZ the right way up seen from the line)
		letters(band, "FIZZ", SIDES, WHITE, 6)
		deco(m, "Shoulder", Vector3.new(9, 4, 9) * s, at(22), cola)
		deco(m, "Neck", Vector3.new(5, 8, 5) * s, at(28), cola)
		deco(m, "Lip", Vector3.new(6.2, 1.4, 6.2) * s, at(32.7), red)
		local mouth = at(33.6).Position
		local floorY = base.Position.Y + LP.FloorSink
		local len = math.max(2, mouth.Y - floorY)
		deco(
			m,
			"Drip",
			Vector3.new(2.2, len, 2.2) * Vector3.new(s, 1, s),
			CFrame.new(mouth.X, floorY + len / 2, mouth.Z),
			glow,
			true
		)
		deco(
			m,
			"Puddle",
			Vector3.new(16, 0.6, 14) * Vector3.new(s, 1, s),
			base * CFrame.new(0, LP.FloorSink + 0.3, 0),
			rgb(130, 70, 36)
		)
		for k = 0, 3 do
			local a = k * math.pi / 2 + 0.6
			deco(
				m,
				"Splash",
				Vector3.new(2.4, 1.4, 2.4) * s,
				base * CFrame.new(math.cos(a) * 4 * s, LP.FloorSink + 0.9, math.sin(a) * 4 * s) * CFrame.Angles(0, a, 0),
				rgb(255, 196, 120)
			)
		end
	end,
	-- L8: a giant striped sock standing under the bed like the sock icon (striped leg, blue heel and toe,
	-- the foot along the line) and a giant blue toy brick, as big as the room under the bed lets them be
	Sock = function(m: Model, base: CFrame, _spec: any, ctx: any)
		local red, white, blue = rgb(228, 72, 72), rgb(250, 246, 236), rgb(56, 120, 224)
		local k = math.clamp(math.min(ctx.height / 14, (ctx.free - 4) / 25), 1.3, 2.2)
		local y = LP.FloorSink
		for i = 0, 4 do -- the leg: 5 stripes standing
			deco(
				m,
				"Sock",
				Vector3.new(6, 3.6, 6) * k,
				base * CFrame.new(-4 * k, y + (6 + (i + 0.5) * 3.6) * k, 0),
				if i % 2 == 0 then red else white
			)
		end
		deco(m, "Cuff", Vector3.new(6.6, 1.6, 6.6) * k, base * CFrame.new(-4 * k, y + 24.8 * k, 0), white)
		deco(m, "Heel", Vector3.new(6, 6, 6) * k, base * CFrame.new(-4 * k, y + 3 * k, 0), blue)
		deco(m, "Foot", Vector3.new(8, 5.4, 6) * k, base * CFrame.new(3 * k, y + 2.7 * k, 0), white)
		deco(m, "Stripe", Vector3.new(2, 5.6, 6.2) * k, base * CFrame.new(3 * k, y + 2.8 * k, 0), red)
		deco(m, "Toe", Vector3.new(4, 5, 5.6) * k, base * CFrame.new(9 * k, y + 2.5 * k, 0), blue)
		local brick = base * CFrame.new(2 * k, y, 9 * k) * CFrame.Angles(0, 0.3, 0)
		deco(m, "Brick", Vector3.new(16, 6, 8) * k, brick * CFrame.new(0, 3 * k, 0), rgb(72, 132, 232))
		for i = 0, 3 do
			for j = 0, 1 do
				cylinder(
					m,
					"Stud",
					1.4 * k,
					3 * k,
					brick * CFrame.new((-6 + i * 4) * k, 6.7 * k, (-2 + j * 4) * k) * CFrame.Angles(0, 0, math.pi / 2),
					rgb(72, 132, 232)
				)
			end
		end
	end,
}

-- rays into a level's rock (and its pillars / dripstone for the view checks)
local function rayInto(level: Instance, withObstacles: boolean): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list: { Instance } = { level:FindFirstChild("Rock") or level }
	local ob = level:FindFirstChild("Obstacles")
	if withObstacles and ob then
		table.insert(list, ob)
	end
	params.FilterDescendantsInstances = list
	return params
end

type Spot = { score: number, d: number, side: number, wall: number, r: number }

-- the best spot beside the line for a landmark with this footprint radius: the middle 25-75 % of the
-- level, under a roof, on the side with room for it (its near edge LineGap from the line, its back
-- short of the wall), not on the side of rings close by, and seen from the line 60 and 30 studs before
-- it with nothing (rock, pillar) in between the tall decoration in a level (dripstone columns,
-- pillars): rays do not see it (no queries), so it is listed once and tested by its distance from the
-- footprint / the line of sight
type Column = { x: number, z: number, lo: number, hi: number, r: number }
local function columnsOf(level: Instance): { Column }
	local out: { Column } = {}
	for _, name in ipairs({ "Deco", "Obstacles" }) do
		local f = level:FindFirstChild(name)
		local list: { Instance } = if f then f:GetDescendants() else {}
		for _, d in ipairs(list) do
			if d:IsA("BasePart") then
				local pos, size = d.Position, d.Size
				if size.Y >= 4 and d.Transparency < 0.5 then
					table.insert(
						out,
						{
							x = pos.X,
							z = pos.Z,
							lo = pos.Y - size.Y / 2,
							hi = pos.Y + size.Y / 2,
							r = math.max(size.X, size.Z) / 2,
						}
					)
				end
			end
		end
	end
	return out
end

-- does a column stand within pad of the segment a-b (seen from above, where their heights overlap)?
local function columnNear(cols: { Column }, a: Vector3, b: Vector3, pad: number): boolean
	local dx, dz = b.X - a.X, b.Z - a.Z
	local len2 = dx * dx + dz * dz
	local ylo, yhi = math.min(a.Y, b.Y) - 4, math.max(a.Y, b.Y) + 4
	for _, c in ipairs(cols) do
		if c.hi >= ylo and c.lo <= yhi then
			local t = if len2 > 0 then math.clamp(((c.x - a.X) * dx + (c.z - a.Z) * dz) / len2, 0, 1) else 0
			local ex, ez = c.x - (a.X + dx * t), c.z - (a.Z + dz * t)
			if math.sqrt(ex * ex + ez * ez) < c.r + pad then
				return true
			end
		end
	end
	return false
end

local function spots(course: any, path: any, level: Instance, foot: number): { Spot }
	local cave = course.Cave
	local L = path.Length
	local rock, view = rayInto(level, false), rayInto(level, true)
	local cols = columnsOf(level)
	local list: { Spot } = {}
	local d = L * 0.25
	while d <= L * 0.75 do
		if not CaveShape.IsOpen(cave, d) then
			local W, H = CaveShape.Size(cave, d)
			local floorY = -(cave.Floor or 0.72) * H
			local frame = path:CF(0, 0, d)
			for _, side in ipairs({ -1, 1 }) do
				local origin = (frame * CFrame.new(0, floorY + 10, 0)).Position
				local hit = Workspace:Raycast(origin, frame.RightVector * side * W * 1.4, rock)
				local wall = if hit then (hit.Position - origin).Magnitude else W
				local r = math.min(wall - foot - 1, math.max(LP.MinOut, foot + LP.LineGap))
				if r >= foot + 6 then
					local penalty = 0
					for _, ring in ipairs(course.Rings or {}) do
						if math.abs(ring[3] - d) < 45 and ring[1] * side > 4 then
							penalty += 30
						end
					end
					local target = (frame * CFrame.new(side * r, floorY + math.min(H, 18), 0)).Position
					local foot0 = (frame * CFrame.new(side * r, floorY + 2, 0)).Position
					if columnNear(cols, foot0, foot0 + Vector3.new(0, 26, 0), foot + 2) then
						penalty += 200 -- a column stands where the landmark would
					end
					for _, back in ipairs({ 60, 30 }) do
						local eye = path:CF(0, 4, math.max(0, d - back)).Position
						local h = Workspace:Raycast(eye, target - eye, view)
						if h and (h.Position - target).Magnitude > foot + 2 then
							penalty += 40
						end
						if columnNear(cols, eye, target, 1) then
							penalty += 40
						end
					end
					local score = math.min(wall - foot, LP.LineGap + foot * 2) + H - penalty
					table.insert(list, { score = score, d = d, side = side, wall = wall, r = r })
				end
			end
		end
		d += 20
	end
	table.sort(list, function(x: Spot, y: Spot): boolean
		return x.score > y.score
	end)
	return list
end

-- distance from a point to a part's box
local function pointToBox(p: Vector3, cf: CFrame, size: Vector3): number
	local q = cf:PointToObjectSpace(p)
	local dx = math.max(math.abs(q.X) - size.X / 2, 0)
	local dy = math.max(math.abs(q.Y) - size.Y / 2, 0)
	local dz = math.max(math.abs(q.Z) - size.Z / 2, 0)
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- does a built landmark keep clear of every ring (+ RingClear past its radius) and of the flight line near it (LineClear)?
local function clearOf(m: Model, course: any, path: any, d: number, level: Instance?): (boolean, string)
	local parts: { BasePart } = {}
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
		end
	end
	local function near(p: Vector3, r: number): boolean
		for _, part in ipairs(parts) do
			if pointToBox(p, part.CFrame, part.Size) < r then
				return true
			end
		end
		return false
	end
	for _, set in ipairs({
		{ course.Rings or {}, course.RingRadius or 7 },
		{ course.BoostRings or {}, course.BoostRingRadius or 8 },
	}) do
		local radius: number = set[2]
		for _, ring in ipairs(set[1]) do
			if
				math.abs(ring[3] - d) < 140 and near(path:CF(ring[1], ring[2], ring[3]).Position, radius + LP.RingClear)
			then
				return false, `ring at D {ring[3]}`
			end
		end
	end
	local dd = d - 70
	while dd <= d + 70 do
		if near(path:CF(0, 0, math.max(0, dd)).Position, LP.LineClear) then
			return false, `line at D {dd}`
		end
		dd += 5
	end
	if level then
		local cf, size = m:GetBoundingBox()
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Include
		op.FilterDescendantsInstances = { level }
		for _, p in ipairs(Workspace:GetPartBoundsInBox(cf, size, op)) do
			if p.Material == Enum.Material.Neon and p.Transparency < 0.5 then
				return false, "neon floor"
			end
		end
	end
	return true, ""
end

type Arch = { score: number, d: number, y: number, wl: number, wr: number }

-- ColaArch: a spot in the middle of the level with no ring within ArchRingGap studs (rings come every ~58), a roof high enough,
-- and side walls 30 .. ArchMaxSpan apart at the bottle's height (the bottle hangs ArchY x the half height above the line)
local function archSpot(course: any, path: any, level: Instance): Arch?
	local cave = course.Cave
	local L = path.Length
	local rock = rayInto(level, false)
	local best: Arch? = nil
	local d = L * 0.3
	while d <= L * 0.75 do
		local _, H = CaveShape.Size(cave, d)
		local clear = H >= 22 and not CaveShape.IsOpen(cave, d)
		for _, ring in ipairs(course.Rings or {}) do
			if math.abs(ring[3] - d) < LP.ArchRingGap then
				clear = false
			end
		end
		if clear then
			local y = math.clamp(H * LP.ArchY, 12, H - 9)
			local frame = path:CF(0, y, d)
			local o = frame.Position
			local hl = Workspace:Raycast(o, -frame.RightVector * 160, rock)
			local hr = Workspace:Raycast(o, frame.RightVector * 160, rock)
			local up = Workspace:Raycast(o, frame.UpVector * 120, rock)
			if hl and hr and up and (up.Position - o).Magnitude >= 8 then
				local wl, wr = (hl.Position - o).Magnitude, (hr.Position - o).Magnitude
				local span = wl + wr
				if span >= 30 and span <= LP.ArchMaxSpan then
					local score = -math.abs(span - 64)
					if best == nil or score > (best :: Arch).score then
						best = { score = score, d = d, y = y, wl = wl, wr = wr }
					end
				end
			end
		end
		d += 4
	end
	return best
end

function LevelDecor.Landmarks(): string
	local root = courses()
	local out = {}
	for id, spec in pairs(LP.Landmarks) do
		local course = F.Courses[id]
		local level = root and root:FindFirstChild(id)
		if not (course and course.Cave and course.Path and level) then
			continue
		end
		local old = level:FindFirstChild("Landmark")
		if old then
			old:Destroy()
		end
		local build = BUILD[spec.Kind]
		if not build then
			continue
		end
		local path = FlightPath.For(course)
		local m = Instance.new("Model")
		m.Name = "Landmark"
		m:SetAttribute("Kind", spec.Kind)
		local where: string
		if spec.Kind == "ColaArch" then
			local a = archSpot(course, path, level)
			if not a then
				table.insert(out, `{id} ColaArch: no spot`)
				continue
			end
			local arch = a :: Arch
			-- bottom end 3 studs into the left wall, cap against the right one
			local base = path:CF((arch.wr - arch.wl - 3) / 2, arch.y, arch.d)
			build(m, base, spec, { length = arch.wl + arch.wr + 3, height = 0, free = 0, wall = 0 })
			where = `D {arch.d} y {math.floor(arch.y)} span {math.floor(arch.wl + arch.wr)}`
		else
			-- the best spots first; each one is built and kept only if it is clear of the rings and the line
			local foot: number = spec.Foot or 12
			local rock = rayInto(level, false)
			local tried, why = 0, "no spot"
			where = ""
			for _, s in ipairs(spots(course, path, level, foot)) do
				tried += 1
				if tried > LP.MaxTries then
					break
				end
				local _, H = CaveShape.Size(course.Cave, s.d)
				local frame = path:CF(0, 0, s.d)
				local floorY = -(course.Cave.Floor or 0.72) * H
				local top = (frame * CFrame.new(s.side * s.r, floorY + 20, 0)).Position
				local down = Workspace:Raycast(top, Vector3.new(0, -H * 1.5, 0), rock)
				local floorP = if down then down.Position else (frame * CFrame.new(s.side * s.r, floorY, 0)).Position
				local up = Workspace:Raycast(floorP + Vector3.new(0, 1, 0), Vector3.new(0, H * 3, 0), rock)
				local free = if up then up.Position.Y - floorP.Y else H * 2
				local at = floorP - Vector3.new(0, LP.FloorSink, 0)
				local toward = frame.Position - frame.RightVector * s.side * 10
				local base = CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z))
				-- ground(p): the floor's height under a world point (the floor is stepped: each piece can stand on its own block)
				local function ground(p: Vector3): number
					local g = Workspace:Raycast(p + Vector3.new(0, 20, 0), Vector3.new(0, -60, 0), rock)
					return if g then g.Position.Y else floorP.Y
				end
				m:ClearAllChildren()
				local forward = (path:CF(0, 0, s.d + 1).Position - frame.Position).Unit -- the way you fly here
				build(
					m,
					base,
					spec,
					{
						height = math.min(H * LP.Grow, free - 4),
						free = free,
						wall = s.wall,
						foot = foot,
						ground = ground,
						forward = forward,
					}
				)
				local ok, reason = clearOf(m, course, path, s.d, level)
				if ok then
					where = `D {s.d} side {s.side} r {math.floor(s.r)} of wall {math.floor(s.wall)}, free {math.floor(
						free
					)}, try {tried}`
					break
				end
				why = reason
			end
			if where == "" then
				m:ClearAllChildren()
				table.insert(out, `{id} {spec.Kind}: no clear spot ({why})`)
				continue
			end
		end
		local parts = 0
		for _, p in ipairs(m:GetDescendants()) do
			if p:IsA("BasePart") then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				parts += 1
			end
		end
		m.Parent = level
		table.insert(out, `{id} {spec.Kind} at {where} ({parts} parts)`)
	end
	table.sort(out)
	return "Landmarks: " .. table.concat(out, ", ")
end

-- Strata: the rock bricks of every level and hub get three value bands by their height in the cave
-- (Config.Flight.Caves.Themes.<Theme>.Bands: darker at the floor, light under the roof, two shades
-- each in big noise patches, a broken accent line at mid height). Only bricks in the theme's Rock
-- colours change: light rows, streams, strata bands, tomb lights and toy bricks keep theirs. The first
-- run stores each brick's original colour (attribute RockColor), so it can be re-run with other bands.
-- Hubs with their own zone palette (W3: theme.Hub) are left alone.
local function bandColour(B: any, yr: number, topYr: number, size: Vector3, p: Vector3): Color3
	local shade = if math.noise(p.X / 48, p.Y / 48, p.Z / 48 + 3.3) > 0 then 1 else 2
	if topYr < B.FloorTop then
		return B.Floor[shade]
	elseif yr < B.BaseTo then
		return B.Base[shade]
	elseif yr < B.MidTo then
		local at = B.AccentAt
		if
			B.Accent
			and at
			and yr > at[1]
			and yr < at[2]
			and size.Y <= 12
			and math.noise(p.X / 30, p.Z / 30, 7.7) > -0.2
		then
			return B.Accent
		end
		return B.Mid[shade]
	end
	return B.Top[shade]
end

-- recolour one Rock model; height(p, size) -> (yr of the brick's centre, yr of its top), 0 = floor, 1 = roof
local function strataRock(rock: Instance, th: any, bands: any, height: (Vector3, Vector3) -> (number, number)): number
	local palette: { [string]: boolean } = {}
	for _, c in ipairs(th.Rock) do
		palette[key(c)] = true
	end
	local n = 0
	for _, part in ipairs(rock:GetDescendants()) do
		if part:IsA("BasePart") and part.Material ~= Enum.Material.Neon then
			if part:GetAttribute("RockColor") == nil then
				if not palette[key(part.Color)] then
					continue
				end
				part:SetAttribute("RockColor", part.Color)
			end
			local yr, topYr = height(part.Position, part.Size)
			local c = bandColour(bands, yr, topYr, part.Size, part.Position)
			local VR = LP.ValueRamp
			if VR then
				c = K.Shade(c, VR.Floor + (VR.Roof - VR.Floor) * math.clamp(yr, 0, 1))
			end
			part.Color = c
			n += 1
			if n % 800 == 0 then
				task.wait()
			end
		end
	end
	return n
end

function LevelDecor.Strata(): string
	local root = courses()
	if not root then
		return "Strata: no FlightCourses"
	end
	local CV = F.Caves
	local out = {}
	for id, course in pairs(F.Courses) do
		local cave = course.Cave
		local th = cave and CV.Themes[cave.Theme]
		local level = root:FindFirstChild(id)
		local rock = level and level:FindFirstChild("Rock")
		local bands = (LP.LevelBands and LP.LevelBands[id]) or (th and th.Bands) -- (round D: every level its own palette)
		if not (th and bands and rock and course.Path) then
			continue
		end
		local path = FlightPath.For(course)
		local n = strataRock(rock, th, bands, function(p: Vector3, size: Vector3): (number, number)
			local l = path:Local(p)
			local _, H = CaveShape.Size(cave, math.clamp(l.Z, 0, path.Length))
			local floorY = -(cave.Floor or 0.72) * H
			local span = H - floorY
			return (l.Y - floorY) / span, (l.Y + size.Y / 2 - floorY) / span
		end)
		table.insert(out, `{id} {n}`)
	end
	for wid, world in pairs(F.Worlds) do
		local th = CV.Themes[world.Theme]
		local hub = root:FindFirstChild(wid)
		local rock = hub and hub:FindFirstChild("Rock")
		if not (th and th.Bands and not th.Hub and rock) then
			continue
		end
		local floorY: number = world.FloorY
		local span = world.Center.Y + world.Half.Y - floorY
		local n = strataRock(rock, th, th.Bands, function(p: Vector3, size: Vector3): (number, number)
			return (p.Y - floorY) / span, (p.Y + size.Y / 2 - floorY) / span
		end)
		table.insert(out, `{wid} {n}`)
	end
	table.sort(out)
	return "Strata: " .. table.concat(out, ", ") .. " bricks"
end

-- Round D: ColorSwaps, LineLights, HubDrips, DigitBacks
-- exact colour swaps in a level's rock and decoration (LevelDecor.ColorSwaps); the old colour +
-- material stay in attributes SwapFrom / SwapNeon on the first swap, so a re-run (or other targets)
-- works
function LevelDecor.ColorSwaps(): string
	local root = courses()
	local out = {}
	for id, swaps in pairs(LP.ColorSwaps or {}) do
		local level = root and root:FindFirstChild(id)
		if not level then
			continue
		end
		local n = 0
		for _, part in ipairs(level:GetDescendants()) do
			if part:IsA("BasePart") and not part:FindFirstAncestor("Landmark") then
				local saved = part:GetAttribute("SwapFrom")
				local from: Color3 = if typeof(saved) == "Color3" then saved else part.Color
				for _, sw in ipairs(swaps) do
					if key(from) == key(sw.From) then
						if part:GetAttribute("SwapFrom") == nil then
							part:SetAttribute("SwapFrom", part.Color)
							part:SetAttribute("SwapNeon", part.Material == Enum.Material.Neon)
						end
						part.Color = sw.To
						if sw.Neon == false then
							part.Material = Enum.Material.Plastic
							K.Stud(part)
						end
						n += 1
						break
					end
				end
			end
		end
		table.insert(out, `{id} {n}`)
	end
	table.sort(out)
	return "ColorSwaps: " .. table.concat(out, ", ")
end

-- soft PointLights over each level's race line in the level's colour (Workspace.FlightCourses.<Id>.LineLights; no shadows)
function LevelDecor.LineLights(): string
	local root = courses()
	local LL = LP.LineLights
	local out = {}
	for id, color in pairs(LL.Colors) do
		local course = F.Courses[id]
		local level = root and root:FindFirstChild(id)
		if not (course and course.Cave and course.Path and level) then
			continue
		end
		local old = level:FindFirstChild("LineLights")
		if old then
			old:Destroy()
		end
		local f = Instance.new("Folder")
		f.Name = "LineLights"
		local path = FlightPath.For(course)
		for i = 1, LL.Count do
			local d = path.Length * (0.1 + 0.8 * (i - 1) / math.max(1, LL.Count - 1))
			local _, H = CaveShape.Size(course.Cave, d)
			local p = Instance.new("Part")
			p.Name = "Light"
			p.Size = Vector3.new(1, 1, 1)
			p.CFrame = path:CF(0, H * LL.Height, d)
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.CastShadow = false
			local l = Instance.new("PointLight")
			l.Range = LL.Range
			l.Brightness = LL.Brightness
			l.Color = color
			l.Shadows = false
			l.Parent = p
			p.Parent = f
		end
		f.Parent = level
		table.insert(out, `{id} {LL.Count}`)
	end
	table.sort(out)
	return "LineLights: " .. table.concat(out, ", ")
end

-- the hubs' dripstone pieces (stalactites / stalagmites read as floating debris) -> Backups.LooksPass2_HubDrips
function LevelDecor.HubDrips(): string
	local root = courses()
	local store = backups("LooksPass2_HubDrips")
	local out = {}
	for _, wid in ipairs(LP.HubDrips or {}) do
		local hub = root and root:FindFirstChild(wid)
		local ob = hub and hub:FindFirstChild("Obstacles")
		if not ob then
			continue
		end
		local n = 0
		for _, part in ipairs(ob:GetChildren()) do
			if part:IsA("BasePart") and part.Name == "Drip" then
				part.Name = wid .. "_Drip"
				part.Parent = store
				n += 1
			end
		end
		table.insert(out, `{wid} {n}`)
	end
	return "HubDrips: " .. table.concat(out, ", ")
end

-- the plates behind the hubs' big neon numbers: dark on the light walls (the white ones washed the numbers out)
function LevelDecor.DigitBacks(): string
	local root = courses()
	local out = {}
	for wid, color in pairs(LP.DigitBacks or {}) do
		local hub = root and root:FindFirstChild(wid)
		if not hub then
			continue
		end
		local n = 0
		for _, d in ipairs(hub:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Back" and d.Parent and string.sub(d.Parent.Name, 1, 6) == "Digit_" then
				d.Color = color
				n += 1
			end
		end
		table.insert(out, `{wid} {n}`)
	end
	table.sort(out)
	return "DigitBacks: " .. table.concat(out, ", ")
end

-- ThinCrystals: the neon crystals high on the walls and the roof move to
-- ServerStorage.Backups.LooksPass2_Crystals_<hub>, except those in every KeepEvery-th 24-stud cell;
-- the ones near the floor (FloorBand) stay. Safe to re-run (the same ones stay).
function LevelDecor.ThinCrystals(): string
	local root = courses()
	local out = {}
	for id, spec in pairs(LP.ThinCrystals) do
		local world = F.Worlds[id]
		local hub = root and root:FindFirstChild(id)
		local deco = hub and hub:FindFirstChild("Deco")
		if not (world and deco) then
			continue
		end
		local keepTo: number = world.FloorY + spec.FloorBand
		local store = backups("LooksPass2_Crystals_" .. id)
		local ends: { { at: Vector3, keep: boolean } } = {}
		local moved = 0
		for _, p in ipairs(deco:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Crystal" and p.Material == Enum.Material.Neon then
				local base = (p.CFrame * CFrame.new(0, 0, p.Size.Z / 2 - 0.5)).Position
				local cell = math.floor(base.X / 24) + math.floor(base.Y / 24) * 7 + math.floor(base.Z / 24) * 13
				local keep = base.Y <= keepTo or cell % spec.KeepEvery == 0
				table.insert(ends, { at = (p.CFrame * CFrame.new(0, 0, -p.Size.Z / 2)).Position, keep = keep })
				if not keep then
					p.Parent = store
					moved += 1
				end
			end
		end
		for _, t in ipairs(deco:GetChildren()) do
			if t:IsA("BasePart") and t.Name == "CrystalTip" then
				local near, nd = nil, math.huge
				for _, e in ipairs(ends) do
					local d = (e.at - t.Position).Magnitude
					if d < nd then
						near, nd = e, d
					end
				end
				if near and nd < 3 and not near.keep then
					t.Parent = store
					moved += 1
				end
			end
		end
		table.insert(out, `{id} {moved} parts to Backups`)
	end
	return "ThinCrystals: " .. table.concat(out, ", ")
end

-- the levels' columns in their own two tones and, where asked (CeilingDrips), the pieces hanging from
-- the roof in the roof's own band colours (L8: the toy bricks under the bed's slats read as floating
-- debris; the ones on the floor stay toys). Old colours: attribute PillarColor.
function LevelDecor.Pillars(): string
	local root = courses()
	local out = {}
	for id, spec in pairs(LP.Pillars or {}) do
		local course = F.Courses[id]
		local level = root and root:FindFirstChild(id)
		local ob = level and level:FindFirstChild("Obstacles")
		if not (course and course.Cave and course.Path and ob) then
			continue
		end
		local cave = course.Cave
		local th = F.Caves.Themes[cave.Theme]
		local bands = (LP.LevelBands and LP.LevelBands[id]) or (th and th.Bands)
		local path = FlightPath.For(course)
		local np, nd = 0, 0
		for _, part in ipairs(ob:GetChildren()) do
			if not part:IsA("BasePart") then
				continue
			end
			if part.Name == "Pillar" and spec.A then
				if part:GetAttribute("PillarColor") == nil then
					part:SetAttribute("PillarColor", part.Color)
				end
				local i = math.floor(part.Position.Y / math.max(1, part.Size.Y) + 0.5)
				part.Color = if i % 2 == 0 then spec.A else spec.B
				np += 1
			elseif part.Name == "Drip" and spec.CeilingDrips and bands then
				local l = path:Local(part.Position)
				if l.Y > 0 then
					if part:GetAttribute("PillarColor") == nil then
						part:SetAttribute("PillarColor", part.Color)
					end
					local _, H = CaveShape.Size(cave, math.clamp(l.Z, 0, path.Length))
					local floorY = -(cave.Floor or 0.72) * H
					local span = H - floorY
					part.Color = bandColour(
						bands,
						(l.Y - floorY) / span,
						(l.Y + part.Size.Y / 2 - floorY) / span,
						part.Size,
						part.Position
					)
					nd += 1
				end
			end
		end
		table.insert(out, `{id} {np} pillars, {nd} roof pieces`)
	end
	table.sort(out)
	return "Pillars: " .. table.concat(out, "; ")
end

-- the old plaza's purple rug (Map.Lobby.Rug, under the bottle pads) in sky blue with a white border.
-- The old colour stays in attribute RugColor.
function LevelDecor.Plaza(): string
	local Pz = LP.Plaza
	local map = Workspace:FindFirstChild("Map")
	local lobby = map and map:FindFirstChild("Lobby")
	local rug = lobby and lobby:FindFirstChild("Rug")
	if not (Pz and lobby and rug and rug:IsA("BasePart")) then
		return "Plaza: no rug"
	end
	if rug:GetAttribute("RugColor") == nil then
		rug:SetAttribute("RugColor", rug.Color)
	end
	rug.Color = Pz.Rug
	local old = lobby:FindFirstChild("RugBorder")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "RugBorder"
	local size, cf, w = rug.Size, rug.CFrame, Pz.BorderWidth
	for sx = -1, 1, 2 do
		deco(
			m,
			"Border",
			Vector3.new(w, 0.6, size.Z + 2 * w),
			cf * CFrame.new(sx * (size.X / 2 + w / 2), 0.1, 0),
			Pz.Border
		)
	end
	for sz = -1, 1, 2 do
		deco(m, "Border", Vector3.new(size.X, 0.6, w), cf * CFrame.new(0, 0.1, sz * (size.Z / 2 + w / 2)), Pz.Border)
	end
	m.Parent = lobby
	return "Plaza: rug + border"
end

-- a launch gantry over the launch lane's pads (Map.Generated.Lane1.Gantry; LevelDecor.Gantry): two red / white towers, a blue beam
-- with the text on both faces and a lamp over every pad
function LevelDecor.LaneGantry(): string
	local G = LP.Gantry
	local map = Workspace:FindFirstChild("Map")
	local gen = map and map:FindFirstChild("Generated")
	local lane = gen and gen:FindFirstChild("Lane1")
	local start = lane and lane:FindFirstChild("LaunchStart")
	if not (G and lane and start) then
		return "LaneGantry: no lane"
	end
	local old = lane:FindFirstChild("Gantry")
	if old then
		old:Destroy()
	end
	local pads: { BasePart } = {}
	for _, d in ipairs(start:GetChildren()) do
		if d:IsA("BasePart") and string.sub(d.Name, 1, 9) == "LaunchPad" then
			table.insert(pads, d)
		end
	end
	if #pads == 0 then
		return "LaneGantry: no pads"
	end
	local x0, x1, z, y = math.huge, -math.huge, -math.huge, pads[1].Position.Y - pads[1].Size.Y / 2
	for _, pad in ipairs(pads) do
		x0 = math.min(x0, pad.Position.X - pad.Size.X / 2)
		x1 = math.max(x1, pad.Position.X + pad.Size.X / 2)
		z = math.max(z, pad.Position.Z + pad.Size.Z / 2)
	end
	local m = Instance.new("Model")
	m.Name = "Gantry"
	local cx, gz = (x0 + x1) / 2, z + G.Ahead
	local half = (x1 - x0) / 2 + G.Out
	for side = -1, 1, 2 do
		K.Pillar(
			m,
			CFrame.new(cx + side * half, y, gz),
			{ Width = 4, Height = G.Height, ColorA = G.TowerA, ColorB = G.TowerB, Cap = G.Frame }
		)
	end
	local base = Vector3.new(cx, y, gz)
	local cf = CFrame.lookAt(base, base - Vector3.new(0, 0, 1)) -- the front faces the plaza
	local sign = K.Sign(
		m,
		cf,
		G.Text,
		{
			Width = half * 2 - 4,
			Height = 5,
			Lift = G.Height - 7,
			Posts = false,
			Color = G.Beam,
			Frame = G.Frame,
			TextColor = Color3.new(1, 1, 1),
		}
	)
	local board = sign:FindFirstChild("Board")
	local frame = sign:FindFirstChild("Frame")
	local sg = board and board:FindFirstChildOfClass("SurfaceGui")
	if sg and frame then
		local back = sg:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = frame
	end
	for _, pad in ipairs(pads) do
		local at = Vector3.new(pad.Position.X, y + G.Height - 9, gz)
		deco(m, "LampCord", Vector3.new(0.3, 2.2, 0.3), CFrame.new(at + Vector3.new(0, 1.9, 0)), G.Frame)
		deco(m, "Lamp", Vector3.new(1.8, 1.8, 1.8), CFrame.new(at), G.Lamp, true)
	end
	m.Parent = lane
	return `LaneGantry: over {#pads} pads`
end

-- Level 9's ceiling mobile: a gold hub on a string from the ceiling, an arm to every piece, a string
-- down to each, the cloud rebuilt puffy (LevelDecor.Mobiles; the old cloud boxes ->
-- Backups.LooksPass2_Mobiles). Model <Level>.Toys.MobileRig.
function LevelDecor.ToyMobiles(): string
	local Mb = LP.Mobiles
	local root = courses()
	local level = Mb and root and root:FindFirstChild(Mb.Level)
	local toys = level and level:FindFirstChild("Toys")
	if not (Mb and level and toys) then
		return "ToyMobiles: no toys"
	end
	local old = toys:FindFirstChild("MobileRig")
	if old then
		old:Destroy()
	end
	local pieces: { Model } = {}
	for _, c in ipairs(toys:GetChildren()) do
		if c:IsA("Model") and string.sub(c.Name, 1, 7) == "Mobile_" then
			table.insert(pieces, c)
		end
	end
	if #pieces == 0 then
		return "ToyMobiles: no mobiles"
	end
	local rig = Instance.new("Model")
	rig.Name = "MobileRig"
	local store = backups("LooksPass2_Mobiles")
	local sx, sz = 0, 0
	local tops: { Vector3 } = {}
	for _, m in ipairs(pieces) do
		-- the plain cloud boxes -> a puffy brick cloud in the same place
		local clouds: { BasePart } = {}
		for _, p in ipairs(m:GetChildren()) do
			if p:IsA("BasePart") and p.Name == "Cloud" then
				table.insert(clouds, p)
			end
		end
		if #clouds > 0 then
			local cf = m:GetBoundingBox()
			for _, p in ipairs(clouds) do
				p.Name = m.Name .. "_Cloud"
				p.Parent = store
			end
			local sc = Mb.CloudScale
			local c = cf.Position
			K.RoundBox(m, CFrame.new(c), Vector3.new(24, 8, 12) * sc, Mb.CloudA, 2 * sc, "CloudPuff")
			K.RoundBox(
				m,
				CFrame.new(c + Vector3.new(-6, 4, 0.5) * sc),
				Vector3.new(12, 8, 10) * sc,
				Mb.CloudA,
				1.5 * sc,
				"CloudPuff"
			)
			K.RoundBox(
				m,
				CFrame.new(c + Vector3.new(5, 5, -0.5) * sc),
				Vector3.new(13, 9, 10) * sc,
				Mb.CloudB,
				1.5 * sc,
				"CloudPuff"
			)
		end
		local cf, size = m:GetBoundingBox()
		local top = cf.Position + Vector3.new(0, size.Y / 2, 0)
		table.insert(tops, top)
		sx += top.X
		sz += top.Z
	end
	local hub = Vector3.new(sx / #tops, Mb.BarY, sz / #tops)
	deco(rig, "MobileHub", Vector3.new(3, 3, 3), CFrame.new(hub), Mb.Hub)
	-- the string from the hub up to the ceiling
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { toys }
	local up = Workspace:Raycast(hub, Vector3.new(0, 500, 0), params)
	local ceil = if up then up.Position.Y else hub.Y + 60
	deco(
		rig,
		"MobileString",
		Vector3.new(Mb.StringWidth, ceil - hub.Y, Mb.StringWidth),
		CFrame.new(hub + Vector3.new(0, (ceil - hub.Y) / 2, 0)),
		Mb.String
	)
	for _, top in ipairs(tops) do
		local tip = Vector3.new(top.X, hub.Y, top.Z)
		local len = (tip - hub).Magnitude
		if len > 1 then
			deco(rig, "MobileArm", Vector3.new(1.2, 1.2, len), CFrame.lookAt((hub + tip) / 2, tip), Mb.Bar)
		end
		deco(rig, "MobileTip", Vector3.new(1.8, 1.8, 1.8), CFrame.new(tip), Mb.Hub)
		local drop = hub.Y - top.Y
		if drop > 0.5 then
			deco(
				rig,
				"MobileString",
				Vector3.new(Mb.StringWidth, drop, Mb.StringWidth),
				CFrame.new(tip - Vector3.new(0, drop / 2, 0)),
				Mb.String
			)
		end
	end
	rig.Parent = toys
	return `ToyMobiles: {#pieces} pieces on strings`
end

-- Wall props: medium themed props against the cave walls along the race line, left / right in turn
-- every WallProps.Every studs, each kept only if it is clear of every ring and the line (clearOf) and
-- of the columns. base = on the floor, Gap studs in front of the wall; -Z = toward the line, X = along
-- the wall.
local WOOD, WOOD_DARK = rgb(150, 98, 58), rgb(108, 70, 42)
local PROPS: { [string]: (Model, CFrame, any) -> () } = {
	-- L1: a wooden mine frame (two posts, a beam, braces) with a glowing lantern under the beam
	MineFrame = function(m: Model, base: CFrame, ctx: any)
		local h = math.clamp(ctx.free * 0.45, 14, 22)
		local w = 12
		for s = -1, 1, 2 do
			deco(m, "Post", Vector3.new(2, h, 2), base * CFrame.new(s * w / 2, h / 2, 0), WOOD)
			deco(
				m,
				"Brace",
				Vector3.new(1.2, 5, 1.2),
				base * CFrame.new(s * (w / 2 - 1.8), h - 1.8, 0) * CFrame.Angles(0, 0, s * 0.8),
				WOOD_DARK
			)
		end
		deco(m, "Beam", Vector3.new(w + 4, 2, 2.6), base * CFrame.new(0, h + 1, 0), WOOD_DARK)
		deco(m, "Hook", Vector3.new(0.4, 2.4, 0.4), base * CFrame.new(0, h - 1.2, -0.8), rgb(60, 60, 72))
		deco(m, "LanternCap", Vector3.new(2.2, 0.6, 2.2), base * CFrame.new(0, h - 2.7, -0.8), rgb(60, 60, 72))
		deco(m, "Lantern", Vector3.new(1.6, 2, 1.6), base * CFrame.new(0, h - 4, -0.8), rgb(255, 204, 96), true)
		for k = -1, 1 do -- a short piece of rail along the wall
			deco(m, "Sleeper", Vector3.new(1.2, 0.5, 5), base * CFrame.new(k * 4, 0.25, -3), WOOD_DARK)
		end
		for s = -1, 1, 2 do
			deco(m, "Rail", Vector3.new(13, 0.6, 0.6), base * CFrame.new(0, 0.8, -3 + s * 1.6), rgb(140, 146, 160))
		end
	end,
	-- L3: a clump of three glowing-gilled mushrooms (red caps with white spots)
	Mushrooms = function(m: Model, base: CFrame, ctx: any)
		for _, sp in ipairs({ { 0, 0, 1 }, { -6, 1.5, 0.72 }, { 5, -1, 0.58 } }) do
			local s = sp[3] * math.clamp(ctx.free / 40, 0.9, 1.5)
			local foot = base * CFrame.new(sp[1], 0, sp[2])
			local stem = 9 * s
			deco(m, "Stem", Vector3.new(2 * s, stem, 2 * s), foot * CFrame.new(0, stem / 2, 0), rgb(240, 228, 200))
			deco(
				m,
				"Gills",
				Vector3.new(6.4 * s, 0.4, 6.4 * s),
				foot * CFrame.new(0, stem + 0.2, 0),
				rgb(110, 240, 210),
				true
			)
			K.RoundBox(
				m,
				foot * CFrame.new(0, stem + 1.6 * s, 0),
				Vector3.new(8 * s, 2.6 * s, 8 * s),
				rgb(220, 56, 56),
				0.8 * s,
				"Cap"
			)
			for k = 0, 2 do
				local a = k * 2.1 + sp[1]
				deco(
					m,
					"Spot",
					Vector3.new(1.4 * s, 0.5, 1.4 * s),
					foot * CFrame.new(math.cos(a) * 2.2 * s, stem + 3 * s, math.sin(a) * 2.2 * s),
					WHITE
				)
			end
		end
	end,
	-- L4: a dinosaur fossil half dug out of the sand (spine, ribs, skull)
	Fossil = function(m: Model, base: CFrame, _ctx: any)
		local bone, shadow = rgb(244, 236, 214), rgb(204, 194, 168)
		deco(m, "Spine", Vector3.new(22, 1.6, 1.6), base * CFrame.new(0, 6, 0), bone)
		for k = -2, 2 do
			local x = k * 4
			local hgt = 6 - math.abs(k) * 0.8
			for s = -1, 1, 2 do
				deco(m, "Rib", Vector3.new(1.2, hgt, 1.2), base * CFrame.new(x, 6 - hgt / 2, s * 1.6), bone)
			end
			deco(m, "RibTip", Vector3.new(1.4, 0.8, 4.4), base * CFrame.new(x, 0.4, 0), shadow)
		end
		deco(m, "Skull", Vector3.new(5, 4, 4), base * CFrame.new(13.5, 6, 0), bone)
		deco(m, "Jaw", Vector3.new(4, 1.4, 3), base * CFrame.new(15.5, 4, 0), shadow)
		deco(m, "Eye", Vector3.new(1.2, 1.2, 0.3), base * CFrame.new(13.8, 6.8, -2.05), rgb(60, 44, 34))
		deco(m, "Tail", Vector3.new(8, 1.2, 1.2), base * CFrame.new(-14, 4.6, 0) * CFrame.Angles(0, 0, 0.35), bone)
		deco(m, "Dig", Vector3.new(30, 0.6, 9), base * CFrame.new(0, 0.3, 0), rgb(214, 170, 104))
	end,
	-- L5: a western stack of barrels and a crate
	Barrels = function(m: Model, base: CFrame, _ctx: any)
		local hoop = rgb(70, 70, 82)
		for _, b in ipairs({ { -3.4, 0, 0 }, { 3.4, 0, 0.6 }, { 0, 6.6, 0.3 } }) do
			local at = base * CFrame.new(b[1], b[2], b[3])
			K.RoundBox(m, at * CFrame.new(0, 3.2, 0), Vector3.new(6, 6.4, 6), WOOD, 0.8, "Barrel")
			for _, y in ipairs({ 1.2, 5.2 }) do
				deco(m, "Hoop", Vector3.new(6.2, 0.5, 6.2), at * CFrame.new(0, y, 0), hoop)
			end
		end
		K.RoundBox(
			m,
			base * CFrame.new(9.5, 2.6, 0.5) * CFrame.Angles(0, 0.3, 0),
			Vector3.new(5.2, 5.2, 5.2),
			rgb(196, 140, 80),
			0.5,
			"Crate"
		)
	end,
	-- L6: a carved tablet with coloured glyphs and a burning gold sconce over it
	Sconce = function(m: Model, base: CFrame, _ctx: any)
		local stone, gold = rgb(214, 178, 116), rgb(226, 178, 64)
		deco(m, "Tablet", Vector3.new(9, 11, 1.4), base * CFrame.new(0, 6.5, 2), stone)
		deco(m, "TabletRim", Vector3.new(10, 1, 1.8), base * CFrame.new(0, 12.4, 2), gold)
		local glyph = { rgb(40, 96, 196), rgb(200, 52, 52), gold, rgb(40, 150, 110) }
		for k = 0, 5 do
			local gx, gy = (k % 3 - 1) * 2.6, 9 - math.floor(k / 3) * 3.4
			deco(m, "Glyph", Vector3.new(1.4, 1.8, 0.3), base * CFrame.new(gx, gy, 1.2), glyph[k % #glyph + 1])
		end
		deco(m, "Bracket", Vector3.new(1.2, 1.2, 2.4), base * CFrame.new(0, 15, 1.2), gold)
		deco(m, "Bowl", Vector3.new(2.8, 1, 2.8), base * CFrame.new(0, 15.9, 0.4), gold)
		deco(m, "Flame", Vector3.new(1.6, 2.4, 1.6), base * CFrame.new(0, 17.6, 0.4), rgb(255, 150, 50), true)
		deco(m, "FlameTip", Vector3.new(0.8, 1.2, 0.8), base * CFrame.new(0, 19.3, 0.4), rgb(255, 224, 120), true)
	end,
	-- L7: three small letter blocks (two side by side, one on top, turned) - the landmark's little cousins
	ToyBlocks = function(m: Model, base: CFrame, ctx: any)
		local cols = { rgb(228, 52, 52), rgb(40, 104, 230), rgb(255, 196, 24), rgb(70, 190, 90), rgb(255, 130, 200) }
		local abc = { "A", "B", "C", "D", "E", "F", "G" }
		local u = 7
		for k, b in ipairs({ { -3.7, 0, 0.1 }, { 3.7, 0, -0.2 }, { 0, u, 0.4 } }) do
			local i = (ctx.index + k) % #cols + 1
			local cube = deco(
				m,
				"Block",
				Vector3.new(u, u, u),
				base * CFrame.new(b[1], b[2] + u / 2, 0) * CFrame.Angles(0, b[3], 0),
				cols[i]
			)
			letters(cube, abc[(ctx.index + k) % #abc + 1], { Enum.NormalId.Front }, WHITE, 10)
		end
	end,
	-- L8: a giant pencil lying along the wall (yellow body, silver band, pink eraser, wood tip)
	Pencil = function(m: Model, base: CFrame, _ctx: any)
		local y = 1.6
		deco(m, "Body", Vector3.new(22, 3, 3), base * CFrame.new(0, y, 0), rgb(255, 204, 40))
		deco(m, "Body", Vector3.new(22, 2.2, 3.6), base * CFrame.new(0, y, 0), rgb(240, 184, 24))
		deco(m, "Band", Vector3.new(1.4, 3.4, 3.4), base * CFrame.new(-11.7, y, 0), rgb(200, 206, 216))
		deco(m, "Eraser", Vector3.new(3, 3, 3), base * CFrame.new(-13.9, y, 0), rgb(255, 140, 170))
		deco(m, "Wood", Vector3.new(3, 2.2, 2.2), base * CFrame.new(12.5, y, 0), rgb(232, 196, 140))
		deco(m, "Lead", Vector3.new(1.6, 1, 1), base * CFrame.new(14.6, y, 0), rgb(56, 56, 66))
	end,
}

function LevelDecor.WallProps(): string
	local WP = LP.WallProps
	local root = courses()
	if not (WP and root) then
		return "WallProps: off"
	end
	local out = {}
	for id, spec in pairs(WP.Levels) do
		local course = F.Courses[id]
		local level = root:FindFirstChild(id)
		local build = PROPS[spec.Kind]
		if not (course and course.Cave and course.Path and level and build) then
			continue
		end
		local old = level:FindFirstChild("WallProps")
		if old then
			old:Destroy()
		end
		local holder = Instance.new("Model")
		holder.Name = "WallProps"
		local path = FlightPath.For(course)
		local cave = course.Cave
		local rock = rayInto(level, false)
		local cols = columnsOf(level)
		local lm = level:FindFirstChild("Landmark")
		local lmAt: Vector3? = nil
		if lm and lm:IsA("Model") and #lm:GetChildren() > 0 then
			lmAt = lm:GetBoundingBox().Position
		end
		local placed, skipped = 0, 0
		local d = path.Length * WP.Start
		local side = 1
		while d <= path.Length * WP.End do
			if not CaveShape.IsOpen(cave, d) then
				local W, H = CaveShape.Size(cave, d)
				local floorY = -(cave.Floor or 0.72) * H
				local frame = path:CF(0, 0, d)
				local origin = (frame * CFrame.new(0, floorY + 8, 0)).Position
				local hit = Workspace:Raycast(origin, frame.RightVector * side * W * 1.5, rock)
				local r = if hit then (hit.Position - origin).Magnitude - WP.Gap else 0
				if r >= WP.MinOut then
					local top = (frame * CFrame.new(side * r, floorY + 20, 0)).Position
					local down = Workspace:Raycast(top, Vector3.new(0, -H * 1.5, 0), rock)
					local far = lmAt == nil
						or (Vector3.new(top.X, 0, top.Z) - Vector3.new((lmAt :: Vector3).X, 0, (lmAt :: Vector3).Z)).Magnitude
							> WP.LandmarkGap
					if
						down
						and far
						and not columnNear(cols, down.Position, down.Position + Vector3.new(0, 16, 0), 8)
					then
						local up =
							Workspace:Raycast(down.Position + Vector3.new(0, 1, 0), Vector3.new(0, H * 3, 0), rock)
						local free = if up then up.Position.Y - down.Position.Y else H * 2
						local at = down.Position - Vector3.new(0, 0.4, 0)
						local toward = frame.Position
						local base = CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z))
						local m = Instance.new("Model")
						m.Name = spec.Kind
						build(m, base, { free = free, index = placed })
						if free >= WP.MinFree and clearOf(m, course, path, d, level) then
							m.Parent = holder
							placed += 1
						else
							m:Destroy()
							skipped += 1
						end
					end
				end
			end
			side = -side
			d += WP.Every
		end
		holder.Parent = level
		table.insert(out, `{id} {spec.Kind} {placed} (skipped {skipped})`)
	end
	table.sort(out)
	return "WallProps: " .. table.concat(out, ", ")
end

-- the hubs' start pads: a white stepped rim under each pad and its level number painted on top, so
-- they read as launch pads (LevelDecor.HubPads; HubPads = { W1 = 0, W2 = 3, W3 = 6 } level offsets)
function LevelDecor.HubPads(): string
	local root = courses()
	local out = {}
	for wid, offset in pairs(LP.HubPads or {}) do
		local hub = root and root:FindFirstChild(wid)
		if not hub then
			continue
		end
		local n = 0
		for _, d in ipairs(hub:GetDescendants()) do
			if
				d:IsA("BasePart")
				and string.match(d.Name, "^Pad_%d+$")
				and d.Parent
				and string.sub(d.Parent.Name, 1, 9) == "Platform_"
			then
				local old = d.Parent:FindFirstChild("PadDress")
				if old then
					old:Destroy()
				end
				local m = Instance.new("Model")
				m.Name = "PadDress"
				local cf, size = d.CFrame, d.Size
				-- one rim, 0.05 above the island tiles (it z-fought with them); the two cross pieces that stuck out of
				-- its sides are gone
				deco(
					m,
					"PadRim",
					Vector3.new(size.X + 2, size.Y * 0.6, size.Z + 2),
					cf * CFrame.new(0, -size.Y * 0.3 + 0.05, 0),
					WHITE
				)
				local face = deco(
					m,
					"PadNumber",
					Vector3.new(size.X * 0.7, 0.1, size.Z * 0.7),
					cf * CFrame.new(0, size.Y / 2 + 0.06, 0),
					d.Color
				)
				face.Transparency = 1
				-- the top of the digit points away from the arrival platform (hub X 2000 / 6000 / 10000, Z -384): a
				-- Top-face digit's top is the part's Left vector, so Look = (-dz, 0, dx)
				local arrive =
					Vector3.new(2000 + 4000 * math.floor((cf.Position.X - 2000) / 4000 + 0.5), cf.Position.Y, -384)
				local away = (cf.Position - arrive) * Vector3.new(1, 0, 1)
				if away.Magnitude > 1 then
					away = away.Unit
					face.CFrame = CFrame.lookAt(face.Position, face.Position + Vector3.new(-away.Z, 0, away.X))
				end
				local num = tonumber(string.match(d.Name, "%d+")) or 0
				letters(face, tostring(offset + num), { Enum.NormalId.Top }, WHITE, 10)
				m.Parent = d.Parent
				n += 1
			end
		end
		table.insert(out, `{wid} {n}`)
	end
	table.sort(out)
	return "HubPads: " .. table.concat(out, ", ")
end

-- the plaza's Titan statue: eyes, a smile and cheeks on the head's front
-- (Map.Generated.Plaza.TitanStatue.Face)
function LevelDecor.TitanFace(): string
	local map = Workspace:FindFirstChild("Map")
	local gen = map and map:FindFirstChild("Generated")
	local plaza = gen and gen:FindFirstChild("Plaza")
	local titan = plaza and plaza:FindFirstChild("TitanStatue")
	local head = titan and titan:FindFirstChild("Head")
	if not (titan and head and head:IsA("BasePart")) then
		return "TitanFace: no statue"
	end
	local old = titan:FindFirstChild("Face")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "Face"
	local s = head.Size.X / 8
	local front = head.CFrame * CFrame.new(0, 0, -head.Size.Z / 2 - 0.15)
	local ink, cheek = rgb(40, 32, 48), rgb(240, 120, 90)
	for side = -1, 1, 2 do
		deco(m, "Eye", Vector3.new(1.2, 1.8, 0.3) * s, front * CFrame.new(side * 1.6 * s, 0.8 * s, 0), ink)
		deco(
			m,
			"EyeShine",
			Vector3.new(0.5, 0.5, 0.2) * s,
			front * CFrame.new(side * 1.6 * s + 0.25 * s, 1.3 * s, -0.12),
			WHITE
		)
		deco(m, "Cheek", Vector3.new(1.2, 0.7, 0.2) * s, front * CFrame.new(side * 2.7 * s, -0.6 * s, 0), cheek)
		deco(m, "SmileEnd", Vector3.new(0.6, 0.6, 0.3) * s, front * CFrame.new(side * 1.5 * s, -1.2 * s, 0), ink)
	end
	deco(m, "Smile", Vector3.new(2.6, 0.6, 0.3) * s, front * CFrame.new(0, -1.7 * s, 0), ink)
	m.Parent = titan
	return "TitanFace: done"
end

function LevelDecor.Run(): string
	local report = {
		LevelDecor.GlobalDigits(),
		LevelDecor.TombLights(),
		LevelDecor.UnderBedToys(),
		LevelDecor.ToyRoomStuds(),
		LevelDecor.Strata(),
		LevelDecor.ColorSwaps(),
		LevelDecor.LineLights(),
		LevelDecor.ThinCrystals(),
		LevelDecor.HubDrips(),
		LevelDecor.DigitBacks(),
		LevelDecor.HubPads(),
		LevelDecor.Pillars(),
		LevelDecor.Plaza(),
		LevelDecor.LaneGantry(),
		LevelDecor.TitanFace(),
		LevelDecor.ToyMobiles(),
		LevelDecor.Landmarks(),
		LevelDecor.WallProps(), -- (after the landmarks: they keep away from them)
	}
	local text = table.concat(report, "\n")
	print("[LevelDecor]\n" .. text)
	return text
end

return LevelDecor
