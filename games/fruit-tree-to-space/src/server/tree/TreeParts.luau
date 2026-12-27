--!strict
-- Cuts the tree model into pieces that can be stacked, and keeps them ready.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

export type Prepared = {
	trunkBottom: number,
	trunkHeight: number,
	radius: number,
	bandLo: number,
	bandHi: number,
	base: { Instance },
	aTrunk: { BasePart },
	aDecor: { Instance },
	bandTrunk: { BasePart },
	bandDecor: { Instance },
	liteTrunk: { BasePart },
	liteDecor: { Instance },
	crownTrunk: { BasePart },
	crownDecor: { Instance },
}

local TreeParts = {}

local SCALE = Config.TreeScale -- templates are scaled once at startup (wider + taller)
local BAND_START = 18 * SCALE -- band starts this far above the trunk bottom
TreeParts.BAND_HEIGHT = 60 * SCALE -- and is this tall
TreeParts.FULL_DETAIL_COPIES = 2
local LITE_CHUNK = 20 * SCALE -- merged plank pieces are about this tall

local templates = ServerStorage:WaitForChild("Trees")

-- Template preparation (once per template, cached)

-- Copy of a Block part cut to the vertical range [lo, hi] (nil if nothing is left)
function TreeParts.clipPart(p: BasePart, lo: number, hi: number): BasePart?
	local y0 = p.Position.Y - p.Size.Y / 2
	local y1 = p.Position.Y + p.Size.Y / 2
	local a, b = math.max(y0, lo), math.min(y1, hi)
	if b - a < 0.05 then
		return nil
	end
	local c = p:Clone()
	if a > y0 + 1e-3 or b < y1 - 1e-3 then
		c.Size = Vector3.new(p.Size.X, b - a, p.Size.Z)
		c.CFrame = p.CFrame.Rotation + Vector3.new(p.Position.X, (a + b) / 2, p.Position.Z)
	end
	return c
end

local function isClippable(p: Instance): boolean
	-- only upright blocks can be cut (wedges/balls are classified whole)
	return p:IsA("Part") and p.Shape == Enum.PartType.Block and math.abs(p.CFrame.UpVector.Y) > 0.999
end

function TreeParts.pivotY(inst: Instance): number
	if inst:IsA("BasePart") then
		return inst.Position.Y
	end
	return (inst :: Model):GetPivot().Y
end

-- Merge the band's planks per trunk column into a few tall pieces (lite band).
-- Only planks of the SAME color + material merge: a striped trunk (Cotton Candy's red/white
-- candy-cane rings) must keep its stripes. (Bug before: the whole merged piece took the
-- first plank's color, so high up the Candy trunk turned plain red or plain white.)
local function mergePlanks(planks: { BasePart }): { BasePart }
	local columns = {}
	for _, p in planks do
		local key = string.format(
			"%.1f|%.1f|%.2f|%.2f|%s|%s",
			p.Position.X,
			p.Position.Z,
			p.Size.X,
			p.Size.Z,
			p.Color:ToHex(),
			p.Material.Name
		)
		columns[key] = columns[key] or {}
		table.insert(columns[key], p)
	end
	local merged = {}
	for _, list in columns do
		table.sort(list, function(a, b)
			return a.Position.Y < b.Position.Y
		end)
		local startPart, y0, y1 = nil, 0, 0
		local function flush()
			if startPart then
				local c = startPart:Clone()
				c.Size = Vector3.new(startPart.Size.X, y1 - y0, startPart.Size.Z)
				c.CFrame = startPart.CFrame.Rotation
					+ Vector3.new(startPart.Position.X, (y0 + y1) / 2, startPart.Position.Z)
				table.insert(merged, c)
			end
		end
		for _, p in list do
			local b, t = p.Position.Y - p.Size.Y / 2, p.Position.Y + p.Size.Y / 2
			if startPart and t - y0 <= LITE_CHUNK and b <= y1 + 0.05 then
				y1 = math.max(y1, t)
			else
				flush()
				startPart, y0, y1 = p, b, t
			end
		end
		flush()
	end
	return merged
end
local prepared: { [string]: Prepared } = {}

function TreeParts.prepare(modelName: string): Prepared
	if prepared[modelName] then
		return prepared[modelName]
	end
	local source = templates:FindFirstChild(modelName)
	assert(source, "Missing tree template: " .. modelName)
	local t = source:Clone()
	t.WorldPivot = CFrame.new()
	t:ScaleTo(SCALE) -- scales around the pond's bottom center (the template's origin)
	-- Shrink the pond back sideways (keep its height so the trunk still sits on it)
	local k = Config.TreeBaseScale / SCALE
	for _, p in t.Base:GetDescendants() do
		if p:IsA("BasePart") then
			local cf = p.CFrame
			if math.abs(cf.UpVector.Y) > 0.99 then
				p.Size = Vector3.new(p.Size.X * k, p.Size.Y, p.Size.Z * k)
			end
			p.CFrame = cf.Rotation + Vector3.new(cf.X * k, cf.Y, cf.Z * k)
		end
	end

	local trunkBottom = source:GetAttribute("TrunkBottom") * SCALE
	local trunkTop = source:GetAttribute("TrunkTop") * SCALE

	-- Ground ornaments around the pond (the Cloud Tree's cloud puffs and rainbow, flowers,
	-- rocks...) were pushed OUTWARD and blown up by the x1.7 scale, into the stalls and the
	-- elevator. Treat them like the pond above: scaled x1.35 overall instead of x1.7
	-- (pull the position in by k AND shrink by k), so they stay on the tree's base.
	-- Only things lying on the ground that reach past ~30 studs from the trunk (Cloud Tree's
	-- puffs + rainbow, Moon Tree's craters). Branches stay: they're attached to the trunk.
	local groundLine = trunkBottom + 6 * SCALE
	local MAX_REACH = 30
	for _, m in t.Ornaments:GetChildren() do
		local bottomY, reach
		if m:IsA("BasePart") then
			bottomY = m.Position.Y - m.Size.Y / 2
			reach = Vector2.new(m.Position.X, m.Position.Z).Magnitude + math.max(m.Size.X, m.Size.Z) / 2
		elseif m:IsA("Model") then
			local cf, size = m:GetBoundingBox()
			bottomY = cf.Y - size.Y / 2
			reach = Vector2.new(cf.X, cf.Z).Magnitude + math.max(size.X, size.Z) / 2
		end
		if bottomY and bottomY < groundLine and reach > MAX_REACH and m.Name ~= "Branch" then
			if m:IsA("BasePart") then
				local cf = m.CFrame
				m.Size *= k
				m.CFrame = cf.Rotation + Vector3.new(cf.X * k, bottomY + m.Size.Y / 2, cf.Z * k)
			else
				local model = m :: Model
				model:ScaleTo(model:GetScale() * k) -- shrinks around its own pivot
				local cf, newSize = model:GetBoundingBox()
				-- move it in toward the trunk and set it back down on the ground
				local newBottom = cf.Y - newSize.Y / 2
				model:PivotTo(model:GetPivot() + Vector3.new(cf.X * (k - 1), bottomY - newBottom, cf.Z * (k - 1)))
			end
		end
	end

	local bandLo = trunkBottom + BAND_START
	local bandHi = bandLo + TreeParts.BAND_HEIGHT
	local P: Prepared = {
		trunkBottom = trunkBottom,
		trunkHeight = trunkTop - trunkBottom,
		radius = source:GetAttribute("TrunkRadius") * SCALE,
		bandLo = bandLo,
		bandHi = bandHi,
		base = { t.Base, t.Roots },
		aTrunk = {},
		aDecor = {},
		bandTrunk = {},
		bandDecor = {},
		liteTrunk = {},
		liteDecor = {},
		crownTrunk = {},
		crownDecor = {},
	}

	-- trunk planks: split exactly at the cut lines
	for _, p in t.Trunk:GetChildren() do
		if isClippable(p) then
			local a = TreeParts.clipPart(p, -math.huge, bandLo)
			local b = TreeParts.clipPart(p, bandLo, bandHi)
			local c = TreeParts.clipPart(p, bandHi, math.huge)
			if a then
				table.insert(P.aTrunk, a)
			end
			if b then
				table.insert(P.bandTrunk, b)
			end
			if c then
				table.insert(P.crownTrunk, c)
			end
		elseif p:IsA("BasePart") then
			local y = p.Position.Y
			table.insert(y < bandLo and P.aTrunk or y < bandHi and P.bandTrunk or P.crownTrunk, p)
		end
	end

	-- ornaments (branches, moss, props on the base...): whole models by their pivot height
	local bandBranches = {}
	for _, m in t.Ornaments:GetChildren() do
		local y = TreeParts.pivotY(m)
		if y < bandLo then
			table.insert(P.aDecor, m)
		elseif y < bandHi then
			table.insert(P.bandDecor, m)
			if m.Name ~= "Moss" then
				table.insert(bandBranches, m)
			end
		else
			table.insert(P.crownDecor, m)
		end
	end

	-- lite band: merged planks + every second branch, no moss
	P.liteTrunk = mergePlanks(P.bandTrunk)
	table.sort(bandBranches, function(a, b)
		return TreeParts.pivotY(a) < TreeParts.pivotY(b)
	end)
	for i, m in bandBranches do
		if i % 2 == 1 then
			table.insert(P.liteDecor, m)
		end
	end

	prepared[modelName] = P
	return P
end

-- Building

function TreeParts.setDecorGroup(inst: Instance)
	local list = inst:IsA("BasePart") and { inst } or inst:GetDescendants()
	for _, p in list do
		if p:IsA("BasePart") then
			p.CollisionGroup = "TreeDecor" -- climbers pass through branches/props
			p.Anchored = true
		end
	end
end

function TreeParts.folder(name: string, parent: Instance): Folder
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function TreeParts.placeClone(inst: Instance, shiftY: number, parent: Instance, decor: boolean)
	local c = inst:Clone()
	if c:IsA("BasePart") then
		c.CFrame += Vector3.new(0, shiftY, 0)
	else
		c:PivotTo(c:GetPivot() + Vector3.new(0, shiftY, 0))
	end
	if decor then
		TreeParts.setDecorGroup(c)
	end
	c.Parent = parent
	return c
end

return TreeParts
