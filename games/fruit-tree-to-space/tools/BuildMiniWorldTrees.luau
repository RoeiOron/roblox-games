--!strict
--[[
	BuildMiniWorldTrees — decoration only: a small copy of the World Tree in the middle of
	the Sky and Space floors (Workspace.World.Layers.<Sky|Space>.Decor.MiniWorldTree).

	Only for looks. The real World Tree on the ground stays the only one that does anything
	(seed altar, Fruit Rush climbing, Tallest Trees board). The copies keep just the canopy,
	trunk, roots and fireflies: no prompts, GUIs, scripts or attributes, so no game code
	treats them as a tree (you can't climb them).

	Run in the command bar (Edit mode), then save the place:
	    require(script.Parent.BuildMiniWorldTrees).Build()
	Re-running replaces the old copies. Change SCALE / FLOORS below to resize or move them.
]]

local BuildMiniWorldTrees = {}

local SCALE = 0.2 -- the ground World Tree is 400 studs tall -> 80
local FLOORS = {
	-- Spot = the top of the floor's plaza disc, in the middle of the plaza
	{ Layer = "Sky", Spot = Vector3.new(0, 1000.4, 0), Island = Color3.fromRGB(96, 186, 76) },
	{ Layer = "Space", Spot = Vector3.new(0, 1675.4, 0), Island = Color3.fromRGB(96, 186, 76) },
}
local KEEP = { Canopy = true, Trunk = true, Roots = true, Fireflies = true }

function BuildMiniWorldTrees.Build(): string
	local source = workspace.World.WorldTree
	local report = {}
	for _, f in FLOORS do
		local decor = workspace.World.Layers[f.Layer]:FindFirstChild("Decor")
		if not decor then
			decor = Instance.new("Folder")
			decor.Name = "Decor"
			decor.Parent = workspace.World.Layers[f.Layer]
		end
		local old = decor:FindFirstChild("MiniWorldTree")
		if old then
			old:Destroy()
		end

		local m = Instance.new("Model")
		m.Name = "MiniWorldTree"
		for _, child in source:GetChildren() do
			if KEEP[child.Name] then
				child:Clone().Parent = m
			end
		end
		for _, d in m:GetDescendants() do
			if
				d:IsA("ProximityPrompt")
				or d:IsA("ClickDetector")
				or d:IsA("LuaSourceContainer")
				or d:IsA("BillboardGui")
				or d:IsA("SurfaceGui")
			then
				d:Destroy()
			end
		end
		for _, d in m:GetDescendants() do
			for name in d:GetAttributes() do
				d:SetAttribute(name, nil)
			end
		end

		-- a little grass island under it, so it looks planted on the floor
		-- (made at the big tree's size, then scaled with it: 30 studs wide, 1.2 thick)
		local island = Instance.new("Part")
		island.Name = "Island"
		island.Shape = Enum.PartType.Cylinder
		island.Size = Vector3.new(1.2 / SCALE, 30 / SCALE, 30 / SCALE)
		island.CFrame = CFrame.new(0, 0.6 / SCALE, 0) * CFrame.Angles(0, 0, math.pi / 2)
		island.Color = f.Island
		island.Material = Enum.Material.Grass
		island.Anchored = true
		island.Parent = m

		-- the ground World Tree stands on (0, 0, 0): scale around that point
		m.WorldPivot = CFrame.new(0, 0, 0)
		m:ScaleTo(SCALE)
		m:PivotTo(CFrame.new(f.Spot))

		-- trunk + roots + island are solid (you walk around it); the rest is just for looks
		local parts = 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				parts += 1
				p.Anchored = true
				local solid = p:IsDescendantOf(m.Trunk) or p:IsDescendantOf(m.Roots) or p == island
				p.CanCollide = solid and p.CanCollide
				p.CanTouch = false
				p.CanQuery = solid
			end
		end
		m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
		m.Parent = decor
		table.insert(report, string.format("%s: %d parts at %s", f.Layer, parts, tostring(f.Spot)))
	end
	return table.concat(report, "\n")
end

return BuildMiniWorldTrees
