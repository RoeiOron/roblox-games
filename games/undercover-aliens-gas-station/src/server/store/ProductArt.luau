--!strict
-- A product or a box of products, ready to place.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.settings) :: any

local ProductStyles = require(script.Parent.ProductStyles)
local ProductBuilder = require(script.Parent.ProductBuilder)

local ProductArt = {}

local templates: { [string]: Model } = {}
local boxTemplates: { [string]: Model } = {}

-- one product, its bounding box centred on `cf`
function ProductArt.unit(id: string, cf: CFrame): Model
	local t = templates[id]
	if not t then
		t = ProductBuilder.build(id)
		templates[id] = t
	end
	local m = t:Clone()
	m:PivotTo(cf)
	return m
end

-- an open cardboard box (2 x 3 products standing inside, the tops showing), label on the long sides.
-- size 2 x 1.4 x 1.6 studs; pivot = the box's centre; parts anchored (weld them yourself to carry it).
ProductArt.BoxSize = Vector3.new(2.1, 1.3, 1.6)
function ProductArt.box(id: string, units: number): Model
	local key = id .. ":" .. units
	local t = boxTemplates[key]
	if not t then
		local m = Instance.new("Model")
		m.Name = "ProductBox"
		local S = ProductArt.BoxSize
		local wall = 0.06
		local wallH = S.Y * 0.7
		local yb = -S.Y / 2
		local core = ProductBuilder.part(m, "Core", S, ProductStyles.CARDBOARD, CFrame.new(), { Transparency = 1 })
		m.PrimaryPart = core
		ProductBuilder.part(
			m,
			"Bottom",
			Vector3.new(S.X, wall, S.Z),
			ProductStyles.CARDBOARD,
			CFrame.new(0, yb + wall / 2, 0),
			{ Material = Enum.Material.Cardboard }
		)
		local front = ProductBuilder.part(
			m,
			"Front",
			Vector3.new(S.X, wallH, wall),
			ProductStyles.CARDBOARD,
			CFrame.new(0, yb + wallH / 2, -S.Z / 2 + wall / 2),
			{ Material = Enum.Material.Cardboard }
		)
		local back = ProductBuilder.part(
			m,
			"Back",
			Vector3.new(S.X, wallH, wall),
			ProductStyles.CARDBOARD,
			CFrame.new(0, yb + wallH / 2, S.Z / 2 - wall / 2),
			{ Material = Enum.Material.Cardboard }
		)
		ProductBuilder.part(
			m,
			"Left",
			Vector3.new(wall, wallH, S.Z),
			ProductStyles.CARDBOARD,
			CFrame.new(-S.X / 2 + wall / 2, yb + wallH / 2, 0),
			{ Material = Enum.Material.Cardboard }
		)
		ProductBuilder.part(
			m,
			"Right",
			Vector3.new(wall, wallH, S.Z),
			ProductStyles.CARDBOARD,
			CFrame.new(S.X / 2 - wall / 2, yb + wallH / 2, 0),
			{ Material = Enum.Material.Cardboard }
		)
		-- open flaps folded out on the long sides
		for i = -1, 1, 2 do
			ProductBuilder.part(
				m,
				"Flap",
				Vector3.new(S.X * 0.98, wall, S.Z * 0.42),
				ProductStyles.CARDBOARD:Lerp(Color3.new(0, 0, 0), 0.08),
				CFrame.new(0, yb + wallH, i * (S.Z / 2 + S.Z * 0.17)) * CFrame.Angles(math.rad(i * 35), 0, 0),
				{ Material = Enum.Material.Cardboard }
			)
		end
		local prod = Config.Products[id]
		for _, side in { front, back } do
			local g = Instance.new("SurfaceGui")
			g.Face = if side == front then Enum.NormalId.Front else Enum.NormalId.Back
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 50
			g.LightInfluence = 1
			local t2 = Instance.new("TextLabel")
			t2.BackgroundTransparency = 1
			t2.Size = UDim2.fromScale(0.94, 0.7)
			t2.Position = UDim2.fromScale(0.03, 0.15)
			t2.TextScaled = true
			t2.Font = Enum.Font.PermanentMarker
			t2.TextColor3 = ProductStyles.C(50, 35, 20)
			t2.Text = prod and string.upper(prod.name) or id
			t2.Parent = g
			g.Parent = side
		end
		-- the products inside: up to 6 in a 3 x 2 grid, scaled to fit a cell, standing on the bottom
		if prod then
			local cellW, cellD = (S.X - 0.2) / 3, (S.Z - 0.2) / 2
			local ps: Vector3 = prod.size
			local scale = math.min(cellW / ps.X, cellD / ps.Z, (S.Y * 0.95) / ps.Y, 1)
			local n = math.clamp(units, 0, 6)
			for u = 1, n do
				local col = (u - 1) % 3
				local row = (u - 1) // 3
				local x = -S.X / 2 + 0.1 + cellW * (col + 0.5)
				local z = -S.Z / 2 + 0.1 + cellD * (row + 0.5)
				local item = ProductArt.unit(id, CFrame.new())
				item:ScaleTo(scale)
				item:PivotTo(CFrame.new(x, yb + wall + ps.Y * scale / 2, z))
				item.Parent = m
			end
		end
		boxTemplates[key] = m
		t = m
	end
	return t:Clone()
end

-- a jerry can in its fuel's colour (1.2 x 1.6 x 0.7, pivot = centre, front = -Z). A Creator Store can in
-- ServerStorage.Props.JerryCan (if there is one) is recoloured per fuel; otherwise it's built here: pressed X
-- panels on both sides, the three-bar handle on top, the spout and cap at the front corner, a fuel sticker.
ProductArt.CanSize = Vector3.new(1.2, 1.6, 0.7)
local canTemplates: { [string]: Model } = {}
function ProductArt.jerryCan(fuel: string): Model
	local t = canTemplates[fuel]
	if not t then
		local info = Config.FuelInfo[fuel] or { name = fuel, color = ProductStyles.C(200, 40, 40) }
		local col: Color3 = info.color
		local dark = col:Lerp(ProductStyles.C(0, 0, 0), 0.3)
		local m = Instance.new("Model")
		m.Name = "JerryCan"
		local S = ProductArt.CanSize
		local core = ProductBuilder.part(m, "Core", S, col, CFrame.new(), { Transparency = 1 })
		m.PrimaryPart = core
		local props = game:GetService("ServerStorage"):FindFirstChild("Props")
		local tpl = props and props:FindFirstChild("JerryCan")
		local ok = false
		if tpl and tpl:IsA("Model") then
			ok = pcall(function()
				local c = tpl:Clone()
				for _, d in c:GetDescendants() do
					if d:IsA("LuaSourceContainer") then
						d:Destroy()
					end
				end
				local _, size = c:GetBoundingBox()
				c:ScaleTo(c:GetScale() * math.min(S.X / size.X, S.Y / size.Y, S.Z / size.Z))
				c:PivotTo(CFrame.new())
				for _, d in c:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide = false
						d.CanQuery = false
						d.CanTouch = false
						if d.Name ~= "Cap" and d.Name ~= "Spout" then
							d.Color = col
						end
						if d:IsA("MeshPart") then
							d.TextureID = "" -- the colour shows instead of the texture
						end
					end
				end
				c.Name = "Look"
				c.Parent = m
			end)
		end
		if not ok then
			local bw, bh, bd = S.X * 0.92, S.Y * 0.78, S.Z * 0.9
			local yb = -S.Y / 2
			local by = yb + bh / 2
			ProductBuilder.part(
				m,
				"Body",
				Vector3.new(bw, bh, bd),
				col,
				CFrame.new(0, by, 0),
				{ Material = Enum.Material.Metal }
			)
			ProductBuilder.part(
				m,
				"Seam",
				Vector3.new(bw + 0.03, 0.05, bd + 0.03),
				dark,
				CFrame.new(0, by, 0),
				{ Material = Enum.Material.Metal }
			)
			for _, z in { -1, 1 } do
				local zf = z * (bd / 2 + 0.012)
				-- the pressed X and the frame around it
				for _, a in { 1, -1 } do
					ProductBuilder.part(
						m,
						"X",
						Vector3.new(0.07, bh * 0.95, 0.025),
						dark,
						CFrame.new(0, by, zf) * CFrame.Angles(0, 0, a * math.atan2(bw * 0.7, bh * 0.75)),
						{ Material = Enum.Material.Metal }
					)
				end
				ProductBuilder.part(
					m,
					"FrameT",
					Vector3.new(bw * 0.8, 0.06, 0.025),
					dark,
					CFrame.new(0, by + bh * 0.4, zf),
					{ Material = Enum.Material.Metal }
				)
				ProductBuilder.part(
					m,
					"FrameB",
					Vector3.new(bw * 0.8, 0.06, 0.025),
					dark,
					CFrame.new(0, by - bh * 0.4, zf),
					{ Material = Enum.Material.Metal }
				)
				ProductBuilder.part(
					m,
					"FrameL",
					Vector3.new(0.06, bh * 0.8, 0.025),
					dark,
					CFrame.new(-bw * 0.4, by, zf),
					{ Material = Enum.Material.Metal }
				)
				ProductBuilder.part(
					m,
					"FrameR",
					Vector3.new(0.06, bh * 0.8, 0.025),
					dark,
					CFrame.new(bw * 0.4, by, zf),
					{ Material = Enum.Material.Metal }
				)
			end
			-- the three-bar carry handle on top (towards the back), and the spout + cap at the front corner
			local top = yb + bh
			for i = -1, 1 do
				ProductBuilder.part(
					m,
					"Post",
					Vector3.new(0.07, 0.2, bd * 0.5),
					dark,
					CFrame.new(-bw * 0.08 + i * 0.16, top + 0.1, 0),
					{ Material = Enum.Material.Metal }
				)
			end
			ProductBuilder.part(
				m,
				"Grip",
				Vector3.new(0.48, 0.08, bd * 0.55),
				col,
				CFrame.new(-bw * 0.08, top + 0.22, 0),
				{ Material = Enum.Material.Metal }
			)
			ProductBuilder.cyl(
				m,
				"Spout",
				0.26,
				0.16,
				dark,
				Vector3.new(bw * 0.32, top + 0.08, 0),
				{ Material = Enum.Material.Metal }
			)
			ProductBuilder.cyl(m, "Cap", 0.3, 0.1, ProductStyles.C(30, 30, 34), Vector3.new(bw * 0.32, top + 0.2, 0))
			ProductBuilder.part(
				m,
				"Lever",
				Vector3.new(0.05, 0.08, 0.28),
				ProductStyles.C(30, 30, 34),
				CFrame.new(bw * 0.18, top + 0.2, 0)
			)
			-- the fuel sticker on both sides
			for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
				local z = if face == Enum.NormalId.Front then -(bd / 2 + 0.04) else bd / 2 + 0.04
				local sticker = ProductBuilder.part(
					m,
					"Sticker",
					Vector3.new(bw * 0.52, bh * 0.3, 0.01),
					ProductStyles.C(250, 250, 245),
					CFrame.new(0, by, z)
				)
				local g = Instance.new("SurfaceGui")
				g.Face = face
				g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				g.PixelsPerStud = 80
				g.LightInfluence = 1
				local band = Instance.new("Frame")
				band.BorderSizePixel = 0
				band.BackgroundColor3 = col
				band.Size = UDim2.fromScale(1, 0.3)
				band.Parent = g
				ProductBuilder.text(
					g,
					"⛽ " .. string.upper(info.name),
					UDim2.fromScale(0.05, 0.36),
					UDim2.fromScale(0.9, 0.56),
					ProductStyles.C(30, 30, 34)
				)
				g.Parent = sticker
			end
		end
		canTemplates[fuel] = m
		t = m
	end
	return t:Clone()
end

return ProductArt
