--!strict
--[[
	BuildPlotGates (tool, run in Studio Edit mode): the "chunky garden gate" at every plot's
	entrance. It replaces the old plain gate (Arch + 2 Pillars + 2 PillarCaps; those are kept in
	ServerStorage.DevStash.OldGates).

	  stone pillars (plinth, 2 rings, a cap with 4 LEGO studs, leafy vines) + a curved wooden
	  arch with a light trim line and a keystone + leafy clumps with flowers on top + 2 lanterns.

	Every part has a StyleRole (Border / BorderTop / Trim / Hedge / Lamp), so the plot styles
	(BaseStyleService: Desert, Snow, Candy, Lava, Galaxy...) recolor the gate too. Flowers keep
	their own colors. The owner's face + name sign (PlotService) sits on top of the keystone.

	Run:  require(script.Parent.BuildPlotGates).Build()   (safe to run again: it
	rebuilds from the frame saved on each Gate model)
]]

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local M = {}

local MEADOW = Config.BaseStyles[1].Colors -- the default style's colors
local MATERIAL = { Hedge = Enum.Material.Grass, Lamp = Enum.Material.Neon }
local FLOWERS = {
	Color3.fromRGB(255, 120, 190),
	Color3.fromRGB(255, 220, 70),
	Color3.fromRGB(255, 250, 245),
	Color3.fromRGB(185, 130, 255),
}

-- shape (studs, relative to the ground at the middle of the entrance)
local W = 12.5 -- pillar centers at x = +-W (the border walls end at 10)
local CAP_TOP = 15.8 -- top of the pillar caps
local PEAK = 21 -- top of the arch (centerline)
local ARCH_R = (W * W + (PEAK - CAP_TOP) ^ 2) / (2 * (PEAK - CAP_TOP))
local ARCH_YC = PEAK - ARCH_R
local THETA = math.asin(W / ARCH_R) -- half the arch angle
M.SignHeight = PEAK + 1.7 + 1.3 -- (studs above the ground) where PlotService puts the name sign

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	role: string?,
	opts: { [string]: any }?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if role then
		p:SetAttribute("StyleRole", role)
		p.Color = MEADOW[role] or Color3.new(1, 1, 1)
		p.Material = MATERIAL[role] or Enum.Material.SmoothPlastic
	end
	if opts then
		for k, v in opts do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

local function buildGate(gate: Model, frame: CFrame)
	local function at(x: number, y: number, z: number): CFrame
		return frame * CFrame.new(x, y, z)
	end
	local soft = { CanCollide = false, CanQuery = false, CanTouch = false }

	-- PILLARS
	for _, s in { -1, 1 } do
		local px = s * W
		part(gate, "GatePlinth", Vector3.new(6.4, 1.6, 6.4), at(px, 0.8, 0), "BorderTop")
		part(gate, "GatePillar", Vector3.new(5, 12.2, 5), at(px, 1.6 + 6.1, 0), "Border")
		part(gate, "GateRing", Vector3.new(5.6, 0.7, 5.6), at(px, 5.2, 0), "BorderTop")
		part(gate, "GateRing", Vector3.new(5.8, 0.8, 5.8), at(px, 14.2, 0), "BorderTop")
		part(gate, "GateCap", Vector3.new(6.6, 1.2, 6.6), at(px, CAP_TOP - 0.6, 0), "BorderTop")
		for _, d in { { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } } do -- LEGO studs on the cap
			part(
				gate,
				"GateStud",
				Vector3.new(0.6, 1.6, 1.6),
				at(px + d[1] * 1.8, CAP_TOP + 0.3, d[2] * 1.8) * CFrame.Angles(0, 0, math.pi / 2),
				"BorderTop",
				{ Shape = Enum.PartType.Cylinder }
			)
		end
		-- leafy vines hanging over the top of the pillar (front + back)
		for _, zf in { -1, 1 } do
			for i, xo in { -1.4, 0.2, 1.5 } do
				local len = ({ 3.4, 2.2, 2.9 })[i]
				part(
					gate,
					"GateVine",
					Vector3.new(0.9, len, 0.5),
					at(px + xo, 13.8 - len / 2, zf * 2.65),
					"Hedge",
					soft
				)
			end
		end
	end

	-- ARCH: wooden blocks along a circle from cap to cap, a light trim line under it, a keystone
	local N = 11
	local step = 2 * THETA / N
	for i = 1, N do
		local th = -THETA + step * (i - 0.5)
		local len = 2 * ARCH_R * math.sin(step / 2) + 0.35
		part(
			gate,
			"GateArch",
			Vector3.new(len, 2.4, 3.6),
			at(ARCH_R * math.sin(th), ARCH_YC + ARCH_R * math.cos(th), 0) * CFrame.Angles(0, 0, -th),
			"Trim"
		)
		local r2 = ARCH_R - 1.45
		part(
			gate,
			"GateArchTrim",
			Vector3.new(2 * r2 * math.sin(step / 2) + 0.3, 0.5, 3.0),
			at(r2 * math.sin(th), ARCH_YC + r2 * math.cos(th), 0) * CFrame.Angles(0, 0, -th),
			"BorderTop"
		)
	end
	part(gate, "GateKeystone", Vector3.new(2.6, 3.4, 4.2), at(0, PEAK, 0), "BorderTop")
	part(gate, "GateKeystoneTop", Vector3.new(3.4, 0.6, 4.8), at(0, PEAK + 1.9, 0), "Trim")

	-- LEAFY CLUMPS along the top of the arch (a bit in front / behind it, so they read from both
	-- sides), each with a few little flowers
	local flower = 0
	local CLUMPS = { -0.86, -0.64, -0.42, -0.2, 0.2, 0.42, 0.64, 0.86 }
	local SIZES = { 4.4, 3.8, 3.4, 3.0, 3.0, 3.4, 3.8, 4.4 }
	for i, k in CLUMPS do
		local th = k * THETA
		local d = SIZES[i]
		local r = ARCH_R + 1.0
		local cx, cy = r * math.sin(th), ARCH_YC + r * math.cos(th)
		local cz = (i % 2 == 0) and 0.7 or -0.7
		part(
			gate,
			"GateLeaves",
			Vector3.one * d,
			at(cx, cy, cz),
			"Hedge",
			{ Shape = Enum.PartType.Ball, CanCollide = false }
		)
		for _, o in { { -0.42, 0.45, 0.8 }, { 0.38, -0.5, 0.75 }, { 0.05, 0.05, 0.98 } } do
			flower += 1
			local dir = Vector3.new(o[1], o[3], o[2]).Unit
			part(
				gate,
				"GateFlower",
				Vector3.one * 0.95,
				at(cx + dir.X * d * 0.5, cy + dir.Y * d * 0.5, cz + dir.Z * d * 0.5),
				nil,
				{
					Shape = Enum.PartType.Ball,
					Color = FLOWERS[flower % #FLOWERS + 1],
					Material = Enum.Material.SmoothPlastic,
					CanCollide = false,
					CanQuery = false,
					CanTouch = false,
				}
			)
		end
	end

	-- LANTERNS hanging under the arch, one near each pillar
	for _, s in { -1, 1 } do
		local x = s * 8
		local yTrim = ARCH_YC + math.sqrt((ARCH_R - 1.7) ^ 2 - x * x)
		part(gate, "GateLanternChain", Vector3.new(0.25, 1.2, 0.25), at(x, yTrim - 0.6, 0), "Trim", soft)
		local capY = yTrim - 1.35
		part(gate, "GateLanternCap", Vector3.new(1.7, 0.35, 1.7), at(x, capY, 0), "Trim", soft)
		local body = part(gate, "GateLantern", Vector3.new(1.2, 1.7, 1.2), at(x, capY - 1.025, 0), "Lamp", soft)
		part(gate, "GateLanternCap", Vector3.new(1.5, 0.3, 1.5), at(x, capY - 2.05, 0), "Trim", soft)
		local light = Instance.new("PointLight")
		light.Range = 16
		light.Brightness = 1.3
		light.Shadows = false
		light.Color = body.Color
		light.Parent = body
	end
end

-- one plot: returns a status string
local function gateFor(plot: Instance): string
	local decor = plot:FindFirstChild("Decor")
	if not decor then
		return plot.Name .. ": no Decor"
	end
	local frame: CFrame
	local old = decor:FindFirstChild("Gate")
	if old then
		frame = old:GetAttribute("Frame")
		old:Destroy()
	else
		local arch = decor:FindFirstChild("Arch")
		local pillar = decor:FindFirstChild("Pillar")
		if not (arch and pillar) then
			return plot.Name .. ": no old gate found"
		end
		local groundY = pillar.Position.Y - pillar.Size.Y / 2
		frame = CFrame.fromMatrix(
			Vector3.new(arch.Position.X, groundY, arch.Position.Z),
			arch.CFrame.RightVector,
			Vector3.yAxis
		)
		-- keep the old gate parts (out of the world) and take them away
		local stash = ServerStorage:FindFirstChild("DevStash") or Instance.new("Folder")
		stash.Name = "DevStash"
		stash.Parent = ServerStorage
		local oldGates = stash:FindFirstChild("OldGates") or Instance.new("Folder")
		oldGates.Name = "OldGates"
		oldGates.Parent = stash
		local keep = oldGates:FindFirstChild(plot.Name) or Instance.new("Folder")
		keep.Name = plot.Name
		keep.Parent = oldGates
		for _, c in decor:GetChildren() do
			if c.Name == "Arch" or c.Name == "Pillar" or c.Name == "PillarCap" then
				c.Parent = keep
			end
		end
	end
	local gate = Instance.new("Model")
	gate.Name = "Gate"
	gate:SetAttribute("Frame", frame)
	buildGate(gate, frame)
	gate.Parent = decor
	return plot.Name .. ": ok (" .. #gate:GetChildren() .. " parts)"
end

function M.Build(): string
	local out = {}
	for _, plot in workspace.World.Plots:GetChildren() do
		if plot:IsA("Model") then
			table.insert(out, gateFor(plot))
		end
	end
	table.sort(out)
	return table.concat(out, "\n")
end

return M
