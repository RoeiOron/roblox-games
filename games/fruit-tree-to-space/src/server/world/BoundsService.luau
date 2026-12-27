--!strict
--[[
	BoundsService — keeps players inside the map.

	• INVISIBLE WALLS around the edge of the Sky and Space floors (r ~344). Without them you
	  could jump off a floor and fly past the cliffs onto the background hills.
	  60 see-through blocks per floor: collide with players, ignored by the camera and raycasts.
	• SAFETY NET: once a second, anyone outside the cliff ring (r > 372) or under the map is put
	  back on their own plot. Catches anything the walls miss (glitches, flings, exploits).
	Built when the server starts (nothing extra saved in the place).
]]

local Players = game:GetService("Players")

local PlotService = require(script.Parent.Parent.plots.PlotService)

local BoundsService = {}

local RING_R = 372 -- the cliffs end around r 356; nothing playable is further out
local FLOOR_Y = -60 -- fell under the map
local WALL_H = 40
local SEGMENTS = 72

local function buildWalls()
	local folder = Instance.new("Folder")
	folder.Name = "Bounds"
	folder.Parent = workspace
	local layers = workspace.World:FindFirstChild("Layers")
	for _, layer in layers and layers:GetChildren() or {} do
		-- the floor's height = top of its "Glass" pieces
		local glass = layer:FindFirstChild("Glass") or layer
		local top = -math.huge
		for _, d in glass:GetDescendants() do
			if d:IsA("BasePart") then
				top = math.max(top, d.Position.Y + d.Size.Y / 2)
			end
		end
		if top > -math.huge then
			-- the floor is a many-sided shape (its edge is between r 330 and 345 depending on the
			-- direction), so each wall piece is placed right at the real edge, found by raycasts
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { layer }
			for i = 0, SEGMENTS - 1 do
				local a = i / SEGMENTS * math.pi * 2
				local dir = Vector3.new(math.cos(a), 0, math.sin(a))
				local edge = 0
				for r = 280, 360 do
					if workspace:Raycast(dir * r + Vector3.new(0, top + 10, 0), Vector3.new(0, -20, 0), params) then
						edge = r
					end
				end
				if edge == 0 then
					edge = 344
				end
				local wr = edge + 1.2
				local w = 2 * math.pi * wr / SEGMENTS + 4 -- overlap: no gaps to squeeze through
				local pos = Vector3.new(dir.X * wr, top + WALL_H / 2, dir.Z * wr)
				local p = Instance.new("Part")
				p.Name = layer.Name .. "EdgeWall"
				p.Size = Vector3.new(w, WALL_H, 2)
				p.CFrame = CFrame.lookAt(pos, Vector3.new(0, pos.Y, 0))
				p.Anchored = true
				p.Transparency = 1
				p.CanCollide = true
				p.CanQuery = false -- the camera doesn't bump into it
				p.CanTouch = false
				p.CastShadow = false
				p.Parent = folder
			end
		end
	end
end

local function check()
	for _, plr in Players:GetPlayers() do
		local character = plr.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local p = root.Position
			if p.Y < FLOOR_Y or Vector2.new(p.X, p.Z).Magnitude > RING_R then
				local plot = PlotService.GetPlot(plr)
				if plot then
					character:PivotTo(PlotService.SpawnCFrame(plot))
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end
	end
end

function BoundsService.Start()
	buildWalls()
	task.spawn(function()
		while true do
			task.wait(1)
			check()
		end
	end)
end

return BoundsService
