--!strict
-- Called by CaveBuilder.BuildWorld after the cave crack that leads in. You are toy-sized: the course
-- weaves through the hole in the starry west wall, under a ruler between two alphabet-block towers
-- (checkpoint 1), through the hanging mobile, under the bed (checkpoint 2), round the room, through
-- the middle cubby of the shelf (checkpoint 3) and through the hula hoop (finish), past a rocket and a
-- big ball, into the toy box. Toys are placed from the course path (Room.Arch / Mobile / Shelf / Hoop
-- are D values on it), so they stay lined up if the path changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = require(ReplicatedStorage.Shared.settings)
local FlightPath = require(ReplicatedStorage.Shared.logic.FlightPath)
local K = require(ServerStorage.StyleKit.LegoKit)

local F = Config.Flight

local ToyRoomBuilder = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WOOD = { rgb(222, 176, 118), rgb(206, 160, 104), rgb(232, 188, 132) }
local WALL = rgb(40, 58, 128)
local STAR = { rgb(255, 226, 90), rgb(255, 255, 255), rgb(255, 196, 80) }
local TOYS = {
	rgb(70, 140, 255),
	rgb(245, 72, 72),
	rgb(90, 200, 90),
	rgb(255, 196, 40),
	rgb(255, 140, 40),
	rgb(170, 100, 240),
	rgb(255, 120, 190),
}
local LETTERS = {
	A = { ".###.", "#...#", "#####", "#...#", "#...#" },
	B = { "####.", "#...#", "####.", "#...#", "####." },
	C = { ".####", "#....", "#....", "#....", ".####" },
	D = { "####.", "#...#", "#...#", "#...#", "####." },
	E = { "#####", "#....", "####.", "#....", "#####" },
	F = { "#####", "#....", "####.", "#....", "#...." },
}

local function model(parent: Instance, name: string): Model
	local f = Instance.new("Model")
	f.Name = name
	f.Parent = parent
	return f
end
local function box(
	parent: Instance,
	name: string,
	lo: Vector3,
	hi: Vector3,
	color: Color3,
	props: { [string]: any }?
): Part
	-- corners in any order (the rocket's left fins were given hi < lo and came out as 0-wide slivers)
	local a = Vector3.new(math.min(lo.X, hi.X), math.min(lo.Y, hi.Y), math.min(lo.Z, hi.Z))
	local b = Vector3.new(math.max(lo.X, hi.X), math.max(lo.Y, hi.Y), math.max(lo.Z, hi.Z))
	local p: { [string]: any } =
		{ Name = name, Size = b - a, CFrame = CFrame.new((a + b) / 2), Color = color, CastShadow = false }
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return K.Part(parent, p)
end
local function deco(parent: Instance, name: string, cf: CFrame, size: Vector3, color: Color3, neon: boolean?): Part
	return K.Deco(
		parent,
		{
			Name = name,
			Size = size,
			CFrame = cf,
			Color = color,
			Material = if neon then Enum.Material.Neon else nil,
			CastShadow = false,
		}
	)
end

-- a wall slab in the plane x = const (axis "X") or z = const (axis "Z") with an optional rectangular hole
local function wallWithHole(
	parent: Instance,
	axis: string,
	at: number,
	thick: number,
	a0: number,
	a1: number,
	y0: number,
	y1: number,
	hole: { number }?
)
	local function slab(u0: number, u1: number, v0: number, v1: number)
		if u1 - u0 < 0.1 or v1 - v0 < 0.1 then
			return
		end
		if axis == "X" then
			box(parent, "Wall", Vector3.new(at - thick / 2, v0, u0), Vector3.new(at + thick / 2, v1, u1), WALL)
		else
			box(parent, "Wall", Vector3.new(u0, v0, at - thick / 2), Vector3.new(u1, v1, at + thick / 2), WALL)
		end
	end
	if not hole then
		slab(a0, a1, y0, y1)
		return
	end
	local hu0, hu1, hv0, hv1 = hole[1], hole[2], hole[3], hole[4]
	slab(a0, hu0, y0, y1)
	slab(hu1, a1, y0, y1)
	slab(hu0, hu1, y0, hv0)
	slab(hu0, hu1, hv1, y1)
end

local function letterBlock(
	parent: Instance,
	centre: Vector3,
	size: number,
	letter: string,
	color: Color3,
	faces: { Vector3 }
)
	local m = model(parent, "Block_" .. letter)
	box(m, "Block", centre - Vector3.one * size / 2, centre + Vector3.one * size / 2, WOOD[1])
	local rows = LETTERS[letter]
	local px = size / 8
	for _, n in ipairs(faces) do
		local face = CFrame.lookAt(centre + n * (size / 2 + 0.3), centre + n * (size / 2 + 1))
		-- coloured frame
		local t = size * 0.09
		for s = -1, 1, 2 do
			deco(m, "Frame", face * CFrame.new(0, s * (size / 2 - t / 2), 0), Vector3.new(size, t, 0.8), color)
			deco(m, "Frame", face * CFrame.new(s * (size / 2 - t / 2), 0, 0), Vector3.new(t, size - 2 * t, 0.8), color)
		end
		for r, row in ipairs(rows) do
			for c = 1, 5 do
				if string.sub(row, c, c) == "#" then
					deco(m, "Letter", face * CFrame.new((3 - c) * px, (3 - r) * px, 0), Vector3.new(px, px, 1), color)
				end
			end
		end
	end
end

function ToyRoomBuilder.Build(courseId: string, parent: Instance): Model
	local course = F.Courses[courseId]
	local R = course.Room
	local path = FlightPath.For(course)
	local lo: Vector3, hi: Vector3 = R.Min, R.Max
	local W: number = R.Wall
	local room = model(parent, "Room")
	local toys = model(parent, "Toys")
	local dec = model(parent, "RoomDeco")
	local rng = Random.new(707)
	-- the hand-placed toys were designed for Min = (2308, -30, -760) (World 1's old room); another world shifts the room by ox / oz
	local ox, oz = lo.X - 2308, lo.Z + 760

	-- floor: wooden planks along X
	local z = lo.Z - W
	local i = 0
	while z < hi.Z + W - 0.1 do
		local w = math.min(20, hi.Z + W - z)
		box(room, "Floor", Vector3.new(lo.X - W, lo.Y - 4, z), Vector3.new(hi.X + W, lo.Y, z + w), WOOD[(i % 3) + 1])
		z += w
		i += 1
	end
	-- ceiling + lamp
	box(
		room,
		"Ceiling",
		Vector3.new(lo.X - W, hi.Y, lo.Z - W),
		Vector3.new(hi.X + W, hi.Y + W, hi.Z + W),
		rgb(150, 200, 255)
	)
	local mid = (lo + hi) / 2
	local lamp = deco(
		dec,
		"Lamp",
		CFrame.new(mid.X, hi.Y - 1.5, mid.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(3, 70, 70),
		rgb(255, 240, 170),
		true
	)
	lamp.Shape = Enum.PartType.Cylinder
	-- walls: west has the hole where the crack comes in
	local hc = path:CF(0, 0, R.Hole.D).Position
	local hr = R.Hole.Radius
	wallWithHole(
		room,
		"X",
		lo.X - W / 2,
		W,
		lo.Z - W,
		hi.Z + W,
		lo.Y,
		hi.Y,
		{ hc.Z - hr, hc.Z + hr, hc.Y - hr, hc.Y + hr }
	)
	-- round the square hole off + a white rim
	for sx = -1, 1, 2 do
		for sy = -1, 1, 2 do
			for k = 1, 3 do
				local s = hr * (0.5 + 0.17 * k)
				local blk = hr * (1 - math.sqrt(math.max(0, 1 - (s / hr) ^ 2)))
				if blk > 0.5 then
					box(
						room,
						"Wall",
						Vector3.new(
							lo.X - W,
							hc.Y + sy * hr - (if sy > 0 then blk else 0),
							hc.Z + sx * s - (if sx > 0 then 0 else 4)
						),
						Vector3.new(
							lo.X,
							hc.Y + sy * hr + (if sy < 0 then blk else 0),
							hc.Z + sx * s + (if sx > 0 then 4 else 0)
						),
						WALL
					)
				end
			end
		end
	end
	for a = 0, 23 do
		local ang = a / 24 * 2 * math.pi
		local p = Vector3.new(lo.X + 0.4, hc.Y + math.sin(ang) * (hr + 1), hc.Z + math.cos(ang) * (hr + 1))
		deco(
			dec,
			"Rim",
			CFrame.lookAt(p, p + Vector3.xAxis) * CFrame.Angles(0, 0, ang),
			Vector3.new(2.4, 2 * math.pi * (hr + 1) / 24 + 0.5, 1.2),
			rgb(255, 255, 255)
		)
	end
	wallWithHole(room, "X", hi.X + W / 2, W, lo.Z - W, hi.Z + W, lo.Y, hi.Y, nil)
	wallWithHole(room, "Z", lo.Z - W / 2, W, lo.X, hi.X, lo.Y, hi.Y, nil)
	wallWithHole(room, "Z", hi.Z + W / 2, W, lo.X, hi.X, lo.Y, hi.Y, nil)
	-- baseboards
	box(room, "Baseboard", Vector3.new(lo.X, lo.Y, lo.Z), Vector3.new(hi.X, lo.Y + 10, lo.Z + 2), rgb(245, 245, 240))
	box(room, "Baseboard", Vector3.new(lo.X, lo.Y, hi.Z - 2), Vector3.new(hi.X, lo.Y + 10, hi.Z), rgb(245, 245, 240))
	box(room, "Baseboard", Vector3.new(hi.X - 2, lo.Y, lo.Z), Vector3.new(hi.X, lo.Y + 10, hi.Z), rgb(245, 245, 240))
	-- stars on the walls (deco)
	local function star(cf: CFrame, s: number, color: Color3)
		deco(dec, "Star", cf, Vector3.new(s * 3, s, 0.6), color, true)
		deco(dec, "Star", cf, Vector3.new(s, s * 3, 0.6), color, true)
		deco(dec, "Star", cf * CFrame.Angles(0, 0, math.pi / 4), Vector3.new(s * 1.4, s * 1.4, 0.5), color, true)
	end
	for _ = 1, 150 do
		local wall = rng:NextInteger(1, 4)
		local s = rng:NextNumber(2, 4.5)
		local y = rng:NextNumber(lo.Y + 30, hi.Y - 20)
		local color = STAR[rng:NextInteger(1, #STAR)]
		if wall == 1 then
			local zz = rng:NextNumber(lo.Z + 10, hi.Z - 10)
			if math.abs(zz - hc.Z) > hr + 14 or math.abs(y - hc.Y) > hr + 14 then
				star(CFrame.lookAt(Vector3.new(lo.X + 0.4, y, zz), Vector3.new(lo.X + 2, y, zz)), s, color)
			end
		elseif wall == 2 then
			local zz = rng:NextNumber(lo.Z + 10, hi.Z - 10)
			star(CFrame.lookAt(Vector3.new(hi.X - 0.4, y, zz), Vector3.new(hi.X - 2, y, zz)), s, color)
		elseif wall == 3 then
			local xx = rng:NextNumber(lo.X + 10, hi.X - 10)
			star(CFrame.lookAt(Vector3.new(xx, y, lo.Z + 0.4), Vector3.new(xx, y, lo.Z + 2)), s, color)
		else
			local xx = rng:NextNumber(lo.X + 10, hi.X - 10)
			if xx < 2500 + ox or xx > 2700 + ox or y < 50 then
				star(CFrame.lookAt(Vector3.new(xx, y, hi.Z - 0.4), Vector3.new(xx, y, hi.Z - 2)), s, color)
			end
		end
	end
	-- window (north wall) with sky + curtains, door (east wall)
	local wz = hi.Z - 0.5
	box(
		dec,
		"Sky",
		Vector3.new(2520 + ox, 70, wz - 0.6),
		Vector3.new(2680 + ox, 200, wz),
		rgb(140, 210, 255),
		{ Material = Enum.Material.Neon, CanCollide = false }
	)
	box(dec, "WindowFrame", Vector3.new(2516 + ox, 66, wz - 2), Vector3.new(2684 + ox, 70, wz), rgb(255, 255, 255))
	box(dec, "WindowFrame", Vector3.new(2516 + ox, 200, wz - 2), Vector3.new(2684 + ox, 204, wz), rgb(255, 255, 255))
	box(dec, "WindowFrame", Vector3.new(2598 + ox, 70, wz - 2), Vector3.new(2602 + ox, 200, wz), rgb(255, 255, 255))
	box(dec, "WindowFrame", Vector3.new(2520 + ox, 133, wz - 2), Vector3.new(2680 + ox, 137, wz), rgb(255, 255, 255))
	box(dec, "Curtain", Vector3.new(2496 + ox, 40, wz - 8), Vector3.new(2518 + ox, 215, wz - 2), rgb(255, 130, 190))
	box(dec, "Curtain", Vector3.new(2682 + ox, 40, wz - 8), Vector3.new(2704 + ox, 215, wz - 2), rgb(255, 130, 190))
	box(
		dec,
		"Door",
		Vector3.new(hi.X - 1.5, lo.Y, -560 + oz),
		Vector3.new(hi.X, lo.Y + 200, -450 + oz),
		rgb(250, 250, 245)
	)
	deco(dec, "Knob", CFrame.new(hi.X - 4, lo.Y + 95, -540 + oz), Vector3.new(5, 5, 5), rgb(255, 205, 50))
	-- rug (stripes)
	for s = 0, 7 do
		box(
			dec,
			"Rug",
			Vector3.new(2560 + ox + s * 40, lo.Y, -600 + oz),
			Vector3.new(2600 + ox + s * 40, lo.Y + 0.6, -440 + oz),
			TOYS[(s % #TOYS) + 1],
			{ CanCollide = false }
		)
	end

	-- 1) alphabet block towers + ruler (checkpoint 1 = the gap under the ruler)
	local a = path:CF(0, 0, R.Arch).Position
	local B = 44
	local letters = { "A", "B", "C", "D", "E", "F" }
	for side = -1, 1, 2 do
		for k = 0, 2 do
			local n = (if side < 0 then 0 else 3) + k + 1
			local c = Vector3.new(a.X, lo.Y + B / 2 + k * B, a.Z + side * (B / 2 + 38))
			letterBlock(toys, c, B, letters[n], TOYS[n], { -Vector3.xAxis, Vector3.xAxis, Vector3.new(0, 0, side) })
		end
	end
	local rulerY = lo.Y + 3 * B
	box(
		toys,
		"Ruler",
		Vector3.new(a.X - 8, rulerY, a.Z - 90),
		Vector3.new(a.X + 8, rulerY + 5, a.Z + 90),
		rgb(255, 214, 60)
	)
	for k = 0, 36 do
		local zz = a.Z - 88 + k * 5
		deco(
			dec,
			"Tick",
			CFrame.new(a.X - 8.3, rulerY + 3.5 - (if k % 2 == 0 then 0.6 else 0), zz),
			Vector3.new(0.4, if k % 2 == 0 then 2.4 else 1.2, 0.5),
			rgb(40, 40, 40)
		)
	end

	-- 2) the hanging mobile (fly between the pieces)
	local mo = path:CF(0, 0, R.Mobile).Position
	local barY = mo.Y + 70
	deco(
		dec,
		"String",
		CFrame.new(mo.X, (barY + hi.Y) / 2, mo.Z),
		Vector3.new(0.6, hi.Y - barY, 0.6),
		rgb(255, 255, 255)
	)
	box(
		toys,
		"Stick",
		Vector3.new(mo.X - 50, barY - 1, mo.Z - 1),
		Vector3.new(mo.X + 50, barY + 1, mo.Z + 1),
		rgb(206, 160, 104)
	)
	box(
		toys,
		"Stick",
		Vector3.new(mo.X - 1, barY - 1, mo.Z - 50),
		Vector3.new(mo.X + 1, barY + 1, mo.Z + 50),
		rgb(206, 160, 104)
	)
	local hang = { { 46, 0, -4 }, { -46, 0, 12 }, { 0, 46, 4 }, { 0, -46, -10 } }
	for k, h in ipairs(hang) do
		local p = Vector3.new(mo.X + h[1], mo.Y + h[3], mo.Z + h[2])
		deco(
			dec,
			"String",
			CFrame.new(p.X, (p.Y + barY) / 2, p.Z),
			Vector3.new(0.5, barY - p.Y, 0.5),
			rgb(255, 255, 255)
		)
		local pm = model(toys, "Mobile_" .. k)
		if k == 1 then -- star
			box(pm, "Star", p - Vector3.new(12, 4, 2), p + Vector3.new(12, 4, 2), rgb(255, 214, 60))
			box(pm, "Star", p - Vector3.new(4, 12, 2), p + Vector3.new(4, 12, 2), rgb(255, 214, 60))
		elseif k == 2 then -- planet + ring
			local ball = box(pm, "Planet", p - Vector3.one * 9, p + Vector3.one * 9, rgb(255, 140, 60))
			ball.Shape = Enum.PartType.Ball
			box(pm, "Ring", p - Vector3.new(16, 1, 16), p + Vector3.new(16, 1, 16), rgb(255, 220, 160))
		elseif k == 3 then -- moon
			box(pm, "Moon", p + Vector3.new(-6, -12, -2), p + Vector3.new(2, 12, 2), rgb(255, 246, 190))
			box(pm, "Moon", p + Vector3.new(2, 6, -2), p + Vector3.new(8, 12, 2), rgb(255, 246, 190))
			box(pm, "Moon", p + Vector3.new(2, -12, -2), p + Vector3.new(8, -6, 2), rgb(255, 246, 190))
		else -- cloud
			box(pm, "Cloud", p - Vector3.new(12, 5, 6), p + Vector3.new(12, 5, 6), rgb(255, 255, 255))
			box(pm, "Cloud", p + Vector3.new(-6, 3, -5), p + Vector3.new(6, 10, 5), rgb(255, 255, 255))
		end
	end

	-- 3) the bed (fly under it: checkpoint 2)
	local bed = R.Bed
	local b0: Vector3, b1: Vector3 = bed.Min, bed.Max
	local under: number = bed.Under
	local bedM = model(toys, "Bed")
	for sx = 0, 1 do
		for sz = 0, 1 do
			local x = if sx == 0 then b0.X else b1.X - 10
			local zz = if sz == 0 then b0.Z else b1.Z - 10
			box(bedM, "Leg", Vector3.new(x, lo.Y, zz), Vector3.new(x + 10, under + 14, zz + 10), WOOD[2])
		end
	end
	box(bedM, "Slats", Vector3.new(b0.X, under, b0.Z), Vector3.new(b1.X, under + 3, b1.Z), WOOD[1])
	box(bedM, "Frame", Vector3.new(b0.X, under + 3, b0.Z), Vector3.new(b1.X, under + 14, b0.Z + 4), WOOD[3])
	box(bedM, "Frame", Vector3.new(b0.X, under + 3, b1.Z - 4), Vector3.new(b1.X, under + 14, b1.Z), WOOD[3])
	box(
		bedM,
		"Mattress",
		Vector3.new(b0.X + 2, under + 3, b0.Z + 4),
		Vector3.new(b1.X - 2, b1.Y - 12, b1.Z - 4),
		rgb(245, 248, 255)
	)
	box(
		bedM,
		"Blanket",
		Vector3.new(b0.X, b1.Y - 14, b0.Z + 2),
		Vector3.new(b0.X + (b1.X - b0.X) * 0.68, b1.Y - 9, b1.Z - 2),
		rgb(120, 180, 255)
	)
	box(
		bedM,
		"Blanket",
		Vector3.new(b0.X - 1, under + 10, b0.Z + 2),
		Vector3.new(b0.X + 1, b1.Y - 9, b1.Z - 2),
		rgb(120, 180, 255)
	)
	box(
		bedM,
		"Pillow",
		Vector3.new(b1.X - 52, b1.Y - 12, b0.Z + 30),
		Vector3.new(b1.X - 12, b1.Y - 2, b1.Z - 30),
		rgb(255, 255, 255)
	)
	box(bedM, "Headboard", Vector3.new(b1.X - 8, under, b0.Z), Vector3.new(b1.X, b1.Y + 60, b1.Z), WOOD[2])
	-- polka dots on the blanket
	for _ = 1, 18 do
		local x = rng:NextNumber(b0.X + 8, b0.X + (b1.X - b0.X) * 0.62)
		local zz = rng:NextNumber(b0.Z + 10, b1.Z - 10)
		deco(dec, "Dot", CFrame.new(x, b1.Y - 8.7, zz), Vector3.new(6, 0.6, 6), rgb(255, 255, 255))
	end

	-- 4) the shelf: only the middle cubby is open (checkpoint 3)
	local sc = path:CF(0, 0, R.Shelf).Position
	local sm = model(toys, "Shelf")
	local white = rgb(248, 248, 244)
	local cz, cy = sc.Z, sc.Y
	local x0, x1 = sc.X - 12, sc.X + 12
	local zs = { cz - 76, cz - 26, cz + 26, cz + 76 } -- board centres (z)
	local ys = { lo.Y, cy - 36, cy + 36, cy + 92 } -- board bottoms (y)
	for _, bz in ipairs(zs) do
		box(sm, "Board", Vector3.new(x0, lo.Y, bz - 2), Vector3.new(x1, ys[4] + 4, bz + 2), white)
	end
	for _, by in ipairs(ys) do
		box(sm, "Board", Vector3.new(x0, by, zs[1] - 2), Vector3.new(x1, by + 4, zs[4] + 2), white)
	end
	-- books / toys fill every cubby except the middle one
	for col = 1, 3 do
		for row = 1, 3 do
			if not (col == 2 and row == 2) then
				local za, zb = zs[col] + 2, zs[col + 1] - 2
				local ya, yb = ys[row] + 4, ys[row + 1]
				local zz = za
				while zz < zb - 3 do
					local w = math.min(zb - zz, rng:NextNumber(4, 8))
					local h = (yb - ya) * rng:NextNumber(0.7, 0.95)
					box(
						sm,
						"Book",
						Vector3.new(x0 + 1, ya, zz),
						Vector3.new(x1 - 1, ya + h, zz + w - 0.4),
						TOYS[rng:NextInteger(1, #TOYS)]
					)
					zz += w
				end
			end
		end
	end

	-- 5) the hula hoop on a stand (finish)
	local hf = path:CF(0, 0, R.Hoop)
	local hoopR = 28
	local hoop = model(toys, "Hoop")
	for k = 0, 31 do
		local ang = k / 32 * 2 * math.pi
		local cf = hf * CFrame.Angles(0, 0, ang) * CFrame.new(hoopR + 1.5, 0, 0)
		K.Part(
			hoop,
			{
				Name = "Hoop",
				Size = Vector3.new(3, 2 * math.pi * (hoopR + 1.5) / 32 + 0.4, 3),
				CFrame = cf,
				Color = if k % 4 < 2 then rgb(255, 120, 190) else rgb(255, 230, 90),
				CastShadow = false,
			}
		)
	end
	local hb = hf.Position - Vector3.new(0, hoopR + 3, 0)
	box(hoop, "Stand", Vector3.new(hb.X - 2, lo.Y, hb.Z - 2), Vector3.new(hb.X + 2, hb.Y, hb.Z + 2), rgb(200, 200, 210))
	box(
		hoop,
		"Foot",
		Vector3.new(hb.X - 14, lo.Y, hb.Z - 14),
		Vector3.new(hb.X + 14, lo.Y + 3, hb.Z + 14),
		rgb(200, 200, 210)
	)

	-- 6) toy box (past the finish), rocket, big ball, train, crayons
	local tb = model(toys, "ToyBox")
	box(
		tb,
		"Side",
		Vector3.new(2380 + ox, lo.Y, -704 + oz),
		Vector3.new(2470 + ox, lo.Y + 38, -700 + oz),
		rgb(245, 72, 72)
	)
	box(
		tb,
		"Side",
		Vector3.new(2380 + ox, lo.Y, -600 + oz),
		Vector3.new(2470 + ox, lo.Y + 38, -596 + oz),
		rgb(245, 72, 72)
	)
	box(
		tb,
		"Side",
		Vector3.new(2376 + ox, lo.Y, -704 + oz),
		Vector3.new(2380 + ox, lo.Y + 38, -596 + oz),
		rgb(245, 72, 72)
	)
	box(
		tb,
		"Side",
		Vector3.new(2470 + ox, lo.Y, -704 + oz),
		Vector3.new(2474 + ox, lo.Y + 38, -596 + oz),
		rgb(245, 72, 72)
	)
	box(
		tb,
		"Trim",
		Vector3.new(2376 + ox, lo.Y + 38, -704 + oz),
		Vector3.new(2474 + ox, lo.Y + 41, -596 + oz),
		rgb(255, 214, 60)
	)
	for _ = 1, 22 do
		local r = rng:NextNumber(5, 9)
		local p = Vector3.new(
			rng:NextNumber(2386 + ox, 2464 + ox),
			lo.Y + rng:NextNumber(10, 36),
			rng:NextNumber(-694 + oz, -606 + oz)
		)
		local ball = box(tb, "Plush", p - Vector3.one * r, p + Vector3.one * r, TOYS[rng:NextInteger(1, #TOYS)])
		ball.Shape = Enum.PartType.Ball
	end
	local rk = model(toys, "Rocket")
	local rx, rz = 2700 + ox, -590 + oz
	for k = 0, 8 do
		local w = if k >= 7 then 22 - (k - 6) * 7 else 24
		box(
			rk,
			"Body",
			Vector3.new(rx - w / 2, lo.Y + 10 + k * 16, rz - w / 2),
			Vector3.new(rx + w / 2, lo.Y + 26 + k * 16, rz + w / 2),
			if k == 2 or k == 5 then rgb(245, 72, 72) elseif k >= 7 then rgb(245, 72, 72) else rgb(248, 248, 252)
		)
	end
	for s = -1, 1, 2 do
		box(
			rk,
			"Fin",
			Vector3.new(rx + s * 12, lo.Y, rz - 2),
			Vector3.new(rx + s * 26, lo.Y + 34, rz + 2),
			rgb(70, 140, 255)
		)
		box(
			rk,
			"Fin",
			Vector3.new(rx - 2, lo.Y, rz + s * 12),
			Vector3.new(rx + 2, lo.Y + 34, rz + s * 26),
			rgb(70, 140, 255)
		)
	end
	deco(dec, "Window", CFrame.new(rx - 12.4, lo.Y + 90, rz), Vector3.new(0.6, 10, 10), rgb(120, 220, 255), true)
	local ball = box(
		toys,
		"Ball",
		Vector3.new(2570 + ox, lo.Y, -752 + oz),
		Vector3.new(2650 + ox, lo.Y + 80, -672 + oz),
		rgb(245, 72, 72)
	)
	ball.Shape = Enum.PartType.Ball
	-- train track oval + train
	local tc = Vector3.new(2560 + ox, lo.Y, -380 + oz)
	for k = 0, 39 do
		local ang = k / 40 * 2 * math.pi
		local p = tc + Vector3.new(math.cos(ang) * 120, 1, math.sin(ang) * 50)
		local tangent = Vector3.new(-math.sin(ang) * 120, 0, math.cos(ang) * 50).Unit
		deco(dec, "Sleeper", CFrame.lookAt(p, p + tangent), Vector3.new(14, 2, 4), WOOD[2])
		deco(
			dec,
			"Rail",
			CFrame.lookAt(p + Vector3.new(0, 1.2, 0), p + Vector3.new(0, 1.2, 0) + tangent),
			Vector3.new(10, 1, 22),
			rgb(150, 150, 160)
		)
	end
	local cars = { rgb(245, 72, 72), rgb(70, 140, 255), rgb(90, 200, 90) }
	for k = 1, 3 do
		local ang = 1.2 + k * 0.28
		local p = tc + Vector3.new(math.cos(ang) * 120, 9, math.sin(ang) * 50)
		local tangent = Vector3.new(-math.sin(ang) * 120, 0, math.cos(ang) * 50).Unit
		local cf = CFrame.lookAt(p, p + tangent)
		K.Part(
			toys,
			{ Name = "Train", Size = Vector3.new(12, 14, 20), CFrame = cf, Color = cars[k], CastShadow = false }
		)
		if k == 3 then
			K.Part(
				toys,
				{
					Name = "Train",
					Size = Vector3.new(5, 8, 5),
					CFrame = cf * CFrame.new(0, 11, -5),
					Color = rgb(60, 60, 70),
					CastShadow = false,
				}
			)
		end
	end
	for k = 1, 5 do
		local p = Vector3.new(2420 + ox + k * 18, lo.Y + 4, -360 + oz - k * 12)
		local cf = CFrame.new(p) * CFrame.Angles(0, k * 0.5, 0)
		K.Part(
			toys,
			{ Name = "Crayon", Size = Vector3.new(8, 8, 60), CFrame = cf, Color = TOYS[k], CastShadow = false }
		)
		K.Part(
			toys,
			{
				Name = "Crayon",
				Size = Vector3.new(5, 5, 8),
				CFrame = cf * CFrame.new(0, 0, -34),
				Color = TOYS[k],
				CastShadow = false,
			}
		)
	end
	-- the crack's exit sign
	local signAt = Vector3.new(lo.X + 1, hc.Y + hr + 14, hc.Z)
	K.Sign(
		dec,
		CFrame.lookAt(signAt, signAt + Vector3.xAxis),
		"🧸 TOY ROOM",
		{ Width = 30, Height = 8, Posts = false }
	)
	return room
end

return ToyRoomBuilder
