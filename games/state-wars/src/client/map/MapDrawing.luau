--!strict
-- Draws real countries as flat 3D shapes from their border points.

local Theme = require(script.Parent.Parent.ui.Theme)
local Widgets = require(script.Parent.Parent.ui.Widgets)

local MapDrawing = {}

function MapDrawing.mkPart(class: string, props: { [string]: any }): BasePart
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.Material = props.Material or Enum.Material.SmoothPlastic
	if class == "Part" then
		props.TopSurface = Enum.SurfaceType.Smooth
		props.BottomSurface = Enum.SurfaceType.Smooth
	end
	return Widgets.new(class, props)
end

local THICK = 0.2
-- flat triangle from two wedges (classic EgoMoose method); returns the wedges
function MapDrawing.drawTri(a: Vector3, b: Vector3, c: Vector3, color: Color3, parent: Instance, out: { BasePart }?)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cr = ac:Cross(ab)
	if cr.Magnitude < 1e-6 or bc.Magnitude < 1e-6 then
		return
	end
	local right = cr.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	if height < 0.01 then
		return
	end
	local w1 = MapDrawing.mkPart(
		"WedgePart",
		{
			Size = Vector3.new(THICK, height, math.abs(ab:Dot(back))),
			CFrame = CFrame.fromMatrix((a + b) / 2, right, up, back),
			Color = color,
			Parent = parent,
		}
	)
	local w2 = MapDrawing.mkPart(
		"WedgePart",
		{
			Size = Vector3.new(THICK, height, math.abs(ac:Dot(back))),
			CFrame = CFrame.fromMatrix((a + c) / 2, -right, up, -back),
			Color = color,
			Parent = parent,
		}
	)
	if out then
		out[#out + 1] = w1
		out[#out + 1] = w2
	end
end

function MapDrawing.drawPoly(
	p: { number },
	t: { number },
	y: number,
	color: Color3,
	parent: Instance,
	out: { BasePart }?
)
	for k = 1, #t, 3 do
		local i, j, m = t[k], t[k + 1], t[k + 2]
		MapDrawing.drawTri(
			Vector3.new(p[i * 2 - 1], y, p[i * 2]),
			Vector3.new(p[j * 2 - 1], y, p[j * 2]),
			Vector3.new(p[m * 2 - 1], y, p[m * 2]),
			color,
			parent,
			out
		)
	end
end

function MapDrawing.drawOutline(p: { number }, y: number, width: number, color: Color3, parent: Instance)
	local n = #p // 2
	for i = 1, n do
		local j = i % n + 1
		local a = Vector3.new(p[i * 2 - 1], y, p[i * 2])
		local b = Vector3.new(p[j * 2 - 1], y, p[j * 2])
		local len = (b - a).Magnitude
		if len > 0.05 then
			MapDrawing.mkPart(
				"Part",
				{
					Size = Vector3.new(width, 0.05, len + width * 0.6),
					CFrame = CFrame.lookAt((a + b) / 2, b),
					Color = color,
					Parent = parent,
				}
			)
		end
	end
end

function MapDrawing.pointInPoly(x: number, z: number, p: { number }): boolean
	local inside, n = false, #p // 2
	local j = n
	for i = 1, n do
		local xi, zi, xj, zj = p[i * 2 - 1], p[i * 2], p[j * 2 - 1], p[j * 2]
		if (zi > z) ~= (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi then
			inside = not inside
		end
		j = i
	end
	return inside
end

-- draws background + faded surroundings; returns nothing (static)
-- backdrop; with opts (battle) also the faded land around the level, shapes that share borders exactly
-- with the level's states (MapBuilder topology simplification). Land conquered earlier is tinted.
function MapDrawing.drawSurroundings(map: any, y: number, parent: Instance, bg: Color3?, opts: any?)
	MapDrawing.mkPart(
		"Part",
		{
			Size = Vector3.new(4000, 0.2, 3000),
			CFrame = CFrame.new(0, y - 0.4, 0),
			Color = bg or Theme.BG,
			Parent = parent,
		}
	)
	if not opts or not map.ctx then
		return
	end
	-- land outside this level: one plain light colour, no state borders, no bases
	for _, c in map.ctx do
		MapDrawing.drawPoly(c.p[1], c.t[1], y - 0.05, opts.ctx, parent)
	end
end

return MapDrawing
