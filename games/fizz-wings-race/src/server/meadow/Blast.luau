--!strict
-- One explosion: which blocks it breaks.

local Debris = game:GetService("Debris")

local CollapseState = require(script.Parent.CollapseState)
type Block = CollapseState.Block
type Structure = CollapseState.Structure

local Structures = require(script.Parent.Structures)
local FallingChunks = require(script.Parent.FallingChunks)
local Tipping = require(script.Parent.Tipping)

local Blast = {}

-- Blast
local function blast(st: Structure, pos: Vector3, radius: number)
	if not st.built then
		Structures.build(st)
	end
	local flyers = 0
	local destroyed = 0
	for _, b in ipairs(st.blocks) do
		if b.alive and CollapseState.distToBox(pos, b.center, b.half) <= radius then
			b.alive = false
			destroyed += 1
			local part = b.part
			if flyers < CollapseState.C.DebrisBlocks then
				flyers += 1
				local away = part.Position - pos
				local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
				part.Anchored = false
				part.CanCollide = false
				part.CanQuery = false
				part.AssemblyLinearVelocity = dir * CollapseState.C.DebrisSpeed
					+ Vector3.new(0, CollapseState.C.DebrisSpeed * 0.5, 0)
				part.AssemblyAngularVelocity = Vector3.new(
					CollapseState.rng:NextNumber(-5, 5),
					CollapseState.rng:NextNumber(-5, 5),
					CollapseState.rng:NextNumber(-5, 5)
				)
				Debris:AddItem(part, CollapseState.C.DebrisSeconds)
			else
				part:Destroy()
			end
			for _, c in ipairs(b.cosmetics) do
				c:Destroy()
			end
		end
	end
	if destroyed == 0 then
		return
	end
	for _, p in ipairs(st.loose) do
		p:Destroy()
	end
	table.clear(st.loose)

	FallingChunks.propagateSupport(st)
	-- 1) cut off: free fall
	local visited: { [Block]: boolean } = {}
	for _, b in ipairs(st.blocks) do
		if b.alive and not b.supported and not visited[b] then
			local comp: { Block } = { b }
			visited[b] = true
			local head = 1
			while head <= #comp do
				local cur = comp[head]
				head += 1
				for _, n in ipairs(cur.links) do
					if n.alive and not n.supported and not visited[n] then
						visited[n] = true
						table.insert(comp, n)
					end
				end
			end
			FallingChunks.makeChunk(comp, nil)
		end
	end
	-- 2) out of balance: topples
	local comps, dirs = Tipping.findTipping(st)
	for i, comp in ipairs(comps) do
		FallingChunks.makeChunk(comp, dirs[i])
	end
end

function Blast.Blast(position: Vector3, radius: number?)
	if not CollapseState.registered then
		Structures.register()
	end
	local r = radius or CollapseState.C.BlastRadius
	for _, st in ipairs(CollapseState.structures) do
		if
			st.collapsible
			and position.X >= st.bmin.X - r
			and position.X <= st.bmax.X + r
			and position.Y >= st.bmin.Y - r
			and position.Y <= st.bmax.Y + r
			and position.Z >= st.bmin.Z - r
			and position.Z <= st.bmax.Z + r
		then
			blast(st, position, r)
		end
	end
end

return Blast
