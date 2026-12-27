--!strict
-- CarArt: what a car looks like. Fuel customers and passing traffic both use it.
--   Real models first: every Model in ServerStorage.Props.Cars (Creator Store low-poly cars, scripts stripped,
--   pivot facing forward = -Z). A model with attribute TrafficOnly = true (taxi, police...) only drives past.
--   Without models it builds a simple car out of parts.
-- Every car is an invisible root Part (Config.CarRootSize) that everything is welded to; the root is what Fuel
-- moves, and prompts / bubbles hang on it. The wheels touch the ground at root.Y - Config.CarGroundDrop.
-- The fuel port (Attachment "Port") is on the car's left (-X) side near the back, facing the pump.

local ServerStorage = game:GetService("ServerStorage")

local Util = require(script.Parent.Parent.util.Util)

local CarArt = {}

local cfg: any

function CarArt.init(c: any)
	cfg = c
end

local PAINT = {
	Color3.fromRGB(196, 40, 40),
	Color3.fromRGB(35, 90, 180),
	Color3.fromRGB(235, 235, 235),
	Color3.fromRGB(40, 40, 45),
	Color3.fromRGB(240, 190, 40),
	Color3.fromRGB(60, 140, 80),
	Color3.fromRGB(150, 150, 160),
	Color3.fromRGB(120, 70, 160),
	Color3.fromRGB(240, 120, 40),
	Color3.fromRGB(110, 200, 220),
}

local function templates(trafficOnlyOk: boolean): { Model }
	local out = {}
	local props = ServerStorage:FindFirstChild("Props")
	local cars = props and props:FindFirstChild("Cars")
	if cars then
		for _, m in cars:GetChildren() do
			if m:IsA("Model") and (trafficOnlyOk or m:GetAttribute("TrafficOnly") ~= true) then
				table.insert(out, m)
			end
		end
	end
	return out
end

local function weldTo(root: BasePart, part: BasePart)
	part.Anchored = false
	part.CanCollide = false
	part.CanTouch = false
	part.Massless = true
	-- a Weld with a fixed C0 (not a WeldConstraint): the root is moved before it is parented, and a WeldConstraint
	-- would capture the wrong offset when it turns on
	local w = Instance.new("Weld")
	w.Part0, w.Part1 = root, part
	w.C0 = root.CFrame:ToObjectSpace(part.CFrame)
	w.Parent = part
end

-- a clean, inert copy of a Creator Store car fitted onto the root
local function fromModel(tpl: Model, root: BasePart): number
	local m = tpl:Clone()
	for _, d in m:GetDescendants() do
		if
			d:IsA("LuaSourceContainer")
			or d:IsA("Constraint")
			or d:IsA("JointInstance")
			or d:IsA("WeldConstraint")
			or d:IsA("Sound")
			or d:IsA("ParticleEmitter")
			or d:IsA("ProximityPrompt")
			or d:IsA("ClickDetector")
		then
			d:Destroy()
		elseif d:IsA("Seat") or d:IsA("VehicleSeat") then
			(d :: any).Disabled = true
		end
	end
	-- same length for every model, so they all fit the pump lanes
	local _, size0 = m:GetBoundingBox()
	if size0.Z > 0.1 then
		pcall(function()
			m:ScaleTo(m:GetScale() * cfg.CarLength / size0.Z)
		end)
	end
	local bb, size = m:GetBoundingBox()
	local offset = bb:ToObjectSpace(m:GetPivot())
	m:PivotTo(root.CFrame * CFrame.new(0, -cfg.CarGroundDrop + size.Y / 2, 0) * offset)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			weldTo(root, d)
		end
	end
	m.Name = "Look"
	m.Parent = root
	return size.X
end

-- the fallback: a little sedan / hatch / van / pickup out of parts
local function build(root: BasePart, rng: Random): number
	local paint = PAINT[rng:NextInteger(1, #PAINT)]
	local kind = ({ "sedan", "hatch", "van", "pickup" })[rng:NextInteger(1, 4)]
	local L, W = cfg.CarLength, 4.6
	local g = -cfg.CarGroundDrop -- ground level, root space
	local model = Instance.new("Model")
	model.Name = "Look"
	local function p(size: Vector3, at: Vector3, color: Color3, mat: Enum.Material?, extra: { [string]: any }?): Part
		local props: { [string]: any } = {
			Size = size,
			CFrame = root.CFrame * CFrame.new(at),
			Color = color,
			Material = mat or Enum.Material.SmoothPlastic,
		}
		if extra then
			for k, v in extra do
				props[k] = v
			end
		end
		local part = Util.part(props, model)
		weldTo(root, part)
		return part
	end
	local glass = Color3.fromRGB(30, 40, 55)
	local dark = Color3.fromRGB(35, 35, 38)
	-- lower body (nose = -Z)
	p(Vector3.new(W, 1.5, L), Vector3.new(0, g + 1.55, 0), paint)
	p(Vector3.new(W + 0.1, 0.45, 0.4), Vector3.new(0, g + 1.0, -L / 2 - 0.05), dark) -- bumpers
	p(Vector3.new(W + 0.1, 0.45, 0.4), Vector3.new(0, g + 1.0, L / 2 + 0.05), dark)
	p(Vector3.new(2.2, 0.5, 0.1), Vector3.new(0, g + 1.75, -L / 2 - 0.02), dark) -- grille
	for _, sx in { -1, 1 } do
		p(
			Vector3.new(0.8, 0.35, 0.1),
			Vector3.new(sx * (W / 2 - 0.6), g + 1.85, -L / 2 - 0.03),
			Color3.fromRGB(255, 250, 220),
			Enum.Material.Neon
		)
		p(
			Vector3.new(0.7, 0.35, 0.1),
			Vector3.new(sx * (W / 2 - 0.55), g + 1.85, L / 2 + 0.03),
			Color3.fromRGB(220, 30, 30),
			Enum.Material.Neon
		)
		p(Vector3.new(0.3, 0.25, 0.4), Vector3.new(sx * (W / 2 + 0.15), g + 2.7, -0.9), paint) -- mirrors
	end
	p(Vector3.new(1.2, 0.4, 0.06), Vector3.new(0, g + 1.2, L / 2 + 0.28), Color3.fromRGB(245, 245, 235)) -- plate
	-- cabin
	local cab: { number } -- z from, z to
	local cabH = 1.5
	if kind == "sedan" then
		cab = { -1.6, 2.4 }
	elseif kind == "hatch" then
		cab = { -1.4, L / 2 - 0.3 }
	elseif kind == "van" then
		cab, cabH = { -2.6, L / 2 - 0.1 }, 2.4
	else
		cab = { -1.8, 0.8 }
	end
	local cz, cl = (cab[1] + cab[2]) / 2, cab[2] - cab[1]
	p(
		Vector3.new(W - 0.4, cabH, cl),
		Vector3.new(0, g + 2.3 + cabH / 2, cz),
		glass,
		Enum.Material.Glass,
		{ Transparency = 0.15, Reflectance = 0.15 }
	)
	p(Vector3.new(W - 0.3, 0.2, cl - 0.3), Vector3.new(0, g + 2.4 + cabH, cz), paint) -- roof
	for _, sz in { cab[1] + 0.1, cab[2] - 0.1 } do -- pillars
		for _, sx in { -1, 1 } do
			p(Vector3.new(0.18, cabH, 0.2), Vector3.new(sx * (W / 2 - 0.25), g + 2.3 + cabH / 2, sz), paint)
		end
	end
	if kind == "pickup" then -- the open bed
		for _, sx in { -1, 1 } do
			p(Vector3.new(0.2, 0.7, L / 2 - 1.0), Vector3.new(sx * (W / 2 - 0.1), g + 2.65, (0.8 + L / 2) / 2), paint)
		end
		p(Vector3.new(W, 0.7, 0.2), Vector3.new(0, g + 2.65, L / 2 - 0.1), paint)
	end
	-- wheels with hubcaps
	for _, o in { Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1), Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1) } do
		local at = Vector3.new(o.X * (W / 2 - 0.25), g + 1, o.Z * (L / 2 - 1.6))
		p(Vector3.new(0.9, 2, 2), at, Color3.fromRGB(20, 20, 20), nil, { Shape = Enum.PartType.Cylinder })
		p(
			Vector3.new(0.1, 1.1, 1.1),
			at + Vector3.new(o.X * 0.46, 0, 0),
			Color3.fromRGB(190, 190, 195),
			Enum.Material.Metal,
			{ Shape = Enum.PartType.Cylinder }
		)
	end
	model.Parent = root
	return W
end

-- makes a car (root part not parented yet); returns the root and its fuel port
function CarArt.make(rng: Random, traffic: boolean?): (BasePart, Attachment)
	local root =
		Util.part({ Name = "Car", Size = cfg.CarRootSize, Transparency = 1, CanCollide = false, CanTouch = false })
	local list = templates(traffic == true)
	local width = 4.6
	local ok = false
	if #list > 0 then
		ok = pcall(function()
			width = fromModel(list[rng:NextInteger(1, #list)], root)
		end)
		if not ok then
			local bad = root:FindFirstChild("Look")
			if bad then
				bad:Destroy()
			end
		end
	end
	if not ok then
		width = build(root, rng)
	end
	-- fuel flap: left side, near the back, at the root's height
	local port = Instance.new("Attachment")
	port.Name = "Port"
	port.Position = Vector3.new(-(width / 2 + 0.05), 0.4, cfg.CarLength * 0.28)
	port.Parent = root
	return root, port
end

return CarArt
