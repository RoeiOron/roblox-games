--!strict
-- PORTAL LINE: the lobby's spine. One long avenue from the fountain plaza north through a cut in the
-- ridge and out over the clouds on a causeway, lined with Config.Flight.PortalLine.Count numbered
-- portals (odd left, even right, a tier arch every 6, a gold trophy at the far end). Portal n = level
-- n
--   * built (PortalLine.Levels[n]): a glowing field in its theme colour; a flight pad in front of it (tag FlightPad, FlightCourse =
--     the course: stand on it, hold to launch, you fly that level; afterwards you stand beside the pad again, FlightService); the
--     lock (Lock_<n>: a see-through panel + a gold padlock, attr Course: TunnelLobbyController hides it for you once the level before
--     is cleared); the sign
--     over the opening (attr PortalSign = Level = n, Course: your best time / the lock / "COMING SOON", + the gear billboard).
--   * not built yet: a sealed slab behind the lock, the number and the Wins it will pay.
-- Every theme has its own house (pillar colours, cap, a roof ornament: Config.Flight.PortalLine.Looks); lamps glow between the pads.
-- Every portal's plate shows its number and its Wins per clear, so the line reads as a climb of growing numbers (+1 style volume).
-- Called by LobbyBuilder.Build() inside MainLobby. Numbers: Config.Flight.PortalLine; positions: shared/logic/PortalLayout.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local Format = require(ReplicatedStorage.Shared.logic.Format)
local PortalLayout = require(ReplicatedStorage.Shared.logic.PortalLayout)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local PL: any = F.PortalLine
local L: any = F.Lobby
local P = K.Palette
local WHITE = Color3.new(1, 1, 1)

local PortalLine = {}

local function W(v: Vector3): Vector3
	return L.Center + v
end

local function sub(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function fill(text: string, values: { [string]: string }): string
	return (string.gsub(text, "{(%w+)}", function(k: string): string
		return values[k] or ""
	end))
end

local function tierColor(t: number): Color3
	return PL.TierColors[(t - 1) % #PL.TierColors + 1]
end

-- a TextLabel on a SurfaceGui (FredokaOne, Ink stroke)
local function label(parent: Instance, text: string, pos: UDim2, size: UDim2, color: Color3, stroke: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = pos
	l.Size = size
	l.Font = K.Font
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = text
	local st = Instance.new("UIStroke")
	st.Thickness = stroke
	st.Color = P.Ink
	st.Parent = l
	l.Parent = parent
	return l
end

-- the number plate: the big number + "+Wins" under it, on the face toward the walkway
local function plateText(plate: BasePart, n: number, wins: number)
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Number"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = PL.Portal.NumberPps
	sg.LightInfluence = 0
	sg.MaxDistance = 600
	sg.Parent = plate
	label(sg, tostring(n), UDim2.fromScale(0.05, 0.02), UDim2.fromScale(0.9, 0.64), WHITE, 3)
	label(
		sg,
		fill(PL.Ui.Reward, { wins = Format.Number(wins) }),
		UDim2.fromScale(0.1, 0.64),
		UDim2.fromScale(0.8, 0.32),
		Color3.fromRGB(255, 225, 90),
		2
	)
end

-- Props on the blocks behind the portals (decor: no collision)
local function prop(parent: Instance, kind: string, at: Vector3, side: number, look: any, rng: Random)
	local A = look.Accent
	local function acc(i: number): Color3
		return A[(i - 1) % #A + 1]
	end
	local function deco(name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean?)
		K.Deco(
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
	if kind == "Crystals" then
		for k = 1, 3 do
			local h = rng:NextNumber(5, 9)
			deco(
				"Crystal",
				Vector3.new(1.8, h, 1.8),
				CFrame.new(at + Vector3.new(rng:NextNumber(-2, 2), h / 2 - 0.5, (k - 2) * 3))
					* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), rng:NextNumber(-0.3, 0.3)),
				acc(k),
				true
			)
		end
	elseif kind == "Cactus" then
		local green = acc(1)
		deco("Cactus", Vector3.new(2.4, 9, 2.4), CFrame.new(at + Vector3.new(0, 4.5, 0)), green)
		deco("CactusArm", Vector3.new(1.6, 4, 1.6), CFrame.new(at + Vector3.new(0, 5.5, 2.2)), green)
		deco("CactusArm", Vector3.new(1.6, 1.6, 2.4), CFrame.new(at + Vector3.new(0, 3.9, 1.4)), green)
	elseif kind == "Toys" then
		deco(
			"ToyBlock",
			Vector3.new(4, 4, 4),
			CFrame.new(at + Vector3.new(0, 2, -1.5)) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0),
			look.Blocks[rng:NextInteger(1, #look.Blocks)]
		)
		deco(
			"ToyBlock",
			Vector3.new(3, 3, 3),
			CFrame.new(at + Vector3.new(0, 5.5, -1)) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
			look.Blocks[rng:NextInteger(1, #look.Blocks)]
		)
		deco(
			"ToyBlock",
			Vector3.new(3.4, 3.4, 3.4),
			CFrame.new(at + Vector3.new(0, 1.7, 3)) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0),
			look.Blocks[rng:NextInteger(1, #look.Blocks)]
		)
	elseif kind == "Spikes" then
		for k = 1, 3 do
			local h = rng:NextNumber(4, 8)
			deco(
				"Ice",
				Vector3.new(2, h, 2),
				CFrame.new(at + Vector3.new(rng:NextNumber(-2, 2), h / 2, (k - 2) * 3.2)),
				if k == 2 then WHITE else acc(1)
			)
			deco("IceTip", Vector3.new(1.1, 1.6, 1.1), CFrame.new(at + Vector3.new(0, h + 0.8, (k - 2) * 3.2)), WHITE)
		end
	elseif kind == "Leaves" then
		K.RoundBox(parent, CFrame.new(at + Vector3.new(0, 2.5, 0)), Vector3.new(8, 5, 10), acc(1), 1, "Bush")
		deco("Flower", Vector3.new(1.4, 1.2, 1.4), CFrame.new(at + Vector3.new(-1, 5.6, 2)), acc(2))
		for k = -1, 1, 2 do -- vines over the front edge
			deco("Vine", Vector3.new(0.8, 6, 1.2), CFrame.new(at + Vector3.new(-side * 9.6, -3, k * 4)), acc(1))
		end
	elseif kind == "Lava" then
		deco("LavaPool", Vector3.new(6, 0.6, 8), CFrame.new(at + Vector3.new(0, 0.3, 0)), acc(1), true)
		for k = -1, 1, 2 do
			deco(
				"LavaCrack",
				Vector3.new(0.6, 6, 0.8),
				CFrame.new(at + Vector3.new(-side * 9.5, -4, k * 3)) * CFrame.Angles(0, 0, rng:NextNumber(-0.3, 0.3)),
				acc(2),
				true
			)
		end
	elseif kind == "Coral" then
		for k = 1, 3 do
			local h = rng:NextNumber(3, 6)
			local c = acc(k)
			local base = at + Vector3.new(rng:NextNumber(-2, 2), 0, (k - 2) * 3.4)
			deco("Coral", Vector3.new(1.4, h, 1.4), CFrame.new(base + Vector3.new(0, h / 2, 0)), c)
			deco(
				"Coral",
				Vector3.new(3, 1.2, 1.2),
				CFrame.new(base + Vector3.new(0, h * 0.7, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0),
				c
			)
		end
	elseif kind == "Canes" then
		for k = 0, 3 do
			deco(
				"Cane",
				Vector3.new(1.6, 2, 1.6),
				CFrame.new(at + Vector3.new(0, 1 + k * 2, 0)),
				if k % 2 == 0 then acc(1) else acc(2)
			)
		end
		deco("Cane", Vector3.new(1.6, 1.6, 3.2), CFrame.new(at + Vector3.new(0, 8.8, -side * 0.8)), acc(1))
		deco("Cane", Vector3.new(1.6, 2, 1.6), CFrame.new(at + Vector3.new(0, 8, -side * 2.4)), acc(2))
	elseif kind == "Gears" then
		local gear = Instance.new("Part")
		gear.Name = "Gear"
		gear.Shape = Enum.PartType.Cylinder
		gear.Anchored = true
		gear.CanCollide = false
		gear.CanQuery = false
		gear.CanTouch = false
		gear.Size = Vector3.new(1.4, 9, 9)
		gear.CFrame = CFrame.new(at + Vector3.new(0, 4.5, 0)) -- a disc standing up, facing the walkway (axis along x)
		gear.Color = acc(1)
		gear.Material = Enum.Material.SmoothPlastic
		gear.Parent = parent
		for k = 0, 5 do
			local a = k * math.pi / 3
			deco(
				"Tooth",
				Vector3.new(1.4, 1.8, 1.8),
				CFrame.new(at + Vector3.new(0, 4.5 + math.cos(a) * 4.8, math.sin(a) * 4.8)) * CFrame.Angles(a, 0, 0),
				acc(1)
			)
		end
		deco("GearHub", Vector3.new(1.8, 2.4, 2.4), CFrame.new(at + Vector3.new(0, 4.5, 0)), acc(2))
	elseif kind == "Planets" then
		local d = rng:NextNumber(5, 7)
		local ball = Instance.new("Part")
		ball.Name = "Planet"
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.Size = Vector3.new(d, d, d)
		ball.CFrame = CFrame.new(at + Vector3.new(0, d / 2 + 3, 0))
		ball.Color = acc(rng:NextInteger(1, 2))
		ball.Material = Enum.Material.SmoothPlastic
		ball.Parent = parent
		deco("Ring", Vector3.new(d * 1.7, 0.4, d * 1.7), CFrame.new(ball.Position) * CFrame.Angles(0.35, 0, 0.2), WHITE)
		deco(
			"Star",
			Vector3.new(0.8, 0.8, 0.8),
			CFrame.new(at + Vector3.new(0, d + 6, 3)),
			Color3.fromRGB(255, 240, 160),
			true
		)
	elseif kind == "Pumpkins" then
		K.RoundBox(parent, CFrame.new(at + Vector3.new(0, 2, 0)), Vector3.new(5, 4, 5), acc(1), 0.8, "Pumpkin")
		deco("Stem", Vector3.new(0.8, 1.4, 0.8), CFrame.new(at + Vector3.new(0, 4.6, 0)), Color3.fromRGB(70, 120, 40))
		K.RoundBox(parent, CFrame.new(at + Vector3.new(0, 1.4, 4)), Vector3.new(3.4, 2.8, 3.4), acc(1), 0.6, "Pumpkin")
	elseif kind == "Clouds" then
		K.RoundBox(parent, CFrame.new(at + Vector3.new(0, 2.5, 0)), Vector3.new(8, 5, 10), WHITE, 1.2, "Puff")
		K.RoundBox(parent, CFrame.new(at + Vector3.new(0, 5, -2)), Vector3.new(5, 4, 5), WHITE, 1, "Puff")
	end
end

-- the stepped blocks behind portal n (outer side) with its theme's prop on top
local function backdrop(parent: Instance, n: number, rng: Random)
	local look = PL.Looks[PortalLayout.Theme(n)]
	local side = PortalLayout.Side(n)
	local z = PortalLayout.Z(n)
	local x0 = PL.PortalX + PL.Portal.Depth / 2 + 1
	local depth = PL.HalfWidth - x0
	local h = 7 + ((n * 7) % 4) * 2
	local len = PL.PairGap - 2
	local c = W(Vector3.new(side * (x0 + depth / 2), 0, z))
	local B = look.Blocks
	if look.Backdrop == "Crates" then
		-- soda crates: a crate with white slats, a smaller one on top full of bottles (necks + caps)
		K.Part(
			parent,
			{
				Name = "Crate",
				Size = Vector3.new(depth, h, len),
				CFrame = CFrame.new(c + Vector3.new(0, h / 2, 0)),
				Color = look.Crate,
			}
		)
		for k = -1, 1, 2 do
			K.Part(
				parent,
				{
					Name = "Slat",
					Size = Vector3.new(depth + 0.4, 1, len + 0.4),
					CFrame = CFrame.new(c + Vector3.new(0, h / 2 + k * h / 4, 0)),
					Color = WHITE,
				}
			)
		end
		local top = Vector3.new(depth * 0.6, 4, len * 0.6)
		local tc = c + Vector3.new(side * 2, h + 2, 0)
		K.Part(parent, { Name = "Crate", Size = top, CFrame = CFrame.new(tc), Color = K.Shade(look.Crate, -0.12) })
		K.Part(
			parent,
			{ Name = "Slat", Size = Vector3.new(top.X + 0.4, 0.8, top.Z + 0.4), CFrame = CFrame.new(tc), Color = WHITE }
		)
		for i = -1, 1 do
			for j = -1, 1, 2 do
				local p = tc + Vector3.new(j * top.X / 4, 3.2, i * top.Z / 3.2)
				K.Deco(
					parent,
					{ Name = "Neck", Size = Vector3.new(1.4, 2.4, 1.4), CFrame = CFrame.new(p), Color = look.Glass }
				)
				K.Deco(
					parent,
					{
						Name = "BottleCap",
						Size = Vector3.new(1.7, 0.7, 1.7),
						CFrame = CFrame.new(p + Vector3.new(0, 1.5, 0)),
						Color = look.Caps[(i + j + 3) % #look.Caps + 1],
					}
				)
			end
		end
		return
	end
	K.Part(
		parent,
		{
			Name = "Block",
			Size = Vector3.new(depth, h, len),
			CFrame = CFrame.new(c + Vector3.new(0, h / 2, 0)),
			Color = B[(n % #B) + 1],
		}
	)
	K.Part(
		parent,
		{
			Name = "Block",
			Size = Vector3.new(depth * 0.6, 4, len * 0.6),
			CFrame = CFrame.new(c + Vector3.new(side * 2, h + 2, 0)),
			Color = B[((n + 1) % #B) + 1],
		}
	)
	prop(parent, look.Prop, c + Vector3.new(side * 2, h + 4, 0), side, look, rng)
end

-- One portal (a little themed house: checker pillars, the tier plate, a cap and a roof ornament)
-- the ornament on a portal's roof (cf = the middle of the cap's top face, -Z = toward the walkway)
local function roof(parent: Instance, look: any, cf: CFrame, rng: Random)
	local A = look.Accent
	local function deco(name: string, size: Vector3, at: CFrame, color: Color3, neon: boolean?)
		K.Deco(
			parent,
			{
				Name = name,
				Size = size,
				CFrame = at,
				Color = color,
				Material = if neon then Enum.Material.Neon else nil,
				CastShadow = not neon,
			}
		)
	end
	local function disc(name: string, d: number, thick: number, at: CFrame, color: Color3)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = Enum.PartType.Cylinder
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Size = Vector3.new(thick, d, d)
		p.CFrame = at * CFrame.Angles(0, math.pi / 2, 0) -- the round face toward the walkway
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Parent = parent
	end
	local kind = look.Roof
	if kind == "Crystal" then
		for k = -1, 1 do
			local h = if k == 0 then 6 else 4
			deco(
				"Crystal",
				Vector3.new(1.6, h, 1.6),
				cf * CFrame.new(k * 2.2, h / 2 - 0.3, 0) * CFrame.Angles(0, 0.6, k * 0.35),
				A[(k + 1) % #A + 1],
				true
			)
		end
	elseif kind == "Steps" then
		deco("Step", Vector3.new(12, 2, 4), cf * CFrame.new(0, 1, 0), look.FrameB)
		deco("Step", Vector3.new(8, 2, 3), cf * CFrame.new(0, 3, 0), look.FrameA)
		deco("Step", Vector3.new(4, 2, 2), cf * CFrame.new(0, 5, 0), look.Cap)
	elseif kind == "Block" then
		local B = look.Blocks
		deco(
			"ToyBlock",
			Vector3.new(4, 4, 4),
			cf * CFrame.new(-3, 2, 0) * CFrame.Angles(0, rng:NextNumber(-0.4, 0.4), 0),
			B[rng:NextInteger(1, #B)]
		)
		deco(
			"ToyBlock",
			Vector3.new(3, 3, 3),
			cf * CFrame.new(3, 1.5, 0) * CFrame.Angles(0, rng:NextNumber(-0.5, 0.5), 0),
			B[rng:NextInteger(1, #B)]
		)
	elseif kind == "Snow" then
		deco("Snow", Vector3.new(17.6, 1, 5.6), cf * CFrame.new(0, 0.5, 0), WHITE)
		for _, x in ipairs({ -7, -5.2, 5.4, 7.1 }) do
			local h = 1.4 + math.abs(x) * 0.25
			deco("Icicle", Vector3.new(0.8, h, 0.8), cf * CFrame.new(x, -1 - h / 2, -2.9), A[1])
		end
	elseif kind == "Leaves" then
		K.RoundBox(parent, cf * CFrame.new(0, 1.6, 0), Vector3.new(14, 3.2, 5.4), A[1], 0.8, "Leaves")
		deco("Flower", Vector3.new(1.6, 1.4, 1.6), cf * CFrame.new(-4, 3.6, -1), A[2])
		deco("Vine", Vector3.new(0.8, 5, 0.8), cf * CFrame.new(7, -2.5, -2.9), A[1])
		deco("Vine", Vector3.new(0.8, 3.4, 0.8), cf * CFrame.new(-7.1, -1.7, -2.9), A[1])
	elseif kind == "Cone" then
		deco("Cone", Vector3.new(9, 2, 4), cf * CFrame.new(0, 1, 0), look.FrameB)
		deco("Cone", Vector3.new(5.5, 2, 3), cf * CFrame.new(0, 3, 0), look.FrameA)
		deco("Lava", Vector3.new(3, 1, 2), cf * CFrame.new(0, 4.5, 0), A[1], true)
		deco("LavaDrip", Vector3.new(0.8, 2, 0.4), cf * CFrame.new(1.5, 1.2, -2.2), A[2], true)
	elseif kind == "Star" then
		for k = 0, 2 do
			deco(
				"Star",
				Vector3.new(6, 1.3, 0.8),
				cf * CFrame.new(0, 3.4, 0) * CFrame.Angles(0, 0, k * math.pi / 3),
				A[2]
			)
		end
		deco("StarMiddle", Vector3.new(1.8, 1.8, 1), cf * CFrame.new(0, 3.4, -0.2), A[1])
	elseif kind == "Lolly" then
		deco("Stick", Vector3.new(0.6, 4, 0.6), cf * CFrame.new(0, 2, 0), WHITE)
		disc("Lolly", 5.5, 0.8, cf * CFrame.new(0, 6, 0), A[1])
		disc("Lolly", 3, 0.9, cf * CFrame.new(0, 6, -0.05), WHITE)
	elseif kind == "Clock" then
		disc("ClockFace", 6.4, 0.8, cf * CFrame.new(0, 3.4, 0), Color3.fromRGB(255, 248, 228))
		deco("Hand", Vector3.new(0.5, 2.6, 0.3), cf * CFrame.new(0, 4.4, -0.5), Color3.fromRGB(40, 34, 30))
		deco("Hand", Vector3.new(2, 0.5, 0.3), cf * CFrame.new(0.9, 3.4, -0.5), Color3.fromRGB(40, 34, 30))
	elseif kind == "Antenna" then
		deco("Mast", Vector3.new(0.6, 6, 0.6), cf * CFrame.new(3, 3, 0), A[2])
		local ball = Instance.new("Part")
		ball.Name = "Beacon"
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CanTouch = false
		ball.Size = Vector3.new(1.8, 1.8, 1.8)
		ball.CFrame = cf * CFrame.new(3, 6.6, 0)
		ball.Color = A[1]
		ball.Material = Enum.Material.Neon
		ball.CastShadow = false
		ball.Parent = parent
		disc("Dish", 4, 0.6, cf * CFrame.new(-3, 2.4, 0) * CFrame.Angles(0.5, 0, 0), look.FrameA)
		deco("DishPost", Vector3.new(0.7, 2.2, 0.7), cf * CFrame.new(-3, 1.1, 0), A[2])
	elseif kind == "Pumpkin" then
		K.RoundBox(parent, cf * CFrame.new(0, 1.7, 0), Vector3.new(4.4, 3.4, 4.4), A[1], 0.6, "Pumpkin")
		for x = -1, 1, 2 do
			deco(
				"Eye",
				Vector3.new(0.9, 0.8, 0.2),
				cf * CFrame.new(x * 0.9, 2.2, -2.25),
				Color3.fromRGB(255, 220, 80),
				true
			)
		end
		deco("Stem", Vector3.new(0.6, 1, 0.6), cf * CFrame.new(0, 3.9, 0), Color3.fromRGB(70, 120, 40))
	elseif kind == "Cloud" then
		K.RoundBox(parent, cf * CFrame.new(-2, 1.8, 0), Vector3.new(8, 3.6, 4.6), WHITE, 0.8, "Puff")
		K.RoundBox(parent, cf * CFrame.new(3, 2.6, 0), Vector3.new(6, 4.4, 4.2), WHITE, 0.8, "Puff")
	end
end

-- One flat white arrow pointing into the portal (-Z of the pad), fully inside the pad: a shaft and a
-- triangular head made of two wedges (the old diamond head stuck out over the pad's edge). Parts are
-- named PadArrow (HubStarts etc. may reuse it).
local ARROW = { Width = 1.5, Thick = 0.2, HeadHalf = 2.0, HeadLen = 2.4, Tip = 2.5, Back = 2.4 } -- studs, pad-local (forward = -Z)
function PortalLine.PadArrow(parent: Instance, padCF: CFrame, padSize: Vector3)
	local A = ARROW
	local y = padSize.Y / 2 + A.Thick / 2
	local function mark(p: BasePart)
		p.Name = "PadArrow"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Color = WHITE
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = parent
	end
	local shaftLen = A.Tip + A.Back - A.HeadLen -- from the head's base to the back end
	local shaft = Instance.new("Part")
	shaft.Size = Vector3.new(A.Width, A.Thick, shaftLen)
	shaft.CFrame = padCF * CFrame.new(0, y, -A.Tip + A.HeadLen + shaftLen / 2)
	mark(shaft)
	-- head: a WedgePart's triangle (after Rz +-90) has its right angle on the centre line at the head's base; one half each side
	for side = -1, 1, 2 do
		local wedge = Instance.new("WedgePart")
		wedge.Size = Vector3.new(A.Thick, A.HeadHalf, A.HeadLen)
		wedge.CFrame = padCF
			* CFrame.new(side * A.HeadHalf / 2, y, -A.Tip + A.HeadLen / 2)
			* CFrame.Angles(0, 0, -side * math.pi / 2)
		mark(wedge)
	end
end

local function portal(parent: Instance, n: number, rng: Random)
	local Pt = PL.Portal
	local id = PortalLayout.CourseOf(n)
	local course = id and F.Courses[id]
	local look = PL.Looks[PortalLayout.Theme(n)]
	local t = PortalLayout.Tier(n)
	local m = sub(parent, "Portal_" .. n)
	m:SetAttribute("Portal", n)
	local cf = PortalLayout.PortalCFrame(n) -- local -Z (LookVector) = toward the walkway
	local ow, oh = Pt.Opening.X, Pt.Opening.Y
	local px = ow / 2 + Pt.Pillar / 2
	local top = 1 + oh + 4 -- the pillars stop here: the sign sits over the opening
	K.Part(
		m,
		{
			Name = "Base",
			Size = Vector3.new(Pt.Width + 2, 1, Pt.Depth + 2),
			CFrame = cf * CFrame.new(0, 0.5, 0),
			Color = K.Shade(look.FrameB, -0.25),
		}
	)
	for s = -1, 1, 2 do
		local h = top - 1
		for k = 0, 1 do
			K.Part(
				m,
				{
					Name = "Pillar",
					Size = Vector3.new(Pt.Pillar, h / 2, Pt.Depth),
					CFrame = cf * CFrame.new(s * px, 1 + h / 4 + k * h / 2, 0),
					Color = if (k + (if s > 0 then 1 else 0)) % 2 == 0 then look.FrameA else look.FrameB,
				}
			)
		end
	end
	local plate = K.Part(
		m,
		{
			Name = "Plate",
			Size = Vector3.new(Pt.Width, Pt.Lintel, Pt.Depth),
			CFrame = cf * CFrame.new(0, top + Pt.Lintel / 2, 0),
			Color = tierColor(t),
		}
	)
	plateText(plate, n, PortalLayout.Reward(n))
	K.Part(
		m,
		{
			Name = "Cap",
			Size = Vector3.new(Pt.Width + 1, 1, Pt.Depth + 1),
			CFrame = cf * CFrame.new(0, top + Pt.Lintel + 0.5, 0),
			Color = look.Cap,
		}
	)
	local Hs = PL.House
	local roofY = top + Pt.Lintel + 1
	if Hs then
		K.Part(
			m,
			{
				Name = "Cornice",
				Size = Vector3.new(Pt.Width + Hs.CorniceOut * 2, Hs.Cornice, Pt.Depth + Hs.CorniceOut * 2),
				CFrame = cf * CFrame.new(0, roofY + Hs.Cornice / 2, 0),
				Color = K.Shade(look.FrameB, Hs.CorniceShade),
			}
		)
		roofY += Hs.Cornice
		local zf = -(Pt.Depth / 2 + Hs.Trim / 2)
		local postH = oh - (Pt.SignHeight - 2) -- up to the sign's frame
		for side = -1, 1, 2 do
			K.Part(
				m,
				{
					Name = "DoorPost",
					Size = Vector3.new(Hs.Trim, postH, Hs.Trim),
					CFrame = cf * CFrame.new(side * (ow / 2 + Hs.Trim / 2), 1 + postH / 2, zf),
					Color = Hs.Gold,
				}
			)
		end
		K.Part(
			m,
			{
				Name = "Threshold",
				Size = Vector3.new(ow + Hs.Trim * 2, 0.4, Hs.Trim + 0.6),
				CFrame = cf * CFrame.new(0, 1.2, zf - 0.3),
				Color = Hs.Gold,
			}
		)
	end
	-- the roof ornament turned three ways along the line
	roof(m, look, cf * CFrame.new(0, roofY, 0) * CFrame.Angles(0, ({ 0, math.pi, math.pi / 2 })[n % 3 + 1], 0), rng)
	if course then
		K.Deco(
			m,
			{
				Name = "Field",
				Size = Vector3.new(ow, oh, 0.6),
				CFrame = cf * CFrame.new(0, 1 + oh / 2, 0),
				Color = look.Field,
				Material = Enum.Material.Neon,
				Transparency = PL.FieldTransparency,
				CastShadow = false,
			}
		)
		K.Deco(
			m,
			{
				Name = "FieldBack",
				Size = Vector3.new(ow, oh, 0.4),
				CFrame = cf * CFrame.new(0, 1 + oh / 2, 1.2),
				Color = K.Shade(look.Field, -0.55),
				CastShadow = false,
			}
		)
	else
		K.Part(
			m,
			{
				Name = "Sealed",
				Size = Vector3.new(ow, oh, 1),
				CFrame = cf * CFrame.new(0, 1 + oh / 2, 0.4),
				Color = K.Shade(look.FrameB, -0.35),
			}
		)
	end
	-- the sign over the opening (TunnelLobbyController writes your own text on it)
	local requiresN = if course and course.Requires
		then PortalLayout.NumberOf(course.Requires)
		else (if course then nil else n - 1)
	local defaultText = if requiresN
		then fill(PL.Ui.Locked, { m = tostring(requiresN) })
		else fill(
			PL.Ui.Open,
			{ name = string.upper(string.match(course and course.Name or "", "· (.+)$") or "") }
		)
	local sign = K.Sign(m, cf * CFrame.new(0, 0, -(Pt.Depth / 2 + 0.3)), defaultText, {
		Width = ow + 4,
		Height = Pt.SignHeight,
		Lift = 1 + oh - (Pt.SignHeight - 2),
		Posts = false,
		Color = K.Shade(tierColor(t), -0.45),
		Frame = look.FrameB,
		TextColor = WHITE,
	})
	sign.Name = "PortalSign"
	sign:SetAttribute("PortalSign", n)
	sign:SetAttribute("Level", n)
	sign:SetAttribute("Course", id or "")
	local board = sign:FindFirstChild("Board")
	local sg = board and board:FindFirstChildOfClass("SurfaceGui")
	if sg then
		sg.PixelsPerStud = Pt.SignPps
		sg.MaxDistance = 160
		local text = sg:FindFirstChildWhichIsA("TextLabel", true)
		if text then
			text.TextWrapped = true
			if Pt.SignTextSize then
				-- one text size on every portal; two lines for "name / best"
				text.TextScaled = false
				text.TextSize = Pt.SignTextSize
				text.LineHeight = 0.92
				local stroke = text:FindFirstChildOfClass("UIStroke")
				if stroke then
					stroke.Thickness = Pt.SignStroke or stroke.Thickness
				end
			end
		end
	end
	-- the lock (built levels that need the one before: hidden for you once it is cleared; sealed levels: always): a see-through
	-- panel in the tier colour + a chunky gold padlock
	if requiresN then
		local Lk = PL.Lock
		local lock = sub(m, "Lock_" .. n)
		if id then
			lock:SetAttribute("Course", id)
		end
		local zf = -(Pt.Depth / 2 + 0.5)
		local tc = tierColor(t)
		K.Part(
			lock,
			{
				Name = "Panel",
				Size = Vector3.new(ow, oh, 0.6),
				CFrame = cf * CFrame.new(0, 1 + oh / 2, zf),
				Color = K.Shade(tc, Lk.PanelLighten),
				Transparency = Lk.Transparency,
				CastShadow = false,
			}
		)
		local lockAt = cf * CFrame.new(0, 1 + oh * 0.42, zf - 0.9)
		local goldTier = tc.R > 0.8 and tc.G > 0.6 and tc.B < 0.45 -- a gold padlock would vanish on a gold panel: steel there
		K.Part(
			lock,
			{
				Name = "Padlock",
				Size = Vector3.new(4, 3.4, 1.4),
				CFrame = lockAt,
				Color = if goldTier then Lk.Steel else Lk.Body,
			}
		)
		for x = -1, 1, 2 do
			K.Part(
				lock,
				{
					Name = "Shackle",
					Size = Vector3.new(0.8, 2.2, 0.8),
					CFrame = lockAt * CFrame.new(x * 1.2, 2.6, 0),
					Color = Lk.Shackle,
				}
			)
		end
		K.Part(
			lock,
			{
				Name = "Shackle",
				Size = Vector3.new(3.2, 0.8, 0.8),
				CFrame = lockAt * CFrame.new(0, 3.7, 0),
				Color = Lk.Shackle,
			}
		)
		K.Deco(
			lock,
			{
				Name = "Keyhole",
				Size = Vector3.new(0.7, 1.2, 0.2),
				CFrame = lockAt * CFrame.new(0, -0.2, -0.72),
				Color = Lk.Hole,
				CastShadow = false,
			}
		)
	end
	-- the flight pad (built levels) / an empty slab (not built yet)
	local padCF = PortalLayout.PadCFrame(n)
	if course then
		local pad = K.Part(m, { Name = "Pad_" .. n, Size = PL.PadSize, CFrame = padCF, Color = look.Field })
		pad:SetAttribute("FlightCourse", id)
		pad:SetAttribute("PadIndex", PL.PadIndex0 + n)
		pad:SetAttribute("WorldId", 1)
		CollectionService:AddTag(pad, Config.Tags.FlightPad)
		K.Part(
			m,
			{
				Name = "PadRim",
				Size = Vector3.new(PL.PadSize.X + 1.6, 0.6, PL.PadSize.Z + 1.6),
				CFrame = padCF * CFrame.new(0, -PL.PadSize.Y / 2 + 0.3, 0),
				Color = look.FrameA,
			}
		)
		-- a white arrow on the pad, pointing into the portal (plastic: neon arrows blew out at night)
		PortalLine.PadArrow(m, padCF, PL.PadSize)
	else
		K.Part(
			m,
			{
				Name = "PadSpot",
				Size = Vector3.new(PL.PadSize.X, 0.4, PL.PadSize.Z),
				CFrame = padCF * CFrame.new(0, -PL.PadSize.Y / 2 + 0.2, 0),
				Color = look.FrameB,
			}
		)
	end
end

-- The avenue: walkway, causeway over the clouds, tier arches, the trophy at the end
local function walkway(parent: Instance)
	local Wk = PL.Walkway
	local z0, z1 = L.Fountain.Z + L.Look.Plaza.Radius + 1, PortalLayout.EndZ()
	local tile = Wk.Tile
	local count = math.ceil((z1 - z0) / tile)
	for i = 0, count - 1 do
		local za = z0 + i * tile
		local len = math.min(tile, z1 - za)
		K.Part(
			parent,
			{
				Name = "Walk",
				Size = Vector3.new(PL.WalkHalf * 2, 0.6, len),
				CFrame = CFrame.new(W(Vector3.new(0, 0.3, za + len / 2))),
				Color = if i % 2 == 0 then Wk.A else Wk.B,
			}
		)
	end
	local segLen = 80
	local z = z0
	while z < z1 do
		local len = math.min(segLen, z1 - z)
		for s = -1, 1, 2 do
			K.Part(
				parent,
				{
					Name = "Curb",
					Size = Vector3.new(1.4, 1, len),
					CFrame = CFrame.new(W(Vector3.new(s * (PL.WalkHalf + 0.7), 0.5, z + len / 2))),
					Color = Wk.Curb,
				}
			)
		end
		z += len
	end
end

-- a lamp in every gap between two pads on the same side (and before the first / after the last pad of a tier): a dark post with
-- a glowing top in the theme's colour (no light object), so the avenue is not one long wall of houses
local function lamps(parent: Instance)
	local Lp = PL.Lamp
	local x = PL.PadX - 2
	for n = 1, PL.Count do
		local look = PL.Looks[PortalLayout.Theme(n)]
		local side = PortalLayout.Side(n)
		local _, slot = PortalLayout.Tier(n)
		local zs = { PortalLayout.Z(n) + PL.PairGap / 2 }
		if slot <= 2 then
			table.insert(zs, PortalLayout.Z(n) - PL.PairGap / 2) -- the first pair of a tier also gets one before it
		end
		for _, z in ipairs(zs) do
			local at = W(Vector3.new(side * x, 0, z))
			K.Part(
				parent,
				{
					Name = "LampPost",
					Size = Vector3.new(0.8, Lp.Height, 0.8),
					CFrame = CFrame.new(at + Vector3.new(0, Lp.Height / 2, 0)),
					Color = K.Shade(look.FrameB, Lp.PostShade),
				}
			)
			K.Deco(
				parent,
				{
					Name = "LampTop",
					Size = Vector3.new(Lp.Top, Lp.Top, Lp.Top),
					CFrame = CFrame.new(at + Vector3.new(0, Lp.Height + Lp.Top / 2, 0)),
					Color = look.Field,
					Material = Enum.Material.Neon,
					CastShadow = false,
				}
			)
		end
	end
end

local function causeway(parent: Instance)
	local C = PL.Causeway
	local z0 = L.Size.Y / 2 + (if L.Look and L.Look.Enabled then L.Look.NorthExtend else 0) -- the island's north edge
	local z1 = PortalLayout.EndZ()
	local hw = PL.HalfWidth
	local count = math.ceil((z1 - z0) / C.Segment)
	for i = 0, count - 1 do
		local za = z0 + i * C.Segment
		local len = math.min(C.Segment, z1 - za)
		local mid = za + len / 2
		K.Part(
			parent,
			{
				Name = "Deck",
				Size = Vector3.new(hw * 2, 4, len),
				CFrame = CFrame.new(W(Vector3.new(0, -2, mid))),
				Color = if i % 2 == 0 then C.GrassA else C.GrassB,
			}
		)
		for j = 1, 3 do
			local k = 1 - 0.2 * j
			K.Part(
				parent,
				{
					Name = "Earth",
					Size = Vector3.new(hw * 2 * k, 6, len),
					CFrame = CFrame.new(W(Vector3.new(0, -4 - 3 - (j - 1) * 6, mid))),
					Color = if (i + j) % 2 == 0 then P.DirtA else P.DirtB,
				}
			)
		end
	end
	-- the end of the causeway: earth steps too, so it does not end in a flat cut
	K.Part(
		parent,
		{
			Name = "Deck",
			Size = Vector3.new(hw * 2, 4, 6),
			CFrame = CFrame.new(W(Vector3.new(0, -2, z1 + 3))),
			Color = C.GrassA,
		}
	)
	-- grass drips over both sides and the end
	local rng = Random.new(808)
	local z = z0 + 4
	while z < z1 - 2 do
		for s = -1, 1, 2 do
			local dl = rng:NextInteger(2, 7)
			K.Deco(
				parent,
				{
					Name = "Drip",
					Size = Vector3.new(1, dl, 4),
					CFrame = CFrame.new(W(Vector3.new(s * (hw + 0.5), -2 - dl / 2 + 2, z + rng:NextNumber(-2, 2)))),
					Color = P.Grass,
				}
			)
		end
		z += C.DripEvery
	end
	local x = -hw + 4
	while x < hw - 2 do
		local dl = rng:NextInteger(2, 7)
		K.Deco(
			parent,
			{
				Name = "Drip",
				Size = Vector3.new(4, dl, 1),
				CFrame = CFrame.new(W(Vector3.new(x, -2 - dl / 2 + 2, z1 + 6.5))),
				Color = P.Grass,
			}
		)
		x += C.DripEvery
	end
	-- brick clouds beside and under the causeway
	for i = 1, C.Clouds do
		local s = if i % 2 == 0 then 1 else -1
		local cz = z0 + (z1 - z0) * (i - 0.5) / C.Clouds + rng:NextNumber(-20, 20)
		local cx = s * rng:NextNumber(hw + 30, hw + 110)
		local cy = rng:NextNumber(-45, 25)
		local sc = rng:NextNumber(1.2, 2.2)
		local c = W(Vector3.new(cx, cy, cz))
		K.RoundBox(parent, CFrame.new(c), Vector3.new(24, 8, 14) * sc, WHITE, 2 * sc, "Cloud")
		K.RoundBox(
			parent,
			CFrame.new(c + Vector3.new(-7, 4, 1) * sc),
			Vector3.new(12, 8, 10) * sc,
			WHITE,
			1.5 * sc,
			"Cloud"
		)
		K.RoundBox(
			parent,
			CFrame.new(c + Vector3.new(6, 5, -1) * sc),
			Vector3.new(14, 9, 11) * sc,
			Color3.fromRGB(240, 246, 255),
			1.5 * sc,
			"Cloud"
		)
	end
end

local function arch(parent: Instance, t: number)
	local A = PL.Arch
	local z = PortalLayout.ArchZ(t)
	local color = tierColor(t)
	local base = W(Vector3.new(0, 0, z))
	local cf = CFrame.lookAt(base, base - Vector3.new(0, 0, 1)) -- the front (text) faces the spawn
	for s = -1, 1, 2 do
		K.Pillar(
			parent,
			cf * CFrame.new(s * A.HalfWidth, 0, 0),
			{ Width = A.Pillar, Height = A.Height, ColorA = PL.Frame.A, ColorB = color, Cap = PL.Frame.Cap }
		)
	end
	local a = (t - 1) * PL.PerTier + 1
	local b = math.min(t * PL.PerTier, PL.Count)
	local text = fill(PL.Ui.Arch, { k = tostring(t), a = tostring(a), b = tostring(b) })
	-- one banner on each face, in front of the pillars (so nothing covers the ends of the text), as wide as the pillars' caps
	local out = A.Pillar / 2 + 1.5
	for _, face in ipairs({ cf, cf * CFrame.Angles(0, math.pi, 0) }) do
		local sign = K.Sign(parent, face * CFrame.new(0, 0, -out), text, {
			Width = A.HalfWidth * 2 + A.Pillar + 2,
			Height = A.Banner,
			Lift = A.Height - A.Banner - 4.5,
			Posts = false,
			Color = color,
			Frame = K.Shade(color, -0.4),
			TextColor = WHITE,
		})
		sign.Name = "TierArch_" .. t
	end
end

-- the goal at the far end: a giant gold trophy on a stepped plinth (PortalLine.Trophy.Scale x the base
-- size), raised on a tower of the 10 tier colours
local function trophy(parent: Instance)
	local S = PL.Trophy.Scale
	local Tw = PL.Trophy.Tower
	local z = PortalLayout.EndZ() - PL.EndPad / 2
	local c = W(Vector3.new(0, 0, z))
	local gold, dark = PL.Frame.Cap, PL.Trophy.Dark or Color3.fromRGB(220, 160, 30)
	local m = sub(parent, "Trophy")
	local function v(x: number, y: number, zz: number): Vector3
		return Vector3.new(x, y, zz) * S
	end
	K.RoundBox(m, CFrame.new(c + v(0, 1.5, 0)), v(22, 3, 14), PL.Frame.A, 1.5 * S, "Plinth")
	K.RoundBox(m, CFrame.new(c + v(0, 4.5, 0)), v(17, 3, 11), gold, 1.2 * S, "Plinth")
	K.RoundBox(m, CFrame.new(c + v(0, 7, 0)), v(12, 2, 8), PL.Frame.A, 1 * S, "Plinth")
	-- the tower: a white foot, one pixel-round block per tier colour with its number on the face toward the spawn, a gold cap
	local lift = 0
	if Tw then
		local base = 8 * S -- the plinth's top
		K.RoundBox(
			m,
			CFrame.new(c + Vector3.new(0, base + 2, 0)),
			Vector3.new(Tw.Width + 6, 4, Tw.Width + 6),
			PL.Frame.A,
			1.5,
			"TowerFoot"
		)
		local bh = Tw.Height / #PL.TierColors
		for i, color in ipairs(PL.TierColors) do
			local band = K.RoundBox(
				m,
				CFrame.new(c + Vector3.new(0, base + 4 + bh * (i - 0.5), 0)),
				Vector3.new(Tw.Width, bh, Tw.Width),
				color,
				1.5,
				"Tower"
			)
			local sg = Instance.new("SurfaceGui")
			sg.Name = "TierNumber"
			sg.Face = Enum.NormalId.Front
			sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			sg.PixelsPerStud = Tw.NumberPps
			sg.LightInfluence = 0
			sg.MaxDistance = 400
			sg.Parent = band[3]
			label(sg, tostring(i), UDim2.fromScale(0.25, 0.08), UDim2.fromScale(0.5, 0.84), WHITE, 3)
		end
		local top = base + 4 + Tw.Height
		K.RoundBox(
			m,
			CFrame.new(c + Vector3.new(0, top + 1.5, 0)),
			Vector3.new(Tw.Width + 8, 3, Tw.Width + 8),
			gold,
			1.5,
			"TowerCap"
		)
		K.RoundBox(
			m,
			CFrame.new(c + Vector3.new(0, top + 4, 0)),
			Vector3.new(Tw.Width + 2, 2, Tw.Width + 2),
			PL.Frame.A,
			1,
			"TowerCap"
		)
		lift = top + 5 - base -- the cup's stem stands on the cap
	end
	local function u(x: number, y: number, zz: number): Vector3 -- the cup's parts: v() raised onto the tower
		return v(x, y, zz) + Vector3.new(0, lift, 0)
	end
	K.Part(m, { Name = "Stem", Size = v(4, 9, 4), CFrame = CFrame.new(c + u(0, 12.5, 0)), Color = gold })
	K.RoundBox(m, CFrame.new(c + u(0, 18, 0)), v(9, 2, 9), dark, 0.8 * S, "Cup")
	K.RoundBox(m, CFrame.new(c + u(0, 25, 0)), v(18, 12, 14), gold, 2 * S, "Cup")
	K.Part(m, { Name = "Rim", Size = v(19, 1.2, 15), CFrame = CFrame.new(c + u(0, 31.6, 0)), Color = dark })
	for s = -1, 1, 2 do
		K.Part(
			m,
			{ Name = "Handle", Size = v(2.4, 8, 2.4), CFrame = CFrame.new(c + u(s * 11.2, 25.5, 0)), Color = gold }
		)
		K.Part(
			m,
			{ Name = "Handle", Size = v(3.4, 2.2, 2.4), CFrame = CFrame.new(c + u(s * 9.8, 29.2, 0)), Color = gold }
		)
		K.Part(
			m,
			{ Name = "Handle", Size = v(3.4, 2.2, 2.4), CFrame = CFrame.new(c + u(s * 9.8, 21.8, 0)), Color = gold }
		)
	end
	K.Part(m, { Name = "Band", Size = v(18.6, 2, 14.6), CFrame = CFrame.new(c + u(0, 21.5, 0)), Color = dark })
	local badge = K.Part(
		m,
		{
			Name = "Badge",
			Size = v(11, 8, 0.6),
			CFrame = CFrame.new(c + u(0, 26, -7.2)),
			Color = Color3.fromRGB(228, 52, 52),
		}
	)
	local bg = Instance.new("SurfaceGui")
	bg.Face = Enum.NormalId.Front
	bg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	bg.PixelsPerStud = 90 / (8 * S) -- (TextScaled stops at 100 px: few pixels per stud = big text)
	bg.LightInfluence = 0
	bg.MaxDistance = 1200 -- (the spawn is ~940 studs away)
	bg.Parent = badge
	label(bg, "+1", UDim2.fromScale(0.04, 0.02), UDim2.fromScale(0.92, 0.96), WHITE, 4)
	if PL.Trophy.Beacon then
		local Bc = PL.Trophy.Beacon
		K.Deco(
			m,
			{
				Name = "Beacon",
				Size = Vector3.new(Bc.Width, Bc.Height, Bc.Width),
				CFrame = CFrame.new(c + u(0, 32, 0) + Vector3.new(0, Bc.Height / 2, 0)),
				Color = gold,
				Material = Enum.Material.Neon,
				Transparency = Bc.Transparency,
				CastShadow = false,
			}
		)
	end
	local sign = K.Sign(
		m,
		CFrame.lookAt(c + v(0, 0, -7.4), c + v(0, 0, -20)),
		fill(PL.Ui.Reward, { wins = Format.Number(PortalLayout.Reward(PL.Count)) }) .. "  ·  " .. tostring(PL.Count),
		{
			Width = 16 * S,
			Height = 2.4 * S,
			Lift = 0.3 * S,
			Posts = false,
			Color = dark,
			Frame = PL.Frame.B,
			TextColor = WHITE,
		}
	)
	sign.Name = "TrophySign"
end

-- API
-- builds the whole line into the lobby model (LobbyBuilder.Build calls it); returns the part count
function PortalLine.Build(lobby: Model): number
	if not PortalLayout.Enabled() then
		return 0
	end
	local m = sub(lobby, "PortalLine")
	local rng = Random.new(6060)
	walkway(sub(m, "Walkway"))
	causeway(sub(m, "Causeway"))
	local arches = sub(m, "Arches")
	for t = 1, math.ceil(PL.Count / PL.PerTier) do
		arch(arches, t)
	end
	local portals = sub(m, "Portals")
	local blocks = sub(m, "Backdrop")
	for n = 1, PL.Count do
		portal(portals, n, rng)
		backdrop(blocks, n, rng)
	end
	lamps(sub(m, "Lamps"))
	trophy(m)
	local parts = 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return parts
end

return PortalLine
