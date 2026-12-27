--!strict
-- Called by LobbyBuilder.Build for every Config.Flight.Lobby.Gates row that has `Rebirths`.
--   frame  = 16 blocks (2 columns of 5, a 6-wide lintel) of the tier's generated material (MaterialService variants NPFrame1..5; the toy
--            tier is Lego bricks), block size B = 7 -> opening 28 x 35 (twice the old Portal Line portal)
--   field  = a textured swirl slab (ServerStorage.TierPortalAssets.Field1..5), scaled to the opening
--   fx     = two ParticleEmitters per portal (swirl on the field + ambient from the lintel / floor), different per genre
--   lock   = a wall tagged "LevelGate" (Shared.GateConfig / LevelGateController: red + solid while the player has fewer rebirths than
--            attribute Required, then walk-through); FlightService.checkTeleporters re-checks trigger attr NeedRebirths on the server.
--   W4 / W5 have no Flight.Worlds row yet -> a sealed plug + "COMING SOON", no trigger.
-- Lobby-local frame of one portal (cf from LobbyBuilder.gateCF): origin at floor level, looking at the arc centre (= toward the players),
-- local +Z = behind the portal, local -Z = in front of it.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local G: any = require(ReplicatedStorage.Shared.settings.features.GateConfig)
local K = require(ServerStorage.StyleKit.LegoKit)

local F: any = Config.Flight
local TierPortals = {}

local B = 7 -- block size
local COLS, ROWS = 4, 5 -- opening in blocks
local OW, OH = COLS * B, ROWS * B -- 28 x 35

-- per genre: the frame material (variant), the particle looks
local LOOK: { [string]: any } = {
	Stone = {
		Material = Enum.Material.Basalt,
		Variant = "NPFrame1",
		Field = "Field1",
		Tint = { 0.78, 1 },
		Dark = Color3.fromRGB(30, 18, 52),
	},
	Sand = {
		Material = Enum.Material.Sandstone,
		Variant = "NPFrame2",
		Field = "Field2",
		Tint = { 0.85, 1 },
		Dark = Color3.fromRGB(110, 70, 30),
	},
	Toy = {
		Material = Enum.Material.Plastic,
		Variant = "",
		Field = "Field3",
		Tint = { 1, 1 },
		Dark = Color3.fromRGB(120, 40, 100),
	},
	Ice = {
		Material = Enum.Material.Glacier,
		Variant = "NPFrame4",
		Field = "Field4",
		Tint = { 0.85, 1 },
		Dark = Color3.fromRGB(30, 70, 110),
	},
	Magma = {
		Material = Enum.Material.CrackedLava,
		Variant = "NPFrame5",
		Field = "Field5",
		Tint = { 0.8, 1 },
		Dark = Color3.fromRGB(50, 14, 10),
	},
}
local TOY = {
	Color3.fromRGB(255, 90, 90),
	Color3.fromRGB(255, 205, 50),
	Color3.fromRGB(80, 170, 255),
	Color3.fromRGB(110, 220, 110),
	Color3.fromRGB(255, 140, 60),
	Color3.fromRGB(190, 120, 255),
}

local function invisible(parent: Instance, name: string, cf: CFrame, size: Vector3): Part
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

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-80, 80)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.2, 1),
		NumberSequenceKeypoint.new(1, 0),
	})
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	for k, v in pairs(props) do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

local function colors(list: { Color3 }): ColorSequence
	local n = #list
	local keys = {}
	for i, c in ipairs(list) do
		table.insert(keys, ColorSequenceKeypoint.new((i - 1) / math.max(n - 1, 1), c))
	end
	return ColorSequence.new(keys)
end

-- the frame: 2 columns of ROWS blocks + a lintel of COLS + 2 blocks
local function frame(parent: Instance, cf: CFrame, look: any, rng: Random)
	local function block(x: number, y: number)
		local shade = rng:NextNumber(look.Tint[1], look.Tint[2])
		if look.Variant == "" then
			K.Part(
				parent,
				{
					Name = "Block",
					Size = Vector3.new(B, B, B),
					CFrame = cf * CFrame.new(x, y, 0),
					Color = TOY[rng:NextInteger(1, #TOY)],
				}
			)
		else
			local p = Instance.new("Part")
			p.Name = "Block"
			p.Anchored = true
			p.Size = Vector3.new(B, B, B)
			p.CFrame = cf * CFrame.new(x, y, 0)
			p.Material = look.Material
			p.MaterialVariant = look.Variant
			p.Color = Color3.new(shade, shade, shade)
			p.TopSurface = Enum.SurfaceType.Smooth
			p.BottomSurface = Enum.SurfaceType.Smooth
			p.Parent = parent
		end
	end
	for r = 1, ROWS do
		for s = -1, 1, 2 do
			block(s * (OW / 2 + B / 2), (r - 0.5) * B)
		end
	end
	for c = 1, COLS + 2 do
		block((c - (COLS + 3) / 2) * B, ROWS * B + B / 2)
	end
end

-- genre dressing beside / in front of the portal (kept light: mobile)
local function dressing(parent: Instance, cf: CFrame, theme: string, g: any, ctx: any, rng: Random, i: number)
	local side = OW / 2 + B + 4
	if theme == "Stone" then
		for s = -1, 1, 2 do
			ctx.crystalCluster(
				parent,
				cf * CFrame.new(s * (side + 2), 0, -6),
				{ Color3.fromRGB(190, 110, 255), Color3.fromRGB(90, 232, 255), Color3.fromRGB(120, 150, 255) },
				rng
			)
		end
	elseif theme == "Sand" then
		for s = -1, 1, 2 do
			ctx.cactus(parent, cf * CFrame.new(s * (side + 1), 0, -8), Color3.fromRGB(84, 170, 72), 1.4)
			K.Rock(
				parent,
				cf * CFrame.new(s * (side + 1), 0, 6),
				{ Scale = 1.3, Color = Color3.fromRGB(238, 216, 162), Seed = i * 10 + s }
			)
		end
		K.Deco(
			parent,
			{
				Name = "Band",
				Size = Vector3.new(OW + 2 * B + 2, 2, B + 1),
				CFrame = cf * CFrame.new(0, ROWS * B + B + 1, 0),
				Color = Color3.fromRGB(216, 108, 52),
			}
		)
	elseif theme == "Toy" then
		for s = -1, 1, 2 do
			for k = 0, 2 do
				K.Part(
					parent,
					{
						Name = "ToyBlock",
						Size = Vector3.new(6, 6, 6),
						CFrame = cf
							* CFrame.new(s * (side + 1 + (k % 2) * 3), 3 + k * 6, -6)
							* CFrame.Angles(0, math.rad(rng:NextNumber(-20, 20)), 0),
						Color = TOY[(k + (s + 1)) % #TOY + 1],
					}
				)
			end
		end
	elseif theme == "Ice" then
		for s = -1, 1, 2 do
			ctx.crystalCluster(
				parent,
				cf * CFrame.new(s * (side + 2), 0, -6),
				{ Color3.fromRGB(190, 240, 255), Color3.fromRGB(120, 200, 255), Color3.fromRGB(235, 250, 255) },
				rng
			)
			K.Rock(
				parent,
				cf * CFrame.new(s * (side + 1), 0, 6),
				{ Scale = 1.4, Color = Color3.fromRGB(225, 240, 250), Seed = i * 10 + s }
			)
		end
	elseif theme == "Magma" then
		for s = -1, 1, 2 do
			K.Rock(
				parent,
				cf * CFrame.new(s * (side + 1), 0, -4),
				{ Scale = 1.7, Color = Color3.fromRGB(46, 40, 44), Seed = i * 10 + s }
			)
			for k = 1, 4 do
				K.Deco(
					parent,
					{
						Name = "Ember",
						Size = Vector3.new(1.4, 0.8, 1.4),
						CFrame = cf
							* CFrame.new(s * (side + rng:NextNumber(-3, 3)), 4 + k * 2.4, -9)
							* CFrame.Angles(0, rng:NextNumber(0, 3), 0),
						Color = Color3.fromRGB(255, 120, 30),
						Material = Enum.Material.Neon,
						CastShadow = false,
					}
				)
			end
		end
	end
end

-- particles: a swirl on the field + the genre's ambient
local function particles(parent: Instance, cf: CFrame, theme: string, g: any)
	local fieldFx = invisible(parent, "FieldFx", cf * CFrame.new(0, OH / 2, -0.5), Vector3.new(OW - 2, OH - 2, 1.5))
	local top = invisible(parent, "TopFx", cf * CFrame.new(0, OH + B, -1), Vector3.new(OW + 2 * B, 1, B))
	local floor = invisible(parent, "FloorFx", cf * CFrame.new(0, 0.5, -6), Vector3.new(OW + 6, 1, 8))
	local c = g.Color :: Color3
	if theme == "Stone" then
		emitter(
			fieldFx,
			{
				Color = colors({ Color3.fromRGB(210, 140, 255), Color3.fromRGB(110, 60, 220) }),
				Rate = 24,
				Speed = NumberRange.new(3, 6),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(2, 3.2),
				Acceleration = Vector3.new(0, 2, 0),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.2, 1.1),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}
		)
		emitter(
			floor,
			{
				Color = colors({ Color3.fromRGB(90, 232, 255), Color3.fromRGB(190, 110, 255) }),
				Rate = 8,
				Speed = NumberRange.new(2, 4),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(2, 3),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.3, 0.6),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}
		)
	elseif theme == "Sand" then
		emitter(
			fieldFx,
			{
				Color = colors({ Color3.fromRGB(255, 226, 140), Color3.fromRGB(255, 150, 50) }),
				Rate = 28,
				Speed = NumberRange.new(6, 10),
				EmissionDirection = Enum.NormalId.Right,
				SpreadAngle = Vector2.new(25, 25),
				Lifetime = NumberRange.new(2, 3),
				Acceleration = Vector3.new(0, 1.5, 0),
				LightEmission = 0.5,
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.2, 1.4),
					NumberSequenceKeypoint.new(1, 0.4),
				}),
			}
		)
		emitter(
			floor,
			{
				Color = ColorSequence.new(Color3.fromRGB(236, 208, 150)),
				Rate = 6,
				Speed = NumberRange.new(3, 6),
				EmissionDirection = Enum.NormalId.Right,
				Lifetime = NumberRange.new(2.5, 3.5),
				LightEmission = 0,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.2, 0.55),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 7) }),
			}
		)
	elseif theme == "Toy" then
		emitter(
			fieldFx,
			{
				Color = colors({
					Color3.fromRGB(255, 110, 200),
					Color3.fromRGB(110, 220, 255),
					Color3.fromRGB(255, 230, 90),
				}),
				Rate = 20,
				Speed = NumberRange.new(2, 5),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(1.8, 2.6),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.2, 1.3),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}
		)
		emitter(
			top,
			{
				Color = colors(TOY),
				Rate = 14,
				Speed = NumberRange.new(1, 3),
				EmissionDirection = Enum.NormalId.Bottom,
				Lifetime = NumberRange.new(3, 4),
				Acceleration = Vector3.new(0, -4, 0),
				LightEmission = 0.3,
				Size = NumberSequence.new(1.1),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.1, 0),
					NumberSequenceKeypoint.new(0.85, 0),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}
		)
	elseif theme == "Ice" then
		emitter(
			fieldFx,
			{
				Color = colors({ Color3.fromRGB(235, 250, 255), Color3.fromRGB(120, 210, 255) }),
				Rate = 18,
				Speed = NumberRange.new(1, 3),
				EmissionDirection = Enum.NormalId.Front,
				Lifetime = NumberRange.new(2, 3),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.3, 0.9),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}
		)
		emitter(
			top,
			{
				Color = ColorSequence.new(Color3.fromRGB(240, 250, 255)),
				Rate = 26,
				Speed = NumberRange.new(2, 4),
				EmissionDirection = Enum.NormalId.Bottom,
				Lifetime = NumberRange.new(3.5, 5),
				Acceleration = Vector3.new(0, -1, 0),
				LightEmission = 0.4,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.8) }),
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.1, 0.1),
					NumberSequenceKeypoint.new(0.85, 0.2),
					NumberSequenceKeypoint.new(1, 1),
				}),
			}
		)
	elseif theme == "Magma" then
		emitter(
			fieldFx,
			{
				Color = colors({
					Color3.fromRGB(255, 220, 90),
					Color3.fromRGB(255, 90, 30),
					Color3.fromRGB(150, 20, 10),
				}),
				Rate = 30,
				Speed = NumberRange.new(6, 12),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(1.6, 2.6),
				Acceleration = Vector3.new(0, 8, 0),
				Size = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 0),
					NumberSequenceKeypoint.new(0.15, 0.9),
					NumberSequenceKeypoint.new(1, 0),
				}),
			}
		)
		emitter(
			top,
			{
				Color = ColorSequence.new(Color3.fromRGB(40, 36, 40)),
				Rate = 4,
				Speed = NumberRange.new(3, 6),
				EmissionDirection = Enum.NormalId.Top,
				Lifetime = NumberRange.new(3, 4.5),
				LightEmission = 0,
				Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.2, 0.6),
					NumberSequenceKeypoint.new(1, 1),
				}),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 11) }),
			}
		)
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Brightness = 3
	light.Range = 60
	light.Parent = fieldFx
end

local function billboard(parent: BasePart, text: string, color: Color3, offset: Vector3, name: string): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Name = name
	gui.Size = UDim2.fromOffset(240, 52)
	gui.StudsOffsetWorldSpace = offset
	gui.AlwaysOnTop = false
	gui.MaxDistance = 110
	gui.Parent = parent
	local l = Instance.new("TextLabel")
	l.Name = "Label"
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = K.Font
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.Parent = gui
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = K.Palette.Ink
	st.Parent = l
	return l
end

-- ctx: { gateCF, sub, gateSign, crystalCluster, cactus } from LobbyBuilder
function TierPortals.Build(m: Model, i: number, g: any, ctx: any)
	local theme = g.Theme
	local look = LOOK[theme]
	local rng = Random.new(700 + i)
	local cf: CFrame = ctx.gateCF(g)
	local parent = ctx.sub(m, "TierPortal_" .. i)
	local world = F.Worlds and F.Worlds[g.World]
	local need = tonumber(g.Rebirths) or 0

	frame(parent, cf, look, rng)

	-- the swirl field , scaled to the opening
	local asset = ServerStorage:FindFirstChild("TierPortalAssets")
	local tpl = asset and asset:FindFirstChild(look.Field)
	local mesh = tpl and tpl:FindFirstChild("body_geom", true)
	if mesh and mesh:IsA("MeshPart") then
		local fld = mesh:Clone()
		fld.Name = "Field"
		fld.Anchored = true
		fld.CanCollide = false
		fld.CanQuery = false
		fld.CanTouch = false
		fld.CastShadow = false
		fld.Size = Vector3.new(OW + 0.6, OH + 0.3, 1.2)
		fld.CFrame = cf * CFrame.new(0, OH / 2, 0)
		fld.Parent = parent
	else
		K.Deco(
			parent,
			{
				Name = "Field",
				Size = Vector3.new(OW, OH, 0.6),
				CFrame = cf * CFrame.new(0, OH / 2, 0),
				Color = g.Color,
				Material = Enum.Material.Neon,
				Transparency = 0.2,
			}
		)
	end

	-- a glowing rune plate in front
	K.Deco(
		parent,
		{
			Name = "Plate",
			Size = Vector3.new(OW + 4, 0.5, 14),
			CFrame = cf * CFrame.new(0, 0.25, -8),
			Color = look.Dark,
			Material = Enum.Material.SmoothPlastic,
		}
	)
	K.Deco(
		parent,
		{
			Name = "PlateGlow",
			Size = Vector3.new(OW - 2, 0.2, 10),
			CFrame = cf * CFrame.new(0, 0.55, -8),
			Color = g.Color,
			Material = Enum.Material.Neon,
			Transparency = 0.55,
			CastShadow = false,
		}
	)

	particles(parent, cf, theme, g)
	dressing(parent, cf, theme, g, ctx, rng, i)

	-- signs
	local name = if world then world.Name else F.Lobby.Ui.Soon :: string
	local sign =
		ctx.gateSign(parent, cf, string.format("%d · %s", i, if world then name else g.Title), 44, g.Color, OH + B - 4)
	sign.Name = "DoorSign_" .. i
	if world then
		sign:SetAttribute("Door", i)
		sign:SetAttribute("World", g.World)
	end
	-- the description sign that stood 19 studs in front of the opening is gone

	-- the way in
	if world then
		local t = invisible(parent, "Trigger", cf * CFrame.new(0, OH / 2, 0), Vector3.new(OW - 2, OH, 6))
		t:SetAttribute("TeleportTo", g.World)
		t:SetAttribute("NeedRebirths", need)
		CollectionService:AddTag(t, F.TeleportTag)
		if need > 0 then
			-- rebirth lock: GateConfig wall (see the header), a billboard "NEEDS n REBIRTHS" on it (LevelGateController keeps the text)
			local wall = Instance.new("Part")
			wall.Name = "RebirthLock"
			wall.Anchored = true
			wall.CanCollide = true
			wall.CastShadow = false
			wall.Material = Enum.Material.SmoothPlastic
			wall.Color = G.Closed.Color
			wall.Transparency = G.Closed.Transparency
			wall.Size = Vector3.new(OW, OH, 2)
			wall.CFrame = cf * CFrame.new(0, OH / 2, -3)
			wall:SetAttribute("GateIndex", i)
			wall:SetAttribute("Required", need)
			wall.Parent = parent
			CollectionService:AddTag(wall, G.Tag)
			billboard(
				wall,
				(string.gsub(G.Ui.Closed, "{n}", tostring(need))),
				Color3.new(1, 1, 1),
				Vector3.new(0, 0, -3),
				"RebirthLabel"
			)
		end
	else
		local plug = K.Part(
			parent,
			{
				Name = "Plug",
				Size = Vector3.new(OW, OH, 2),
				CFrame = cf * CFrame.new(0, OH / 2, -3),
				Color = K.Shade(g.Color, -0.55),
				Material = Enum.Material.SmoothPlastic,
				Transparency = 0.25,
			}
		)
		billboard(plug, "🔒 " .. (F.Lobby.Ui.Soon :: string), Color3.new(1, 1, 1), Vector3.new(0, 0, -3), "SoonLabel")
		plug:SetAttribute("Sealed", true)
	end
end

return TierPortals
