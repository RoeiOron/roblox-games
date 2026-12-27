--!strict
-- Turns plain parts into bricks.

export type BrickifyOpts = { Module: number?, MaxBricks: number?, Replace: boolean?, Anchored: boolean? }

local Bricks = require(script.Parent.Bricks)

local Brickify = {}

local function inside(p: BasePart, lp: Vector3): boolean
	local sz = p.Size
	if p:IsA("Part") then
		local shape = (p :: Part).Shape
		if shape == Enum.PartType.Ball then
			local r = math.min(sz.X, sz.Y, sz.Z) / 2
			return lp.Magnitude <= r
		elseif shape == Enum.PartType.Cylinder then
			-- axis = local X
			local r = math.min(sz.Y, sz.Z) / 2
			return lp.Y * lp.Y + lp.Z * lp.Z <= r * r
		end
	elseif p:IsA("WedgePart") then
		-- full height at the back (+Z), slope down to the front (-Z)
		return (lp.Y + sz.Y / 2) / sz.Y <= (lp.Z + sz.Z / 2) / sz.Z + 0.05
	elseif p:IsA("CornerWedgePart") then
		return (lp.Y + sz.Y / 2) / sz.Y <= math.min((sz.X / 2 - lp.X) / sz.X, (lp.Z + sz.Z / 2) / sz.Z) + 0.05
	end
	return true
end

-- Rebuild every BasePart of `model` as a grid of stud bricks (module-sized cubes, rounded to fit
-- each part exactly) with the same color and glow material. Balls, cylinders and wedges keep
-- their silhouette (bricks outside the shape are skipped); meshes become their bounding box.
-- The brick count is capped (opts.MaxBricks): the module grows until it fits.
function Brickify.Brickify(model: Instance, opts: BrickifyOpts?): Model
	local o: BrickifyOpts = opts or {}
	local module = o.Module or Bricks.S.BrickModule
	local cap = o.MaxBricks or Bricks.S.MaxBricks
	local parts: { BasePart } = {}
	if model:IsA("BasePart") then
		table.insert(parts, model)
	end
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.95 then
			table.insert(parts, d)
		end
	end
	local function countFor(m: number): number
		local n = 0
		for _, p in ipairs(parts) do
			local s = p.Size
			n += math.max(1, math.floor(s.X / m + 0.5)) * math.max(1, math.floor(s.Y / m + 0.5)) * math.max(
				1,
				math.floor(s.Z / m + 0.5)
			)
		end
		return n
	end
	while countFor(module) > cap and module < 64 do
		module *= 1.25
	end
	local out = Instance.new("Model")
	out.Name = model.Name .. "_Bricks"
	out:SetAttribute("LegoKit", "Bricks")
	out:SetAttribute("BrickModule", module)
	local count = 0
	for _, p in ipairs(parts) do
		local s = p.Size
		local nx = math.max(1, math.floor(s.X / module + 0.5))
		local ny = math.max(1, math.floor(s.Y / module + 0.5))
		local nz = math.max(1, math.floor(s.Z / module + 0.5))
		local b = Vector3.new(s.X / nx, s.Y / ny, s.Z / nz)
		local keepMat = if Bricks.KEEP[p.Material] then p.Material else Bricks.Material
		for ix = 0, nx - 1 do
			for iy = 0, ny - 1 do
				for iz = 0, nz - 1 do
					local lp = Vector3.new(
						-s.X / 2 + b.X * (ix + 0.5),
						-s.Y / 2 + b.Y * (iy + 0.5),
						-s.Z / 2 + b.Z * (iz + 0.5)
					)
					if inside(p, lp) then
						local brick = Bricks.Part(out, {
							Name = "Brick",
							Size = b,
							CFrame = p.CFrame * CFrame.new(lp),
							Color = p.Color,
							Material = keepMat,
							Transparency = p.Transparency,
							CanCollide = p.CanCollide,
							CanQuery = p.CanQuery,
							CanTouch = false,
							CastShadow = p.CastShadow,
							Anchored = if o.Anchored == false then false else true,
						})
						brick:SetAttribute("Brick", p.Name)
						count += 1
					end
				end
			end
		end
	end
	out:SetAttribute("BrickCount", count)
	if model:IsA("Model") and model.PrimaryPart then
		out:SetAttribute("Pivot", model:GetPivot())
	end
	if o.Replace then
		out.Parent = model.Parent
		model:Destroy()
	end
	return out
end

return Brickify
