--!strict
-- Builds the Fizz training stations: 6 checkered Lego tiles with a brick border, a wooden crate of
-- coloured bottles on each, and a billboard "Locked / Unlocked - Nx Fizz/sec - R$ price". Replaces
-- nothing (the old plaza Shake Zone stays, untouched). Safe to re-run: it replaces
-- Workspace.Map.TrainingStations.
--   require(script.Parent.TrainingBuilder).Build(cfg?)   cfg: pass a fresh TrainingConfig clone when testing in Edit

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Format = require(ReplicatedStorage.Shared.logic.Format)
local TrainingMod = require(ReplicatedStorage.Shared.settings.features.TrainingConfig)

local Builder = {}

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- bakes the in-world labels at build time so Studio's edit view shows them too: the coin + digits
-- price row (ShopSkin.coin, a client module: only available in Studio, so it is skipped quietly
-- elsewhere) and a rainbow gradient on the 1000x title. TrainingController animates the "Rainbow"
-- gradients and skips the row when it exists.
function Builder.BakeLabels(stations: Instance, cfg: any?)
	local T: any = cfg or TrainingMod
	local okSkin, ShopSkin = pcall(function()
		return require(game:GetService("StarterPlayer").StarterPlayerScripts.Controllers.ShopSkin)
	end)
	local okUi, ShopUiConfig = pcall(function()
		return require(ReplicatedStorage.Shared.settings.features.ShopUiConfig)
	end)
	if not (okSkin and okUi) then
		return
	end
	local ui = (ShopUiConfig :: any).Ui
	local points: { ColorSequenceKeypoint } = {}
	for i, c in ipairs(ui.Rainbow) do
		table.insert(points, ColorSequenceKeypoint.new((i - 1) / #ui.Rainbow, c))
	end
	table.insert(points, ColorSequenceKeypoint.new(1, ui.Rainbow[1]))
	for _, station in ipairs(stations:GetChildren()) do
		local anchor = station:FindFirstChild("Anchor")
		local info = anchor and anchor:FindFirstChild("Info")
		local tile = station:FindFirstChild("Tile")
		if
			info
			and tile
			and info:IsA("BillboardGui")
			and not info:FindFirstChild("PriceRow")
			and info:FindFirstChild("Price")
		then
			local tier = T.Tiers[tile:GetAttribute("Tier")]
			info.Size = UDim2.fromScale(13, 6.8)
			info.MaxDistance = 260
			info.LightInfluence = 0
			local row = Instance.new("Frame")
			row.Name = "PriceRow"
			row.BackgroundTransparency = 1
			row.Size = UDim2.fromScale(1, 0.32)
			row.Position = UDim2.fromScale(0, 0.68)
			local list = Instance.new("UIListLayout")
			list.FillDirection = Enum.FillDirection.Horizontal
			list.HorizontalAlignment = Enum.HorizontalAlignment.Center
			list.VerticalAlignment = Enum.VerticalAlignment.Center
			list.Padding = UDim.new(0.015, 0)
			list.SortOrder = Enum.SortOrder.LayoutOrder
			list.Parent = row
			local coin = (ShopSkin :: any).coin(ui)
			coin.LayoutOrder = 1
			coin.SizeConstraint = Enum.SizeConstraint.RelativeYY
			coin.Size = UDim2.fromScale(0.95, 0.95)
			coin.Parent = row
			local old = info:FindFirstChild("Price")
			if old and old:IsA("TextLabel") then
				local digits = string.gsub(old.Text, "^R%$%s*", "")
				old.Text = digits
				old.LayoutOrder = 2
				old.Size = UDim2.fromScale(0.09 * #digits + 0.02, 0.95)
				old.Position = UDim2.fromScale(0, 0)
				old.TextXAlignment = Enum.TextXAlignment.Left
				old.Parent = row
			end
			row.Parent = info
			for _, d in ipairs(info:GetDescendants()) do
				if d:IsA("TextLabel") then
					d.TextStrokeTransparency = 1
					local stroke = d:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke")
					stroke.Color = Color3.new(0, 0, 0)
					stroke.Thickness = 3
					stroke.LineJoinMode = Enum.LineJoinMode.Round
					stroke.Parent = d
					if tier.Mult >= 1000 and d.Name ~= "Price" and d.Name ~= "Status" then
						local g = Instance.new("UIGradient")
						g.Name = "Rainbow"
						g.Color = ColorSequence.new(points)
						g.Parent = d
						d.TextColor3 = Color3.new(1, 1, 1)
					end
				end
			end
		end
	end
end

-- a soft checker of darker squares on top of the lego studs
local function addChecker(part: BasePart, n: number)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Checker"
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(600, 600)
	gui.ZOffset = -1
	gui.Parent = part
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			if (i + j) % 2 == 1 then
				local f = Instance.new("Frame")
				f.Size = UDim2.fromScale(1 / n, 1 / n)
				f.Position = UDim2.fromScale(i / n, j / n)
				f.BackgroundColor3 = Color3.new(0, 0, 0)
				f.BackgroundTransparency = 0.85
				f.BorderSizePixel = 0
				f.Parent = gui
			end
		end
	end
end

local function text(
	parent: Instance,
	name: string,
	content: string,
	size: number,
	pos: number,
	color: Color3
): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Size = UDim2.new(1, 0, size, 0)
	l.Position = UDim2.new(0, 0, pos, 0)
	l.Text = content
	l.TextColor3 = color
	l.TextScaled = true
	l.Font = Enum.Font.FredokaOne
	l.TextStrokeTransparency = 0
	l.TextStrokeColor3 = Color3.new(0, 0, 0)
	l.Parent = parent
	return l
end

-- Smooth shoulders: n thin cylinder slices on a circular profile from the body width down to the neck. Returns the new height.
local function shoulders(cyl: any, y: number, h: number, w: number, glassCol: Color3, alpha: number, n: number): number
	local neckW = w * 0.36
	local dz = h * 0.24 / n
	for k = 1, n do
		local t = (k - 0.5) / n
		local width = neckW + (w * 0.97 - neckW) * math.sqrt(1 - t * t)
		cyl("Shoulder" .. k, y, dz, width, glassCol, Enum.Material.SmoothPlastic, alpha) -- liquid-coloured and nearly solid: glass slices showed seams
		y += dz
	end
	return y
end

local neon: any

-- One Fizz bottle standing on `frame` (its +Y is the bottle's up, the base sits at the frame origin). Used for the big bottle-bells and the little rack ones.
local function bottleAt(
	parent: Instance,
	frame: CFrame,
	h: number,
	w: number,
	tier: any,
	T: any,
	slices: number,
	stripe: boolean
)
	local up = CFrame.Angles(0, 0, math.pi / 2)
	local alpha = T.Design.Bottle.GlassAlpha
	local function cyl(
		name: string,
		y0: number,
		height: number,
		diameter: number,
		color: Color3,
		material: Enum.Material,
		transparency: number?
	): Part
		local p = part(
			parent,
			name,
			Vector3.new(height, diameter, diameter),
			frame * CFrame.new(0, y0 + height / 2, 0) * up,
			color,
			material
		)
		p.Shape = Enum.PartType.Cylinder
		p.Transparency = transparency or 0
		p.CanCollide = false
		p.CanQuery = false
		return p
	end
	local glassCol = tier.Bottle:Lerp(Color3.new(1, 1, 1), 0.3)
	local hb = h * 0.62
	cyl("Body", 0, hb, w, glassCol, Enum.Material.Glass, alpha)
	cyl("Liquid", 0.05, hb * 0.82, w * 0.9, tier.Bottle, Enum.Material.SmoothPlastic, 0.05)
	cyl("Label", hb * 0.3, hb * 0.34, w * 1.04, T.Colors.Label, Enum.Material.SmoothPlastic)
	if stripe then
		cyl("LabelStripe", hb * 0.3 + hb * 0.12, hb * 0.1, w * 1.06, tier.Bottle, Enum.Material.Neon)
	end
	local y = shoulders(cyl, hb, h, w, tier.Bottle:Lerp(Color3.new(1, 1, 1), 0.12), 0.08, slices)
	cyl("Neck", y, h * 0.14, w * 0.36, glassCol, Enum.Material.Glass, alpha)
	y += h * 0.14
	cyl("Cap", y, h * 0.06, w * 0.5, T.Colors.Cap, Enum.Material.SmoothPlastic)
end

local STEEL = Color3.fromRGB(190, 195, 205)

-- Gym rack behind the pads: posts, Tiers shelves, small bottle-dumbbells lying on each shelf (colour cycles through the tiers). Lobby-local, `centre` at floor level;
-- the shelf front (its +Z) is the side the dumbbells face.
local function buildRack(parent: Instance, centre: CFrame, T: any)
	local R = T.Design.Rack
	local ap = T.Design.Apron
	local rack = Instance.new("Model")
	rack.Name = "BottleRack"
	local L, Dp = R.Length, R.Depth
	local totalH = R.Base + R.Tiers * R.TierHeight + 1.2
	local plate = part(
		rack,
		"RackFloor",
		Vector3.new(L + 6, ap.Height, Dp + 6),
		centre * CFrame.new(0, ap.Height / 2, 0),
		ap.Color
	)
	plate.CanQuery = false
	local pe = part(
		rack,
		"RackFloorEdge",
		Vector3.new(L + 7.2, ap.Height * 0.6, Dp + 7.2),
		centre * CFrame.new(0, ap.Height * 0.3, 0),
		ap.Edge
	)
	pe.CanCollide = false
	pe.CanQuery = false
	for i = 0, 4 do
		local x = -L / 2 + i * L / 4
		part(rack, "Post", Vector3.new(1, totalH, Dp), centre * CFrame.new(x, ap.Height + totalH / 2, 0), R.Post)
	end
	local top =
		part(rack, "TopBar", Vector3.new(L + 1, 0.8, Dp + 0.6), centre * CFrame.new(0, ap.Height + totalH, 0), R.Post)
	top.CanCollide = false
	neon(
		rack,
		"TopGlow",
		Vector3.new(L + 1, 0.25, 0.4),
		centre * CFrame.new(0, ap.Height + totalH + 0.3, Dp / 2 + 0.2),
		R.Trim
	)
	local count = #T.Tiers
	local bh, bw, bg = R.BottleHeight, R.BottleWidth, R.BarGap
	for tr = 1, R.Tiers do
		local topY = ap.Height + R.Base + tr * R.TierHeight
		part(rack, "Shelf" .. tr, Vector3.new(L, 0.8, Dp), centre * CFrame.new(0, topY - 0.4, 0), R.Shelf)
		local lip = part(
			rack,
			"ShelfLip" .. tr,
			Vector3.new(L, 0.9, 0.5),
			centre * CFrame.new(0, topY + 0.05, Dp / 2 - 0.25),
			R.Post
		)
		lip.CanCollide = false
		neon(
			rack,
			"ShelfGlow" .. tr,
			Vector3.new(L, 0.2, 0.3),
			centre * CFrame.new(0, topY + 0.55, Dp / 2 - 0.1),
			R.Trim
		)
		for b = 1, R.PerShelf do
			local x = -L / 2 + (b - 0.5) * L / R.PerShelf
			local tier = T.Tiers[(b - 1 + (tr - 1) * 3) % count + 1]
			local barCF = centre * CFrame.new(x, topY + bw / 2 + 0.05, -0.4)
			local bar = part(rack, "Bar", Vector3.new(bg + 0.6, 0.35, 0.35), barCF, STEEL, Enum.Material.Metal)
			bar.Shape = Enum.PartType.Cylinder
			bar.CanCollide = false
			bar.CanQuery = false
			bottleAt(
				rack,
				barCF * CFrame.new(-bg / 2, 0, 0) * CFrame.Angles(0, 0, math.pi / 2),
				bh,
				bw,
				tier,
				T,
				R.Slices,
				false
			)
			bottleAt(
				rack,
				barCF * CFrame.new(bg / 2, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2),
				bh,
				bw,
				tier,
				T,
				R.Slices,
				false
			)
		end
	end
	rack.Parent = parent
	return rack
end

function neon(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = part(parent, name, size, cf, color, Enum.Material.Neon)
	p.CanCollide = false
	p.CanQuery = false
	return p
end

local machineFx: any
-- GYM MACHINES: one piece of gym equipment per pad, with Fizz bottles as the weights, standing at the
-- east side of the tile (the middle stays free for the player who curls their own bottle). Local
-- frame: X = the bar, Y = up, Z = depth; all non-solid.
local MACHINE_RATIO = { 0.45, 0.58, 0.7, 0.8, 0.9, 1 } -- size by tier: the 1000x bench press (the full size) spans the whole 30-stud pad, bottles included; the rest are smaller
local TILE_EDGE = 13.8 -- the machine's far side stays this far from the tile centre (tile half = 15)

-- extent of all parts of `g` along the unit vector `v` (min, max of the projected centre +- half size)
local function spanAlong(g: Instance, v: Vector3, origin: Vector3): (number, number)
	local lo, hi = math.huge, -math.huge
	for _, p in ipairs(g:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, sz = p.CFrame, p.Size
			local half = (
				math.abs(v:Dot(cf.XVector)) * sz.X
				+ math.abs(v:Dot(cf.YVector)) * sz.Y
				+ math.abs(v:Dot(cf.ZVector)) * sz.Z
			) / 2
			local c = (cf.Position - origin):Dot(v)
			lo = math.min(lo, c - half)
			hi = math.max(hi, c + half)
		end
	end
	return lo, hi
end
local FRAME = Color3.fromRGB(46, 48, 60)
local PADC = Color3.fromRGB(30, 30, 40)
local WOOD = Color3.fromRGB(120, 84, 52)

local function tube(
	parent: Instance,
	name: string,
	size: Vector3,
	cf: CFrame,
	color: Color3?,
	material: Enum.Material?
): Part
	local p = part(parent, name, size, cf, color or FRAME, material or Enum.Material.Metal)
	p.CanCollide = false
	p.CanQuery = false
	return p
end

-- a barbell: steel bar along X with a Fizz bottle lying at each end (base at the bar, neck outward)
local function barbell(
	parent: Instance,
	centre: CFrame,
	len: number,
	h: number,
	w: number,
	tierA: any,
	tierB: any,
	T: any,
	slices: number
)
	local bar = tube(parent, "Bar", Vector3.new(len, 0.45, 0.45), centre, STEEL)
	bar.Shape = Enum.PartType.Cylinder
	bottleAt(
		parent,
		centre * CFrame.new(len / 2, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2),
		h,
		w,
		tierA,
		T,
		slices,
		true
	)
	bottleAt(
		parent,
		centre * CFrame.new(-len / 2, 0, 0) * CFrame.Angles(0, 0, math.pi / 2),
		h,
		w,
		tierB,
		T,
		slices,
		true
	)
end

local function buildMachine(model: Model, idx: number, base: CFrame, tier: any, T: any, tileCf: CFrame)
	local meshes = game:GetService("ServerStorage").Tools:FindFirstChild("GymMeshes")
	local src = meshes and meshes:FindFirstChild("M" .. idx)
	if src then
		local m: Model = src:Clone()
		m.Name = "Gym"
		m:PivotTo(base)
		local barLen = m:GetAttribute("BarLen")
		if barLen then -- the mesh has no weights: a steel bar with a Fizz bottle at each end
			local barCF = base
				* CFrame.new(
					m:GetAttribute("BarX") :: number,
					m:GetAttribute("BarY") :: number,
					m:GetAttribute("BarZ") :: number
				)
			local bh = (barLen :: number) * ({ 0.45, 0.4, 0, 0, 0.8, 0.85 })[idx]
			barbell(m, barCF, barLen :: number, bh, bh * 0.36, tier, tier, T, 6)
		end
		local lo, hi = spanAlong(m, base.XVector, base.Position)
		local lo2, hi2 = spanAlong(m, base.ZVector, base.Position)
		local w, d = hi - lo, hi2 - lo2
		local k = math.min(28 * MACHINE_RATIO[idx] / w, 11 / d)
		m:ScaleTo(k)
		local _, far = spanAlong(m, tileCf.ZVector, tileCf.Position) -- tile +Z = away from the spawn (the bottle-rack side)
		local shift = tileCf.ZVector * (TILE_EDGE - far)
		m:TranslateBy(shift)
		machineFx(m, idx, base + shift, tier, w * k / 24)
		m.Parent = model
		return
	end
	local g = Instance.new("Model")
	g.Name = "Gym"
	local accent = tier.Bottle:Lerp(Color3.new(1, 1, 1), 0.45)
	local tiers = T.Tiers
	local function other(k: number): any
		return tiers[(idx + k - 1) % #tiers + 1]
	end
	local function glow(size: Vector3, cf: CFrame)
		neon(g, "Accent", size, cf, accent)
	end
	if idx == 1 then -- barbell on a stand
		for sx = -1, 1, 2 do
			tube(g, "Post", Vector3.new(0.6, 3.6, 0.6), base * CFrame.new(sx * 3.4, 1.8, 0))
			tube(g, "Foot", Vector3.new(0.9, 0.4, 3.2), base * CFrame.new(sx * 3.4, 0.2, 0))
			tube(g, "Hook", Vector3.new(0.9, 0.35, 1), base * CFrame.new(sx * 3.4, 3.55, 0))
			glow(Vector3.new(0.7, 0.18, 0.7), base * CFrame.new(sx * 3.4, 3.7, 0))
		end
		barbell(g, base * CFrame.new(0, 3.95, 0), 8, 3.4, 1.2, tier, tier, T, 5)
	elseif idx == 2 then -- squat rack
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				tube(g, "Post", Vector3.new(0.7, 7.5, 0.7), base * CFrame.new(sx * 3.4, 3.75, sz * 1.8))
			end
			tube(g, "TopSide", Vector3.new(0.6, 0.6, 4.3), base * CFrame.new(sx * 3.4, 7.5, 0))
			tube(g, "Foot", Vector3.new(0.9, 0.4, 5.2), base * CFrame.new(sx * 3.4, 0.2, 0))
			glow(Vector3.new(0.5, 0.5, 1.4), base * CFrame.new(sx * 3.4, 4.7, 0))
		end
		for sz = -1, 1, 2 do
			tube(g, "TopBar", Vector3.new(7.4, 0.6, 0.6), base * CFrame.new(0, 7.5, sz * 1.8))
		end
		barbell(g, base * CFrame.new(0, 5.05, 0), 10, 3.8, 1.4, tier, other(1), T, 5)
	elseif idx == 3 then -- cable tower with a weight stack of bottles
		for sx = -1, 1, 2 do
			tube(g, "Pillar", Vector3.new(0.7, 9, 0.7), base * CFrame.new(sx * 2.4, 4.5, -1.6))
		end
		tube(g, "Base", Vector3.new(6.4, 0.4, 4.2), base * CFrame.new(0, 0.2, -0.6))
		tube(g, "TopBar", Vector3.new(5.5, 0.7, 0.9), base * CFrame.new(0, 9, -1.6))
		glow(Vector3.new(5.5, 0.2, 0.3), base * CFrame.new(0, 9.4, -1.2))
		for i = 1, 5 do
			bottleAt(
				g,
				base * CFrame.new(-1.6, 0.9 + i * 1.45, -1.6) * CFrame.Angles(0, 0, -math.pi / 2),
				3.2,
				1.2,
				other(i),
				T,
				5,
				false
			)
		end
		tube(g, "Cable", Vector3.new(0.14, 4.4, 0.14), base * CFrame.new(0, 6.8, -0.2), STEEL)
		tube(g, "Handle", Vector3.new(3, 0.3, 0.3), base * CFrame.new(0, 4.5, -0.2), STEEL)
		glow(Vector3.new(0.5, 0.5, 0.5), base * CFrame.new(0, 4.9, -0.2))
	elseif idx == 4 then -- shoulder press
		tube(g, "Seat", Vector3.new(2.6, 0.9, 2.6), base * CFrame.new(0, 2.2, 1), PADC, Enum.Material.SmoothPlastic)
		tube(g, "SeatLeg", Vector3.new(0.7, 2, 0.7), base * CFrame.new(0, 1, 1))
		tube(g, "SeatFoot", Vector3.new(3.2, 0.4, 0.9), base * CFrame.new(0, 0.2, 1))
		tube(g, "Back", Vector3.new(2.6, 4.2, 0.7), base * CFrame.new(0, 4.5, -0.45), PADC, Enum.Material.SmoothPlastic)
		for sx = -1, 1, 2 do
			tube(g, "Upright", Vector3.new(0.7, 7.6, 0.7), base * CFrame.new(sx * 4, 3.8, -1.4))
			tube(g, "Foot", Vector3.new(0.9, 0.4, 3.4), base * CFrame.new(sx * 4, 0.2, -0.6))
			glow(Vector3.new(0.5, 0.5, 1.2), base * CFrame.new(sx * 4, 6.3, -1.4))
		end
		barbell(g, base * CFrame.new(0, 6.9, -1.4), 9, 3.8, 1.4, other(1), tier, T, 5)
	elseif idx == 5 then -- deadlift platform: wooden floor, rubber centre, a barbell with big bottle plates
		tube(g, "Platform", Vector3.new(11.5, 0.6, 6.6), base * CFrame.new(0, 0.3, 0), WOOD, Enum.Material.Wood)
		tube(g, "Rubber", Vector3.new(5, 0.64, 6.6), base * CFrame.new(0, 0.32, 0), PADC, Enum.Material.SmoothPlastic)
		glow(Vector3.new(11.7, 0.15, 0.3), base * CFrame.new(0, 0.62, 3.2))
		glow(Vector3.new(11.7, 0.15, 0.3), base * CFrame.new(0, 0.62, -3.2))
		barbell(g, base * CFrame.new(0, 2.0, 0), 7, 5.2, 2.2, tier, tier, T, 6)
	else -- 6: bench press with a BIG bottle on each side
		tube(g, "Bench", Vector3.new(2.8, 1.2, 9), base * CFrame.new(0, 2.7, 1), PADC, Enum.Material.SmoothPlastic)
		for sx = -1, 1, 2 do
			for sz = -1, 1, 2 do
				tube(g, "Leg", Vector3.new(0.6, 2.1, 0.6), base * CFrame.new(sx * 1.1, 1.05, 1 + sz * 3.8))
			end
			tube(g, "Upright", Vector3.new(0.9, 7.8, 0.9), base * CFrame.new(sx * 4.4, 3.9, -2.2))
			tube(g, "Foot", Vector3.new(1.1, 0.5, 4.4), base * CFrame.new(sx * 4.4, 0.25, -1.4))
			tube(g, "Hook", Vector3.new(0.7, 0.4, 1.2), base * CFrame.new(sx * 4.4, 6.5, -2.2))
			glow(Vector3.new(0.6, 0.6, 1.6), base * CFrame.new(sx * 4.4, 7.9, -2.2))
		end
		tube(g, "Spine", Vector3.new(0.9, 0.5, 5), base * CFrame.new(0, 0.25, -0.3))
		glow(Vector3.new(2.9, 0.15, 9.1), base * CFrame.new(0, 3.35, 1))
		barbell(g, base * CFrame.new(0, 7.0, -2.2), 10, 7, 2.6, tier, tier, T, 8)
	end
	g.WorldPivot = base -- scale around the floor point
	local lo0, hi0 = spanAlong(g, base.XVector, base.Position)
	local k = MACHINE_RATIO[idx] * 28 / 24 -- the bigger the multiplier, the bigger the machine (28 studs = the bench press at scale 1.17)
	g:ScaleTo(k)
	local _, far = spanAlong(g, tileCf.ZVector, tileCf.Position)
	local shift = tileCf.ZVector * (TILE_EDGE - far) -- keep the far side inside the pad
	g:TranslateBy(shift)
	machineFx(g, idx, base + shift, tier, k)
	g.Parent = model
end

-- one effect per pad: 1x fizz bubbles, 3x twinkling stars, 10x drifting petals, 25x electric sparks,
-- 100x fire embers, 1000x light pillar
function machineFx(g: Model, idx: number, base: CFrame, tier: any, k: number)
	local white = Color3.new(1, 1, 1)
	local col = tier.Bottle
	local light = col:Lerp(white, 0.55)
	local box = part(g, "GymFx", Vector3.new(7 * k, 0.2, 5 * k), base * CFrame.new(0, 3.5 * k, 0), white)
	box.Transparency = 1
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	local function em(
		rate: number,
		size0: number,
		life: NumberRange,
		speed: NumberRange,
		color: ColorSequence,
		texture: string?
	): ParticleEmitter
		local e = Instance.new("ParticleEmitter")
		e.Name = "GymEffect"
		if texture then
			e.Texture = texture
		end
		e.Color = color
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.25, size0 * k),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = life
		e.Speed = speed
		e.Rate = rate
		e.LightEmission = 0.7
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.Parent = box
		return e
	end
	local sparkle = "rbxasset://textures/particles/sparkles_main.dds"
	if idx == 1 then -- fizz bubbles rising
		local e = em(10, 0.9, NumberRange.new(1.4, 2.2), NumberRange.new(2, 4), ColorSequence.new(white, light))
		e.LightEmission = 0.2
		e.SpreadAngle = Vector2.new(12, 12)
	elseif idx == 2 then -- twinkling stars
		local e = em(
			9,
			1.6,
			NumberRange.new(0.9, 1.5),
			NumberRange.new(0.5, 2),
			ColorSequence.new(Color3.fromRGB(255, 240, 120), white),
			sparkle
		)
		e.SpreadAngle = Vector2.new(180, 180)
		e.RotSpeed = NumberRange.new(-120, 120)
		e.LightEmission = 1
	elseif idx == 3 then -- drifting petals
		local e = em(
			7,
			1.2,
			NumberRange.new(2.4, 3.4),
			NumberRange.new(1, 2),
			ColorSequence.new(Color3.fromRGB(255, 150, 210), Color3.fromRGB(255, 220, 240)),
			sparkle
		)
		e.Acceleration = Vector3.new(-2.5, 0.6, 0)
		e.RotSpeed = NumberRange.new(-140, 140)
		e.Rotation = NumberRange.new(0, 360)
		e.SpreadAngle = Vector2.new(40, 40)
		e.LightEmission = 0.3
	elseif idx == 4 then -- electric sparks
		local e = em(
			26,
			0.8,
			NumberRange.new(0.2, 0.4),
			NumberRange.new(14, 22),
			ColorSequence.new(white, Color3.fromRGB(90, 190, 255)),
			sparkle
		)
		e.SpreadAngle = Vector2.new(180, 180)
		e.LightEmission = 1
	elseif idx == 5 then -- fire embers
		local e = em(
			14,
			2.4,
			NumberRange.new(1, 1.6),
			NumberRange.new(3, 6),
			ColorSequence.new(Color3.fromRGB(255, 190, 60), Color3.fromRGB(255, 60, 30)),
			"rbxasset://textures/particles/fire_main.dds"
		)
		e.Acceleration = Vector3.new(0, 5, 0)
		e.SpreadAngle = Vector2.new(14, 14)
		e.LightEmission = 0.9
	else -- 1000x: a purple light pillar over the bench, a glowing ring on the floor, swirling sparks
		local beam = neon(
			g,
			"Pillar",
			Vector3.new(45 * k, 4.5 * k, 4.5 * k),
			base * CFrame.new(0, 22.5 * k, 0) * CFrame.Angles(0, 0, math.pi / 2),
			col
		)
		beam.Shape = Enum.PartType.Cylinder
		beam.Transparency = 0.82
		beam.CastShadow = false
		local ring = neon(
			g,
			"Ring",
			Vector3.new(0.2, 10 * k, 10 * k),
			base * CFrame.new(0, 0.15, 0) * CFrame.Angles(0, 0, math.pi / 2),
			col
		)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.45
		local e = em(22, 1.6, NumberRange.new(2, 3), NumberRange.new(5, 9), ColorSequence.new(col, white), sparkle)
		e.SpreadAngle = Vector2.new(10, 10)
		e.RotSpeed = NumberRange.new(-90, 90)
		e.Acceleration = Vector3.new(0, 3, 0)
		e.LightEmission = 1
	end
end

-- sparkles over the whole tile, only on the higher tiers (T.Fx)
local function addSparkles(model: Model, tileCf: CFrame, tier: any, T: any)
	local fx = T.Fx
	if tier.Mult < fx.MinMult then
		return
	end
	local rate = fx.Rate[tier.Mult] or 4
	local size = T.TileSize
	local box =
		part(model, "Fx", Vector3.new(size - 2, 0.2, size - 2), tileCf * CFrame.new(0, 0.8, 0), Color3.new(1, 1, 1))
	box.Transparency = 1
	box.CanCollide = false
	box.CanQuery = false
	box.CanTouch = false
	local light = tier.Bottle:Lerp(Color3.new(1, 1, 1), 0.55)
	local function emitter(name: string, perSecond: number, scale: number)
		local e = Instance.new("ParticleEmitter")
		e.Name = name
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(light, tier.Bottle)
		e.LightEmission = 0.8
		e.Shape = Enum.ParticleEmitterShape.Box
		e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.3, fx.Size * scale),
			NumberSequenceKeypoint.new(1, 0),
		})
		e.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		e.Lifetime = fx.Lifetime
		e.Speed = fx.RiseSpeed
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-60, 60)
		e.Rate = perSecond
		e.Parent = box
		return e
	end
	emitter("Sparkles", rate, 1)
	if tier.Mult >= 100 then
		emitter("Glints", math.max(1, rate // 2), 1.8) -- a few bigger glints on the top tiers
	end
end

function Builder.Build(cfg: any?)
	local T: any = cfg or TrainingMod
	local D = T.Design
	local parent: Instance = workspace:FindFirstChild("Map") or workspace
	local old = parent:FindFirstChild("TrainingStations")
	if old then
		old:Destroy()
	end
	local o = T.Origin
	local W = T.World
	local hit = workspace:Raycast(Vector3.new(W.Center.X, 100, W.Center.Z), Vector3.new(0, -300, 0))
	local groundY = if hit then hit.Position.Y else W.Center.Y
	local stations = Instance.new("Model")
	stations.Name = "TrainingStations"
	local size, gap = T.TileSize, T.Gap
	local step = size + gap
	local bw = 1.2

	-- smooth apron under the whole block: hides the studded lobby floor, nothing grows on it
	local blockW = 3 * size + 2 * gap + 2 * bw
	local blockD = 2 * size + gap + 2 * bw
	local ap = D.Apron
	local apron = part(
		stations,
		"Apron",
		Vector3.new(blockW + ap.Margin * 2, ap.Height, blockD + ap.Margin * 2),
		CFrame.new(o.X, groundY + ap.Height / 2, o.Z),
		ap.Color
	)
	apron.CanQuery = false
	local edge = part(
		stations,
		"ApronEdge",
		Vector3.new(blockW + ap.Margin * 2 + 1.2, ap.Height * 0.6, blockD + ap.Margin * 2 + 1.2),
		CFrame.new(o.X, groundY + ap.Height * 0.3, o.Z),
		ap.Edge
	)
	edge.CanQuery = false
	edge.CanCollide = false

	for r, row in ipairs(T.Layout) do
		for c, tierIndex in ipairs(row) do
			local tier = T.Tiers[tierIndex]
			local cx = o.X + (c - 2) * step
			local cz = o.Z + (r - 1.5) * step
			local model = Instance.new("Model")
			model.Name = "Station_" .. tierIndex
			local tileCf = CFrame.new(cx, groundY + 0.5, cz)
			local tile = part(model, "Tile", Vector3.new(size, 1, size), tileCf, tier.Tile[1], Enum.Material.Plastic)
			tile.TopSurface = Enum.SurfaceType.Studs -- lego-stud texture on every coloured pad
			addChecker(tile, 6)
			tile:SetAttribute("Tier", tierIndex)
			CollectionService:AddTag(tile, T.Tag)
			local bright = tier.Bottle:Lerp(Color3.new(1, 1, 1), 0.45)

			-- darker inset panel with the big number lying on it
			local panelSize = size - 2 * D.PanelInset
			local panel = part(
				model,
				"Panel",
				Vector3.new(panelSize, 0.1, panelSize),
				tileCf * CFrame.new(0, 0.55, 0),
				tier.Tile[2],
				Enum.Material.Plastic
			)
			panel.TopSurface = Enum.SurfaceType.Studs
			addChecker(panel, 6)
			panel.CanCollide = false
			panel.CanQuery = false
			local gui = Instance.new("SurfaceGui")
			gui.Name = "FloorNumber"
			gui.Face = Enum.NormalId.Top
			gui.LightInfluence = 0
			gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			gui.PixelsPerStud = 24
			gui.Parent = panel
			local label = text(
				gui,
				"Number",
				(string.gsub(D.FloorNumber.Text, "{mult}", tostring(tier.Mult))),
				D.FloorNumber.Size,
				(1 - D.FloorNumber.Size) / 2 + D.FloorNumber.Shift,
				Color3.new(1, 1, 1)
			)
			label.Rotation = D.FloorNumber.Rotation
			label.TextTransparency = 0.05
			label.TextStrokeColor3 = tier.Bottle:Lerp(Color3.new(0, 0, 0), 0.35)

			-- neon inlay frame + diamonds on its corners
			local half = size / 2 - D.InlayInset
			local len = half * 2 + D.InlayWidth
			for _, side in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
				local horizontal = side[1] == 0
				local sz = if horizontal
					then Vector3.new(len, 0.14, D.InlayWidth)
					else Vector3.new(D.InlayWidth, 0.14, len)
				neon(model, "Inlay", sz, tileCf * CFrame.new(side[1] * half, 0.57, side[2] * half), bright)
			end
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					neon(
						model,
						"Diamond",
						Vector3.new(1.7, 0.16, 1.7),
						tileCf * CFrame.new(sx * half, 0.58, sz * half) * CFrame.Angles(0, math.rad(45), 0),
						bright
					)
				end
			end

			-- brick border with a light lip, corner lamps
			for _, side in ipairs({ { 0, -1 }, { 0, 1 }, { -1, 0 }, { 1, 0 } }) do
				local horizontal = side[1] == 0
				local sz = if horizontal then Vector3.new(size + bw * 2, 1.4, bw) else Vector3.new(bw, 1.4, size)
				local at = tileCf * CFrame.new(side[1] * (size / 2 + bw / 2), 0.2, side[2] * (size / 2 + bw / 2))
				part(model, "Border", sz, at, T.Colors.Border)
				local lipSz = if horizontal
					then Vector3.new(size + bw * 2, D.Lip.Height, D.Lip.Width)
					else Vector3.new(D.Lip.Width, D.Lip.Height, size)
				local lip = part(
					model,
					"Lip",
					lipSz,
					at * CFrame.new(0, 0.7 + D.Lip.Height / 2, 0),
					tier.Tile[1]:Lerp(Color3.new(1, 1, 1), 0.5)
				)
				lip.CanCollide = false
			end
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					local base = tileCf
						* CFrame.new(sx * (size / 2 + bw / 2), 0.9 + D.Lamp.Height / 2, sz * (size / 2 + bw / 2))
					local post = part(
						model,
						"Lamp",
						Vector3.new(D.Lamp.Height, D.Lamp.Radius * 2, D.Lamp.Radius * 2),
						base * CFrame.Angles(0, 0, math.pi / 2),
						T.Colors.Border
					)
					post.Shape = Enum.PartType.Cylinder
					post.CanCollide = false
					local cap = neon(
						model,
						"LampCap",
						Vector3.new(D.Lamp.Radius * 2.3, D.Lamp.Radius * 2.3, D.Lamp.Radius * 2.3),
						base * CFrame.new(0, D.Lamp.Height / 2 + D.Lamp.Radius * 0.6, 0),
						bright
					)
					cap.Shape = Enum.PartType.Ball
				end
			end

			addSparkles(model, tileCf, tier, T)
			buildMachine(
				model,
				tierIndex,
				tileCf * CFrame.new(0, 0.5, 11.2) * CFrame.Angles(0, math.pi, 0),
				tier,
				T,
				tileCf
			) -- Gym equipment with bottle weights
			local top = D.Bottle.LabelLift -- No prop on the pad, the player's own bottle does the curl (buildCrate kept, unused) -- the crate stands at the SIDE of the pad, the middle stays free
			-- billboard
			local anchor = part(
				model,
				"Anchor",
				Vector3.new(0.2, 0.2, 0.2),
				tileCf * CFrame.new(0, top + 11, 0),
				Color3.new(1, 1, 1)
			)
			anchor.Transparency = 1
			anchor.CanCollide = false
			anchor.CanQuery = false
			local bb = Instance.new("BillboardGui")
			bb.Name = "Info"
			bb.Size = UDim2.fromOffset(190, 96)
			bb.MaxDistance = T.Ui.LabelDistance
			bb.Parent = anchor
			text(bb, "Status", T.Ui.Locked, 0.26, 0, T.Colors.Locked)
			text(bb, "Title", (string.gsub(T.Ui.Title, "{mult}", tostring(tier.Mult))), 0.4, 0.26, Color3.new(1, 1, 1))
			if tier.Price > 0 then -- the free 1x pad shows no price
				text(
					bb,
					"Price",
					(string.gsub(T.Ui.Price, "{price}", Format.Comma(tier.Price))),
					0.3,
					0.68,
					Color3.fromRGB(80, 235, 90)
				)
			end
			model.Parent = stations
		end
	end
	local R = D.Rack
	buildRack(
		stations,
		CFrame.new(o.X, groundY, o.Z + blockD / 2 + ap.Margin + R.Gap + R.Depth / 2 + 3) * CFrame.Angles(0, math.pi, 0),
		T
	) -- behind the pads as seen from the spawn (west): the east side, turned to face the pads
	local move = CFrame.new(W.Center) * CFrame.Angles(0, math.rad(W.Yaw), 0) * CFrame.new(-o.X, 0, -o.Z)
	stations:PivotTo(move * stations:GetPivot())
	Builder.BakeLabels(stations, T)
	for _, d in ipairs(stations:GetDescendants()) do -- the crates sway around BaseCF: it has to move with the model
		local baseCf = d:IsA("Model") and d:GetAttribute("BaseCF")
		if typeof(baseCf) == "CFrame" then
			d:SetAttribute("BaseCF", move * baseCf)
		end
	end
	stations.Parent = parent
	return stations
end

return Builder
