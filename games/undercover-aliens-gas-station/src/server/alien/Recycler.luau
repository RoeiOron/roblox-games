--!strict
-- Builds the recycler and shows what lies in it.

local Util = require(script.Parent.Parent.util.Util)
local Carry = require(script.Parent.Parent.crew.Carry)

local GooState = require(script.Parent.GooState)

local Recycler = {}

-- The recycler / trash analyzer, built around the map's Recycler anchor: a brushed-metal cabinet, a
-- yellow band and hinged yellow lid, a dark bin inside, a big orange button with a tapping hand, two
-- status lights and vents. Trash you drop in lies in the bin (lid open) until someone presses the
-- button: the lid shuts, the lights blink, the trash is gone and the Alien Points are paid.
Recycler.recycler = { pieces = 0, lights = {} }
Recycler.MAX_IN_RECYCLER = 30

local function rpart(
	m: Instance,
	name: string,
	size: Vector3,
	color: Color3,
	cf: CFrame,
	props: { [string]: any }?
): BasePart
	local t: { [string]: any } =
		{ Name = name, Size = size, Color = color, CFrame = cf, Material = Enum.Material.Metal, CanCollide = false }
	for k, v in props or {} do
		t[k] = v
	end
	return Util.part(t, m)
end

function Recycler.setLid(open: boolean)
	local lid = Recycler.recycler.lid
	local cf = if open then Recycler.recycler.lidOpen else Recycler.recycler.lidShut
	if lid and cf then
		local from = lid:GetPivot()
		task.spawn(function()
			for i = 1, 12 do
				lid:PivotTo(from:Lerp(cf, i / 12))
				task.wait(0.025)
			end
		end)
	end
end

-- a bit of trash lying in the bin (paper ball, can, bottle or wrapper)
local LITTER_COLORS = {
	Color3.fromRGB(235, 235, 230),
	Color3.fromRGB(200, 40, 40),
	Color3.fromRGB(60, 140, 220),
	Color3.fromRGB(240, 200, 50),
	Color3.fromRGB(120, 90, 60),
}
function Recycler.addPieceVisual()
	local bin = Recycler.recycler.bin
	local base = Recycler.recycler.binBase
	if not bin or not base then
		return
	end
	local n = #bin:GetChildren()
	local x, z = GooState.rng:NextNumber(-0.55, 0.55), GooState.rng:NextNumber(-0.4, 0.4)
	local y = 0.12 + math.min(n, 24) * 0.035
	local kind = GooState.rng:NextInteger(1, 3)
	local color = LITTER_COLORS[GooState.rng:NextInteger(1, #LITTER_COLORS)]
	local cf = base
		* CFrame.new(x, y, z)
		* CFrame.Angles(GooState.rng:NextNumber(0, 6), GooState.rng:NextNumber(0, 6), GooState.rng:NextNumber(0, 6))
	if kind == 1 then
		local p = rpart(
			bin,
			"Paper",
			Vector3.new(0.3, 0.3, 0.3),
			Color3.fromRGB(235, 235, 228),
			cf,
			{ Material = Enum.Material.SmoothPlastic }
		)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = p
	elseif kind == 2 then
		rpart(bin, "Can", Vector3.new(0.38, 0.22, 0.22), color, cf, { Shape = Enum.PartType.Cylinder })
	else
		rpart(bin, "Wrapper", Vector3.new(0.4, 0.04, 0.28), color, cf, { Material = Enum.Material.SmoothPlastic })
	end
end

function Recycler.buildRecycler(anchor: BasePart)
	-- the old block stays as the (invisible) anchor; everything is built around it, standing on the floor
	anchor.Transparency = 1
	for _, d in anchor:GetChildren() do
		if d:IsA("SurfaceGui") or d:IsA("Decal") then
			d:Destroy()
		end
	end
	local m = Instance.new("Model")
	m.Name = "RecyclerArt"
	m.Parent = anchor.Parent
	local SILVER = Color3.fromRGB(176, 180, 186)
	local YELLOW = Color3.fromRGB(238, 176, 40)
	local DARK = Color3.fromRGB(34, 52, 50)
	local W, D, H = 2.2, 2.0, 3.4
	local floorY = anchor.Position.Y - anchor.Size.Y / 2
	-- face the room: the anchor's front (-Z of its CFrame)
	local base = CFrame.new(anchor.Position.X, floorY, anchor.Position.Z) * anchor.CFrame.Rotation
	local function at(x: number, y: number, z: number): CFrame
		return base * CFrame.new(x, y, z)
	end
	rpart(m, "Cabinet", Vector3.new(W, H * 0.62, D), SILVER, at(0, H * 0.31, 0))
	rpart(
		m,
		"Band",
		Vector3.new(W + 0.08, H * 0.12, D + 0.08),
		YELLOW,
		at(0, H * 0.68, 0),
		{ Material = Enum.Material.SmoothPlastic }
	)
	-- the open-top bin above the band
	local rimY = H * 0.74
	local binH = H * 0.24
	rpart(m, "RimF", Vector3.new(W, binH, 0.12), SILVER, at(0, rimY + binH / 2, -D / 2 + 0.06))
	rpart(m, "RimB", Vector3.new(W, binH, 0.12), SILVER, at(0, rimY + binH / 2, D / 2 - 0.06))
	rpart(m, "RimL", Vector3.new(0.12, binH, D), SILVER, at(-W / 2 + 0.06, rimY + binH / 2, 0))
	rpart(m, "RimR", Vector3.new(0.12, binH, D), SILVER, at(W / 2 - 0.06, rimY + binH / 2, 0))
	rpart(
		m,
		"BinFloor",
		Vector3.new(W - 0.24, 0.1, D - 0.24),
		DARK,
		at(0, rimY + 0.05, 0),
		{ Material = Enum.Material.SmoothPlastic }
	)
	rpart(
		m,
		"BinWalls",
		Vector3.new(W - 0.26, binH * 0.9, 0.04),
		DARK,
		at(0, rimY + binH * 0.45, D / 2 - 0.14),
		{ Material = Enum.Material.SmoothPlastic }
	)
	local bin = Instance.new("Model")
	bin.Name = "Contents"
	bin.Parent = m
	Recycler.recycler.bin = bin
	Recycler.recycler.binBase = at(0, rimY + 0.1, 0)
	-- the hinged lid (hinge along the back edge)
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	local hinge = at(0, rimY + binH, D / 2)
	local lidTop = rpart(
		lid,
		"LidTop",
		Vector3.new(W + 0.06, 0.12, D + 0.06),
		YELLOW,
		hinge * CFrame.new(0, 0.06, -D / 2),
		{ Material = Enum.Material.SmoothPlastic }
	)
	rpart(
		lid,
		"LidInner",
		Vector3.new(W - 0.3, 0.06, D - 0.3),
		Color3.fromRGB(200, 150, 40),
		hinge * CFrame.new(0, -0.03, -D / 2),
		{ Material = Enum.Material.SmoothPlastic }
	)
	local hingePart = rpart(lid, "Hinge", Vector3.new(0.1, 0.1, 0.1), YELLOW, hinge, { Transparency = 1 })
	lid.PrimaryPart = hingePart
	lid.Parent = m
	Recycler.recycler.lidShut = hinge
	Recycler.recycler.lidOpen = hinge * CFrame.Angles(math.rad(-105), 0, 0)
	Recycler.recycler.lid = lid
	local _ = lidTop
	-- front: orange button panel with a tapping hand, two lights, vents
	local panel = rpart(
		m,
		"ButtonPanel",
		Vector3.new(W * 0.62, H * 0.13, 0.12),
		YELLOW,
		at(0, H * 0.53, -D / 2 - 0.05),
		{ Material = Enum.Material.SmoothPlastic }
	)
	local button = rpart(
		m,
		"Button",
		Vector3.new(W * 0.5, H * 0.09, 0.1),
		Color3.fromRGB(70, 160, 230),
		at(0, H * 0.53, -D / 2 - 0.12),
		{ Material = Enum.Material.SmoothPlastic }
	)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Text = "👆"
	t.Parent = g
	g.Parent = button
	local _p = panel
	for i, c in { Color3.fromRGB(90, 230, 110), Color3.fromRGB(230, 70, 60) } do
		table.insert(
			Recycler.recycler.lights,
			rpart(
				m,
				"Light",
				Vector3.new(0.14, 0.14, 0.06),
				c,
				at(W * 0.4, H * 0.56 - (i - 1) * 0.2, -D / 2 - 0.03),
				{ Material = Enum.Material.Neon }
			)
		)
	end
	for i = 0, 3 do
		rpart(
			m,
			"Vent",
			Vector3.new(W * 0.36, 0.05, 0.04),
			Color3.fromRGB(110, 114, 120),
			at(0, H * 0.32 - i * 0.12, -D / 2 - 0.02)
		)
	end
	rpart(m, "Feet", Vector3.new(W - 0.2, 0.1, D - 0.2), Color3.fromRGB(70, 72, 76), at(0, 0.05, 0))
	Recycler.setLid(false)

	-- put trash in (hands: a trash bag or a single picked-up piece)
	local put = Util.prompt(anchor, "Put trash in", "Trash analyzer", 0.3)
	put:SetAttribute("Needs", "Trash") -- E puts trash in while you carry some; otherwise E presses the button
	put.Triggered:Connect(function(plr)
		local held = Carry.get(plr)
		if not held or held.kind ~= "Trash" then
			GooState.notify(plr, "Bring trash: pick it up off the floor with a trash bag", "warn")
			return
		end
		local pieces = held.units or GooState.cfg.TrashBagSize
		if Recycler.recycler.pieces + pieces > Recycler.MAX_IN_RECYCLER then
			GooState.notify(plr, "The analyzer is full — press its button first", "warn")
			return
		end
		Carry.set(plr, nil)
		if Recycler.recycler.pieces == 0 then
			Recycler.setLid(true)
		end
		Recycler.recycler.pieces += pieces
		for _ = 1, pieces do
			Recycler.addPieceVisual()
		end
		GooState.notify(
			plr,
			string.format(
				"🗑 %d piece%s in the analyzer — press the button to analyse",
				Recycler.recycler.pieces,
				if Recycler.recycler.pieces == 1 then "" else "s"
			),
			"info"
		)
	end)
	-- the big button: analyse everything inside
	local press = Util.prompt(button, "Analyze", "Trash analyzer", 0.4)
	press.GamepadKeyCode = Enum.KeyCode.ButtonY
	press:SetAttribute("HideWhen", "Trash")
	press.Exclusivity = Enum.ProximityPromptExclusivity.AlwaysShow
	press.Triggered:Connect(function(plr)
		if Recycler.recycler.pieces <= 0 then
			GooState.notify(plr, "Put trash in first", "warn")
			return
		end
		local pieces = Recycler.recycler.pieces
		Recycler.recycler.pieces = 0
		Recycler.setLid(false)
		task.delay(0.35, function()
			if Recycler.recycler.bin then
				Recycler.recycler.bin:ClearAllChildren()
			end
		end)
		for k = 1, 6 do
			for _, l in Recycler.recycler.lights do
				l.Transparency = if k % 2 == 0 then 0 else 0.7
			end
			task.wait(0.1)
		end
		local ap = pieces * GooState.cfg.TrashPieceAP -- a full bag = TrashBagSize pieces = TrashBagAP
		GooState.state:addAp(ap)
		GooState.notify(
			plr,
			"🔬 Analysed "
				.. pieces
				.. " piece"
				.. (if pieces == 1 then "" else "s")
				.. ": +"
				.. ap
				.. " "
				.. GooState.cfg.PointsName,
			"ap"
		)
	end)
end

return Recycler
