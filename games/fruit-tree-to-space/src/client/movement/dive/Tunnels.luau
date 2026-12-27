--!strict
-- Where each tunnel runs and which floors it crosses.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local D = Config.Dive

-- The tunnels (one per planted tree) + where they cross the floors
export type Tunnel = {
	plot: Model,
	axis: Vector3,
	center: Vector3,
	topY: number,
	bottomY: number,
	hue: number,
	floors: { number }, -- surface Y of every floor this tree pokes through (its portals)
}

-- The dive
export type Dive = {
	tunnel: Tunnel,
	t0: number,
	groundY: number,
	speed: number,
	lastY: number,
	facing: Vector3,
	v0: number,
	acc: number,
	vEnd: number,
	k: number, -- acceleration: speed = v0 + acc * t (up to vEnd); k = 0..1
	linear: LinearVelocity,
	align: AlignOrientation,
	att: Attachment,
	fx: { Instance },
	fov0: number,
	hum: Humanoid,
	root: BasePart,
	character: Model,
}

local Tunnels: any = {}

Tunnels.tunnelList = {} :: { Tunnel }

local floorParams = RaycastParams.new()
floorParams.FilterType = Enum.RaycastFilterType.Include
-- (only hits are cached: a floor far away may not be streamed in yet, so a miss is retried)
local surfaceCache: { [string]: number } = {}
local function floorSurface(axis: Vector3, floorY: number): number?
	local key = string.format("%d:%d:%d", math.floor(axis.X + 0.5), math.floor(axis.Z + 0.5), floorY)
	if surfaceCache[key] then
		return surfaceCache[key]
	end
	local world = workspace:FindFirstChild("World")
	local layers = world and world:FindFirstChild("Layers")
	if not layers then
		return nil
	end
	floorParams.FilterDescendantsInstances = { layers }
	local hit = workspace:Raycast(Vector3.new(axis.X, floorY + 25, axis.Z), Vector3.new(0, -50, 0), floorParams)
	if hit then
		surfaceCache[key] = hit.Position.Y
	end
	return hit and hit.Position.Y or nil
end

function Tunnels.readTunnels(): { Tunnel }
	local list = {}
	local plots = workspace:FindFirstChild("SkyTreePlots")
	for _, plot in plots and plots:GetChildren() or {} do
		local c, r = plot:GetAttribute("Center"), plot:GetAttribute("TrunkRadius")
		local b, h = plot:GetAttribute("TrunkBottomY"), plot:GetAttribute("TreeHeight")
		if typeof(c) == "Vector3" and r and b and h and h > D.MinDrop then
			local n = tonumber(plot.Name:match("%d+")) or 1
			local axis = Config.DiveTunnelAxis(c, r)
			local t: Tunnel = {
				plot = plot,
				axis = axis,
				center = Vector3.new(c.X, 0, c.Z),
				topY = b + h - 4,
				bottomY = b,
				hue = (n * 0.17) % 1,
				floors = {},
			}
			for _, L in Config.Layers do
				if L.FloorY > 0 and b + h > L.FloorY + 8 then
					local y = floorSurface(axis, L.FloorY)
					if y then
						table.insert(t.floors, y)
					end
				end
			end
			table.insert(list, t)
		end
	end
	return list
end

return Tunnels
