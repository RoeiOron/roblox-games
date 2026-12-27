--!strict
-- Walls with a wavy top edge.

export type WallOpts = {
	Height: number?,
	Thick: number?,
	ColorA: Color3?,
	ColorB: Color3?,
	Top: Color3?, -- cap + drip color (LegoKit.Tops.*)
	DripSide: number?, -- 1 = right of a->b, -1 = left, 0 = both, nil = 0
	Drips: boolean?, -- default true
	Cell: number?,
	Seed: number?,
}

local Bricks = require(script.Parent.Bricks)

local Walls = {}

-- One stepped icicle hanging from y0 (top) on a face. Returns nothing.
local function drip(model: Instance, faceCF: CFrame, along: number, width: number, steps: number, color: Color3)
	local w = width
	local y = 0
	for i = 1, steps do
		local h = Bricks.S.DripStep * (if i == 1 then 1.5 else 1)
		Bricks.Deco(model, {
			Name = "Drip",
			Size = Vector3.new(1, h, w),
			CFrame = faceCF * CFrame.new(0, -y - h / 2, along),
			Color = color,
		})
		y += h
		w -= 2
		if w < 1.5 then
			break
		end
	end
end

-- A wall from a to b (ground points), checker blocks in two tones, a cap and stepped drips.
function Walls.Wall(parent: Instance, a: Vector3, b: Vector3, opts: WallOpts?): Model
	local o: WallOpts = opts or {}
	local H = o.Height or Bricks.S.WallHeight
	local T = o.Thick or Bricks.S.WallThick
	local cell = o.Cell or Bricks.S.WallCell
	local ca = o.ColorA or Bricks.P.DirtA
	local cb = o.ColorB or Bricks.P.DirtB
	local top = o.Top or Bricks.P.Grass
	local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local len = flat.Magnitude
	local model = Bricks.newModel(nil, "Wall")
	if len < 1 then
		model.Parent = parent
		return model
	end
	local mid = (a + b) / 2
	-- local frame: X = across (thickness), Y = up, Z = along (-LookVector)
	local cf = CFrame.lookAt(Vector3.new(mid.X, a.Y, mid.Z), Vector3.new(mid.X, a.Y, mid.Z) + flat.Unit)
	local bodyH = H - Bricks.S.CapHeight
	local nz = math.max(1, math.floor(len / cell + 0.5))
	local ny = math.max(1, math.floor(bodyH / cell + 0.5))
	local sz, sy = len / nz, bodyH / ny
	for iz = 0, nz - 1 do
		for iy = 0, ny - 1 do
			Bricks.Part(model, {
				Name = "Block",
				Size = Vector3.new(T, sy, sz),
				CFrame = cf * CFrame.new(0, sy * (iy + 0.5), -len / 2 + sz * (iz + 0.5)),
				Color = if (iz + iy) % 2 == 0 then ca else cb,
			})
		end
	end
	local ov = Bricks.S.CapOverhang
	Bricks.Part(
		model,
		{
			Name = "Cap",
			Size = Vector3.new(T + 2 * ov, Bricks.S.CapHeight, len + 2 * ov),
			CFrame = cf * CFrame.new(0, H - Bricks.S.CapHeight / 2, 0),
			Color = top,
		}
	)
	if o.Drips ~= false then
		local rng = Random.new(o.Seed or Bricks.seedOf(mid))
		local sides = if o.DripSide == 1 then { 1 } elseif o.DripSide == -1 then { -1 } else { -1, 1 }
		for _, side in ipairs(sides) do
			local faceCF = cf * CFrame.new(side * (T / 2 + 0.5), H - Bricks.S.CapHeight, 0)
			-- the band of cap color right under the cap
			Bricks.Deco(
				model,
				{
					Name = "Band",
					Size = Vector3.new(1, Bricks.S.DripBand, len + 2 * ov),
					CFrame = faceCF * CFrame.new(0, -Bricks.S.DripBand / 2, 0),
					Color = top,
				}
			)
			local bandCF = faceCF * CFrame.new(0, -Bricks.S.DripBand, 0)
			local z = -len / 2 + rng:NextInteger(1, 3)
			while z < len / 2 - 3 do
				local w = rng:NextInteger(3, 5) * 2
				local steps =
					rng:NextInteger(2, math.max(2, math.min(6, math.floor((bodyH * 0.6) / Bricks.S.DripStep))))
				drip(model, bandCF, z + w / 2, w, steps, top)
				z += w + rng:NextInteger(1, 4) * 2
			end
		end
	end
	model.Parent = parent
	return model
end

return Walls
