--!strict
-- The world map behind the menu, with the land you already took.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.Shared.settings)
local Campaign = require(ReplicatedStorage.Shared.Campaign)
local Maps = require(ReplicatedStorage.Shared.maps)
local camera = workspace.CurrentCamera

local Theme = require(script.Parent.Parent.ui.Theme)
local Screen = require(script.Parent.Parent.ui.Screen)
local Widgets = require(script.Parent.Parent.ui.Widgets)
local UI = require(script.Parent.Parent.ui.UI)
local MapDrawing = require(script.Parent.MapDrawing)
local MyProfile = require(script.Parent.Parent.menu.MyProfile)
local MenuFrame = require(script.Parent.Parent.menu.MenuFrame)
local Lobby = require(script.Parent.Parent.menu.Lobby)

local WorldMap: any = {}

WorldMap.overview = nil :: any -- { folder, map, areaId, level, color }

function WorldMap.fitCameraTo(
	w: number,
	h: number,
	y: number,
	topPx: number,
	bottomPx: number,
	cx: number?,
	cz: number?
)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 30
	local vp = camera.ViewportSize
	-- the GUI bands are measured on the scaled canvas; whatever the safe area cuts off counts as top
	topPx = topPx * UI.scale + math.max(0, vp.Y - Screen.gui.AbsoluteSize.Y)
	bottomPx = bottomPx * UI.scale
	local usableH = math.max(vp.Y - topPx - bottomPx, 100)
	local tanV = math.tan(math.rad(camera.FieldOfView) / 2)
	local aspect = vp.X / math.max(vp.Y, 1)
	-- distance so the map height fits the usable band and the width fits the screen
	local distH = (h / 2 * 1.08) / tanV * (vp.Y / usableH)
	local distW = (w / 2 * 1.06) / (tanV * aspect)
	local dist = math.max(distH, distW)
	-- shift the look point so the map centers inside the usable band
	local worldPerPx = 2 * dist * tanV / vp.Y
	local shiftZ = (bottomPx - topPx) / 2 * worldPerPx
	local center = Vector3.new(cx or 0, y, (cz or 0) + shiftZ)
	camera.CFrame = CFrame.lookAt(center + Vector3.new(0, dist, 0), center, Vector3.new(0, 0, -1))
end

function WorldMap.buildOverview()
	local level = MyProfile.profile.Level or 1
	local chunk, lap = Campaign.chunkForLevel(level)
	local _, chunkIdx = Campaign.chunkById(chunk.id)
	local myColor = MyProfile.colorById(MyProfile.profile.Color)
	local key = chunk.area .. ":" .. level .. ":" .. tostring(MyProfile.profile.Color)
	if WorldMap.overview and WorldMap.overview.key == key then
		return
	end
	if WorldMap.overview then
		WorldMap.overview.folder:Destroy()
	end
	local map = Maps.load("Area_" .. chunk.area)
	local folder = Instance.new("Folder")
	folder.Name = "Overview"
	local Y = Config.OverviewY
	MapDrawing.drawSurroundings(map, Y, folder)
	-- lobby backdrop: a war in full swing key art. Rival factions hold blocks of states (shades of one
	-- colour + an icon), a few grey states are still free, your conquered land is your colour with the
	-- star, and unit streams flow between rival bases. No text at all.
	local regs = map.regions
	local others = {}
	for _, c in Config.Colors do
		if c.c ~= myColor then
			others[#others + 1] = c.c
		end
	end
	local icons = { "♠", "♣", "▲", "♥", "♦" }
	local isDone = {}
	for i, r in regs do
		isDone[i] = Campaign.order(r.c) < Campaign.order(chunkIdx :: number) or lap > 1
	end
	-- faction seeds: farthest-point picks so the factions spread over the map
	local seeds = {}
	local nF = math.min(#others, math.max(3, #regs // 4))
	local first = 1
	for i, r in regs do
		if r.z < regs[first].z then
			first = i
		end
	end
	seeds[1] = first
	while #seeds < nF do
		local best, bestD = nil, -1
		for i, r in regs do
			local d = math.huge
			for _, s in seeds do
				d = math.min(d, (r.x - regs[s].x) ^ 2 + (r.z - regs[s].z) ^ 2)
			end
			if d > bestD then
				best, bestD = i, d
			end
		end
		seeds[#seeds + 1] = best
	end
	local owner = {} -- 0 neutral, -1 you, else faction index
	for i, r in regs do
		if isDone[i] then
			owner[i] = -1
		elseif i % 9 == 4 then
			owner[i] = 0
		else
			local bf, bd = 1, math.huge
			for f, s in seeds do
				local d = (r.x - regs[s].x) ^ 2 + (r.z - regs[s].z) ^ 2
				if d < bd then
					bf, bd = f, d
				end
			end
			owner[i] = bf
		end
	end
	local function baseDot(x: number, z: number, d: number, col: Color3, icon: string?)
		MapDrawing.mkPart(
			"Part",
			{
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(0.06, d, d),
				CFrame = CFrame.new(x, Y + 0.2, z) * CFrame.Angles(0, 0, math.rad(90)),
				Color = col,
				Parent = folder,
			}
		)
		if icon then
			local plate = MapDrawing.mkPart(
				"Part",
				{
					Size = Vector3.new(d, 0.05, d),
					CFrame = CFrame.new(x, Y + 0.24, z),
					Transparency = 1,
					Parent = folder,
				}
			)
			local sg = Widgets.new(
				"SurfaceGui",
				{
					Face = Enum.NormalId.Top,
					LightInfluence = 0,
					SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
					PixelsPerStud = 60,
					Parent = plate,
				}
			)
			local k = 0.62 * d
			local em = Widgets.new(
				"TextLabel",
				{
					Text = icon,
					Font = Enum.Font.BuilderSansBold,
					TextSize = 100,
					TextColor3 = Theme.WHITE,
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1 / k, 1 / k),
					Position = UDim2.fromScale(0.52, 0.5),
					AnchorPoint = Widgets.CENTER,
					Rotation = 90,
					Parent = sg,
				}
			)
			Widgets.new("UIScale", { Scale = k, Parent = em })
		end
	end
	local baseCol = {}
	for i, r in regs do
		local o = owner[i]
		local fam = if o == -1 then myColor elseif o == 0 then nil else others[o]
		local col = if fam then fam:Lerp(Theme.WHITE, ((i * 7) % 3) * 0.16) else Theme.BATTLE_NEUTRAL
		for k, p in r.p do
			MapDrawing.drawPoly(p, r.t[k], Y, col, folder)
			MapDrawing.drawOutline(p, Y + 0.13, 0.18, Theme.WHITE, folder)
		end
		local d = math.clamp(math.sqrt(r.a) * 0.3, 1.4, 3)
		baseCol[i] = if fam then fam:Lerp(Theme.BLACK, 0.45) else Theme.WHITE
		baseDot(r.x, r.z, d, baseCol[i], if o == -1 then "★" elseif o == 0 then nil else icons[(o - 1) % #icons + 1])
	end
	-- unit streams: each faction (and you, if you own land) attacks its nearest rival base
	local streams = {}
	local attackers = {}
	for f, s in seeds do
		attackers[#attackers + 1] = s
	end
	for i in regs do
		if owner[i] == -1 then
			attackers[#attackers + 1] = i
			break
		end
	end
	for _, a in attackers do
		local best, bd = nil, math.huge
		for i, r in regs do
			if owner[i] ~= owner[a] then
				local d = (r.x - regs[a].x) ^ 2 + (r.z - regs[a].z) ^ 2
				if d < bd then
					best, bd = i, d
				end
			end
		end
		if best then
			local A, B = Vector3.new(regs[a].x, Y + 0.18, regs[a].z), Vector3.new(regs[best].x, Y + 0.18, regs[best].z)
			local L = (B - A).Magnitude
			if L > 3 then
				local dots = {}
				for k = 1, 21 do
					dots[k] = MapDrawing.mkPart(
						"Part",
						{
							Shape = Enum.PartType.Cylinder,
							Size = Vector3.new(0.05, 0.7, 0.7),
							CFrame = CFrame.new(A),
							Color = baseCol[a],
							Parent = folder,
						}
					)
				end
				streams[#streams + 1] = { A = A, B = B, L = L, dots = dots, t = (#streams * 1.7) % L }
			end
		end
	end
	folder.Parent = workspace
	WorldMap.overview = { folder = folder, map = map, key = key, streams = streams }

	-- stage dots for the chunks of this area
	for _, c in Lobby.stageRow:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	local n = 0
	for pos, rid in Campaign.Route do
		local c, ci = Campaign.chunkById(rid)
		if c.area == chunk.area then
			n += 1
			local isCur = ci == chunkIdx
			local isDone = Campaign.order(ci) < Campaign.order(chunkIdx :: number)
			local dot = Widgets.new(
				"Frame",
				{
					Size = UDim2.fromOffset(if isCur then 30 else 24, if isCur then 30 else 24),
					BackgroundColor3 = if isDone
						then Theme.GREEN
						elseif isCur then Theme.WHITE
						else Color3.fromRGB(200, 205, 215),
					Parent = Lobby.stageRow,
				}
			)
			Widgets.new("UICorner", { CornerRadius = UDim.new(1, 0), Parent = dot })
			Widgets.new(
				"UIStroke",
				{ Thickness = 2, Color = if isCur then Theme.GREEN else Color3.fromRGB(170, 175, 190), Parent = dot }
			)
			Widgets.label(
				{
					Text = tostring((lap - 1) * #Campaign.Route + pos),
					Size = UDim2.fromScale(0.8, 0.8),
					Position = UDim2.fromScale(0.5, 0.5),
					AnchorPoint = Widgets.CENTER,
					TextColor3 = if isDone then Theme.WHITE else Theme.DARK,
					Parent = dot,
				},
				if isDone then Theme.GREEN:Lerp(Theme.BLACK, 0.3) else nil
			)
		end
	end
	local areaName = chunk.area
	for _, a in Campaign.Areas do
		if a.id == chunk.area then
			areaName = a.name
		end
	end
	Lobby.areaLbl.Text = areaName .. " · " .. chunk.name .. (if lap > 1 then ("  (World " .. lap .. ")") else "")
end

-- Animate the lobby's unit streams: rows of from base to base, looping
RunService.RenderStepped:Connect(function(dt: number)
	if
		not WorldMap.overview
		or not WorldMap.overview.streams
		or not MenuFrame.menu.Visible
		or WorldMap.overview.folder.Parent == nil
	then
		return
	end
	for _, s in WorldMap.overview.streams do
		s.t += dt * 6
		local dir = (s.B - s.A).Unit
		local side = Vector3.new(-dir.Z, 0, dir.X)
		local span = s.L - 2.2 -- start and end just outside the bases
		for k, p in s.dots do
			local row, col = (k - 1) // 3, (k - 1) % 3
			local along = (s.t - row * 0.95) % (span + 4) -- gap after each wave
			if along > span then
				p.Transparency = 1
			else
				p.Transparency = 0
				local pos = s.A + dir * (1.1 + along) + side * ((col - 1) * 0.85)
				p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
			end
		end
	end
end)

function WorldMap.showOverviewCamera()
	if not WorldMap.overview then
		return
	end
	WorldMap.fitCameraTo(WorldMap.overview.map.w, WorldMap.overview.map.h, Config.OverviewY, 40, Theme.NAV_H + 130) -- backdrop: fill the screen, buttons sit on top
end

return WorldMap
