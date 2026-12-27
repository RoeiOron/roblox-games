--!strict
-- Pillars, arches, tunnels and gates.

export type PillarOpts = { Height: number?, Width: number?, ColorA: Color3?, ColorB: Color3?, Cap: Color3? }

export type ArchOpts = {
	Width: number?,
	Height: number?,
	Thick: number?,
	Depth: number?,
	Color: Color3?,
	Color2: Color3?,
	Fill: Color3?,
}

export type TunnelOpts = {
	Width: number?,
	Height: number?,
	Length: number?,
	Thick: number?,
	Wall: Color3?,
	Wall2: Color3?,
	Trim: Color3?,
	Portal: boolean?,
	Floor: Color3?,
}

export type GateOpts = { Width: number?, Height: number?, Color: Color3?, Style: string?, Field: Color3? }

local Bricks = require(script.Parent.Bricks)

local Gates = {}

-- A square column of stacked cube modules in two tones, with a wider foot and cap
function Gates.Pillar(parent: Instance, at: Vector3 | CFrame, opts: PillarOpts?): Model
	local o: PillarOpts = opts or {}
	local w = o.Width or 6
	local h = o.Height or 24
	local ca = o.ColorA or Bricks.P.StoneA
	local cb = o.ColorB or Bricks.P.StoneB
	local cf = Bricks.toCF(at)
	local model = Bricks.newModel(nil, "Pillar")
	Bricks.Part(
		model,
		{ Name = "Foot", Size = Vector3.new(w + 2, 2, w + 2), CFrame = cf * CFrame.new(0, 1, 0), Color = cb }
	)
	local body = h - 4
	local n = math.max(1, math.floor(body / w + 0.5))
	local mh = body / n
	for i = 0, n - 1 do
		Bricks.Part(
			model,
			{
				Name = "Module",
				Size = Vector3.new(w, mh, w),
				CFrame = cf * CFrame.new(0, 2 + mh * (i + 0.5), 0),
				Color = if i % 2 == 0 then ca else cb,
			}
		)
	end
	Bricks.Part(
		model,
		{ Name = "Cap", Size = Vector3.new(w + 2, 2, w + 2), CFrame = cf * CFrame.new(0, h - 1, 0), Color = o.Cap or cb }
	)
	model.Parent = parent
	return model
end

-- Stepped arch frame (the tunnel/door outline in the screenshots): two posts, a top, and two
-- steps inside each top corner. Width/Height are the opening. opts.Fill puts a dark plate in the
-- opening (a cave/tunnel mouth that is not walkable).
local function archFrame(
	model: Instance,
	cf: CFrame,
	W: number,
	H: number,
	t: number,
	d: number,
	c1: Color3,
	c2: Color3,
	fill: Color3?
)
	for s = -1, 1, 2 do
		Bricks.Part(
			model,
			{
				Name = "Post",
				Size = Vector3.new(t, H, d),
				CFrame = cf * CFrame.new(s * (W / 2 + t / 2), H / 2, 0),
				Color = c1,
			}
		)
	end
	Bricks.Part(
		model,
		{ Name = "Top", Size = Vector3.new(W + 2 * t, t, d), CFrame = cf * CFrame.new(0, H + t / 2, 0), Color = c1 }
	)
	-- two steps into each top corner = the pixel-round arch
	local st = math.max(1, math.floor(W / 8 + 0.5))
	for s = -1, 1, 2 do
		Bricks.Part(
			model,
			{
				Name = "Step",
				Size = Vector3.new(st * 2, st, d),
				CFrame = cf * CFrame.new(s * (W / 2 - st), H - st / 2, 0),
				Color = c2,
			}
		)
		Bricks.Part(
			model,
			{
				Name = "Step",
				Size = Vector3.new(st, st, d),
				CFrame = cf * CFrame.new(s * (W / 2 - st / 2), H - st * 1.5, 0),
				Color = c2,
			}
		)
	end
	if fill then
		Bricks.Deco(
			model,
			{
				Name = "Mouth",
				Size = Vector3.new(W, H, 0.6),
				CFrame = cf * CFrame.new(0, H / 2, d / 2 - 0.2),
				Color = fill,
				CanCollide = true,
				CastShadow = false,
			}
		)
	end
end

function Gates.Arch(parent: Instance, at: Vector3 | CFrame, opts: ArchOpts?): Model
	local o: ArchOpts = opts or {}
	local model = Bricks.newModel(nil, "Arch")
	archFrame(
		model,
		Bricks.toCF(at),
		o.Width or 12,
		o.Height or 16,
		o.Thick or 3,
		o.Depth or 4,
		o.Color or Bricks.P.StoneLight,
		o.Color2 or o.Color or Bricks.P.StoneLight,
		o.Fill
	)
	model.Parent = parent
	return model
end

-- One straight tunnel module, Length long along the LookVector, walkable inside. Chain modules
-- end to end (each Length apart). opts.Portal adds the stone trim ring at the front end.
function Gates.Tunnel(parent: Instance, at: Vector3 | CFrame, opts: TunnelOpts?): Model
	local o: TunnelOpts = opts or {}
	local W = o.Width or 12
	local H = o.Height or 14
	local L = o.Length or 12
	local t = o.Thick or 4
	local c1 = o.Wall or Bricks.P.DirtA
	local c2 = o.Wall2 or Bricks.P.DirtB
	local cf = Bricks.toCF(at)
	local model = Bricks.newModel(nil, "Tunnel")
	for s = -1, 1, 2 do
		Bricks.Part(
			model,
			{
				Name = "Side",
				Size = Vector3.new(t, H, L),
				CFrame = cf * CFrame.new(s * (W / 2 + t / 2), H / 2, -L / 2),
				Color = if s < 0 then c1 else c2,
			}
		)
	end
	Bricks.Part(
		model,
		{
			Name = "Roof",
			Size = Vector3.new(W + 2 * t, t, L),
			CFrame = cf * CFrame.new(0, H + t / 2, -L / 2),
			Color = c2,
		}
	)
	-- dark lining so the inside reads as a tunnel
	Bricks.Deco(
		model,
		{
			Name = "Lining",
			Size = Vector3.new(W, 0.4, L),
			CFrame = cf * CFrame.new(0, H - 0.2, -L / 2),
			Color = Bricks.P.Dark,
			CastShadow = false,
		}
	)
	if o.Floor then
		Bricks.Part(
			model,
			{
				Name = "TunnelFloor",
				Size = Vector3.new(W, 1, L),
				CFrame = cf * CFrame.new(0, -0.5, -L / 2),
				Color = o.Floor,
			}
		)
	end
	if o.Portal then
		-- trim ring on the far end (the end the LookVector points at)
		archFrame(
			model,
			cf * CFrame.new(0, 0, -L - 1),
			W,
			H,
			2,
			2,
			o.Trim or Bricks.P.StoneLight,
			o.Trim or Bricks.P.StoneLight,
			nil
		)
	end
	model.Parent = parent
	return model
end

-- Two big pillars, a beam on top and (Style) "Bars" = iron bars, "Field" = a glowing
-- see-through field, "Open" = nothing between.
function Gates.Gate(parent: Instance, at: Vector3 | CFrame, opts: GateOpts?): Model
	local o: GateOpts = opts or {}
	local W = o.Width or 24
	local H = o.Height or 22
	local c = o.Color or Bricks.P.StoneA
	local style = o.Style or "Bars"
	local cf = Bricks.toCF(at)
	local model = Bricks.newModel(nil, "Gate")
	for s = -1, 1, 2 do
		Gates.Pillar(
			model,
			cf * CFrame.new(s * (W / 2 + 3), 0, 0),
			{ Width = 6, Height = H + 4, ColorA = c, ColorB = Bricks.shade(c, -0.12) }
		)
	end
	Bricks.Part(
		model,
		{
			Name = "Beam",
			Size = Vector3.new(W + 14, 4, 8),
			CFrame = cf * CFrame.new(0, H + 6, 0),
			Color = Bricks.shade(c, -0.12),
		}
	)
	Bricks.Part(
		model,
		{ Name = "Beam", Size = Vector3.new(W + 10, 2, 6), CFrame = cf * CFrame.new(0, H + 9, 0), Color = c }
	)
	if style == "Bars" then
		local n = math.max(2, math.floor(W / 4.8))
		for k = 0, n do
			Bricks.Deco(
				model,
				{
					Name = "Bar",
					Size = Vector3.new(1.2, H + 4, 1.2),
					CFrame = cf * CFrame.new(-W / 2 + W * k / n, (H + 4) / 2, 0),
					Color = Bricks.P.Iron,
					CanCollide = true,
				}
			)
		end
		for k = 1, 3 do
			Bricks.Deco(
				model,
				{
					Name = "Rail",
					Size = Vector3.new(W, 1.2, 1.2),
					CFrame = cf * CFrame.new(0, k * (H + 4) / 4, 0),
					Color = Bricks.P.Iron,
					CanCollide = true,
				}
			)
		end
	elseif style == "Field" then
		Bricks.Deco(
			model,
			{
				Name = "Field",
				Size = Vector3.new(W, H + 4, 1),
				CFrame = cf * CFrame.new(0, (H + 4) / 2, 0),
				Color = o.Field or Bricks.rgb(40, 210, 200),
				Material = Enum.Material.Neon,
				Transparency = 0.45,
				CastShadow = false,
			}
		)
	end
	model.Parent = parent
	return model
end

return Gates
