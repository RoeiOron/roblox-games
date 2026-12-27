--!strict
-- The start platforms of every tier FLOAT in the air in the middle of the tier hub. Each level's
-- pad sits on its path's straight back-extension 90 studs before the cave mouth
-- (Config.Flight.Worlds.<W>.Platforms[i].Pad; the course starts at D = -76), so a launch flies
-- straight across the hub into its tunnel. No start signs any more (no name / time board, no
-- "Recommended" billboard: TunnelLobbyController only makes those for a StartSign model). The big neon
-- level number stays above the mouth (Platforms[i].Mouth). Locked levels keep their cage
-- (TunnelLobbyController hides it once unlocked).
--   HubStarts.BuildPlatform(parent, world, i, pl) -> Model   one floating platform "Platform_<i>" (CaveBuilder calls it too)
--   HubStarts.Build() -> number   in Edit, on the built worlds: old wall-side platforms -> ServerStorage.Backups.HubStarts_Old
--                                 (their Digit_<i> stays in the hub), new floating ones built. Safe to re-run.
-- Run (Command Bar, Edit, fresh Config): require(script.Parent.HubStarts).Build()

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local CV: any = F.Caves
local HubStarts = {}

local function newModel(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

function HubStarts.BuildPlatform(parent: Instance, world: any, i: number, pl: any): Model
	local th = CV.Themes[world.Theme]
	local rock = th.Rock
	local course = F.Courses[pl.Level]
	local P: Vector3 = pl.Pad
	local face: Vector3 = pl.Face
	local S: Vector3 = world.PlatformSize
	local m = newModel(parent, "Platform_" .. i)
	local slabTop = P.Y - world.PadSize.Y
	K.RoundBox(m, CFrame.new(P.X, slabTop - S.Y / 2, P.Z), S, rock[3] or rock[1], nil, "Slab")
	-- a floating island underneath: stepped Lego rock, each layer narrower, down to a tip (no column to the floor)
	local y = slabTop - S.Y
	for layer, shrink in ipairs({ 4, 10, 16, 22 }) do
		local size = Vector3.new(math.max(4, S.X - shrink), 4, math.max(4, S.Z - shrink))
		K.RoundBox(m, CFrame.new(P.X, y - 2, P.Z), size, rock[(layer % #rock) + 1], nil, "Under")
		y -= 4
	end
	-- the flight pad
	local padPos = P - Vector3.new(0, world.PadSize.Y / 2, 0)
	local pad = K.Part(
		m,
		{ Name = "Pad_" .. i, Size = world.PadSize, CFrame = CFrame.lookAt(padPos, padPos + face), Color = pl.Color }
	)
	pad:SetAttribute("FlightCourse", pl.Level)
	pad:SetAttribute("PadIndex", world.PadIndex0 + i)
	pad:SetAttribute("WorldId", 1)
	CollectionService:AddTag(pad, Config.Tags.FlightPad)
	-- SOFT LAUNCH: the recommended gear over the pad (course.NeedGear; tutorial level 1 has none)
	local need = course and course.NeedGear
	if need then
		local gui = Instance.new("BillboardGui")
		gui.Name = "GearAdvice"
		gui.Size = UDim2.fromOffset(260, 64)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 9, 0)
		gui.MaxDistance = 140
		gui.Parent = pad
		local l = Instance.new("TextLabel")
		l.Name = "Label"
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = K.Font
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.Text = string.format(
			"%s\n⚡ GEAR: 🥤 %ss · 🕊 %s",
			string.upper(tostring(course.Name or pl.Level)),
			tostring(need.Fuel),
			tostring(need.Glide)
		)
		l.Parent = gui
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = K.Palette.Ink
		st.Parent = l
	end
	-- neon trim round the slab
	for s = -1, 1, 2 do
		K.Deco(
			m,
			{
				Name = "Trim",
				Size = Vector3.new(S.X + 0.4, 0.8, 1),
				CFrame = CFrame.new(P.X, slabTop - 0.4, P.Z + s * (S.Z / 2)),
				Color = pl.Color,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "Trim",
				Size = Vector3.new(1, 0.8, S.Z + 0.4),
				CFrame = CFrame.new(P.X + s * (S.X / 2), slabTop - 0.4, P.Z),
				Color = pl.Color,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	-- The slab becomes a little island of the hub's theme (Config.Flight.Caves.Islands)
	local IS = CV.Islands
	local style = IS and (IS[world.Theme] or IS.Default)
	if style then
		local rng = Random.new(i * 97 + math.floor(P.X))
		-- a checker cap on the slab (the pad stays the highest thing), its rim hanging over the edge
		local cap = K.Floor(
			m,
			CFrame.new(P.X, slabTop + 0.5, P.Z),
			Vector2.new(S.X - 1, S.Z - 1),
			{ ColorA = style.TopA, ColorB = style.TopB, Tile = 6, Thick = 0.5 }
		)
		cap.Name = "IslandTop"
		-- drips of moss / sand round the edge
		for side = 1, 4 do
			local alongX = side <= 2
			local sgn = if side % 2 == 0 then 1 else -1
			local len = if alongX then S.X else S.Z
			local t = -len / 2 + rng:NextInteger(2, 4)
			while t < len / 2 - 3 do
				local w = rng:NextInteger(2, 3) * 2
				local steps = rng:NextInteger(1, 3)
				local y = slabTop - 0.5
				local ww = w
				for k = 1, steps do
					local h = if k == 1 then 2 else 1.5
					local cf = if alongX
						then CFrame.new(P.X + t + w / 2, y - h / 2, P.Z + sgn * (S.Z / 2 + 0.5))
						else CFrame.new(P.X + sgn * (S.X / 2 + 0.5), y - h / 2, P.Z + t + w / 2)
					K.Deco(
						m,
						{
							Name = "IslandDrip",
							Size = if alongX then Vector3.new(ww, h, 1) else Vector3.new(1, h, ww),
							CFrame = cf,
							Color = style.Drip,
							CastShadow = false,
						}
					)
					y -= h
					ww -= 2
					if ww < 1.5 then
						break
					end
				end
				t += w + rng:NextInteger(1, 3) * 2
			end
		end
		-- two lanterns behind the pad (away from the launch direction)
		local back = -Vector3.new(face.X, 0, face.Z).Unit
		local side = back:Cross(Vector3.yAxis)
		for s = -1, 1, 2 do
			local base = Vector3.new(P.X, slabTop + 0.5, P.Z) + back * (S.Z / 2 - 3) + side * s * (S.X / 2 - 3)
			K.Part(
				m,
				{
					Name = "LanternFoot",
					Size = Vector3.new(2, 1, 2),
					CFrame = CFrame.new(base + Vector3.new(0, 0.5, 0)),
					Color = rock[2] or rock[1],
				}
			)
			K.Part(
				m,
				{
					Name = "LanternPost",
					Size = Vector3.new(0.9, 6, 0.9),
					CFrame = CFrame.new(base + Vector3.new(0, 4, 0)),
					Color = rock[2] or rock[1],
				}
			)
			K.Part(
				m,
				{
					Name = "LanternCap",
					Size = Vector3.new(2.6, 0.7, 2.6),
					CFrame = CFrame.new(base + Vector3.new(0, 9.4, 0)),
					Color = rock[2] or rock[1],
				}
			)
			K.Deco(
				m,
				{
					Name = "LanternGlow",
					Size = Vector3.new(1.8, 2.2, 1.8),
					CFrame = CFrame.new(base + Vector3.new(0, 7.9, 0)),
					Color = pl.Color,
					Material = Enum.Material.Neon,
					CastShadow = false,
				}
			)
		end
		-- one prop on a back corner
		local corner = Vector3.new(P.X, slabTop + 0.5, P.Z) + back * (S.Z / 2 - 6) + side * (S.X / 2 - 8)
		if style.Prop == "Crystal" then
			for k, h in ipairs({ 7, 4.5, 3.5 }) do
				local off = ({ Vector3.zero, Vector3.new(2, 0, 1), Vector3.new(-1.5, 0, 2) })[k]
				local cf = CFrame.new(corner + off)
					* CFrame.Angles(
						math.rad(rng:NextNumber(-12, 12)),
						rng:NextNumber(0, 3),
						math.rad(rng:NextNumber(-12, 12))
					)
				K.Deco(
					m,
					{
						Name = "IslandCrystal",
						Size = Vector3.new(2, h, 2),
						CFrame = cf * CFrame.new(0, h / 2, 0),
						Color = style.Hang,
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
				K.Deco(
					m,
					{
						Name = "IslandCrystal",
						Size = Vector3.new(1.2, 1.2, 1.2),
						CFrame = cf * CFrame.new(0, h + 0.5, 0),
						Color = style.Hang,
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
			end
		elseif style.Prop == "Cactus" then
			local g = Color3.fromRGB(84, 170, 72)
			K.Part(
				m,
				{
					Name = "IslandCactus",
					Size = Vector3.new(2, 7, 2),
					CFrame = CFrame.new(corner + Vector3.new(0, 3.5, 0)),
					Color = g,
				}
			)
			K.Part(
				m,
				{
					Name = "IslandCactus",
					Size = Vector3.new(3, 1.4, 1.4),
					CFrame = CFrame.new(corner + Vector3.new(1.8, 4, 0)),
					Color = g,
				}
			)
			K.Part(
				m,
				{
					Name = "IslandCactus",
					Size = Vector3.new(1.4, 3, 1.4),
					CFrame = CFrame.new(corner + Vector3.new(2.8, 5.5, 0)),
					Color = g,
				}
			)
			K.Deco(
				m,
				{
					Name = "IslandFlower",
					Size = Vector3.new(1, 1, 1),
					CFrame = CFrame.new(corner + Vector3.new(0, 7.5, 0)),
					Color = Color3.fromRGB(255, 120, 190),
				}
			)
		elseif style.Prop == "Blocks" then
			local colors = { Color3.fromRGB(255, 90, 90), Color3.fromRGB(255, 205, 50), Color3.fromRGB(80, 170, 255) }
			for k = 1, 3 do
				local size = 4 - (k - 1) * 0.8
				K.Part(
					m,
					{
						Name = "IslandBlock",
						Size = Vector3.new(size, size, size),
						CFrame = CFrame.new(corner + Vector3.new(0, (k - 1) * 3.6 + size / 2, 0))
							* CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0),
						Color = colors[k],
					}
				)
			end
		end
		-- a glowing crystal hanging under the island's tip, lighting the rock above it
		local tipY = y
		local hang = K.Deco(
			m,
			{
				Name = "HangCrystal",
				Size = Vector3.new(3, 6, 3),
				CFrame = CFrame.new(P.X, tipY - 3, P.Z),
				Color = style.Hang,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "HangCrystal",
				Size = Vector3.new(1.6, 3, 1.6),
				CFrame = CFrame.new(P.X, tipY - 7.5, P.Z),
				Color = style.Hang,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		local light = Instance.new("PointLight")
		light.Color = style.Hang
		light.Brightness = IS.HangLight.Brightness
		light.Range = IS.HangLight.Range
		light.Shadows = false
		light.Parent = hang
	end
	-- lock cage (TunnelLobbyController hides it locally once unlocked; the server refuses a locked level anyway)
	if course and course.Requires then
		local lock = newModel(m, "Lock_" .. i)
		lock:SetAttribute("Course", pl.Level)
		local half = world.PadSize.X / 2 + 2
		local red, white = Color3.fromRGB(236, 64, 60), Color3.fromRGB(248, 248, 248)
		for s = -1, 1, 2 do
			local x = -half
			while x <= half + 0.01 do
				K.Part(
					lock,
					{
						Name = "Bar",
						Size = Vector3.new(1.2, 10, 1.2),
						CFrame = CFrame.new(P + Vector3.new(x, 5, s * half)),
						Color = red,
					}
				)
				K.Part(
					lock,
					{
						Name = "Bar",
						Size = Vector3.new(1.2, 10, 1.2),
						CFrame = CFrame.new(P + Vector3.new(s * half, 5, x)),
						Color = red,
					}
				)
				x += 2.5
			end
		end
		K.Part(
			lock,
			{
				Name = "Roof",
				Size = Vector3.new(half * 2 + 2, 1.2, half * 2 + 2),
				CFrame = CFrame.new(P + Vector3.new(0, 10.6, 0)),
				Color = white,
			}
		)
	end
	return m
end

function HubStarts.Build(): number
	local root = Workspace:FindFirstChild("FlightCourses")
	if not root then
		warn("[HubStarts] Workspace.FlightCourses not found")
		return 0
	end
	local backups = ServerStorage:FindFirstChild("Backups") or Instance.new("Folder")
	backups.Name = "Backups"
	backups.Parent = ServerStorage
	local old = backups:FindFirstChild("HubStarts_Old") or Instance.new("Folder")
	old.Name = "HubStarts_Old"
	old.Parent = backups
	local built = 0
	for worldId, world in pairs(F.Worlds) do
		local hub = root:FindFirstChild(worldId)
		if not hub or type(world.Platforms) ~= "table" then
			continue
		end
		for i, pl in ipairs(world.Platforms) do
			local existing = hub:FindFirstChild("Platform_" .. i)
			if existing then
				local digit = existing:FindFirstChild("Digit_" .. i)
				if digit then
					digit.Parent = hub -- the big number stays above the cave mouth
				end
				if existing:FindFirstChild("StartSign_" .. i) or existing:GetAttribute("Floating") ~= true then
					local name = worldId .. "_Platform_" .. i
					local prev = old:FindFirstChild(name)
					if prev then
						prev:Destroy()
					end
					existing.Name = name
					existing.Parent = old -- the old wall-side platform (with its sign), kept as a backup
				else
					existing:Destroy() -- an earlier floating one: rebuild
				end
			end
			local m = HubStarts.BuildPlatform(hub, world, i, pl)
			m:SetAttribute("Floating", true)
			built += 1
		end
	end
	print(`[HubStarts] {built} floating start platforms built (old ones in ServerStorage.Backups.HubStarts_Old)`)
	return built
end

return HubStarts
