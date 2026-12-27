--!strict
-- What the collapse files share: structures, loose chunks and box helpers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BO: any = require(ReplicatedStorage.Shared.settings.worlds.Bombs)

export type Block = {
	part: BasePart,
	center: Vector3,
	half: Vector3,
	volume: number,
	alive: boolean,
	links: { Block },
	cosmetics: { BasePart },
	root: boolean,
	supported: boolean,
	slender: boolean, -- too thin to carry anything (pilasters, trim): it hangs on its neighbours
}
export type Structure = {
	model: Model,
	collapsible: boolean,
	minY: number,
	built: boolean,
	blocks: { Block },
	loose: { BasePart },
	folder: Folder?,
	bmin: Vector3,
	bmax: Vector3,
}
export type Chunk = {
	primary: BasePart,
	blocks: { BasePart },
	extras: { BasePart },
	hosts: { [BasePart]: BasePart }, -- cosmetic -> the block it rides on
	welds: { WeldConstraint },
	born: number,
	maxSpeed: number,
	epoch: number,
	stage: number, -- 1 = a whole falling part, 2 = a fragment that breaks up on a timer
	breakAt: number,
}

local CollapseState: any = {}

CollapseState.C = BO.Collapse

CollapseState.structures = {} :: { Structure }
CollapseState.partOwner = setmetatable({}, { __mode = "k" }) :: any
CollapseState.originals = {} :: { { part: BasePart, parent: Instance } }
CollapseState.chunks = {} :: { Chunk }

CollapseState.liveShards = 0
CollapseState.epoch = 0
CollapseState.registered = false
CollapseState.rng = Random.new()

-- Geometry
function CollapseState.aabbOf(part: BasePart): (Vector3, Vector3)
	local cf, s = part.CFrame, part.Size
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	return cf.Position,
		Vector3.new(
			(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z) / 2,
			(math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z) / 2,
			(math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
		)
end

function CollapseState.distToBox(p: Vector3, c: Vector3, h: Vector3): number
	return Vector3.new(
		math.max(math.abs(p.X - c.X) - h.X, 0),
		math.max(math.abs(p.Y - c.Y) - h.Y, 0),
		math.max(math.abs(p.Z - c.Z) - h.Z, 0)
	).Magnitude
end

function CollapseState.topOf(b: Block): number
	return b.center.Y + b.half.Y
end

function CollapseState.bottomOf(b: Block): number
	return b.center.Y - b.half.Y
end

return CollapseState
