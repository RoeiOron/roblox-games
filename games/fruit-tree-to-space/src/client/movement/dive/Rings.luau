--!strict
-- The rings along a tunnel, reused as you fall.

type Ring = {
	a: Attachment,
	b: Attachment,
	beams: { Beam },
	key: string?,
	plotName: string?,
	y: number,
	center: Vector3,
	flashAt: number?,
}

local Rings = {}

Rings.pool = {} :: { Ring }
Rings.used = {} :: { [string]: Ring }
Rings.BASE_W, Rings.BASE_T = 0.7, 0.25 -- thin + see-through: the comet trail is the star

function Rings.placeRing(ring: Ring, center: Vector3, radius: number)
	ring.a.CFrame = CFrame.fromMatrix(center + Vector3.new(radius, 0, 0), Vector3.zAxis, Vector3.yAxis)
	ring.b.CFrame = CFrame.fromMatrix(center - Vector3.new(radius, 0, 0), Vector3.zAxis, Vector3.yAxis)
	local c = radius * 4 / 3 -- Bezier control length for a half circle
	ring.beams[1].CurveSize0, ring.beams[1].CurveSize1 = c, -c
	ring.beams[2].CurveSize0, ring.beams[2].CurveSize1 = -c, c
end

function Rings.styleRing(ring: Ring, width: number, transparency: number)
	for _, beam in ring.beams do
		beam.Width0, beam.Width1 = width, width
		beam.Transparency = NumberSequence.new(math.clamp(transparency, 0, 1))
	end
end

function Rings.newRing(): Ring
	local a = Instance.new("Attachment")
	local b = Instance.new("Attachment")
	a.Name, b.Name = "DiveRingA", "DiveRingB"
	a.Parent = workspace.Terrain
	b.Parent = workspace.Terrain
	local ring: Ring = { a = a, b = b, beams = {}, y = 0, center = Vector3.zero }
	for i = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a, b
		beam.FaceCamera = true
		beam.Segments = 14
		beam.LightEmission = 1
		beam.LightInfluence = 0
		beam.Parent = a
		ring.beams[i] = beam
	end
	Rings.styleRing(ring, Rings.BASE_W, Rings.BASE_T)
	return ring
end

function Rings.showRing(ring: Ring, on: boolean)
	for _, beam in ring.beams do
		beam.Enabled = on
	end
end

return Rings
