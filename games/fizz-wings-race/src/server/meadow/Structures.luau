--!strict
-- Splits each building into blocks that can break.

local CollapseState = require(script.Parent.CollapseState)
type Block = CollapseState.Block
type Structure = CollapseState.Structure

local Structures = {}

-- Registration (cheap: bounds and "does it stand on the ground")
function Structures.register()
	CollapseState.registered = true
	local courses = workspace:FindFirstChild("FlightCourses")
	local meadow = courses and courses:FindFirstChild("SkyMeadow")
	if not meadow then
		return
	end
	for _, inst in ipairs(meadow:GetDescendants()) do
		if inst:IsA("Model") and CollapseState.C.Names[inst.Name] then
			local first = inst:FindFirstChildWhichIsA("BasePart", true)
			if first and not CollapseState.partOwner[first] then
				local st: Structure = {
					model = inst,
					collapsible = false,
					minY = math.huge,
					built = false,
					blocks = {},
					loose = {},
					folder = nil,
					bmin = Vector3.one * math.huge,
					bmax = Vector3.one * -math.huge,
				}
				local structural = 0
				for _, d in ipairs(inst:GetDescendants()) do
					if d:IsA("BasePart") then
						CollapseState.partOwner[d] = st
						if d.Anchored then
							local c, h = CollapseState.aabbOf(d)
							st.bmin = st.bmin:Min(c - h)
							st.bmax = st.bmax:Max(c + h)
							if d.CanCollide then
								structural += 1
								st.minY = math.min(st.minY, c.Y - h.Y)
							end
						end
					end
				end
				st.collapsible = structural > 0 and st.minY <= CollapseState.C.FloatingMinY
				table.insert(CollapseState.structures, st)
			end
		end
	end
end

function Structures.IsStructurePart(part: Instance): boolean
	local st = CollapseState.partOwner[part]
	return st ~= nil and st.collapsible
end

-- Building the block graph (first hit)
local function newBlock(part: BasePart): Block
	local c, h = CollapseState.aabbOf(part)
	return {
		part = part,
		center = c,
		half = h,
		volume = part.Size.X * part.Size.Y * part.Size.Z,
		alive = true,
		links = {},
		cosmetics = {},
		root = false,
		supported = false,
		slender = math.min(h.X, h.Z) * 2 < CollapseState.C.MinBearingWidth,
	}
end

-- clones of `p`, sliced when it is big
local function sliceClones(p: BasePart, folder: Folder): { BasePart }
	local s = p.Size
	local sliceable = p.ClassName == "Part" and (p :: Part).Shape == Enum.PartType.Block and #p:GetChildren() == 0
	local nx, ny, nz = 1, 1, 1
	if sliceable then
		if s.Y > CollapseState.C.SliceMinSize then
			ny = math.min(CollapseState.C.MaxLayers, math.ceil(s.Y / CollapseState.C.LayerHeight))
		end
		if s.X > CollapseState.C.SliceMinSize then
			nx = 2
		end
		if s.Z > CollapseState.C.SliceMinSize then
			nz = 2
		end
	end
	local out: { BasePart } = {}
	if nx == 1 and ny == 1 and nz == 1 then
		local c = p:Clone()
		c.Parent = folder
		table.insert(out, c)
		return out
	end
	local sx, sy, sz = s.X / nx, s.Y / ny, s.Z / nz
	for ix = 1, nx do
		for iy = 1, ny do
			for iz = 1, nz do
				local c = p:Clone()
				c.Size = Vector3.new(sx, sy, sz)
				c.CFrame = p.CFrame
					* CFrame.new(-s.X / 2 + sx * (ix - 0.5), -s.Y / 2 + sy * (iy - 0.5), -s.Z / 2 + sz * (iz - 0.5))
				c.Parent = folder
				table.insert(out, c)
			end
		end
	end
	return out
end

local function hostFor(blocks: { Block }, pos: Vector3): Block?
	local best: Block? = nil
	local bestVolume = math.huge
	for _, b in ipairs(blocks) do
		if
			math.abs(pos.X - b.center.X) <= b.half.X + 1
			and math.abs(pos.Y - b.center.Y) <= b.half.Y + 1
			and math.abs(pos.Z - b.center.Z) <= b.half.Z + 1
		then
			if b.volume < bestVolume then
				best, bestVolume = b, b.volume
			end
		end
	end
	if best then
		return best
	end
	local nearest = 60
	for _, b in ipairs(blocks) do
		local d = CollapseState.distToBox(pos, b.center, b.half)
		if d < nearest then
			best, nearest = b, d
		end
	end
	return best
end

function Structures.build(st: Structure)
	st.built = true
	local folder = Instance.new("Folder")
	folder.Name = st.model.Name
	folder.Parent = CollapseState.shardRoot
	st.folder = folder

	local structural: { BasePart } = {}
	local cosmetic: { BasePart } = {}
	for _, d in ipairs(st.model:GetDescendants()) do
		if d:IsA("BasePart") and d.Anchored and d.Parent then
			if d.CanCollide then
				table.insert(structural, d)
			else
				table.insert(cosmetic, d)
			end
		end
	end

	for _, p in ipairs(structural) do
		for _, clone in ipairs(sliceClones(p, folder)) do
			clone.Anchored = true
			clone.CanQuery = true
			clone.CanTouch = false
			CollapseState.partOwner[clone] = st
			table.insert(st.blocks, newBlock(clone))
		end
		table.insert(CollapseState.originals, { part = p, parent = p.Parent :: Instance })
		p.Parent = nil
	end

	for _, p in ipairs(cosmetic) do
		local clone = p:Clone()
		clone.Anchored = true
		clone.CanQuery = false
		clone.CanTouch = false
		clone.Parent = folder
		CollapseState.partOwner[clone] = st
		local host = hostFor(st.blocks, clone.Position)
		if host then
			table.insert(host.cosmetics, clone)
		else
			table.insert(st.loose, clone)
		end
		table.insert(CollapseState.originals, { part = p, parent = p.Parent :: Instance })
		p.Parent = nil
	end

	-- touching blocks are linked
	local tol = CollapseState.C.ContactTolerance
	local blocks = st.blocks
	for i = 1, #blocks do
		local a = blocks[i]
		for j = i + 1, #blocks do
			local b = blocks[j]
			if
				math.abs(a.center.X - b.center.X) <= a.half.X + b.half.X + tol
				and math.abs(a.center.Y - b.center.Y) <= a.half.Y + b.half.Y + tol
				and math.abs(a.center.Z - b.center.Z) <= a.half.Z + b.half.Z + tol
			then
				table.insert(a.links, b)
				table.insert(b.links, a)
			end
		end
		a.root = CollapseState.bottomOf(a) <= st.minY + CollapseState.C.RootHeight
	end
end

return Structures
