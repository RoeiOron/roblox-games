--!strict
-- MapBuilder: turns Natural Earth GeoJSON into compact Luau map modules (one per campaign chunk + one overview per area).
-- Run inside Studio (edit mode) with build(fetchJson, writeModule, Campaign); pure geometry, no Roblox APIs needed.

local MapBuilder = {}

local VIEW_W, VIEW_H = 120, 80 -- playable chunk fits in this box (studs)
local EPS_REGION = 0.2 -- simplification tolerance for playable states (studs)
local EPS_CONTEXT = 0.3 -- for the faded surroundings
local EPS_OVERVIEW = 0.3

local function ringArea(r: { number }): number -- signed, flat {x,z,x,z,...}
	local a, n = 0, #r // 2
	for i = 0, n - 1 do
		local j = (i + 1) % n
		a += r[i * 2 + 1] * r[j * 2 + 2] - r[j * 2 + 1] * r[i * 2 + 2]
	end
	return a / 2
end

local function ringCentroid(r: { number }): (number, number)
	local sx, sz, n = 0, 0, #r // 2
	for i = 0, n - 1 do
		sx += r[i * 2 + 1]
		sz += r[i * 2 + 2]
	end
	return sx / n, sz / n
end

local function pointInRing(x: number, z: number, r: { number }): boolean
	local inside, n = false, #r // 2
	local j = n - 1
	for i = 0, n - 1 do
		local xi, zi, xj, zj = r[i * 2 + 1], r[i * 2 + 2], r[j * 2 + 1], r[j * 2 + 2]
		if (zi > z) ~= (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi then
			inside = not inside
		end
		j = i
	end
	return inside
end
MapBuilder.pointInRing = pointInRing

-- Douglas-Peucker on a closed ring (flat array, not repeating the first point)
local function simplify(r: { number }, eps: number): { number }
	local n = #r // 2
	if n <= 4 then
		return r
	end
	local keep = table.create(n, false)
	-- anchor: first point and the point farthest from it
	local far, fd = 1, -1
	for i = 1, n - 1 do
		local d = (r[i * 2 + 1] - r[1]) ^ 2 + (r[i * 2 + 2] - r[2]) ^ 2
		if d > fd then
			fd, far = d, i
		end
	end
	keep[1], keep[far + 1] = true, true
	local function dp(a: number, b: number) -- indices 0-based, b may wrap to n (== 0)
		local ax, az = r[a * 2 + 1], r[a * 2 + 2]
		local bb = b % n
		local bx, bz = r[bb * 2 + 1], r[bb * 2 + 2]
		local dx, dz = bx - ax, bz - az
		local len2 = dx * dx + dz * dz
		local best, bi = -1, -1
		for k = a + 1, b - 1 do
			local kk = k % n
			local px, pz = r[kk * 2 + 1] - ax, r[kk * 2 + 2] - az
			local d
			if len2 < 1e-9 then
				d = px * px + pz * pz
			else
				local t = math.clamp((px * dx + pz * dz) / len2, 0, 1)
				d = (px - t * dx) ^ 2 + (pz - t * dz) ^ 2
			end
			if d > best then
				best, bi = d, k
			end
		end
		if bi >= 0 and best > eps * eps then
			keep[(bi % n) + 1] = true
			dp(a, bi)
			dp(bi, b)
		end
	end
	dp(0, far)
	dp(far, n)
	local out = {}
	for i = 0, n - 1 do
		if keep[i + 1] then
			out[#out + 1] = r[i * 2 + 1]
			out[#out + 1] = r[i * 2 + 2]
		end
	end
	return out
end
MapBuilder.simplify = simplify

-- Shared-border ("topology") simplification: vertices where the set of owning shapes changes are
-- pinned as nodes and each node-to-node arc is simplified on its own. Two neighbours share the same
-- arc point-for-point, so their simplified borders stay identical (no slivers or gaps between states).
local NODES: { [string]: boolean }? = nil
local function vkey(x: number, z: number): string
	return string.format("%.4f,%.4f", x, z)
end
local function computeNodes(shapes: { { { number } } }): { [string]: boolean }
	local owners: { [string]: { [number]: boolean } } = {}
	for sid, rings in shapes do
		for _, r in rings do
			for i = 1, #r, 2 do
				local k = vkey(r[i], r[i + 1])
				local o = owners[k]
				if not o then
					o = {}
					owners[k] = o
				end
				o[sid] = true
			end
		end
	end
	local sigCache: { [string]: string } = {}
	local cntCache: { [string]: number } = {}
	local function sig(k: string): (string, number)
		local s0 = sigCache[k]
		if s0 then
			return s0, cntCache[k]
		end
		local ids = {}
		for id in owners[k] do
			ids[#ids + 1] = id
		end
		table.sort(ids)
		local s1 = table.concat(ids, "|")
		sigCache[k], cntCache[k] = s1, #ids
		return s1, #ids
	end
	local nodes = {}
	for _, rings in shapes do
		for _, r in rings do
			local n = #r // 2
			for i = 0, n - 1 do
				local k = vkey(r[i * 2 + 1], r[i * 2 + 2])
				local sg, c = sig(k)
				if c >= 3 then
					nodes[k] = true
				elseif c == 2 then
					local pi, ni = (i - 1) % n, (i + 1) % n
					if
						sig(vkey(r[pi * 2 + 1], r[pi * 2 + 2])) ~= sg
						or sig(vkey(r[ni * 2 + 1], r[ni * 2 + 2])) ~= sg
					then
						nodes[k] = true
					end
				end
			end
		end
	end
	return nodes
end

local function simplifyShared(r: { number }, eps: number): { number }
	local nodes = NODES
	if not nodes then
		return simplify(r, eps)
	end
	local n = #r // 2
	local idx = {}
	for i = 0, n - 1 do
		if nodes[vkey(r[i * 2 + 1], r[i * 2 + 2])] then
			idx[#idx + 1] = i
		end
	end
	if #idx < 2 then
		return simplify(r, eps)
	end
	local keep = table.create(n, false)
	for _, i in idx do
		keep[i + 1] = true
	end
	local function dp(a: number, b: number)
		local aa, bb = a % n, b % n
		local ax, az = r[aa * 2 + 1], r[aa * 2 + 2]
		local bx, bz = r[bb * 2 + 1], r[bb * 2 + 2]
		local dx, dz = bx - ax, bz - az
		local len2 = dx * dx + dz * dz
		local best, bi = -1, -1
		for k = a + 1, b - 1 do
			local kk = k % n
			local px, pz = r[kk * 2 + 1] - ax, r[kk * 2 + 2] - az
			local d
			if len2 < 1e-9 then
				d = px * px + pz * pz
			else
				local t = math.clamp((px * dx + pz * dz) / len2, 0, 1)
				d = (px - t * dx) ^ 2 + (pz - t * dz) ^ 2
			end
			if d > best then
				best, bi = d, k
			end
		end
		if bi >= 0 and best > eps * eps then
			keep[(bi % n) + 1] = true
			dp(a, bi)
			dp(bi, b)
		end
	end
	for j = 1, #idx do
		local a = idx[j]
		local b = if j < #idx then idx[j + 1] else idx[1] + n
		dp(a, b)
	end
	local out = {}
	for i = 0, n - 1 do
		if keep[i + 1] then
			out[#out + 1] = r[i * 2 + 1]
			out[#out + 1] = r[i * 2 + 2]
		end
	end
	return out
end

-- Sutherland-Hodgman clip of a ring against an axis-aligned rectangle
local function clipRect(r: { number }, x0: number, z0: number, x1: number, z1: number): { number }
	local function clipEdge(
		input: { number },
		inside: (number, number) -> boolean,
		cut: (number, number, number, number) -> (number, number)
	)
		local out = {}
		local n = #input // 2
		if n == 0 then
			return out
		end
		local px, pz = input[(n - 1) * 2 + 1], input[(n - 1) * 2 + 2]
		local pin = inside(px, pz)
		for i = 0, n - 1 do
			local cx, cz = input[i * 2 + 1], input[i * 2 + 2]
			local cin = inside(cx, cz)
			if cin then
				if not pin then
					local ix, iz = cut(px, pz, cx, cz)
					out[#out + 1] = ix
					out[#out + 1] = iz
				end
				out[#out + 1] = cx
				out[#out + 1] = cz
			elseif pin then
				local ix, iz = cut(px, pz, cx, cz)
				out[#out + 1] = ix
				out[#out + 1] = iz
			end
			px, pz, pin = cx, cz, cin
		end
		return out
	end
	local function atX(xv: number)
		return function(ax: number, az: number, bx: number, bz: number)
			local t = (xv - ax) / (bx - ax)
			return xv, az + (bz - az) * t
		end
	end
	local function atZ(zv: number)
		return function(ax: number, az: number, bx: number, bz: number)
			local t = (zv - az) / (bz - az)
			return ax + (bx - ax) * t, zv
		end
	end
	local o = clipEdge(r, function(x, _)
		return x >= x0
	end, atX(x0))
	o = clipEdge(o, function(x, _)
		return x <= x1
	end, atX(x1))
	o = clipEdge(o, function(_, z)
		return z >= z0
	end, atZ(z0))
	o = clipEdge(o, function(_, z)
		return z <= z1
	end, atZ(z1))
	return o
end

-- ear clipping triangulation; returns 1-based vertex index triples
local function triangulate(r: { number }): { number }
	local n = #r // 2
	local tris = {}
	if n < 3 then
		return tris
	end
	local idx = table.create(n, 0)
	if ringArea(r) > 0 then
		for i = 1, n do
			idx[i] = i
		end
	else
		for i = 1, n do
			idx[i] = n - i + 1
		end
	end
	local function X(i: number)
		return r[(i - 1) * 2 + 1]
	end
	local function Z(i: number)
		return r[(i - 1) * 2 + 2]
	end
	local function cross(a: number, b: number, c: number): number
		return (X(b) - X(a)) * (Z(c) - Z(a)) - (Z(b) - Z(a)) * (X(c) - X(a))
	end
	local function inTri(p: number, a: number, b: number, c: number): boolean
		local px, pz = X(p), Z(p)
		local d1 = (X(b) - X(a)) * (pz - Z(a)) - (Z(b) - Z(a)) * (px - X(a))
		local d2 = (X(c) - X(b)) * (pz - Z(b)) - (Z(c) - Z(b)) * (px - X(b))
		local d3 = (X(a) - X(c)) * (pz - Z(c)) - (Z(a) - Z(c)) * (px - X(c))
		return d1 >= 0 and d2 >= 0 and d3 >= 0
	end
	local guard = 0
	while #idx > 3 and guard < n * n do
		guard += 1
		local m = #idx
		local found = false
		for i = 1, m do
			local a, b, c = idx[(i - 2) % m + 1], idx[i], idx[i % m + 1]
			if cross(a, b, c) > 1e-9 then
				local ok = true
				for j = 1, m do
					local p = idx[j]
					if p ~= a and p ~= b and p ~= c and inTri(p, a, b, c) then
						ok = false
						break
					end
				end
				if ok then
					tris[#tris + 1] = a
					tris[#tris + 1] = b
					tris[#tris + 1] = c
					table.remove(idx, i)
					found = true
					break
				end
			end
		end
		if not found then
			break
		end
	end
	-- leftover (degenerate input): fan it
	for i = 2, #idx - 1 do
		tris[#tris + 1] = idx[1]
		tris[#tris + 1] = idx[i]
		tris[#tris + 1] = idx[i + 1]
	end
	return tris
end
MapBuilder.triangulate = triangulate

local function outerRings(geom: any): { { any } }
	local rings = {}
	if not geom then
		return rings
	end
	if geom.type == "Polygon" then
		rings[1] = geom.coordinates[1]
	elseif geom.type == "MultiPolygon" then
		for _, poly in geom.coordinates do
			rings[#rings + 1] = poly[1]
		end
	end
	return rings
end

local function lonlatArea(ring: { any }): number
	local a, n = 0, #ring
	for i = 1, n do
		local p, q = ring[i], ring[i % n + 1]
		a += p[1] * q[2] - q[1] * p[2]
	end
	return math.abs(a / 2)
end

local function lonlatCenter(ring: { any }): (number, number)
	local sx, sy = 0, 0
	for _, p in ring do
		sx += p[1]
		sy += p[2]
	end
	return sx / #ring, sy / #ring
end

-- main landmass + nearby big islands (drops far-away territories like French Guiana)
local function mainRings(feature: any): { { any } }
	local rings = outerRings(feature.geometry)
	local best, ba = nil, -1
	for _, r in rings do
		local a = lonlatArea(r)
		if a > ba then
			ba, best = a, r
		end
	end
	if not best then
		return {}
	end
	local cx, cy = lonlatCenter(best)
	local reach = math.max(3, math.sqrt(ba) * 2.5)
	local out = { best }
	for _, r in rings do
		if r ~= best then
			local a = lonlatArea(r)
			local x, y = lonlatCenter(r)
			if a >= ba * 0.04 and math.abs(x - cx) < reach and math.abs(y - cy) < reach then
				out[#out + 1] = r
			end
		end
	end
	return out
end

local function makeProjection(lon0: number, lat0: number, scale: number)
	local k = math.cos(math.rad(lat0))
	return function(lon: number, lat: number): (number, number)
		return (lon - lon0) * k * scale, -(lat - lat0) * scale
	end
end

local function projectRing(ring: { any }, proj): { number }
	local out = table.create(#ring * 2)
	local n = #ring
	if n > 1 and ring[1][1] == ring[n][1] and ring[1][2] == ring[n][2] then
		n -= 1
	end
	for i = 1, n do
		local x, z = proj(ring[i][1], ring[i][2])
		out[#out + 1] = x
		out[#out + 1] = z
	end
	return out
end

local function fitProjection(rings: { { any } }, w: number, h: number)
	local minLon, maxLon, minLat, maxLat = math.huge, -math.huge, math.huge, -math.huge
	for _, r in rings do
		for _, p in r do
			minLon = math.min(minLon, p[1])
			maxLon = math.max(maxLon, p[1])
			minLat = math.min(minLat, p[2])
			maxLat = math.max(maxLat, p[2])
		end
	end
	local lon0, lat0 = (minLon + maxLon) / 2, (minLat + maxLat) / 2
	local k = math.cos(math.rad(lat0))
	local bw, bh = (maxLon - minLon) * k, (maxLat - minLat)
	local scale = math.min(w / math.max(bw, 1e-6), h / math.max(bh, 1e-6))
	return makeProjection(lon0, lat0, scale), bw * scale, bh * scale
end

local function num(v: number): string
	local s = string.format("%.2f", v)
	if s == "-0.00" then
		s = "0.00"
	end
	s = string.gsub(s, "0$", "")
	return (string.gsub(s, "%.0?$", ""))
end
local function arr(t: { number }, int: boolean?): string
	local parts = table.create(#t)
	for i, v in t do
		parts[i] = if int then tostring(v) else num(v)
	end
	return "{" .. table.concat(parts, ",") .. "}"
end
local function polyEntry(rings: { { number } }): string
	local ps, ts = {}, {}
	for _, r in rings do
		ps[#ps + 1] = arr(r)
		ts[#ts + 1] = arr(triangulate(r), true)
	end
	return "p={" .. table.concat(ps, ",") .. "},t={" .. table.concat(ts, ",") .. "}"
end

local function featureName(f: any, src: string): string
	local p = f.properties
	return if src == "a1" then p.name else p.NAME
end
local function featureLabel(f: any, src: string): (number?, number?)
	local p = f.properties
	if src == "a1" then
		return p.longitude, p.latitude
	end
	return p.LABEL_X, p.LABEL_Y
end

-- context pool: every country polygon (+ sibling states when the chunk is made of states)
local function contextFeatures(db: any, chunkCodes: { [string]: boolean }, src: string, adm0: string?)
	local list = {}
	for _, f in db.a0.features do
		local code = f.properties.ADM0_A3
		if not (src == "a0" and chunkCodes[code]) and not (src == "a1" and code == adm0) then
			list[#list + 1] = f
		end
	end
	if src == "a1" then
		for _, f in db.a1.features do
			if f.properties.adm0_a3 == adm0 and not chunkCodes[f.properties.iso_3166_2] then
				list[#list + 1] = f
			end
		end
	end
	return list
end

local function buildContext(
	feats: { any },
	proj,
	x0: number,
	z0: number,
	x1: number,
	z1: number,
	tagOf: ((any) -> number?)?
)
	local polys, dots, tags = {}, {}, {}
	for _, f in feats do
		for _, ring in outerRings(f.geometry) do
			if #ring >= 4 then
				-- quick bbox reject in projected space
				local r = projectRing(ring, proj)
				local mnx, mxx, mnz, mxz = math.huge, -math.huge, math.huge, -math.huge
				for i = 1, #r, 2 do
					mnx = math.min(mnx, r[i])
					mxx = math.max(mxx, r[i])
					mnz = math.min(mnz, r[i + 1])
					mxz = math.max(mxz, r[i + 1])
				end
				if mxx > x0 and mnx < x1 and mxz > z0 and mnz < z1 and (mxx - mnx) * (mxz - mnz) > 1.5 then
					local c = simplifyShared(clipRect(r, x0, z0, x1, z1), EPS_CONTEXT)
					if #c >= 6 and math.abs(ringArea(c)) > 1 then
						polys[#polys + 1] = c
						tags[#polys] = if tagOf then tagOf(f) else nil
					end
				end
			end
		end
		local lx, ly = featureLabel(f, if f.properties.iso_3166_2 then "a1" else "a0")
		if lx and ly then
			local x, z = proj(lx, ly)
			if x > x0 + 2 and x < x1 - 2 and z > z0 + 2 and z < z1 - 2 then
				dots[#dots + 1] = x
				dots[#dots + 1] = z
			end
		end
	end
	return polys, dots, tags
end

-- projected rings of every shape that can appear in a build (for shared-border nodes)
local function shapeRings(
	feats: { any },
	proj,
	useMain: boolean,
	x0: number?,
	z0: number?,
	x1: number?,
	z1: number?
): { { { number } } }
	local out = {}
	for _, f in feats do
		local rings = {}
		for _, ring in (if useMain then mainRings(f) else outerRings(f.geometry)) do
			if #ring >= 4 then
				local r = projectRing(ring, proj)
				local keepIt = true
				if x0 then
					local mnx, mxx, mnz, mxz = math.huge, -math.huge, math.huge, -math.huge
					for i = 1, #r, 2 do
						mnx = math.min(mnx, r[i])
						mxx = math.max(mxx, r[i])
						mnz = math.min(mnz, r[i + 1])
						mxz = math.max(mxz, r[i + 1])
					end
					keepIt = mxx > (x0 :: number)
						and mnx < (x1 :: number)
						and mxz > (z0 :: number)
						and mnz < (z1 :: number)
				end
				if keepIt then
					rings[#rings + 1] = r
				end
			end
		end
		if #rings > 0 then
			out[#out + 1] = rings
		end
	end
	return out
end

local function regionEntry(f: any, src: string, proj, eps: number, extra: string?): (string?, number)
	local rings = {}
	local area = 0
	for _, ring in mainRings(f) do
		local r = simplifyShared(projectRing(ring, proj), eps)
		if #r >= 6 and math.abs(ringArea(r)) > 0.3 then
			rings[#rings + 1] = r
			area += math.abs(ringArea(r))
		end
	end
	if #rings == 0 then
		return nil, 0
	end
	table.sort(rings, function(a, b)
		return math.abs(ringArea(a)) > math.abs(ringArea(b))
	end)
	-- base position: label point if it falls inside, else centroid of the biggest ring
	local lx, ly = featureLabel(f, src)
	local bx, bz
	if lx and ly then
		bx, bz = proj(lx, ly)
	end
	local inside = false
	if bx then
		for _, r in rings do
			if pointInRing(bx, bz, r) then
				inside = true
				break
			end
		end
	end
	if not inside then
		bx, bz = ringCentroid(rings[1])
	end
	local name = string.format("%q", featureName(f, src) or "?")
	return "{n="
		.. name
		.. ",x="
		.. num(bx)
		.. ",z="
		.. num(bz)
		.. ",a="
		.. num(area)
		.. ","
		.. (extra or "")
		.. polyEntry(rings)
		.. "}",
		area
end

local function index(db: any)
	local a0, a1 = {}, {}
	for _, f in db.a0.features do
		a0[f.properties.ADM0_A3] = f
	end
	for _, f in db.a1.features do
		a1[f.properties.iso_3166_2] = f
	end
	return a0, a1
end

function MapBuilder.buildChunk(db: any, chunk: any, Campaign: any?): string
	local a0, a1 = index(db)
	local lookup = if chunk.src == "a1" then a1 else a0
	local feats, codes, allRings = {}, {}, {}
	local adm0 = nil
	for _, code in chunk.codes do
		local f = lookup[code]
		assert(f, "missing feature " .. code)
		feats[#feats + 1] = f
		codes[code] = true
		if chunk.src == "a1" then
			adm0 = f.properties.adm0_a3
		end
		for _, r in mainRings(f) do
			allRings[#allRings + 1] = r
		end
	end
	local proj, w, h = fitProjection(allRings, VIEW_W, VIEW_H)
	local x0, x1, z0, z1 = -VIEW_W * 0.95, VIEW_W * 0.95, -VIEW_H * 0.8, VIEW_H * 0.8
	local ctxFeats = contextFeatures(db, codes, chunk.src, adm0)
	-- shared-border nodes over the level's states and everything drawn around them
	local shapes = shapeRings(feats, proj, true)
	for _, sh in shapeRings(ctxFeats, proj, false, x0, z0, x1, z1) do
		shapes[#shapes + 1] = sh
	end
	NODES = computeNodes(shapes)
	local regions = {}
	for _, f in feats do
		local e = regionEntry(f, chunk.src, proj, EPS_REGION)
		if e then
			regions[#regions + 1] = e
		end
	end
	-- surroundings: fill the camera view (~16:9 around the chunk); tag shapes that belong to a campaign chunk
	local chunkOfCode = {}
	if Campaign then
		for ci, c in Campaign.Chunks do
			for _, code in c.codes do
				chunkOfCode[code] = ci
			end
		end
	end
	local function tagOf(f: any): number?
		local p = f.properties
		return chunkOfCode[p.iso_3166_2 or ""] or chunkOfCode[p.ADM0_A3 or ""]
	end
	local ctxPolys, dots, tags = buildContext(ctxFeats, proj, x0, z0, x1, z1, tagOf)
	NODES = nil
	local ctx = {}
	for i, r in ctxPolys do
		ctx[#ctx + 1] = "{" .. (if tags[i] then "c=" .. tags[i] .. "," else "") .. polyEntry({ r }) .. "}"
	end
	return "-- generated by MapBuilder from Natural Earth (public domain). Do not edit.\nreturn {id="
		.. string.format("%q", chunk.id)
		.. ",w="
		.. num(w)
		.. ",h="
		.. num(h)
		.. ",regions={\n"
		.. table.concat(regions, ",\n")
		.. "},\nctx={\n"
		.. table.concat(ctx, ",\n")
		.. "},\ndots="
		.. arr(dots)
		.. "}\n"
end

function MapBuilder.buildArea(db: any, Campaign: any, areaId: string): string
	local a0, a1 = index(db)
	local items, allRings = {}, {}
	local codes = {}
	local adm0s = {}
	for ci, chunk in Campaign.Chunks do
		if chunk.area == areaId then
			local lookup = if chunk.src == "a1" then a1 else a0
			for _, code in chunk.codes do
				local f = lookup[code]
				items[#items + 1] = { f = f, src = chunk.src, chunk = ci }
				codes[code] = true
				if chunk.src == "a1" then
					adm0s[f.properties.adm0_a3] = true
				end
				for _, r in mainRings(f) do
					allRings[#allRings + 1] = r
				end
			end
		end
	end
	local proj, w, h = fitProjection(allRings, VIEW_W, VIEW_H)
	local areaFeats = {}
	for _, it in items do
		areaFeats[#areaFeats + 1] = it.f
	end
	NODES = computeNodes(shapeRings(areaFeats, proj, true))
	local regions = {}
	for _, it in items do
		local e = regionEntry(it.f, it.src, proj, EPS_OVERVIEW, "c=" .. it.chunk .. ",")
		if e then
			regions[#regions + 1] = e
		end
	end
	NODES = nil
	-- context = all other countries in view (for state-based areas, skip that country's outline)
	local ctxFeats = {}
	for _, f in db.a0.features do
		local code = f.properties.ADM0_A3
		if not codes[code] and not adm0s[code] then
			ctxFeats[#ctxFeats + 1] = f
		end
	end
	local x0, x1, z0, z1 = -VIEW_W * 0.95, VIEW_W * 0.95, -VIEW_H * 0.8, VIEW_H * 0.8
	local ctxPolys = buildContext(ctxFeats, proj, x0, z0, x1, z1)
	local ctx = {}
	for _, r in ctxPolys do
		ctx[#ctx + 1] = "{" .. polyEntry({ r }) .. "}"
	end
	return "-- generated by MapBuilder from Natural Earth (public domain). Do not edit.\nreturn {id="
		.. string.format("%q", areaId)
		.. ",w="
		.. num(w)
		.. ",h="
		.. num(h)
		.. ",regions={\n"
		.. table.concat(regions, ",\n")
		.. "},\nctx={\n"
		.. table.concat(ctx, ",\n")
		.. "}}\n"
end

return MapBuilder
