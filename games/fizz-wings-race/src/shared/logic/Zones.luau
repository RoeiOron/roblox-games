--!strict
-- Position tests against the tagged map parts, shared by server (authority) and client (feedback).
--   Zones.OnLaunchPad(position) -> boolean    standing on / right above any LaunchPad (no shaking there)
--   Zones.InShakeZone(position) -> boolean    inside a ShakeZone-tagged part (x1.5 Fizz, x2 XP)
--   Zones.Contains(part, position, padding?) -> boolean   oriented box test

local CollectionService = game:GetService("CollectionService")

local Config = require(script.Parent.Parent.settings)

local Zones = {}

local cache: { [string]: { BasePart } } = {}

-- Live list of the parts that carry a tag (built once, kept current by the tag signals).
local function partsWithTag(tag: string): { BasePart }
	local list = cache[tag]
	if list then
		return list
	end
	local fresh: { BasePart } = {}
	cache[tag] = fresh
	for _, instance in ipairs(CollectionService:GetTagged(tag)) do
		if instance:IsA("BasePart") then
			table.insert(fresh, instance)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(instance)
		if instance:IsA("BasePart") then
			table.insert(fresh, instance)
		end
	end)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(instance)
		local index = table.find(fresh, instance :: any)
		if index then
			table.remove(fresh, index)
		end
	end)
	return fresh
end

function Zones.Contains(part: BasePart, position: Vector3, padding: number?): boolean
	local extra = padding or 0
	local local_ = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(local_.X) <= half.X + extra
		and math.abs(local_.Y) <= half.Y + extra
		and math.abs(local_.Z) <= half.Z + extra
end

function Zones.OnLaunchPad(position: Vector3): boolean
	local tolerance = Config.Shake.PadTolerance
	for _, pad in ipairs(partsWithTag(Config.Tags.LaunchPad)) do
		local local_ = pad.CFrame:PointToObjectSpace(position)
		local half = pad.Size / 2
		if
			math.abs(local_.X) <= half.X + tolerance
			and math.abs(local_.Z) <= half.Z + tolerance
			and local_.Y >= -half.Y
			and local_.Y <= half.Y + Config.Shake.PadHeight
		then
			return true
		end
	end
	return false
end

function Zones.InShakeZone(position: Vector3): boolean
	for _, zone in ipairs(partsWithTag(Config.Tags.ShakeZone)) do
		if Zones.Contains(zone, position) then
			return true
		end
	end
	return false
end

return Zones
