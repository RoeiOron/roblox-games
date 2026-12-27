--!strict
-- CustomerCostumes: during the Halloween event most walk-in humans wear a costume piece (hat or mask), built from parts
-- and welded to their head: witch hat, devil horns, cat ears, pumpkin hat, skull mask, mummy wraps, ghost sheet, pirate hat + patch.
-- Cosmetic only (nothing else in the game reads it). Delete with the Halloween folders after the event.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local C = require(ReplicatedStorage.Shared.halloween.HalloweenConfig) :: any

local rng = Random.new()
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local function mk(
	model: Model,
	head: BasePart,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	mat: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Name = name
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.Fabric
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.Anchored = false, false, false, true, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.CFrame = cf
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = head, p
	w.Parent = p
	p.Parent = model
	return p
end

local CYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball
local FLAT = CFrame.Angles(0, 0, math.rad(90)) -- cylinder axis X -> up

local COSTUMES: { [string]: (Model, BasePart) -> () } = {}

COSTUMES.witch = function(m, h)
	local top = h.CFrame * CFrame.new(0, h.Size.Y / 2, 0)
	local black, band = rgb(40, 25, 55), rgb(150, 60, 190)
	mk(m, h, "WitchBrim", Vector3.new(0.1, 2.7, 2.7), top * CFrame.new(0, 0.02, 0) * FLAT, black, nil, CYL)
	mk(m, h, "WitchCone1", Vector3.new(0.8, 1.7, 1.7), top * CFrame.new(0, 0.45, 0) * FLAT, black, nil, CYL)
	mk(m, h, "WitchBand", Vector3.new(0.22, 1.75, 1.75), top * CFrame.new(0, 0.2, 0) * FLAT, band, nil, CYL)
	mk(
		m,
		h,
		"WitchCone2",
		Vector3.new(0.8, 1.2, 1.2),
		top * CFrame.new(0.1, 1.15, 0) * CFrame.Angles(0, 0, math.rad(8)) * FLAT,
		black,
		nil,
		CYL
	)
	mk(
		m,
		h,
		"WitchTip",
		Vector3.new(0.8, 0.6, 0.6),
		top * CFrame.new(0.35, 1.85, 0) * CFrame.Angles(0, 0, math.rad(20)) * FLAT,
		black,
		nil,
		CYL
	)
end

COSTUMES.devil = function(m, h)
	local top = h.CFrame * CFrame.new(0, h.Size.Y / 2, 0)
	local red = rgb(200, 30, 30)
	mk(
		m,
		h,
		"Band",
		Vector3.new(h.Size.X * 1.05, 0.2, h.Size.Z * 1.05),
		top * CFrame.new(0, -0.1, 0),
		rgb(60, 10, 10),
		Enum.Material.SmoothPlastic
	)
	for _, sx in { -1, 1 } do
		mk(
			m,
			h,
			"Horn",
			Vector3.new(0.3, 0.9, 0.3),
			top * CFrame.new(sx * 0.45, 0.45, 0) * CFrame.Angles(0, 0, math.rad(-sx * 18)),
			red,
			Enum.Material.SmoothPlastic
		)
		mk(
			m,
			h,
			"HornTip",
			Vector3.new(0.18, 0.5, 0.18),
			top * CFrame.new(sx * 0.7, 1.0, 0) * CFrame.Angles(0, 0, math.rad(-sx * 38)),
			rgb(255, 80, 40),
			Enum.Material.Neon
		)
	end
end

COSTUMES.cat = function(m, h)
	local top = h.CFrame * CFrame.new(0, h.Size.Y / 2, 0)
	local black, pink = rgb(25, 25, 30), rgb(255, 150, 190)
	for _, sx in { -1, 1 } do
		mk(
			m,
			h,
			"Ear",
			Vector3.new(0.5, 0.75, 0.2),
			top * CFrame.new(sx * 0.5, 0.35, 0) * CFrame.Angles(0, 0, math.rad(-sx * 15)),
			black,
			Enum.Material.SmoothPlastic
		)
		mk(
			m,
			h,
			"EarIn",
			Vector3.new(0.28, 0.45, 0.22),
			top * CFrame.new(sx * 0.5, 0.32, -0.02) * CFrame.Angles(0, 0, math.rad(-sx * 15)),
			pink,
			Enum.Material.SmoothPlastic
		)
	end
	local face = h.CFrame * CFrame.new(0, -h.Size.Y * 0.05, -h.Size.Z / 2 - 0.03)
	mk(m, h, "Nose", Vector3.new(0.2, 0.14, 0.1), face, pink, Enum.Material.SmoothPlastic)
	for _, sy in { -0.08, 0.04 } do
		for _, sx in { -1, 1 } do
			mk(
				m,
				h,
				"Whisker",
				Vector3.new(0.7, 0.03, 0.03),
				face * CFrame.new(sx * 0.55, sy, 0.0) * CFrame.Angles(0, 0, math.rad(sx * (sy > 0 and 8 or -8))),
				rgb(240, 240, 240),
				Enum.Material.SmoothPlastic
			)
		end
	end
end

COSTUMES.pumpkin = function(m, h)
	local top = h.CFrame * CFrame.new(0, h.Size.Y / 2, 0)
	mk(
		m,
		h,
		"Pumpkin",
		Vector3.new(1.9, 1.5, 1.9),
		top * CFrame.new(0, 0.55, 0),
		rgb(240, 120, 20),
		Enum.Material.SmoothPlastic,
		BALL
	)
	mk(
		m,
		h,
		"Stem",
		Vector3.new(0.3, 0.45, 0.3),
		top * CFrame.new(0, 1.4, 0),
		rgb(70, 120, 40),
		Enum.Material.SmoothPlastic
	)
	for _, sx in { -0.4, 0.4 } do
		mk(
			m,
			h,
			"Eye",
			Vector3.new(0.3, 0.3, 0.1),
			top * CFrame.new(sx, 0.7, -0.88),
			rgb(255, 215, 80),
			Enum.Material.Neon
		)
	end
	mk(
		m,
		h,
		"Grin",
		Vector3.new(0.9, 0.18, 0.1),
		top * CFrame.new(0, 0.28, -0.9),
		rgb(255, 215, 80),
		Enum.Material.Neon
	)
end

COSTUMES.skull = function(m, h)
	local bone, dark = rgb(238, 235, 222), rgb(15, 15, 18)
	local face = h.CFrame * CFrame.new(0, 0, -h.Size.Z / 2 - 0.05)
	mk(m, h, "SkullPlate", Vector3.new(h.Size.X * 0.95, h.Size.Y * 0.95, 0.12), face, bone, Enum.Material.SmoothPlastic)
	for _, sx in { -0.28, 0.28 } do
		mk(
			m,
			h,
			"Socket",
			Vector3.new(0.38, 0.38, 0.1),
			face * CFrame.new(sx, h.Size.Y * 0.12, -0.05),
			dark,
			Enum.Material.SmoothPlastic,
			BALL
		)
	end
	mk(
		m,
		h,
		"Nose",
		Vector3.new(0.14, 0.2, 0.1),
		face * CFrame.new(0, -h.Size.Y * 0.05, -0.05),
		dark,
		Enum.Material.SmoothPlastic
	)
	for i = -2, 2 do
		mk(
			m,
			h,
			"Tooth",
			Vector3.new(0.1, 0.18, 0.1),
			face * CFrame.new(i * 0.14, -h.Size.Y * 0.3, -0.05),
			dark,
			Enum.Material.SmoothPlastic
		)
	end
end

COSTUMES.mummy = function(m, h)
	local wrap = rgb(225, 215, 185)
	for i = 1, 4 do
		local y = -h.Size.Y * 0.38 + (i - 1) * h.Size.Y * 0.22
		if i ~= 3 then -- leave the eye band open
			mk(
				m,
				h,
				"Wrap",
				Vector3.new(h.Size.X * 1.06, 0.17, h.Size.Z * 1.06),
				h.CFrame * CFrame.new(0, y, 0) * CFrame.Angles(0, math.rad(rng:NextInteger(-12, 12)), 0),
				wrap
			)
		end
	end
	local face = h.CFrame * CFrame.new(0, h.Size.Y * 0.1, -h.Size.Z / 2 - 0.04)
	for _, sx in { -0.25, 0.25 } do
		mk(
			m,
			h,
			"Eye",
			Vector3.new(0.2, 0.2, 0.08),
			face * CFrame.new(sx, 0, 0),
			rgb(255, 80, 60),
			Enum.Material.Neon,
			BALL
		)
	end
end

COSTUMES.ghost = function(m, h)
	local sheet = rgb(245, 245, 250)
	mk(
		m,
		h,
		"Sheet",
		Vector3.new(h.Size.X * 1.5, h.Size.Y * 1.75, h.Size.Z * 1.5),
		h.CFrame * CFrame.new(0, 0.1, 0),
		sheet,
		Enum.Material.Fabric,
		BALL
	)
	local face = h.CFrame * CFrame.new(0, h.Size.Y * 0.1, -h.Size.Z * 0.72)
	for _, sx in { -0.3, 0.3 } do
		mk(
			m,
			h,
			"EyeHole",
			Vector3.new(0.34, 0.5, 0.1),
			face * CFrame.new(sx, 0, 0),
			rgb(10, 10, 14),
			Enum.Material.SmoothPlastic,
			BALL
		)
	end
	mk(
		m,
		h,
		"Mouth",
		Vector3.new(0.3, 0.4, 0.1),
		face * CFrame.new(0, -0.55, 0),
		rgb(10, 10, 14),
		Enum.Material.SmoothPlastic,
		BALL
	)
end

COSTUMES.pirate = function(m, h)
	local top = h.CFrame * CFrame.new(0, h.Size.Y / 2, 0)
	local black = rgb(25, 25, 30)
	mk(m, h, "HatBase", Vector3.new(0.5, 2.2, 1.7), top * CFrame.new(0, 0.25, 0) * FLAT, black, nil, CYL)
	for _, sx in { -1, 1 } do
		mk(
			m,
			h,
			"HatWing",
			Vector3.new(0.7, 1.2, 0.5),
			top * CFrame.new(sx * 0.9, 0.5, 0) * CFrame.Angles(0, 0, math.rad(-sx * 25)),
			black
		)
	end
	mk(
		m,
		h,
		"Skull",
		Vector3.new(0.4, 0.4, 0.08),
		top * CFrame.new(0, 0.5, -0.9),
		rgb(240, 240, 235),
		Enum.Material.SmoothPlastic,
		BALL
	)
	local face = h.CFrame * CFrame.new(0, h.Size.Y * 0.1, -h.Size.Z / 2 - 0.04)
	mk(
		m,
		h,
		"Patch",
		Vector3.new(0.34, 0.3, 0.08),
		face * CFrame.new(-0.25, 0, 0),
		black,
		Enum.Material.SmoothPlastic,
		BALL
	)
end

local NAMES: { string } = {}
for k in COSTUMES do
	table.insert(NAMES, k)
end
table.sort(NAMES)

local function dress(model: Model)
	if model:GetAttribute("Costume") or not C.on() then
		return
	end
	local head = (model:FindFirstChild("FaceHead") or model:FindFirstChild("Head")) :: BasePart?
	if not head or not head:IsA("BasePart") then
		return
	end
	if rng:NextNumber() > 0.8 then
		return -- some humans come as themselves
	end
	local pick = NAMES[rng:NextInteger(1, #NAMES)]
	model:SetAttribute("Costume", pick)
	pcall(COSTUMES[pick], model, head)
end

local function watch(folder: Instance)
	folder.ChildAdded:Connect(function(m)
		if m:IsA("Model") then
			task.defer(function()
				task.wait(0.6) -- Appearances finishes dressing the avatar a moment after it appears
				if m.Parent then
					dress(m)
				end
			end)
		end
	end)
	for _, m in folder:GetChildren() do
		if m:IsA("Model") then
			dress(m)
		end
	end
end

task.spawn(function()
	local station = workspace:WaitForChild("Station", 30)
	local live = station and station:WaitForChild("LiveCustomers", 30)
	if live then
		watch(live)
	end
end)

return nil
