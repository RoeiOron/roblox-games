--!strict
-- The main lobby's scenery on top of LobbyBuilder's gameplay pieces.
--   * Ridge: three stepped Lego cliff terraces (dirt checker, grass caps, drips) in an arc behind the three tier gates, so the gates
--     look cut into a mountain and the north horizon is framed; grass terrace tops, trees and rocks on them; waterfalls at both ends.
--   * The title "+1 FIZZ LAUNCH" on the ridge top between two giant soda rockets that spray fizz (the lobby's hero landmark).
--   * The fountain plaza: a round stepped plaza (pixel-round rings), hedges with gaps for the paths, benches.
--   * Paths: stone curbs + Lego street lamps (a few with real lights).
--   * Ground: flower beds, bushes, rocks, a pond with lily pads and a little dock (right side), a signpost at the fountain.
--   * Edges: hedge rows + trees along the island's rim, hanging roots under it; floating islands and brick clouds round it.
-- Everything is decoration except the ridge (you can walk / land on its terraces). Numbers: Config.Flight.Lobby.Look.
-- Called by LobbyBuilder.Build() (it passes its `blocked(x, z, margin)` test so nothing lands on a path or a gate).

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local K = require(ServerStorage.StyleKit.LegoKit)

local L: any = Config.Flight.Lobby
local P = K.Palette

local LobbyScenery = {}

type Blocked = (x: number, z: number, margin: number) -> boolean

local WHITE = Color3.new(1, 1, 1)

local function W(v: Vector3): Vector3
	return L.Center + v
end

local function sub(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- a point on the ridge arc (lobby-local, floor level): angle in degrees from north, + = left of the spawn's view
local function arc(r: number, angle: number): Vector3
	local c: Vector3 = L.Look.Ridge.Center
	local a = math.rad(angle)
	return Vector3.new(c.X + math.sin(a) * r, 0, c.Z + math.cos(a) * r)
end

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 0.4
	e.Rotation = NumberRange.new(0, 360)
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function anchorAt(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- Ridge: three cliff terraces in an arc behind the gates
local function buildRidge(m: Model, rng: Random)
	local R = L.Look.Ridge
	local ridge = sub(m, "Ridge")
	local center = W(R.Center)
	local terraces = R.Terraces
	local gap: number = R.Gap or 0 -- PORTAL LINE: the cut through the ridge (|x| < gap) where the avenue runs north
	for k, t in ipairs(terraces) do
		local nextR = if terraces[k + 1] then terraces[k + 1].R else t.R + R.BackDepth
		local gapA = if gap > 0 then math.deg(math.asin(math.min(1, gap / t.R))) else 0
		local ranges: { { number } } = if gapA > 0
			then { { -t.Span, -gapA }, { gapA, t.Span } }
			else { { -t.Span, t.Span } }
		for _, range in ipairs(ranges) do
			local a = range[1]
			while a < range[2] - 0.01 do
				local b = math.min(range[2], a + R.Step)
				local p1, p2 = W(arc(t.R, a)), W(arc(t.R, b))
				local mid = (p1 + p2) / 2
				local along = (p2 - p1).Unit
				local right = along:Cross(Vector3.yAxis)
				local towardCenter = Vector3.new(center.X - mid.X, 0, center.Z - mid.Z)
				local side = if towardCenter:Dot(right) > 0 then 1 else -1
				-- the cliff face (overlaps 2 studs at each end so the polyline has no gaps)
				K.Wall(ridge, p1 - along * 2, p2 + along * 2, {
					Height = t.H,
					Thick = R.Thick,
					ColorA = P.DirtA,
					ColorB = P.DirtB,
					Top = P.Grass,
					DripSide = side,
					Seed = k * 1000 + math.floor(a * 10),
				})
				-- the terrace top behind the face: grass, up to the next terrace's face (or the back)
				local depth = nextR - t.R - R.Thick / 2
				local am = (a + b) / 2
				local rm = t.R + R.Thick / 2 + depth / 2 - 0.5
				local fillMid = W(arc(rm, am))
				local chord = 2 * rm * math.sin(math.rad(b - a) / 2) + 6
				local body = t.H - 2
				local fillCF = CFrame.lookAt(fillMid, fillMid + along)
				K.Part(
					ridge,
					{
						Name = "TerraceBody",
						Size = Vector3.new(depth + 1, body, chord),
						CFrame = fillCF * CFrame.new(0, body / 2, 0),
						Color = if (k + math.floor(a / R.Step)) % 2 == 0 then P.DirtA else P.DirtB,
					}
				)
				K.Part(
					ridge,
					{
						Name = "TerraceTop",
						Size = Vector3.new(depth + 1, 1.5, chord),
						CFrame = fillCF * CFrame.new(0, body + 0.75, 0),
						Color = if k % 2 == 1 then P.GrassA else P.GrassB,
					}
				)
				a = b
			end
		end
		-- PORTAL LINE: the two walls of the cut, a checker cliff per terrace (stepped like the terraces), drips toward the avenue
		if gap > 0 then
			local function zOn(r: number): number
				return R.Center.Z + math.sqrt(math.max(0, r * r - gap * gap))
			end
			for _, s in ipairs({ -1, 1 }) do
				K.Wall(
					ridge,
					W(Vector3.new(s * gap, 0, zOn(t.R) - 3)),
					W(Vector3.new(s * gap, 0, zOn(nextR) + (if terraces[k + 1] then 0 else 2))),
					{
						Height = t.H,
						Thick = R.Thick,
						ColorA = P.DirtA,
						ColorB = P.DirtB,
						Top = P.Grass,
						DripSide = s,
						Seed = 7000 + k * 10 + s,
					}
				)
			end
		end
		-- the cut ends of a terrace: a stepped rock so the face does not just stop
		-- the cut ends of a terrace: a stepped dirt end with a grass cap, so the face does not just stop
		for _, s in ipairs({ -1, 1 }) do
			local depthEnd = nextR - t.R + R.Thick / 2
			local endP = W(arc(t.R - R.Thick / 2 + depthEnd / 2, s * (t.Span + 1.5)))
			local yaw = CFrame.Angles(0, math.rad(s * t.Span), 0)
			K.RoundBox(
				ridge,
				CFrame.new(endP + Vector3.new(0, (t.H - 2) / 2, 0)) * yaw,
				Vector3.new(depthEnd + 2, t.H - 2, 10),
				P.DirtB,
				2,
				"EndCliff"
			)
			K.RoundBox(
				ridge,
				CFrame.new(endP + Vector3.new(0, t.H - 1.2, 0)) * yaw,
				Vector3.new(depthEnd + 3, 2.4, 11),
				P.Grass,
				1,
				"EndCap"
			)
			for d = 1, 3 do
				K.Deco(
					ridge,
					{
						Name = "Drip",
						Size = Vector3.new(3, 2 + d, 1),
						CFrame = CFrame.new(endP + Vector3.new(0, t.H - 2.4 - (2 + d) / 2, 0))
							* yaw
							* CFrame.new((d - 2) * 6, 0, s * 5.6),
						Color = P.Grass,
					}
				)
			end
		end
	end
	-- trees and rocks on the terrace tops (not in front of a gate opening)
	local trees = sub(m, "RidgeTrees")
	for k, t in ipairs(terraces) do
		local nextR = if terraces[k + 1] then terraces[k + 1].R else t.R + R.BackDepth
		local n = R.TreesPerTerrace[k] or 0
		for i = 1, n do
			local a = -t.Span + 4 + (2 * t.Span - 8) * (i - 0.5 + rng:NextNumber(-0.3, 0.3)) / n
			local r = t.R + R.Thick / 2 + 3 + rng:NextNumber(0, math.max(1, nextR - t.R - R.Thick - 6))
			local at = W(arc(r, a)) + Vector3.new(0, t.H, 0)
			if gap > 0 and math.abs(arc(r, a).X) < gap + 8 then
				continue -- PORTAL LINE: not over the cut
			end
			if k == #terraces and math.abs(a) < (R.CrownClear or 0) then
				continue -- the giant bottles, the title and the flags stand there
			end
			if rng:NextNumber() < 0.8 then
				K.Tree(
					trees,
					CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
					{
						Scale = rng:NextNumber(0.9, 1.4),
						Seed = rng:NextInteger(1, 9999),
						Leaf = if rng:NextNumber() < 0.15 then P.LeafPink else nil,
					}
				)
			else
				K.Rock(
					trees,
					CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0),
					{ Scale = rng:NextNumber(0.8, 1.3), Seed = rng:NextInteger(1, 9999) }
				)
			end
		end
	end
end

-- Title + two giant soda rockets on the ridge top
local function giantBottle(parent: Instance, base: Vector3, scale: number, bottleId: string)
	local models = ServerStorage:FindFirstChild("BottleModels")
	local src = models and models:FindFirstChild(bottleId)
	if not (src and src:IsA("Model")) then
		warn(`[LobbyScenery] ServerStorage.BottleModels.{bottleId} missing: no giant bottle`)
		return
	end
	K.RoundBox(parent, CFrame.new(base + Vector3.new(0, 3, 0)), Vector3.new(26, 6, 26), P.StoneLight, 2, "Plinth")
	K.RoundBox(parent, CFrame.new(base + Vector3.new(0, 7.5, 0)), Vector3.new(19, 3, 19), P.StoneA, 1.5, "Plinth")
	local b = src:Clone()
	for _, d in ipairs(b:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
		elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	b:ScaleTo(scale)
	local cf, size = b:GetBoundingBox()
	local top = base + Vector3.new(0, 9, 0)
	b:PivotTo(
		b:GetPivot() + Vector3.new(top.X - cf.Position.X, top.Y + size.Y / 2 - cf.Position.Y, top.Z - cf.Position.Z)
	)
	b.Name = "GiantBottle"
	b.Parent = parent
	-- the fizz geyser out of its cap
	local G = L.Look.Geyser
	local nozzle = anchorAt(parent, "Geyser", CFrame.new(top + Vector3.new(0, size.Y + 1, 0)), Vector3.new(3, 1, 3))
	emitter(nozzle, {
		Color = ColorSequence.new(G.ColorA, G.ColorB),
		Rate = G.Rate,
		Speed = NumberRange.new(G.Speed * 0.75, G.Speed),
		Acceleration = Vector3.new(0, -G.Gravity, 0),
		Lifetime = NumberRange.new(1.8, 2.6),
		SpreadAngle = Vector2.new(12, 12),
		EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1.2),
			NumberSequenceKeypoint.new(0.4, 3.2),
			NumberSequenceKeypoint.new(1, 0.5),
		}),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.7, 0.3),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightEmission = 0.5,
	})
end

local function buildCrown(m: Model)
	local R = L.Look.Ridge
	local crown = sub(m, "Crown")
	local top = R.Terraces[#R.Terraces]
	local back = top.R + R.Thick / 2 + 8
	for _, g in ipairs(L.Look.GiantBottles) do
		giantBottle(crown, W(arc(back, g.Angle)) + Vector3.new(0, top.H - 0.5, 0), g.Scale, g.Bottle)
	end
	-- the title on two Lego pylons over the ridge top, facing the spawn (high enough to clear the W2 pyramid)
	local T = L.Look.Title
	local at = W(arc(top.R + R.Thick / 2 + 4, 0)) + Vector3.new(0, top.H - 0.5, 0)
	local face = W(L.SpawnAt)
	local cf = CFrame.lookAt(at, Vector3.new(face.X, at.Y, face.Z))
	local sign = K.Sign(crown, cf, L.Ui.Title, {
		Width = T.Width,
		Height = T.Height,
		Lift = T.Lift,
		Posts = false,
		Color = T.Color,
		Frame = T.Frame,
		TextColor = WHITE,
	})
	sign.Name = "TitleSign"
	local board = sign:FindFirstChild("Board")
	local sg = board and board:FindFirstChildOfClass("SurfaceGui")
	if sg and T.Pps then
		sg.PixelsPerStud = T.Pps -- big text (TextScaled stops at 100 px)
	end
	for s = -1, 1, 2 do
		K.Pillar(
			crown,
			cf * CFrame.new(s * (T.Width / 2 - 8), 0, 2.5),
			{ Width = T.Pylon, Height = T.Lift + 2, ColorA = T.Frame, ColorB = K.Shade(T.Frame, -0.2), Cap = P.Gold }
		)
	end
	-- a pair of flag poles beside the title
	for s = -1, 1, 2 do
		local base = W(arc(top.R + R.Thick / 2 + 4, s * T.FlagAngle)) + Vector3.new(0, top.H - 0.5, 0)
		K.Part(
			crown,
			{
				Name = "FlagPole",
				Size = Vector3.new(1.4, T.FlagHeight, 1.4),
				CFrame = CFrame.new(base + Vector3.new(0, T.FlagHeight / 2, 0)),
				Color = P.StoneLight,
			}
		)
		K.Part(
			crown,
			{
				Name = "FlagTop",
				Size = Vector3.new(2.4, 2.4, 2.4),
				CFrame = CFrame.new(base + Vector3.new(0, T.FlagHeight + 1, 0)),
				Color = P.Gold,
			}
		)
		for i = 0, 3 do
			local c = T.FlagColors[(i % #T.FlagColors) + 1]
			K.Deco(
				crown,
				{
					Name = "Flag",
					Size = Vector3.new(0.8, 3, 4),
					CFrame = CFrame.new(base + Vector3.new(0, T.FlagHeight - 2 - i * 3, 0))
						* CFrame.Angles(0, math.rad(s * T.FlagAngle), 0)
						* CFrame.new(0, 0, -2.6 - i * 0.2),
					Color = c,
				}
			)
		end
	end
end

-- Waterfalls at both ends of the ridge, into a pool at its foot
-- a waterfall's lip (CFrame at the foot of the cliff, -Z = toward the plaza) and the centre of its pool (world, floor level)
local function fallPool(f: any): (CFrame, Vector3)
	local Wf = L.Look.Waterfalls
	local R = L.Look.Ridge
	local t = R.Terraces[f.Terrace]
	local lip = W(arc(t.R - R.Thick / 2 - 0.6, f.Angle))
	local inward = Vector3.new(W(R.Center).X - lip.X, 0, W(R.Center).Z - lip.Z).Unit
	local cf = CFrame.lookAt(lip, lip + inward)
	return cf, (cf * CFrame.new(0, 0, -Wf.PoolRadius + 2)).Position
end

local function buildWaterfalls(m: Model)
	local Wf = L.Look.Waterfalls
	local R = L.Look.Ridge
	local falls = sub(m, "Waterfalls")
	for _, f in ipairs(Wf.List) do
		local t = R.Terraces[f.Terrace]
		local cf = fallPool(f) -- -Z = toward the plaza
		local h = t.H
		-- the falling water: stacked blocks in two blues with white streaks, a bit wider at the bottom
		local y = h
		local i = 0
		while y > 0 do
			local seg = math.min(4, y)
			local widen = (h - y) / h * Wf.Spread
			K.Deco(
				falls,
				{
					Name = "Water",
					Size = Vector3.new(Wf.Width + widen, seg, 2),
					CFrame = cf * CFrame.new(0, y - seg / 2, -1.2),
					Color = if i % 2 == 0 then Wf.ColorA else Wf.ColorB,
					Material = Enum.Material.Glass,
					Transparency = 0.15,
					CastShadow = false,
				}
			)
			if i % 3 == 1 then
				K.Deco(
					falls,
					{
						Name = "Streak",
						Size = Vector3.new(1, seg, 0.4),
						CFrame = cf * CFrame.new((i % 2 * 2 - 1) * (Wf.Width / 4), y - seg / 2, -2.4),
						Color = WHITE,
						CastShadow = false,
					}
				)
			end
			y -= seg
			i += 1
		end
		-- the lip of the fall on the terrace top
		K.Deco(
			falls,
			{
				Name = "Lip",
				Size = Vector3.new(Wf.Width + 2, 1.2, 8),
				CFrame = cf * CFrame.new(0, h + 0.2, 3.5),
				Color = Wf.ColorA,
				Material = Enum.Material.Glass,
				Transparency = 0.15,
				CastShadow = false,
			}
		)
		-- the pool at the foot: a stepped stone rim and water, foam blocks where the water lands
		local pool = cf * CFrame.new(0, 0, -Wf.PoolRadius + 2)
		K.Pad(falls, pool * CFrame.new(0, 0.2, 0), { Radius = Wf.PoolRadius, Color = Wf.ColorB, Rim = P.StoneLight })
		K.Deco(
			falls,
			{
				Name = "PoolWater",
				Size = Vector3.new(Wf.PoolRadius * 1.6, 0.6, Wf.PoolRadius * 1.6),
				CFrame = pool * CFrame.new(0, 1.8, 0),
				Color = Wf.ColorA,
				Material = Enum.Material.Glass,
				Transparency = 0.2,
				CastShadow = false,
			}
		)
		for k = 1, 5 do
			K.Deco(
				falls,
				{
					Name = "Foam",
					Size = Vector3.new(2.5, 1.4, 2.5),
					CFrame = cf * CFrame.new((k - 3) * (Wf.Width / 5), 2.2, -3),
					Color = WHITE,
					CastShadow = false,
				}
			)
		end
		local mist = anchorAt(falls, "Mist", cf * CFrame.new(0, 2, -3), Vector3.new(Wf.Width, 1, 2))
		emitter(mist, {
			Color = ColorSequence.new(WHITE),
			Rate = Wf.MistRate,
			Speed = NumberRange.new(2, 5),
			Lifetime = NumberRange.new(1.2, 2),
			SpreadAngle = Vector2.new(60, 60),
			Shape = Enum.ParticleEmitterShape.Box,
			EmissionDirection = Enum.NormalId.Top,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 3.5) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) }),
			LightEmission = 0.2,
		})
	end
end

-- Paths: curbs and street lamps
local function lamp(parent: Instance, base: Vector3, withLight: boolean)
	local Lp = L.Look.Lamps
	K.Part(
		parent,
		{
			Name = "LampFoot",
			Size = Vector3.new(2.4, 1.2, 2.4),
			CFrame = CFrame.new(base + Vector3.new(0, 0.6, 0)),
			Color = Lp.Metal,
		}
	)
	K.Part(
		parent,
		{
			Name = "LampPole",
			Size = Vector3.new(0.9, Lp.Height, 0.9),
			CFrame = CFrame.new(base + Vector3.new(0, 1.2 + Lp.Height / 2, 0)),
			Color = Lp.Metal,
		}
	)
	local head = base + Vector3.new(0, 1.2 + Lp.Height + 1.4, 0)
	K.Part(
		parent,
		{
			Name = "LampCap",
			Size = Vector3.new(3.2, 0.8, 3.2),
			CFrame = CFrame.new(head + Vector3.new(0, 1.6, 0)),
			Color = Lp.Metal,
		}
	)
	local glow = K.Deco(
		parent,
		{
			Name = "LampGlow",
			Size = Vector3.new(1.8, 2, 1.8),
			CFrame = CFrame.new(head),
			Color = Lp.Glow,
			Material = Enum.Material.Neon,
			CastShadow = false,
		}
	)
	K.Part(
		parent,
		{
			Name = "LampBase",
			Size = Vector3.new(3, 0.6, 3),
			CFrame = CFrame.new(head - Vector3.new(0, 1.5, 0)),
			Color = Lp.Metal,
		}
	)
	if withLight then
		local light = Instance.new("PointLight")
		light.Color = Lp.Glow
		light.Brightness = Lp.Brightness
		light.Range = Lp.Range
		light.Shadows = false
		light.Parent = glow
	end
end

local function buildPathDetails(m: Model)
	local Lp = L.Look.Lamps
	local details = sub(m, "PathDetails")
	local lit = 0
	local function along(
		from: Vector3,
		to: Vector3,
		width: number,
		startGap: number,
		endGap: number,
		withLamps: boolean
	)
		local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		local len = d.Magnitude
		if len < startGap + endGap + 4 then
			return
		end
		local dir = d.Unit
		local side = dir:Cross(Vector3.yAxis)
		-- curbs: one long low stone strip on each side
		local a, b = from + dir * startGap, to - dir * endGap
		local mid = (a + b) / 2
		local segLen = (b - a).Magnitude
		for s = -1, 1, 2 do
			local c = W(mid) + side * s * (width / 2 + 0.75) + Vector3.new(0, 0.5, 0)
			K.Part(
				details,
				{
					Name = "Curb",
					Size = Vector3.new(1.5, 1, segLen),
					CFrame = CFrame.lookAt(c, c + dir),
					Color = P.StoneLight,
				}
			)
		end
		-- lamps alternating sides
		local n = if withLamps then math.floor(segLen / Lp.Every) else 0
		for i = 1, n do
			local s = if i % 2 == 0 then 1 else -1
			local p = W(a + dir * (i - 0.5) * (segLen / n)) + side * s * (width / 2 + 3)
			lamp(details, p, lit < Lp.MaxLights and i % 2 == 1)
			if i % 2 == 1 then
				lit += 1
			end
		end
	end
	local f: Vector3 = L.Fountain
	local plazaR = if L.Hub then 26 else L.Look.Plaza.Radius -- Hub: no plaza; the lamps start 26 studs from the spawn
	along(L.SpawnAt, f, 16, 12, plazaR, false) -- no lamps: the short spawn path has the hint arch
	local J = L.Junction
	if J then -- the long trunk road north to the junction
		along(f, J.At, 28, plazaR + 16, J.R, true)
	end
	for _, g in ipairs(L.Gates) do
		local a = math.rad(g.Angle)
		local gp = if g.At then g.At else L.ArcCenter + Vector3.new(math.sin(a), 0, math.cos(a)) * L.ArcRadius
		local from = if J and (not g.At or g.Junction) then J.At else f
		along(from, gp, 16, if from == f then plazaR + 16 else J.R, 20, true)
	end
	for _, g in ipairs(L.SideGates) do
		local a = math.rad(g.Angle)
		local gp = L.ArcCenter + Vector3.new(math.sin(a), 0, math.cos(a)) * L.ArcRadius
		along(f, gp, 12, plazaR, 14, true)
	end
end

-- The fountain plaza: round stepped rings, hedges with gaps, benches
-- a pixel-round disc of radius r: strips along X (each strip one block), top face at y
local function disc(
	parent: Instance,
	center: Vector3,
	r: number,
	y: number,
	thick: number,
	colorA: Color3,
	colorB: Color3,
	strip: number,
	name: string
)
	local z = -r + strip / 2
	local i = 0
	while z < r do
		local half = math.sqrt(math.max(0, r * r - (math.abs(z) + strip / 2 - 0.5) ^ 2))
		half = math.floor(half / 2 + 0.5) * 2
		if half >= 2 then
			K.Part(
				parent,
				{
					Name = name,
					Size = Vector3.new(half * 2, thick, strip),
					CFrame = CFrame.new(center + Vector3.new(0, y - thick / 2, z)),
					Color = if i % 2 == 0 then colorA else colorB,
				}
			)
		end
		z += strip
		i += 1
	end
end

-- a pixel-round ring (outer radius ro, inner ri): per strip row one block, or two where the hole is
local function ring(
	parent: Instance,
	center: Vector3,
	ro: number,
	ri: number,
	y: number,
	thick: number,
	color: Color3,
	strip: number,
	name: string,
	deco: boolean?
)
	local z = -ro + strip / 2
	while z < ro do
		local zz = math.abs(z) + strip / 2 - 0.5
		local ho = math.floor(math.sqrt(math.max(0, ro * ro - zz * zz)) + 0.5)
		local hi = if math.abs(z) < ri
			then math.floor(math.sqrt(math.max(0, ri * ri - (math.abs(z) - strip / 2 + 0.5) ^ 2)) + 0.5)
			else 0
		local function block(x0: number, x1: number)
			if x1 - x0 >= 0.5 then
				local props = {
					Name = name,
					Size = Vector3.new(x1 - x0, thick, strip),
					CFrame = CFrame.new(center + Vector3.new((x0 + x1) / 2, y - thick / 2, z)),
					Color = color,
				}
				if deco then
					K.Deco(parent, props)
				else
					K.Part(parent, props)
				end
			end
		end
		if ho >= 1 then
			if hi < 1 then
				block(-ho, ho)
			else
				block(-ho, -hi)
				block(hi, ho)
			end
		end
		z += strip
	end
end
LobbyScenery.Ring = ring
LobbyScenery.Disc = disc

-- the looks-pass fountain (LobbyBuilder.buildFountain calls it): a pixel-round basin (bright blue
-- body, white rim) with a giant red / white Lego soda bottle on an island in the middle, fizzing from
-- its mouth (Look.Fountain.Mouth). Water parts are named "Water" (HalloweenKit tints them), the basin
-- "Basin", the island "Pedestal".
function LobbyScenery.Fountain(f: Instance, c: Vector3, water: Color3)
	local Fo = L.Look.Fountain
	ring(f, c, 24, 0, 4.4, 4.4, Fo.Basin, 2, "Basin") -- the solid basin body
	ring(f, c, 21.5, 0, 4.9, 0.5, water, 2, "Water", true) -- the water surface inside the rim
	ring(f, c, 24.5, 21.5, 6.2, 1.8, Fo.Rim, 2, "Rim") -- the rim on top
	ring(f, c, 5, 0, 6, 1.6, Fo.Rim, 1, "Pedestal") -- the island
	local b = CFrame.new(c + Vector3.new(0, 6, 0)) -- the bottle's foot
	K.Part(f, { Name = "Bottle", Size = Vector3.new(6, 5.2, 6), CFrame = b * CFrame.new(0, 2.6, 0), Color = Fo.Bottle })
	K.Part(f, { Name = "Label", Size = Vector3.new(6.4, 2, 6.4), CFrame = b * CFrame.new(0, 2.8, 0), Color = Fo.Label })
	K.Part(
		f,
		{ Name = "Shoulder", Size = Vector3.new(4.2, 1, 4.2), CFrame = b * CFrame.new(0, 5.7, 0), Color = Fo.Bottle }
	)
	K.Part(
		f,
		{ Name = "Neck", Size = Vector3.new(2.4, 1.8, 2.4), CFrame = b * CFrame.new(0, 7.1, 0), Color = Fo.Bottle }
	)
	K.Part(f, { Name = "Lip", Size = Vector3.new(2.8, 0.6, 2.8), CFrame = b * CFrame.new(0, 8.3, 0), Color = Fo.Label })
end

local function bench(parent: Instance, cf: CFrame)
	local wood, dark = P.Wood, P.WoodDark
	K.Part(
		parent,
		{ Name = "BenchSeat", Size = Vector3.new(7, 0.8, 2.4), CFrame = cf * CFrame.new(0, 1.8, 0), Color = wood }
	)
	K.Part(
		parent,
		{ Name = "BenchBack", Size = Vector3.new(7, 2.2, 0.6), CFrame = cf * CFrame.new(0, 3.3, 1.2), Color = wood }
	)
	for s = -1, 1, 2 do
		K.Part(
			parent,
			{
				Name = "BenchLeg",
				Size = Vector3.new(0.8, 1.6, 2.4),
				CFrame = cf * CFrame.new(s * 3, 0.8, 0),
				Color = dark,
			}
		)
	end
end

local function hedge(parent: Instance, cf: CFrame, len: number, color: Color3)
	K.RoundBox(parent, cf * CFrame.new(0, 2, 0), Vector3.new(len, 4, 3.5), color, 0.6, "Hedge")
end

-- The spawn lawns: flower plates along the path's curbs, a soda-crate stack, a bench on two soda cans
-- and a lamp pair on both sides of the spawn path (Look.SpawnProps; mirrored, x > 0 = left seen from
-- the spawn). Its own function, so it can be rebuilt alone in Edit:
-- LobbyScenery.SpawnProps(workspace.FlightCourses.MainLobby)
function LobbyScenery.SpawnProps(m: Instance)
	local old = m:FindFirstChild("SpawnProps")
	if old then
		old:Destroy()
	end
	local Sp = L.Look.SpawnProps
	if not Sp or L.Hub then
		return
	end
	local props = sub(m, "SpawnProps")
	local s0: Vector3 = L.SpawnAt
	local rng = Random.new(L.Look.Seed + 11)
	local colors = L.Look.Ground.FlowerColors
	for side = -1, 1, 2 do
		local function at(x: number, z: number): Vector3 -- lobby-local
			return s0 + Vector3.new(side * x, 0, z)
		end
		local function take(q: Vector3, r: number)
			LobbyScenery.Take(q.X, q.Z, r)
		end
		-- flower plates along the curb
		local F = Sp.Flowers
		local z, i = F.From, 0
		while z <= F.To do
			local q = at(F.X, z)
			local p = W(q)
			K.Part(
				props,
				{
					Name = "FlowerPlate",
					Size = Vector3.new(2.4, 0.6, 2.4),
					CFrame = CFrame.new(p + Vector3.new(0, 0.3, 0)),
					Color = F.Plate,
				}
			)
			K.Deco(
				props,
				{
					Name = "Stem",
					Size = Vector3.new(0.5, 1.4, 0.5),
					CFrame = CFrame.new(p + Vector3.new(0, 1.3, 0)),
					Color = Color3.fromRGB(60, 160, 60),
				}
			)
			K.Deco(
				props,
				{
					Name = "Bloom",
					Size = Vector3.new(1.4, 1, 1.4),
					CFrame = CFrame.new(p + Vector3.new(0, 2.4, 0)),
					Color = colors[(i + (if side > 0 then 0 else 2)) % #colors + 1],
				}
			)
			take(q, 2)
			z += F.Every
			i += 1
		end
		-- a stack of soda crates (two side by side, one on top) with green bottles in them, facing the path
		local C = Sp.Crates
		local base = CFrame.lookAt(W(at(C.X, C.Z)), W(at(0, C.Z)))
		local function crate(cf: CFrame)
			K.RoundBox(props, cf, Vector3.new(5, 4, 5), C.Color, 0.5, "Crate")
			for bx = -1, 1, 2 do
				for bz = -1, 1, 2 do
					K.Deco(
						props,
						{
							Name = "CrateBottle",
							Size = Vector3.new(1, 1.4, 1),
							CFrame = cf * CFrame.new(bx * 1.2, 2.5, bz * 1.2),
							Color = C.Glass,
						}
					)
				end
			end
			K.Deco(
				props,
				{
					Name = "CrateLabel",
					Size = Vector3.new(3, 1.2, 0.3),
					CFrame = cf * CFrame.new(0, 0.2, -2.55),
					Color = C.Cap,
				}
			)
		end
		crate(base * CFrame.new(-2.7, 2, 0) * CFrame.Angles(0, rng:NextNumber(-0.1, 0.1), 0))
		crate(base * CFrame.new(2.7, 2, 0.4) * CFrame.Angles(0, rng:NextNumber(-0.1, 0.1), 0))
		crate(base * CFrame.new(0.2, 6.1, 0.2) * CFrame.Angles(0, 0.25 * side, 0))
		take(at(C.X, C.Z), 6)
		-- a bench on two soda cans, facing the path
		local B = Sp.Bench
		local bcf = CFrame.lookAt(W(at(B.X, B.Z)), W(at(0, B.Z)))
		for bx = -1, 1, 2 do
			K.Part(
				props,
				{
					Name = "BenchCan",
					Size = Vector3.new(3, 3, 3),
					CFrame = bcf * CFrame.new(bx * 3.4, 1.5, 0),
					Color = B.Can,
				}
			)
			K.Part(
				props,
				{
					Name = "BenchCanRim",
					Size = Vector3.new(3.2, 0.4, 3.2),
					CFrame = bcf * CFrame.new(bx * 3.4, 3.2, 0),
					Color = B.Rim,
				}
			)
		end
		K.Part(
			props,
			{
				Name = "BenchSeat",
				Size = Vector3.new(10, 0.8, 3.2),
				CFrame = bcf * CFrame.new(0, 3.8, 0),
				Color = P.Wood,
			}
		)
		K.Part(
			props,
			{
				Name = "BenchBack",
				Size = Vector3.new(10, 2.4, 0.6),
				CFrame = bcf * CFrame.new(0, 5.4, 1.5),
				Color = P.Wood,
			}
		)
		take(at(B.X, B.Z), 6)
		-- a lamp pair (glow only: the path lamps already have the lights)
		if Sp.Lamps then
			for _, lz in ipairs(Sp.Lamps.Z) do
				lamp(props, W(at(Sp.Lamps.X, lz)), false)
				take(at(Sp.Lamps.X, lz), 2)
			end
		end
	end
end

local function buildPlaza(m: Model)
	if L.Hub then
		return -- Hub: no fountain plaza, the spawn stands on the bare lawn
	end
	local Pz = L.Look.Plaza
	local plaza = sub(m, "Plaza")
	local c = W(L.Fountain)
	-- rings: outer cream, middle light stone, inner checker (each 0.3 higher = steps)
	disc(plaza, c, Pz.Radius, 0.35, 0.7, P.PathA, P.PathB, 4, "PlazaOuter")
	disc(plaza, c, Pz.Radius - 6, 0.65, 0.7, P.StoneLight, P.Cream, 4, "PlazaMid")
	-- hedges on the rim, with gaps where the paths come in
	local gaps = { 180 } -- the spawn path (south)
	if PortalLayout.Enabled() then
		table.insert(gaps, 0) -- the Portal Line's walkway (north)
	end
	for _, g in ipairs(L.Gates) do
		table.insert(gaps, g.Angle)
	end
	for _, g in ipairs(L.SideGates) do
		table.insert(gaps, g.Angle)
	end
	local function inGap(a: number): boolean
		for _, g in ipairs(gaps) do
			local d = math.abs(((a - g + 180) % 360) - 180)
			if d < Pz.GapDegrees then
				return true
			end
		end
		return false
	end
	local step = Pz.HedgeStep
	local a = 0
	while a < 360 do
		local am = a + step / 2
		if not inGap(am) then
			local rad = math.rad(am)
			local p = c + Vector3.new(math.sin(rad), 0, math.cos(rad)) * (Pz.Radius + 2.5)
			local chord = 2 * (Pz.Radius + 2.5) * math.sin(math.rad(step) / 2) + 0.6
			local tangent = Vector3.new(math.cos(rad), 0, -math.sin(rad))
			hedge(
				plaza,
				CFrame.lookAt(p, p + Vector3.new(math.sin(rad), 0, math.cos(rad))) * CFrame.Angles(0, math.pi / 2, 0),
				chord,
				if math.floor(a / step) % 2 == 0 then Pz.Hedge else K.Shade(Pz.Hedge, -0.08)
			)
			-- a flower row on top every other block
			if math.floor(a / step) % 3 == 0 then
				for k = -1, 1 do
					K.Deco(
						plaza,
						{
							Name = "HedgeFlower",
							Size = Vector3.new(1.2, 1, 1.2),
							CFrame = CFrame.new(p + tangent * k * (chord / 3) + Vector3.new(0, 4.4, 0)),
							Color = Pz.FlowerColors[((math.floor(a) + k) % #Pz.FlowerColors) + 1],
						}
					)
				end
			end
		end
		a += step
	end
	-- benches inside the rim, facing the fountain, between the gaps
	for _, ang in ipairs(Pz.BenchAngles) do
		local rad = math.rad(ang)
		local p = c + Vector3.new(math.sin(rad), 0, math.cos(rad)) * (Pz.Radius - 4)
		bench(
			plaza,
			CFrame.lookAt(p + Vector3.new(0, 0.6, 0), Vector3.new(c.X, p.Y + 0.6, c.Z)) * CFrame.Angles(0, math.pi, 0)
		)
	end
end

-- Ground: flower beds, bushes, rocks, the pond, the signpost
local function flowerBed(parent: Instance, cf: CFrame, size: Vector2, colors: { Color3 }, rng: Random)
	K.Part(
		parent,
		{
			Name = "BedRim",
			Size = Vector3.new(size.X + 2, 1.2, size.Y + 2),
			CFrame = cf * CFrame.new(0, 0.6, 0),
			Color = P.WoodDark,
		}
	)
	K.Part(
		parent,
		{
			Name = "BedSoil",
			Size = Vector3.new(size.X, 1.3, size.Y),
			CFrame = cf * CFrame.new(0, 0.75, 0),
			Color = Color3.fromRGB(110, 76, 50),
		}
	)
	local nx, nz = math.floor(size.X / 2.4), math.floor(size.Y / 2.4)
	for ix = 0, nx - 1 do
		for iz = 0, nz - 1 do
			if rng:NextNumber() < 0.7 then
				local x = -size.X / 2 + 1.2 + ix * (size.X - 2.4) / math.max(1, nx - 1)
				local z = -size.Y / 2 + 1.2 + iz * (size.Y - 2.4) / math.max(1, nz - 1)
				K.Deco(
					parent,
					{
						Name = "Bloom",
						Size = Vector3.new(1.4, 1.2, 1.4),
						CFrame = cf * CFrame.new(x, 2.2, z),
						Color = colors[rng:NextInteger(1, #colors)],
					}
				)
			end
		end
	end
end

local function bush(parent: Instance, at: Vector3, s: number, color: Color3, rng: Random)
	K.RoundBox(
		parent,
		CFrame.new(at + Vector3.new(0, 2.2 * s, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
		Vector3.new(6, 4.4, 5) * s,
		color,
		0.8 * s,
		"Bush"
	)
	K.RoundBox(
		parent,
		CFrame.new(at + Vector3.new(1.4 * s, 4.6 * s, 0.4 * s)),
		Vector3.new(3.6, 2.6, 3.4) * s,
		K.Shade(color, 0.08),
		0.5 * s,
		"Bush"
	)
end

local function buildPond(parent: Instance, rng: Random)
	local Pd = L.Look.Pond
	local pond = sub(parent, "Pond")
	local c = W(Pd.At)
	-- a stepped stone rim and glassy water, pixel-round
	disc(pond, c, Pd.Radius + 2, 0.6, 1.2, P.StoneLight, P.StoneA, 4, "PondRim")
	disc(pond, c, Pd.Radius, 0.75, 0.4, Pd.Water, K.Shade(Pd.Water, -0.06), 4, "PondWater")
	-- lily pads + a pink flower on some
	for i = 1, Pd.Lilies do
		local a = rng:NextNumber(0, 6.28)
		local r = rng:NextNumber(3, Pd.Radius - 4)
		local p = c + Vector3.new(math.cos(a) * r, 0.85, math.sin(a) * r)
		K.Deco(
			pond,
			{
				Name = "Lily",
				Size = Vector3.new(3, 0.3, 3),
				CFrame = CFrame.new(p) * CFrame.Angles(0, a, 0),
				Color = Color3.fromRGB(70, 170, 70),
			}
		)
		if i % 2 == 0 then
			K.Deco(
				pond,
				{
					Name = "LilyFlower",
					Size = Vector3.new(1, 0.8, 1),
					CFrame = CFrame.new(p + Vector3.new(0.4, 0.5, 0.3)),
					Color = P.LeafPink,
				}
			)
		end
	end
	-- reeds on the far side
	for i = 1, 8 do
		local a = math.rad(Pd.ReedAngle) + (i - 4.5) * 0.12
		local p = c + Vector3.new(math.sin(a), 0, math.cos(a)) * (Pd.Radius + 0.5)
		local h = rng:NextNumber(3, 6)
		K.Deco(
			pond,
			{
				Name = "Reed",
				Size = Vector3.new(0.6, h, 0.6),
				CFrame = CFrame.new(p + Vector3.new(0, h / 2, 0)),
				Color = Color3.fromRGB(90, 150, 60),
			}
		)
		K.Deco(
			pond,
			{
				Name = "ReedTop",
				Size = Vector3.new(0.9, 1.4, 0.9),
				CFrame = CFrame.new(p + Vector3.new(0, h + 0.5, 0)),
				Color = Color3.fromRGB(130, 90, 50),
			}
		)
	end
	-- a small wooden dock into the water
	local dockDir = Vector3.new(math.sin(math.rad(Pd.DockAngle)), 0, math.cos(math.rad(Pd.DockAngle)))
	local dockStart = c + dockDir * (Pd.Radius + 3)
	local dockMid = dockStart - dockDir * 6
	K.Part(
		pond,
		{
			Name = "Dock",
			Size = Vector3.new(5, 0.8, 12),
			CFrame = CFrame.lookAt(dockMid + Vector3.new(0, 1.6, 0), dockMid + Vector3.new(0, 1.6, 0) - dockDir),
			Color = P.Wood,
		}
	)
	for s = -1, 1, 2 do
		local side = dockDir:Cross(Vector3.yAxis) * s * 2.2
		K.Part(
			pond,
			{
				Name = "DockPost",
				Size = Vector3.new(0.9, 3, 0.9),
				CFrame = CFrame.new(dockStart - dockDir * 11 + side + Vector3.new(0, 1.2, 0)),
				Color = P.WoodDark,
			}
		)
	end
end

-- the stream from a waterfall's pool to the pond: a gently winding strip of water on a dark bed, stone edges, a plank bridge
local function streamEnds(): (Vector3?, Vector3?)
	local S = L.Look.Stream
	local f = S and L.Look.Waterfalls.List[S.From]
	if not f then
		return nil, nil
	end
	local _, pool = fallPool(f)
	local pond = W(L.Look.Pond.At)
	local dir = Vector3.new(pond.X - pool.X, 0, pond.Z - pool.Z).Unit
	return pool + dir * (L.Look.Waterfalls.PoolRadius - 1), pond - dir * (L.Look.Pond.Radius - 1)
end

local function buildStream(parent: Instance)
	local S = L.Look.Stream
	local from, to = streamEnds()
	if not (S and from and to) then
		return
	end
	local stream = sub(parent, "Stream")
	local d = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	local len = d.Magnitude
	local dir = d.Unit
	local side = dir:Cross(Vector3.yAxis)
	local n = math.max(2, math.floor(len / S.Segment))
	local prev = from
	local bridgeCF: CFrame? = nil
	for i = 1, n do
		local t = i / n
		local p = from + dir * (len * t) + side * (if i < n then math.sin(t * math.pi * S.Waves) * S.Meander else 0)
		local mid = (prev + p) / 2
		local segLen = (p - prev).Magnitude + 1
		local cf = CFrame.lookAt(mid, mid + (p - prev).Unit)
		K.Deco(
			stream,
			{
				Name = "StreamBed",
				Size = Vector3.new(S.Width + 0.4, 0.3, segLen),
				CFrame = cf * CFrame.new(0, 0.15, 0),
				Color = S.Bed,
				CastShadow = false,
			}
		)
		K.Deco(
			stream,
			{
				Name = "StreamWater",
				Size = Vector3.new(S.Width, 0.4, segLen),
				CFrame = cf * CFrame.new(0, 0.55, 0),
				Color = if i % 2 == 0 then S.ColorA else S.ColorB,
				Material = Enum.Material.Glass,
				Transparency = 0.15,
				CastShadow = false,
			}
		)
		for s = -1, 1, 2 do
			K.Part(
				stream,
				{
					Name = "StreamEdge",
					Size = Vector3.new(1.4, 1, segLen + 0.6),
					CFrame = cf * CFrame.new(s * (S.Width / 2 + 0.7), 0.5, 0),
					Color = if (i + s) % 3 == 0 then P.StoneA else P.StoneLight,
				}
			)
		end
		if not bridgeCF and t >= S.BridgeAt then
			bridgeCF = cf
		end
		prev = p
	end
	-- the plank bridge across the middle
	if bridgeCF then
		local span = S.Width + 6
		for k = -1, 1 do
			K.Part(
				stream,
				{
					Name = "BridgePlank",
					Size = Vector3.new(span, 0.6, 1.6),
					CFrame = bridgeCF * CFrame.new(0, 1.5, k * 1.8),
					Color = if k == 0 then P.Wood else K.Shade(P.Wood, -0.1),
				}
			)
		end
		for s = -1, 1, 2 do
			K.Part(
				stream,
				{
					Name = "BridgeFoot",
					Size = Vector3.new(1.4, 1.2, 6),
					CFrame = bridgeCF * CFrame.new(s * (span / 2 - 0.7), 0.6, 0),
					Color = P.WoodDark,
				}
			)
			for k = -1, 1, 2 do
				K.Part(
					stream,
					{
						Name = "BridgePost",
						Size = Vector3.new(0.8, 2.6, 0.8),
						CFrame = bridgeCF * CFrame.new(s * (span / 2 - 0.7), 2.9, k * 2.6),
						Color = P.WoodDark,
					}
				)
			end
		end
		for k = -1, 1, 2 do
			K.Part(
				stream,
				{
					Name = "BridgeRail",
					Size = Vector3.new(span, 0.6, 0.6),
					CFrame = bridgeCF * CFrame.new(0, 4, k * 2.6),
					Color = P.Wood,
				}
			)
		end
	end
end

local function buildSignpost(parent: Instance)
	if L.Hub then
		return -- Hub: no signpost beside the spawn
	end
	local S = L.Look.Signpost
	local post = sub(parent, "Signpost")
	local base = W(L.Fountain + S.Offset)
	K.Part(
		post,
		{
			Name = "Post",
			Size = Vector3.new(1.4, S.Height, 1.4),
			CFrame = CFrame.new(base + Vector3.new(0, S.Height / 2, 0)),
			Color = P.WoodDark,
		}
	)
	K.Part(
		post,
		{
			Name = "PostTop",
			Size = Vector3.new(2, 1, 2),
			CFrame = CFrame.new(base + Vector3.new(0, S.Height + 0.5, 0)),
			Color = P.Gold,
		}
	)
	for i, arm in ipairs(S.Arms) do
		local a = math.rad(arm.Angle)
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		local y = S.Height - 1.6 - (i - 1) * 2.4
		local at = base + dir * (arm.Width / 2 + 0.8) + Vector3.new(0, y, 0)
		-- the board points along dir; its text faces sideways (toward the reader at the spawn side)
		local face = dir:Cross(Vector3.yAxis)
		local cf = CFrame.lookAt(at, at + face)
		local board =
			K.Part(post, { Name = "Arm", Size = Vector3.new(arm.Width, 2, 0.6), CFrame = cf, Color = arm.Color })
		local sg = Instance.new("SurfaceGui")
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 24
		sg.LightInfluence = 0
		sg.MaxDistance = 160
		sg.Parent = board
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(0.94, 0.86)
		l.Position = UDim2.fromScale(0.03, 0.07)
		l.Font = K.Font
		l.TextScaled = true
		l.TextColor3 = WHITE
		l.Text = arm.Text
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = P.Ink
		st.Parent = l
		l.Parent = sg
		local back = sg:Clone()
		back.Face = Enum.NormalId.Back
		back.Parent = board
		-- the arrow tip
		K.Part(
			post,
			{
				Name = "ArmTip",
				Size = Vector3.new(1.4, 1.4, 0.6),
				CFrame = cf * CFrame.new(arm.Width / 2 + 0.6, 0, 0) * CFrame.Angles(0, 0, math.rad(45)),
				Color = arm.Color,
			}
		)
	end
end

local function buildGround(m: Model, blocked: Blocked, rng: Random)
	local G = L.Look.Ground
	local ground = sub(m, "Ground")
	local sx, sz = L.Size.X, L.Size.Y
	-- flower beds near the paths and the plaza
	local placed, tries = 0, 0
	while placed < G.FlowerBeds and tries < 600 do
		tries += 1
		local x, z = rng:NextNumber(-sx / 2 + 20, sx / 2 - 20), rng:NextNumber(-sz / 2 + 20, sz / 2 - 30)
		if not blocked(x, z, 9) and not LobbyScenery.Taken(x, z, 10) then
			local size = Vector2.new(rng:NextInteger(3, 5) * 2.4, rng:NextInteger(2, 3) * 2.4)
			flowerBed(
				ground,
				CFrame.new(W(Vector3.new(x, 0, z)))
					* CFrame.Angles(0, math.rad(rng:NextInteger(0, 3) * 90 + rng:NextNumber(-12, 12)), 0),
				size,
				G.FlowerColors,
				rng
			)
			LobbyScenery.Take(x, z, 10)
			placed += 1
		end
	end
	-- bushes in small clusters
	placed, tries = 0, 0
	while placed < G.Bushes and tries < 900 do
		tries += 1
		local x, z = rng:NextNumber(-sx / 2 + 10, sx / 2 - 10), rng:NextNumber(-sz / 2 + 10, sz / 2 - 20)
		if not blocked(x, z, 5) and not LobbyScenery.Taken(x, z, 5) then
			local s = rng:NextNumber(0.8, 1.3)
			bush(ground, W(Vector3.new(x, 0, z)), s, if rng:NextNumber() < 0.5 then G.BushA else G.BushB, rng)
			LobbyScenery.Take(x, z, 5)
			placed += 1
		end
	end
	-- the pond with its dock (right side) and the stream into it, and the signpost at the plaza
	buildPond(ground, rng)
	buildStream(ground)
	buildSignpost(ground)
end

-- The island's rim: hedges with trees behind, roots under the edge
local function buildRim(m: Model, blocked: Blocked, rng: Random)
	local Rm = L.Look.Rim
	local rim = sub(m, "Rim")
	local sx, sz = L.Size.X, L.Size.Y
	local function run(a: Vector3, b: Vector3)
		local d = b - a
		local len = d.Magnitude
		local dir = d.Unit
		local n = math.floor(len / Rm.HedgeLen)
		for i = 0, n - 1 do
			local p = a + dir * ((i + 0.5) * len / n)
			if not blocked(p.X, p.Z, 2) and rng:NextNumber() < Rm.HedgeChance then
				hedge(rim, CFrame.lookAt(W(p), W(p) + dir), len / n - 1, if i % 2 == 0 then Rm.HedgeA else Rm.HedgeB)
			end
		end
	end
	local inset = Rm.Inset
	-- south, west, east edges (the north is the ridge)
	run(Vector3.new(-sx / 2 + inset, 0, -sz / 2 + inset), Vector3.new(sx / 2 - inset, 0, -sz / 2 + inset))
	run(Vector3.new(-sx / 2 + inset, 0, -sz / 2 + inset + 10), Vector3.new(-sx / 2 + inset, 0, sz / 2 - 10))
	run(Vector3.new(sx / 2 - inset, 0, -sz / 2 + inset + 10), Vector3.new(sx / 2 - inset, 0, sz / 2 - 10))
	-- hanging roots under the island's edge
	local roots = sub(m, "Roots")
	for _ = 1, Rm.Roots do
		local side = rng:NextInteger(1, 4)
		local x, z
		if side == 1 then
			x, z = rng:NextNumber(-sx / 2, sx / 2), -sz / 2 + 2
		elseif side == 2 then
			x, z = rng:NextNumber(-sx / 2, sx / 2), sz / 2 - 2
		elseif side == 3 then
			x, z = -sx / 2 + 2, rng:NextNumber(-sz / 2, sz / 2)
		else
			x, z = sx / 2 - 2, rng:NextNumber(-sz / 2, sz / 2)
		end
		local len = rng:NextNumber(8, 22)
		local root = W(Vector3.new(x, -4 - len / 2, z))
		K.Deco(
			roots,
			{
				Name = "Root",
				Size = Vector3.new(1.4, len, 1.4),
				CFrame = CFrame.new(root) * CFrame.Angles(rng:NextNumber(-0.15, 0.15), 0, rng:NextNumber(-0.15, 0.15)),
				Color = if rng:NextNumber() < 0.5 then P.TrunkDark else Color3.fromRGB(80, 150, 60),
			}
		)
	end
end

-- Sky: floating islands and brick clouds round the lobby
local function floatingIsland(parent: Instance, c: Vector3, size: number, rng: Random)
	local isl = sub(parent, "FloatingIsland")
	K.RoundBox(isl, CFrame.new(c), Vector3.new(size, 4, size * 0.8), P.Grass, 1, "IsleTop")
	local y = -4
	local k = 1
	while k > 0.25 do
		k -= 0.22
		K.RoundBox(
			isl,
			CFrame.new(c + Vector3.new(rng:NextNumber(-1, 1), y, rng:NextNumber(-1, 1))),
			Vector3.new(size * k, 5, size * 0.8 * k),
			if y % 2 == 0 then P.DirtA else P.DirtB,
			1,
			"IsleDirt"
		)
		y -= 5
	end
	for _ = 1, math.max(1, math.floor(size / 14)) do
		K.Tree(
			isl,
			CFrame.new(
				c + Vector3.new(rng:NextNumber(-size * 0.3, size * 0.3), 2, rng:NextNumber(-size * 0.25, size * 0.25))
			),
			{ Scale = rng:NextNumber(0.7, 1.1), Seed = rng:NextInteger(1, 9999) }
		)
	end
end

local function cloud(parent: Instance, c: Vector3, s: number, rng: Random)
	local cl = sub(parent, "Cloud")
	K.RoundBox(cl, CFrame.new(c), Vector3.new(24, 8, 14) * s, WHITE, 2 * s, "Puff")
	K.RoundBox(cl, CFrame.new(c + Vector3.new(-8, 4, 1) * s), Vector3.new(12, 8, 10) * s, WHITE, 1.5 * s, "Puff")
	K.RoundBox(
		cl,
		CFrame.new(c + Vector3.new(6, 5, -1) * s),
		Vector3.new(14, 9, 11) * s,
		K.Shade(Color3.fromRGB(235, 245, 255), 0.3),
		1.5 * s,
		"Puff"
	)
	if rng:NextNumber() < 0.5 then
		K.RoundBox(cl, CFrame.new(c + Vector3.new(14, -1, 2) * s), Vector3.new(10, 6, 8) * s, WHITE, 1 * s, "Puff")
	end
end

-- soft launch: no cloud at walking height over the island, the bridges or their platforms (clouds sat
-- on the pads / blocked the view)
local function cloudBlocked(c: Vector3, s: number): boolean
	local l = c - L.Center
	if l.Y < -14 or l.Y > 60 then
		return false
	end
	local sx, sz = L.Size.X, L.Size.Y
	local r = 16 * s
	if math.abs(l.X) < sx / 2 + r and l.Z > -sz / 2 - r and l.Z < sz / 2 + r then
		return true
	end
	local B = L.Bridges
	if B then
		local M, Fm = B.Meadow, B.Farm
		if
			math.abs(l.X) < M.PlatformWidth / 2 + r
			and l.Z < -sz / 2 + r
			and l.Z > -sz / 2 - M.Length - M.PlatformDepth - r
		then
			return true
		end
		if
			not Fm.Off
			and l.X > sx / 2 - r
			and l.X < sx / 2 + Fm.Length + Fm.PlatformSize + r
			and math.abs(l.Z - Fm.Z) < Fm.PlatformSize / 2 + r
		then
			return true
		end
	end
	return false
end

local function buildSky(m: Model, rng: Random)
	local Sk = L.Look.Sky
	local sky = sub(m, "Sky")
	for _, isl in ipairs(Sk.Islands) do
		local k = if L.Bridges then L.Size.X / 340 else 1 -- soft launch: the island is 1.5x bigger, so the floating islands round it move out with it (they sat inside it)
		floatingIsland(sky, W(Vector3.new(isl.At.X * k, isl.At.Y, isl.At.Z * k)), isl.Size, rng)
	end
	for i = 1, Sk.Clouds do
		local a = (i / Sk.Clouds) * 2 * math.pi + rng:NextNumber(-0.2, 0.2)
		local r = rng:NextNumber(Sk.CloudR[1], Sk.CloudR[2])
		local y = rng:NextNumber(Sk.CloudY[1], Sk.CloudY[2])
		local c = W(Vector3.new(math.sin(a) * r, y, L.Look.Ridge.Center.Z + math.cos(a) * r))
		local cs = rng:NextNumber(0.9, 1.8)
		if not cloudBlocked(c, cs) then
			cloud(sky, c, cs, rng)
		end
	end
	-- the cloud sea under the island
	for _ = 1, Sk.UnderClouds do
		local a = rng:NextNumber(0, 2 * math.pi)
		local r = rng:NextNumber(40, Sk.CloudR[2])
		cloud(
			sky,
			W(Vector3.new(math.sin(a) * r, Sk.UnderY + rng:NextNumber(-10, 10), math.cos(a) * r)),
			rng:NextNumber(1.6, 2.6),
			rng
		)
	end
end

-- The UPGRADE & SHOPPING side gate: a striped awning, two soda bottles on plinths, crates
local function buildShop(m: Model, rng: Random)
	local Sh = L.Look.Shop
	local g = L.SideGates[1]
	if not (Sh and g) then
		return
	end
	local shop = sub(m, "ShopDressing")
	local a = math.rad(g.Angle)
	local p = W(L.ArcCenter + Vector3.new(math.sin(a), 0, math.cos(a)) * L.ArcRadius)
	local c = W(L.ArcCenter)
	local cf = CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z)) -- like LobbyBuilder.gateCF: faces the plaza
	local GW, GH = L.SideGateWidth, L.SideGateHeight
	-- awning over the gate: stripes sloping out toward the plaza
	local n = 10
	local width = GW + 16
	for i = 0, n - 1 do
		local x = -width / 2 + width * (i + 0.5) / n
		K.Part(
			shop,
			{
				Name = "Awning",
				Size = Vector3.new(width / n, 1, 9),
				CFrame = cf * CFrame.new(x, GH + 12.5, -6) * CFrame.Angles(math.rad(-18), 0, 0),
				Color = Sh.Awning[(i % #Sh.Awning) + 1],
			}
		)
	end
	for i = 0, n - 1 do
		local x = -width / 2 + width * (i + 0.5) / n
		if i % 2 == 0 then
			K.Deco(
				shop,
				{
					Name = "AwningFringe",
					Size = Vector3.new(width / n, 1.6, 1),
					CFrame = cf * CFrame.new(x, GH + 10.2, -10.6),
					Color = Sh.Awning[1],
				}
			)
		end
	end
	-- soda bottles either side
	for _, b in ipairs(Sh.Bottles) do
		local base = (cf * CFrame.new(b.Side * (GW / 2 + 15), 0, -4)).Position
		local models = ServerStorage:FindFirstChild("BottleModels")
		local src = models and models:FindFirstChild(b.Bottle)
		K.RoundBox(shop, CFrame.new(base + Vector3.new(0, 1.5, 0)), Vector3.new(9, 3, 9), P.StoneLight, 1, "Plinth")
		if src and src:IsA("Model") then
			local clone = src:Clone()
			for _, d in ipairs(clone:GetDescendants()) do
				if d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.CanTouch = false
				elseif d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Script") or d:IsA("LocalScript") then
					d:Destroy()
				end
			end
			clone:ScaleTo(b.Scale)
			local bcf, size = clone:GetBoundingBox()
			local top = base + Vector3.new(0, 3, 0)
			clone:PivotTo(
				clone:GetPivot()
					+ Vector3.new(top.X - bcf.Position.X, top.Y + size.Y / 2 - bcf.Position.Y, top.Z - bcf.Position.Z)
			)
			clone.Name = "ShopBottle"
			clone.Parent = shop
		end
	end
	-- a stack of soda crates on the plaza side
	for i = 1, Sh.Crates do
		local row = if i <= 3 then 0 else 1
		local col = if i <= 3 then i - 2 else (i - 4) - 0.5
		local at = cf
			* CFrame.new(-(GW / 2 + 26) + col * 5.2, 2.2 + row * 4.4, -10)
			* CFrame.Angles(0, rng:NextNumber(-0.15, 0.15), 0)
		K.RoundBox(
			shop,
			at,
			Vector3.new(5, 4.4, 5),
			if i % 2 == 0 then P.Wood else K.Shade(P.Wood, -0.12),
			0.5,
			"Crate"
		)
		K.Deco(
			shop,
			{
				Name = "CrateBottles",
				Size = Vector3.new(3.6, 0.8, 3.6),
				CFrame = at * CFrame.new(0, 2.5, 0),
				Color = if i % 2 == 0 then Color3.fromRGB(255, 90, 90) else Color3.fromRGB(90, 200, 255),
			}
		)
	end
end

-- placement memory (so beds and bushes do not stack)
local taken: { Vector3 } = {}
function LobbyScenery.Take(x: number, z: number, r: number)
	table.insert(taken, Vector3.new(x, r, z))
end
function LobbyScenery.Taken(x: number, z: number, r: number): boolean
	for _, t in ipairs(taken) do
		local dx, dz = x - t.X, z - t.Z
		if dx * dx + dz * dz < (r + t.Y) ^ 2 then
			return true
		end
	end
	return false
end

-- reserve the ridge, the pond and the plaza so ground decor stays away
local function reserve()
	table.clear(taken)
	local Pd = L.Look.Pond
	LobbyScenery.Take(Pd.At.X, Pd.At.Z, Pd.Radius + 8)
	local S = L.Look.Signpost
	if not L.Hub then
		LobbyScenery.Take(L.Fountain.X + S.Offset.X, L.Fountain.Z + S.Offset.Z, 6)
	end
	for _, w in ipairs(L.Look.Waterfalls.List) do
		local t = L.Look.Ridge.Terraces[w.Terrace]
		local p = arc(t.R - L.Look.Waterfalls.PoolRadius, w.Angle)
		LobbyScenery.Take(p.X, p.Z, L.Look.Waterfalls.PoolRadius + 6)
	end
	-- the stream from the waterfall to the pond (lobby-local points)
	local from, to = streamEnds()
	if from and to then
		local a, b = from - L.Center, to - L.Center
		for k = 0, 6 do
			local p = a:Lerp(b, k / 6)
			LobbyScenery.Take(p.X, p.Z, L.Look.Stream.Width / 2 + 5)
		end
	end
	-- the shop gate's dressing
	local g = L.SideGates[1]
	if g then
		local ga = math.rad(g.Angle)
		local gp = L.ArcCenter + Vector3.new(math.sin(ga), 0, math.cos(ga)) * L.ArcRadius
		LobbyScenery.Take(gp.X, gp.Z, 40)
	end
	-- the whole ridge band
	local first = L.Look.Ridge.Terraces[1]
	for a = -first.Span, first.Span, 6 do
		local p = arc(first.R + 20, a)
		LobbyScenery.Take(p.X, p.Z, 26)
	end
end

-- is (x, z) under the ridge? (LobbyBuilder keeps its own trees off it)
function LobbyScenery.OnRidge(x: number, z: number, margin: number): boolean
	local R = L.Look.Ridge
	if not (L.Look and L.Look.Enabled) then
		return false
	end
	local c: Vector3 = R.Center
	local dx, dz = x - c.X, z - c.Z
	local r = math.sqrt(dx * dx + dz * dz)
	local ang = math.deg(math.atan2(dx, dz))
	local first = R.Terraces[1]
	return r > first.R - R.Thick / 2 - margin and math.abs(ang) < first.Span + 4
end

function LobbyScenery.Build(m: Model, blocked: Blocked)
	local look = L.Look
	if not (look and look.Enabled) then
		return
	end
	local rng = Random.new(look.Seed)
	reserve()
	LobbyScenery.SpawnProps(m) -- (first: it reserves its spots, so the beds and bushes keep away)
	buildRidge(m, rng)
	buildCrown(m)
	buildWaterfalls(m)
	buildPlaza(m)
	if not L.Hub then
		buildPathDetails(m)
	end
	buildShop(m, rng)
	buildGround(m, function(x: number, z: number, margin: number): boolean
		return blocked(x, z, margin) or LobbyScenery.OnRidge(x, z, margin)
	end, rng)
	buildRim(m, function(x: number, z: number, margin: number): boolean
		return blocked(x, z, margin) or LobbyScenery.OnRidge(x, z, margin)
	end, rng)
	buildSky(m, rng)
	LobbyScenery.HighClouds(m)
end

-- Big brick clouds high over the ridge to the north. Its own seed, so it can be rebuilt alone in Edit:
-- LobbyScenery.HighClouds(workspace.FlightCourses.MainLobby).
function LobbyScenery.HighClouds(m: Instance)
	local old = m:FindFirstChild("HighClouds")
	if old then
		old:Destroy()
	end
	local H = L.Look.Sky.High
	if not H then
		return
	end
	local hc = sub(m, "HighClouds")
	local rng = Random.new(L.Look.Seed + 7)
	for i = 1, H.Count do
		-- spread evenly over +/- Span degrees round north (from the ridge centre), a little jitter
		local a = math.rad(-H.Span + 2 * H.Span * (i - 0.5) / H.Count + rng:NextNumber(-6, 6))
		local r = rng:NextNumber(H.R[1], H.R[2])
		local c =
			W(Vector3.new(math.sin(a) * r, rng:NextNumber(H.Y[1], H.Y[2]), L.Look.Ridge.Center.Z + math.cos(a) * r))
		cloud(hc, c, rng:NextNumber(H.Scale[1], H.Scale[2]), rng)
	end
end

return LobbyScenery
