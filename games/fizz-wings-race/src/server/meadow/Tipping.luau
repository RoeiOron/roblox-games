--!strict
-- Finds the side a building tips to when its base is gone.

local CollapseState = require(script.Parent.CollapseState)
type Block = CollapseState.Block
type Structure = CollapseState.Structure

local Tipping = {}

-- Stability: does the standing part above each floor level keep its balance?
function Tipping.findTipping(st: Structure): ({ { Block } }, { Vector3 })
	local standing: { Block } = {}
	for _, b in ipairs(st.blocks) do
		if b.alive and b.supported then
			table.insert(standing, b)
		end
	end
	local heights: { number } = {}
	local seen: { [number]: boolean } = {}
	for _, b in ipairs(standing) do
		local h = math.floor(CollapseState.topOf(b) * 2 + 0.5) / 2
		if not seen[h] then
			seen[h] = true
			table.insert(heights, h)
		end
	end
	table.sort(heights)
	for _, h in ipairs(heights) do
		local isAbove: { [Block]: boolean } = {}
		for _, b in ipairs(standing) do
			if CollapseState.bottomOf(b) >= h - 0.5 then
				isAbove[b] = true
			end
		end
		local found: { { Block } } = {}
		local dirs: { Vector3 } = {}
		local visited: { [Block]: boolean } = {}
		for _, start in ipairs(standing) do
			if isAbove[start] and not visited[start] then
				local comp: { Block } = { start }
				visited[start] = true
				local head = 1
				local support: { [Block]: boolean } = {}
				while head <= #comp do
					local b = comp[head]
					head += 1
					for _, n in ipairs(b.links) do
						if n.alive and n.supported then
							if isAbove[n] then
								if not visited[n] then
									visited[n] = true
									table.insert(comp, n)
								end
							elseif
								not n.slender
								and CollapseState.bottomOf(n) < h - 0.5
								and CollapseState.topOf(n) >= h - 0.5
							then
								support[n] = true
							end
						end
					end
				end
				local minX, maxX, minZ, maxZ = math.huge, -math.huge, math.huge, -math.huge
				local any = false
				for s in pairs(support) do
					any = true
					minX = math.min(minX, s.center.X - s.half.X)
					maxX = math.max(maxX, s.center.X + s.half.X)
					minZ = math.min(minZ, s.center.Z - s.half.Z)
					maxZ = math.max(maxZ, s.center.Z + s.half.Z)
				end
				if any then
					local mass, cx, cz = 0, 0, 0
					for _, b in ipairs(comp) do
						mass += b.volume
						cx += b.center.X * b.volume
						cz += b.center.Z * b.volume
					end
					cx /= mass
					cz /= mass
					local wx, wz = maxX - minX, maxZ - minZ
					local insideX = cx >= minX + wx * CollapseState.C.TipShrink
						and cx <= maxX - wx * CollapseState.C.TipShrink
					local insideZ = cz >= minZ + wz * CollapseState.C.TipShrink
						and cz <= maxZ - wz * CollapseState.C.TipShrink
					if not (insideX and insideZ) then
						local d = Vector3.new(cx - (minX + maxX) / 2, 0, cz - (minZ + maxZ) / 2)
						table.insert(found, comp)
						table.insert(dirs, if d.Magnitude > 0.05 then d.Unit else Vector3.xAxis)
					end
				end
			end
		end
		if #found > 0 then
			return found, dirs
		end
	end
	return {}, {}
end

return Tipping
