--!strict
--[[
	BuildElevators — re-runnable builder for every elevator.

	  require(script.Parent.BuildElevators).Run()   -- then SAVE the place

	Builds the same simple look everywhere:
	  • a round metal platform with a glowing rim,
	  • a glowing pad in the middle that holds the ProximityPrompt ("ElevatorPrompt"),
	  • a faint light beam + rising sparkles so it reads as "this goes UP" from far away,
	  • a floating "▲ Elevator ▲" label.

	Where:
	  • Workspace.World.Plots.PlotN.Elevator         (ground, on the side away from the market)
	  • Workspace.World.Layers.<Sky|Space>.Rings.PlotN.Elevator  (replaces the old flat pad)

	The prompt name is what matters: Elevator (client) opens the floor picker for any
	prompt named "ElevatorPrompt", and LayerService (server) only lets you travel while you
	stand next to one of these pads.
]]

local Builder = {}

local PLOT_RING_RADIUS = 200
local PLOTS = 6
local GROUND_DISTANCE = 50 -- studs from the plot center (outer side, away from the cloud puffs)
local PAD_TOP_GROUND = 1 -- top of the plot pad

local METAL = Color3.fromRGB(70, 74, 86)
local GLOW = Color3.fromRGB(80, 200, 255)

-- A flat round disc lying on the ground. (Cylinders point along X, so we turn them 90°.)
local function disc(
	parent: Instance,
	name: string,
	diameter: number,
	thickness: number,
	bottomCenter: Vector3,
	color: Color3,
	material: Enum.Material
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Cylinder
	p.Size = Vector3.new(thickness, diameter, diameter)
	p.CFrame = CFrame.new(bottomCenter + Vector3.new(0, thickness / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Color = color
	p.Material = material
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function ghost(p: BasePart) -- decoration only: no collisions, no raycasts, no shadow
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
end

local function buildPlatform(parent: Instance, groundTop: Vector3, onFloor: boolean): Model
	local m = Instance.new("Model")
	m.Name = "Elevator"

	local baseH = onFloor and 0.6 or 1
	disc(m, "Rim", 14, baseH * 0.6, groundTop, GLOW, Enum.Material.Neon)
	local base = disc(m, "Base", 13, baseH, groundTop, METAL, Enum.Material.DiamondPlate)
	local top = groundTop + Vector3.new(0, baseH, 0)
	local pad = disc(m, "Pad", 9, 0.2, top, GLOW, Enum.Material.Neon)
	m.PrimaryPart = base

	-- the prompt lives on the pad
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ElevatorPrompt"
	prompt.ActionText = "Choose floor"
	prompt.ObjectText = "Elevator" -- (the emoji doesn't render in Roblox fonts)
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = pad

	-- faint beam going up (visible from across the map)
	local beam = disc(m, "Beam", 8.6, 26, top + Vector3.new(0, 0.2, 0), GLOW, Enum.Material.Neon)
	beam.CFrame = CFrame.new(top + Vector3.new(0, 13.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	beam.Transparency = 0.88
	ghost(beam)

	-- sparkles rising from the pad
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(GLOW, Color3.new(1, 1, 1))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	sparks.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	sparks.Lifetime = NumberRange.new(1.6, 2.4)
	sparks.Rate = 8
	sparks.Speed = NumberRange.new(6, 9)
	sparks.SpreadAngle = Vector2.new(8, 8)
	sparks.EmissionDirection = Enum.NormalId.Right -- the pad is a turned cylinder: its +X faces up
	sparks.Parent = pad

	-- floating label
	local anchor = Instance.new("Part")
	anchor.Name = "LabelAnchor"
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Transparency = 1
	anchor.Anchored = true
	ghost(anchor)
	anchor.Position = top + Vector3.new(0, 11, 0)
	anchor.Parent = m
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(200, 56)
	gui.MaxDistance = 160
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = "▲ Elevator ▲"
	label.Parent = gui

	m.Parent = parent
	return m
end

function Builder.Run()
	local world = workspace:FindFirstChild("World")
	assert(world, "Workspace.World missing")
	local backups = game.ServerStorage:FindFirstChild("RemovedStalls")

	-- Ground: one per plot
	for i = 1, PLOTS do
		local plot = world.Plots:FindFirstChild("Plot" .. i)
		if plot then
			local old = plot:FindFirstChild("Elevator")
			if old then
				if backups and not backups:FindFirstChild("OldElevator") then
					local copy = old:Clone()
					copy.Name = "OldElevator"
					copy.Parent = backups -- keep one copy of the old glass box, just in case
				end
				old:Destroy()
			end
			local angle = (i - 1) / PLOTS * math.pi * 2
			local outward = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local center = outward * PLOT_RING_RADIUS
			buildPlatform(plot, center + outward * GROUND_DISTANCE + Vector3.new(0, PAD_TOP_GROUND, 0), false)
		end
	end

	-- Floors: replace each ring's flat ElevatorPad with the same platform
	for _, floor in world.Layers:GetChildren() do
		local rings = floor:FindFirstChild("Rings")
		if rings then
			for _, ring in rings:GetChildren() do
				local oldPad = ring:FindFirstChild("ElevatorPad")
				local oldModel = ring:FindFirstChild("Elevator")
				local spot: Vector3?
				if oldPad then
					spot = oldPad.Position - Vector3.new(0, oldPad.Size.Y / 2, 0)
					oldPad:Destroy()
				elseif oldModel then
					spot = oldModel:GetAttribute("GroundTop")
					oldModel:Destroy()
				end
				if spot then
					local m = buildPlatform(ring, spot, true)
					m:SetAttribute("GroundTop", spot) -- so a re-run knows where it was
				end
			end
		end
	end
	print("[BuildElevators] done — remember to save the place")
end

return Builder
