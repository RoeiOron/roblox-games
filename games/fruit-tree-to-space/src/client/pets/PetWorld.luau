--!strict
-- What the pet files share, and finding the ground under a pet.

local Players = game:GetService("Players")

local PetWorld = {}

PetWorld.folder = Instance.new("Folder")
PetWorld.folder.Name = "HelperVisuals"
PetWorld.folder.Parent = workspace

-- tuning
PetWorld.WORK_ENTER, PetWorld.WORK_LEAVE = 70, 85 -- owner's distance from their plot center (hysteresis)
PetWorld.DRAW_DIST = 320 -- helpers further than this from the camera aren't updated
PetWorld.TELEPORT_DIST = 120 -- a following helper further than this from its slot warps to it
PetWorld.SPEED = { Walk = 14, Hop = 15, Glide = 10, Climb = 14, Fly = 18 }
PetWorld.CLIMB_SPEED = 10
PetWorld.FLY_HOVER = 2.2 -- flyers float this high when "on the ground"
PetWorld.FOLLOW_FLY = 4.5 -- ...and this high while following you
PetWorld.TAU = math.pi * 2

PetWorld.rng = Random.new()

-- raycasts
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
PetWorld.trunkParams = RaycastParams.new()
PetWorld.trunkParams.FilterType = Enum.RaycastFilterType.Include

function PetWorld.refreshRayFilter()
	local list = { PetWorld.folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, name in { "RushFruit", "Bounds", "GuideArrows" } do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	local plots = workspace:FindFirstChild("SkyTreePlots")
	if plots then
		for _, plot in plots:GetChildren() do
			for _, n in { "GroundFruit", "TreeFruit", "PlacedDecor" } do
				local f = plot:FindFirstChild(n)
				if f then
					table.insert(list, f)
				end
			end
		end
	end
	groundParams.FilterDescendantsInstances = list
end

function PetWorld.groundAt(pos: Vector3): number
	local hit = workspace:Raycast(pos + Vector3.new(0, 6, 0), Vector3.new(0, -60, 0), groundParams)
	return hit and hit.Position.Y or pos.Y
end

function PetWorld.flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function PetWorld.yawFrom(v: Vector3): number -- CFrame.Angles(0, yaw, 0).LookVector points along v
	return math.atan2(-v.X, -v.Z)
end

function PetWorld.wrap(a: number): number
	return (a + math.pi) % PetWorld.TAU - math.pi
end

return PetWorld
