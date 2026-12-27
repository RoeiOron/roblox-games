--!strict
-- SOFT LAUNCH: the lobby island's two exits are BRIDGES, not gates.
--   Meadow bridge: from the island's south edge, long (Config.Flight.Lobby.Bridges.Meadow.Length) so the Meadow's own big welcome gate (MeadowScenery
--                  "WelcomeGate", 80% height, same width) is in sight at its end; a glowing disc on the platform = the way in (trigger TeleportTo "Meadow").
--   Farm bridge:   from the east edge to a round platform with a glowing disc + sign "UPGRADE & SHOPPING"; walking onto the disc = the Launch Lane
--                  (trigger TeleportTo "Farm", tag TutorialGate for the first tutorial arrow).
-- Both are walled by invisible barriers (no way off the bridge), with their own ceiling. Lobby-local coordinates (world = Lobby.Center + local).
-- LobbyBridges.Build(m, ctx) ctx = { W = lobby-local -> world, sub = model maker, barrier = invisible wall maker, emitter = particle maker }.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local L: any = F.Lobby
local P = K.Palette

local LobbyBridges = {}

local WHITE = Color3.new(1, 1, 1)

-- one bridge. yaw: 180 = south exit (outward = -Z), 90 = east exit (outward = +X). origin = the island edge point (lobby-local).
local function bridge(
	m: Model,
	name: string,
	origin: Vector3,
	yaw: number,
	len: number,
	platW: number,
	platD: number,
	look: any,
	ctx: any,
	widthOverride: number?,
	openEnd: boolean?
): (Model, CFrame)
	local parent = ctx.sub(m, name)
	local width: number = widthOverride or L.Bridges.Width
	local cf = CFrame.new(ctx.W(origin)) * CFrame.Angles(0, math.rad(yaw), 0) -- local +Z = outward, local X = across
	local isX = (yaw == 90)
	-- invisible walls in the bridge's frame: u across, v along (outward), sizes in the same terms
	local H: number = L.SkyWall
	local function wall(u: number, v: number, su: number, sv: number)
		local c = cf:PointToWorldSpace(Vector3.new(u, H / 2, v))
		local size = if isX then Vector3.new(sv, H, su) else Vector3.new(su, H, sv)
		ctx.barrier(parent, c, size)
	end
	local hw = width / 2 + 0.6
	local total = len + platD
	-- planks
	K.Floor(
		parent,
		cf * CFrame.new(0, 0.3, len / 2),
		Vector2.new(width, len),
		{ ColorA = look.PlankA, ColorB = look.PlankB, Tile = 5, Thick = 0.6 }
	)
	-- rails: a beam + a post every 12 studs, a lamp on every third post
	for s = -1, 1, 2 do
		local x = s * (width / 2 - 0.8)
		K.Deco(
			parent,
			{
				Name = "Rail",
				Size = Vector3.new(1.2, 1.2, len),
				CFrame = cf * CFrame.new(x, 4.4, len / 2),
				Color = look.Rail,
			}
		)
		K.Deco(
			parent,
			{
				Name = "RailLow",
				Size = Vector3.new(0.8, 0.8, len),
				CFrame = cf * CFrame.new(x, 2, len / 2),
				Color = look.Rail,
			}
		)
		local n = math.floor(len / 12)
		for i = 0, n do
			local z = 2 + i * (len - 4) / math.max(n, 1)
			K.Deco(
				parent,
				{
					Name = "Post",
					Size = Vector3.new(1.8, 5.4, 1.8),
					CFrame = cf * CFrame.new(x, 2.7, z),
					Color = look.Post,
				}
			)
			if i % 3 == 1 then
				K.Deco(
					parent,
					{
						Name = "Lamp",
						Size = Vector3.new(2.2, 2.2, 2.2),
						CFrame = cf * CFrame.new(x, 6.6, z),
						Color = look.Lamp,
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
			end
		end
	end
	-- a few clouds UNDER the bridge only (never above the planks)
	local rng = Random.new(len)
	for _ = 1, 7 do
		local sgn = if rng:NextNumber() < 0.5 then -1 else 1
		K.RoundBox(
			parent,
			cf * CFrame.new(sgn * rng:NextNumber(10, 26), rng:NextNumber(-16, -9), rng:NextNumber(10, len)),
			Vector3.new(rng:NextNumber(14, 24), rng:NextNumber(5, 8), rng:NextNumber(12, 20)),
			WHITE,
			2,
			"Cloud"
		)
	end
	-- the platform at the end: a floating island, stepped down
	local pc = cf * CFrame.new(0, -1.5, len + platD / 2)
	K.RoundBox(parent, pc, Vector3.new(platW, 3, platD), look.Platform, 2, "Platform")
	K.Floor(
		parent,
		cf * CFrame.new(0, 0.3, len + platD / 2),
		Vector2.new(platW - 2, platD - 2),
		{ ColorA = look.TopA, ColorB = look.TopB, Tile = 6, Thick = 0.6 }
	)
	local y = -3
	for layer, shrink in ipairs({ 8, 18, 28 }) do
		K.RoundBox(
			parent,
			cf * CFrame.new(0, y - 2, len + platD / 2),
			Vector3.new(math.max(6, platW - shrink), 4, math.max(6, platD - shrink)),
			look.Under,
			2,
			"Under"
		)
		y -= 4
	end
	for s = -1, 1, 2 do
		K.Deco(
			parent,
			{
				Name = "Trim",
				Size = Vector3.new(platW + 0.4, 0.8, 1),
				CFrame = cf * CFrame.new(0, 0.2, len + platD / 2 + s * platD / 2),
				Color = look.Accent,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
		K.Deco(
			parent,
			{
				Name = "Trim",
				Size = Vector3.new(1, 0.8, platD + 0.4),
				CFrame = cf * CFrame.new(s * platW / 2, 0.2, len + platD / 2),
				Color = look.Accent,
				Material = Enum.Material.Neon,
				CastShadow = false,
			}
		)
	end
	-- invisible walls: along the bridge, round the platform (with shoulders where the bridge meets it), the end, a ceiling
	if openEnd then -- the Meadow bridge has no invisible walls
		return parent, cf
	end
	for s = -1, 1, 2 do
		wall(s * hw, len / 2, 2, len)
		wall(s * (platW / 2 + 1), len + platD / 2, 2, platD + 2)
		wall(s * ((hw + platW / 2) / 2), len, platW / 2 - hw + 2, 2)
	end
	if not openEnd then -- (the Sky Meadow bridge is open at its end: you walk straight on into the Meadow)
		wall(0, total + 1, platW + 4, 2)
	end
	local cc = cf:PointToWorldSpace(Vector3.new(0, H + 1, total / 2))
	ctx.barrier(parent, cc, if isX then Vector3.new(total + 4, 2, platW + 4) else Vector3.new(platW + 4, 2, total + 4))
	-- the island side: the opening in the island's wall is cut by LobbyBuilder (same width)
	return parent, cf
end

-- the way in: a glowing disc, two signs and the teleport trigger on a platform's centre
local function entrance(
	parent: Model,
	centre: CFrame,
	depth: number,
	color: Color3,
	label: string,
	subText: string,
	teleportTo: string,
	tutorial: boolean,
	ctx: any,
	walkIn: number?
)
	if walkIn then
		-- walk-in: no disc, no signs: a wide invisible trigger across the platform's far end (width = walkIn);
		-- the Meadow's big gate says where you are
		local t = Instance.new("Part")
		t.Name = "Trigger"
		t.Anchored = true
		t.CanCollide = false
		t.CanQuery = false
		t.Transparency = 1
		t.Size = Vector3.new(walkIn, 40, 14)
		t.CFrame = centre * CFrame.new(0, 20, depth / 2 - 9)
		t:SetAttribute("TeleportTo", teleportTo)
		t.Parent = parent
		CollectionService:AddTag(t, F.TeleportTag)
		return
	end
	local disc = Instance.new("Part")
	disc.Name = "Disc"
	disc.Shape = Enum.PartType.Cylinder
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.CastShadow = false
	disc.Material = Enum.Material.Neon
	disc.Color = color
	disc.Transparency = 0.35
	disc.Size = Vector3.new(0.5, 22, 22)
	disc.CFrame = centre * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, math.pi / 2)
	disc.Parent = parent
	ctx.emitter(disc, color, {
		Rate = 30,
		Speed = NumberRange.new(4, 9),
		Lifetime = NumberRange.new(1.5, 2.5),
		Acceleration = Vector3.new(0, 6, 0),
		Shape = Enum.ParticleEmitterShape.Cylinder,
		EmissionDirection = Enum.NormalId.Right,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Brightness = 2
	light.Range = 30
	light.Parent = disc
	-- the signs (face the walkers: they come from the island)
	K.Sign(
		parent,
		centre * CFrame.new(0, 0, depth / 2 - 6),
		label,
		{ Width = 40, Height = 8, Color = K.Shade(color, -0.5), TextColor = WHITE }
	)
	K.Sign(parent, centre * CFrame.new(0, 0, -depth / 2 + 5), subText, { Width = 26, Height = 5 })
	local t = Instance.new("Part")
	t.Name = "Trigger"
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.Transparency = 1
	t.Size = Vector3.new(18, 12, 18)
	t.CFrame = centre * CFrame.new(0, 6, 0)
	t:SetAttribute("TeleportTo", teleportTo)
	t.Parent = parent
	CollectionService:AddTag(t, F.TeleportTag)
	if tutorial then
		CollectionService:AddTag(t, Config.Tags.TutorialGate) -- the first tutorial arrow points here
	end
end

function LobbyBridges.Build(m: Model, ctx: any)
	local B = L.Bridges
	if not B then
		return
	end
	local sx, sz = L.Size.X, L.Size.Y
	-- SKY MEADOW: ice-white planks, a disc at the end; the Meadow's big welcome gate stands just behind the platform
	local M = B.Meadow
	local MG = L.MeadowGate
	local look = {
		PlankA = Color3.fromRGB(235, 246, 255),
		PlankB = Color3.fromRGB(205, 228, 248),
		Rail = Color3.fromRGB(150, 210, 250),
		Post = Color3.fromRGB(235, 246, 255),
		Lamp = Color3.fromRGB(150, 225, 255),
		Platform = Color3.fromRGB(205, 228, 248),
		TopA = Color3.fromRGB(235, 246, 255),
		TopB = Color3.fromRGB(205, 228, 248),
		Under = Color3.fromRGB(176, 210, 240),
		Accent = MG.Accent,
	}
	local mp, mcf = bridge(
		m,
		"MeadowBridge",
		Vector3.new(0, 0, -sz / 2),
		180,
		M.Length,
		M.PlatformWidth,
		M.PlatformDepth,
		look,
		ctx,
		M.Width,
		M.WalkIn
	)
	entrance(
		mp,
		mcf * CFrame.new(0, 0, M.Length + M.PlatformDepth / 2),
		M.PlatformDepth,
		MG.Accent,
		MG.Label,
		MG.Sub,
		"Meadow",
		false,
		ctx,
		if M.WalkIn then M.PlatformWidth - 4 else nil
	)

	-- LAUNCH LANE: warm wood planks, a green disc on the platform = the way in
	local Fm = B.Farm
	if Fm.Off then -- The gray upgrade plaza is deleted, so no bridge to it
		return
	end
	local look2 = {
		PlankA = P.PathA,
		PlankB = P.PathB,
		Rail = P.Wood,
		Post = P.WoodDark,
		Lamp = Color3.fromRGB(255, 226, 120),
		Platform = P.StoneA,
		TopA = P.GrassA,
		TopB = P.GrassB,
		Under = P.DirtA,
		Accent = Fm.Color,
	}
	local fp, fcf = bridge(
		m,
		"FarmBridge",
		Vector3.new(sx / 2, 0, Fm.Z),
		90,
		Fm.Length,
		Fm.PlatformSize,
		Fm.PlatformSize,
		look2,
		ctx
	)
	entrance(
		fp,
		fcf * CFrame.new(0, 0, Fm.Length + Fm.PlatformSize / 2),
		Fm.PlatformSize,
		Fm.Color,
		Fm.Label,
		Fm.Sub,
		"Farm",
		true,
		ctx
	)
end

return LobbyBridges
