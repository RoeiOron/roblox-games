--!strict
-- PartyLogic: who is grouped with whom in the lobby. Pure Luau, ids are strings.
-- Rules: only the leader invites; invites expire; max party size; when the leader
-- leaves, the longest-standing member takes over; a party of one dissolves.

export type Party = { id: number, leader: string, members: { string } }

local PartyLogic = {}
PartyLogic.__index = PartyLogic

export type PartyLogic = typeof(setmetatable(
	{} :: {
		maxSize: number,
		inviteTtl: number,
		nextId: number,
		parties: { [number]: Party },
		memberOf: { [string]: Party },
		invites: { [string]: { [string]: number } }, -- to -> from -> expiresAt
	},
	PartyLogic
))

function PartyLogic.new(maxSize: number, inviteTtl: number): PartyLogic
	return setmetatable({
		maxSize = maxSize,
		inviteTtl = inviteTtl,
		nextId = 1,
		parties = {},
		memberOf = {},
		invites = {},
	}, PartyLogic)
end

function PartyLogic.partyOf(self: PartyLogic, id: string): Party?
	return self.memberOf[id]
end

-- everyone who travels with `id` (just themselves when solo)
function PartyLogic.group(self: PartyLogic, id: string): { string }
	local p = self.memberOf[id]
	return if p then table.clone(p.members) else { id }
end

function PartyLogic.isLeaderOrSolo(self: PartyLogic, id: string): boolean
	local p = self.memberOf[id]
	return p == nil or p.leader == id
end

function PartyLogic.invite(self: PartyLogic, from: string, to: string, now: number): (boolean, string?)
	if from == to then
		return false, "You can't invite yourself"
	end
	local p = self.memberOf[from]
	if p and p.leader ~= from then
		return false, "Only the party leader can invite"
	end
	if p and #p.members >= self.maxSize then
		return false, "Party is full"
	end
	if p and table.find(p.members, to) then
		return false, "Already in your party"
	end
	self.invites[to] = self.invites[to] or {}
	self.invites[to][from] = now + self.inviteTtl
	return true, nil
end

local function removeMember(self: PartyLogic, id: string)
	local p = self.memberOf[id]
	if not p then
		return
	end
	self.memberOf[id] = nil
	local i = table.find(p.members, id)
	if i then
		table.remove(p.members, i)
	end
	if #p.members <= 1 then
		-- a party of one is just a solo player
		for _, m in p.members do
			self.memberOf[m] = nil
		end
		self.parties[p.id] = nil
	elseif p.leader == id then
		p.leader = p.members[1]
	end
end

function PartyLogic.accept(self: PartyLogic, to: string, from: string, now: number): (boolean, string?)
	local inv = self.invites[to]
	local expires = inv and inv[from]
	if not expires or now > expires then
		if inv then
			inv[from] = nil
		end
		return false, "That invite expired"
	end
	inv[from] = nil
	local target = self.memberOf[from]
	if target and target.leader ~= from then
		return false, "That party changed leader"
	end
	if target and #target.members >= self.maxSize then
		return false, "Party is full"
	end
	-- leave whatever party you were in
	removeMember(self, to)
	if not target then
		target = { id = self.nextId, leader = from, members = { from } }
		self.nextId += 1
		self.parties[target.id] = target
		self.memberOf[from] = target
	end
	assert(target)
	table.insert(target.members, to)
	self.memberOf[to] = target
	return true, nil
end

function PartyLogic.decline(self: PartyLogic, to: string, from: string)
	if self.invites[to] then
		self.invites[to][from] = nil
	end
end

function PartyLogic.leave(self: PartyLogic, id: string)
	removeMember(self, id)
end

-- player left the server entirely
function PartyLogic.forget(self: PartyLogic, id: string)
	removeMember(self, id)
	self.invites[id] = nil
	for _, byFrom in self.invites do
		byFrom[id] = nil
	end
end

function PartyLogic.pendingInvites(self: PartyLogic, to: string, now: number): { string }
	local out = {}
	for from, exp in self.invites[to] or {} do
		if now <= exp then
			table.insert(out, from)
		end
	end
	table.sort(out)
	return out
end

-- a group was teleported out: dissolve their party
function PartyLogic.disband(self: PartyLogic, ids: { string })
	for _, id in ids do
		self:forget(id)
	end
end

return PartyLogic
