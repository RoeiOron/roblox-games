--!strict
-- Blocks without support fall together as one chunk and break when they land.

local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local CollapseState = require(script.Parent.CollapseState)
type Block = CollapseState.Block
type Structure = CollapseState.Structure
type Chunk = CollapseState.Chunk

local FallingChunks = {}

-- Falling
function FallingChunks.propagateSupport(st: Structure)
	local queue: { Block } = {}
	for _, b in ipairs(st.blocks) do
		b.supported = false
		if b.alive and b.root then
			b.supported = true
			table.insert(queue, b)
		end
	end
	local head = 1
	while head <= #queue do
		local b = queue[head]
		head += 1
		if not b.slender then
			for _, n in ipairs(b.links) do
				if n.alive and not n.supported then
					n.supported = true
					table.insert(queue, n)
				end
			end
		end
	end
end

local function weldTo(primary: BasePart, p: BasePart, welds: { WeldConstraint })
	local w = Instance.new("WeldConstraint")
	w.Part0 = primary
	w.Part1 = p
	w.Parent = primary
	table.insert(welds, w)
end

-- a freshly welded / unanchored assembly only exists after the next physics step: set its speed then
local function pushLater(primary: BasePart, linear: Vector3, angular: Vector3)
	primary.AssemblyLinearVelocity = linear
	primary.AssemblyAngularVelocity = angular
	task.spawn(function()
		RunService.Heartbeat:Wait()
		if primary.Parent and not primary.Anchored then
			primary.AssemblyLinearVelocity = linear
			primary.AssemblyAngularVelocity = angular
		end
	end)
end

function FallingChunks.makeChunk(comp: { Block }, tipDir: Vector3?)
	local primary = comp[1]
	for _, b in ipairs(comp) do
		if b.volume > primary.volume then
			primary = b
		end
	end
	local pp = primary.part
	local welds: { WeldConstraint } = {}
	local blocks: { BasePart } = {}
	local extras: { BasePart } = {}
	local hosts: { [BasePart]: BasePart } = {}
	for _, b in ipairs(comp) do
		b.alive = false
		if b.part ~= pp then
			weldTo(pp, b.part, welds)
		end
		table.insert(blocks, b.part)
		for _, c in ipairs(b.cosmetics) do
			c.CanCollide = false
			c.Massless = true
			hosts[c] = b.part
			weldTo(b.part, c, welds)
			table.insert(extras, c)
		end
	end
	for _, p in ipairs(blocks) do
		p.Anchored = false
	end
	for _, p in ipairs(extras) do
		p.Anchored = false
	end
	pcall(function()
		pp:SetNetworkOwner(nil)
	end)
	if tipDir then
		pushLater(pp, tipDir * CollapseState.C.TipPush, Vector3.yAxis:Cross(tipDir) * CollapseState.C.TipSpin)
	end
	table.insert(CollapseState.chunks, {
		primary = pp,
		blocks = blocks,
		extras = extras,
		hosts = hosts,
		welds = welds,
		born = os.clock(),
		maxSpeed = 0,
		epoch = CollapseState.epoch,
		stage = 1,
		breakAt = 0,
	})
end

-- final break-up: the blocks tumble apart, the windows vanish, most blocks disappear after a few seconds
local function shatter(ch: Chunk, keepLimit: number)
	local pp = ch.primary
	if not pp.Parent then
		return
	end
	local center = pp.Position
	local velocity = pp.AssemblyLinearVelocity
	local blast = Instance.new("Explosion")
	blast.Position = center
	blast.BlastPressure = 0
	blast.BlastRadius = 10
	blast.DestroyJointRadiusPercent = 0
	blast.ExplosionType = Enum.ExplosionType.NoCraters
	blast.Parent = workspace
	for _, w in ipairs(ch.welds) do
		w:Destroy()
	end
	for _, p in ipairs(ch.extras) do
		p:Destroy()
	end
	local kept = 0
	for _, p in ipairs(ch.blocks) do
		if p.Parent then
			if kept < keepLimit and CollapseState.liveShards + kept < CollapseState.C.MaxLiveShards then
				kept += 1
				local away = p.Position - center
				local dir = if away.Magnitude > 0.1 then away.Unit else Vector3.yAxis
				p.CanQuery = false
				p.AssemblyLinearVelocity = velocity * 0.35
					+ dir * (CollapseState.C.ShatterSpeed * (0.5 + CollapseState.rng:NextNumber()))
					+ Vector3.new(0, 6, 0)
				p.AssemblyAngularVelocity = Vector3.new(
					CollapseState.rng:NextNumber(-3, 3),
					CollapseState.rng:NextNumber(-3, 3),
					CollapseState.rng:NextNumber(-3, 3)
				)
				pcall(function()
					p:SetNetworkOwner(nil)
				end)
				Debris:AddItem(p, CollapseState.C.ShardDebrisSeconds + CollapseState.rng:NextNumber())
			else
				p:Destroy()
			end
		end
	end
	CollapseState.liveShards += kept
	local myEpoch = CollapseState.epoch
	task.delay(CollapseState.C.ShardDebrisSeconds + 2, function()
		if CollapseState.epoch == myEpoch then
			CollapseState.liveShards = math.max(0, CollapseState.liveShards - kept)
		end
	end)
end

-- first impact: the falling part breaks into a few big pieces (floor bands) that go on falling / tumbling
local function fracture(ch: Chunk)
	local pp = ch.primary
	if not pp.Parent then
		return
	end
	local minY = math.huge
	for _, p in ipairs(ch.blocks) do
		if p.Parent then
			minY = math.min(minY, p.Position.Y)
		end
	end
	local groups: { [number]: { BasePart } } = {}
	local groupCount = 0
	for _, p in ipairs(ch.blocks) do
		if p.Parent then
			local g = math.floor((p.Position.Y - minY) / CollapseState.C.FractureBand)
			if not groups[g] then
				groups[g] = {}
				groupCount += 1
			end
			table.insert(groups[g], p)
		end
	end
	if groupCount <= 1 then
		shatter(ch, CollapseState.C.ShatterKeepBlocks)
		return
	end
	local center = pp.Position
	local velocity = pp.AssemblyLinearVelocity
	local spin = pp.AssemblyAngularVelocity
	for _, w in ipairs(ch.welds) do
		w:Destroy()
	end
	local now = os.clock()
	for _, list in pairs(groups) do
		local primary = list[1]
		local sum = Vector3.zero
		for _, p in ipairs(list) do
			if p.Size.X * p.Size.Y * p.Size.Z > primary.Size.X * primary.Size.Y * primary.Size.Z then
				primary = p
			end
			sum += p.Position
		end
		local welds: { WeldConstraint } = {}
		local extras: { BasePart } = {}
		local hosts: { [BasePart]: BasePart } = {}
		for _, p in ipairs(list) do
			if p ~= primary then
				weldTo(primary, p, welds)
			end
		end
		for extra, host in pairs(ch.hosts) do
			if extra.Parent and host.Parent and table.find(list, host) then
				weldTo(host, extra, welds)
				table.insert(extras, extra)
				hosts[extra] = host
			end
		end
		local away = sum / #list - center
		away = Vector3.new(away.X, 0, away.Z)
		local kick = if away.Magnitude > 0.1 then away.Unit * CollapseState.C.FractureKick else Vector3.zero
		pushLater(primary, velocity + kick, spin)
		pcall(function()
			primary:SetNetworkOwner(nil)
		end)
		table.insert(CollapseState.chunks, {
			primary = primary,
			blocks = list,
			extras = extras,
			hosts = hosts,
			welds = welds,
			born = now,
			maxSpeed = 0,
			epoch = CollapseState.epoch,
			stage = 2,
			breakAt = now + CollapseState.C.FragmentSeconds * (0.7 + 0.6 * CollapseState.rng:NextNumber()),
		})
	end
	local blast = Instance.new("Explosion")
	blast.Position = center
	blast.BlastPressure = 0
	blast.BlastRadius = 14
	blast.DestroyJointRadiusPercent = 0
	blast.ExplosionType = Enum.ExplosionType.NoCraters
	blast.Parent = workspace
end

function FallingChunks.monitor()
	local now = os.clock()
	for i = #CollapseState.chunks, 1, -1 do
		local ch = CollapseState.chunks[i]
		local pp = ch.primary
		if ch.epoch ~= CollapseState.epoch or not pp.Parent then
			table.remove(CollapseState.chunks, i)
			continue
		end
		-- The speed is capped (C.MaxSpeed) so it lands on the ground instead.
		local vel = pp.AssemblyLinearVelocity
		if vel.Magnitude > CollapseState.C.MaxSpeed then
			pp.AssemblyLinearVelocity = vel.Unit * CollapseState.C.MaxSpeed
		end
		if ch.stage == 2 then
			if now >= ch.breakAt or pp.Position.Y < -80 then
				table.remove(CollapseState.chunks, i)
				shatter(ch, CollapseState.C.FragmentKeepBlocks)
			end
		else
			local speed = pp.AssemblyLinearVelocity.Magnitude
			ch.maxSpeed = math.max(ch.maxSpeed, speed)
			local age = now - ch.born
			local impact = age > 0.5
				and ch.maxSpeed > CollapseState.C.ShatterMinSpeed
				and speed < ch.maxSpeed * CollapseState.C.ShatterSpeedDrop
			if impact or age > CollapseState.C.ShatterAfter or pp.Position.Y < -80 then
				table.remove(CollapseState.chunks, i)
				fracture(ch)
			end
		end
	end
end

return FallingChunks
