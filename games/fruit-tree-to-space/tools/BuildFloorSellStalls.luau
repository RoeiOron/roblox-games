--!strict
--[[
	BuildFloorSellStalls (safe to re-run): a PERSONAL Sell stall +
	yellow SELL pad for every plot on the Sky and Space floors, right next to that plot's landing
	ring around its tree.

	Each one is a copy of the plot's own Earth SellStand + SellPad, lifted straight up onto the floor
	(same spot around the tree as on the ground). The pad keeps its "SellPad" tag, so SellPadService
	sells on it like on the ground; QuickSellService's "Teleport to Sell" and Guide's
	"Basket full!" arrow use it when you're on that floor.
	Saved as World.Layers.<Sky|Space>.Rings.PlotN.SellStand / .SellPad (attributes Floor, Plot).

	Run: loadstring(game.ServerStorage.Tools.BuildFloorSellStalls.Source)().Run()   -- then save
]]

local Tool = {}

local FLOORS = { { Layer = "Sky", Floor = 2 }, { Layer = "Space", Floor = 3 } }

function Tool.Run(): string
	local Config = loadstring(game:GetService("ReplicatedStorage").SkyTree.Config.Source)()
	local out = {}
	for _, f in FLOORS do
		local layer = workspace.World.Layers:FindFirstChild(f.Layer)
		local rings = layer and layer:FindFirstChild("Rings")
		local floorY = Config.Layers[f.Floor].FloorY
		for _, plot in workspace.World.Plots:GetChildren() do
			local ring = rings and rings:FindFirstChild(plot.Name)
			local stand, pad = plot:FindFirstChild("SellStand"), plot:FindFirstChild("SellPad")
			if ring and stand and pad then
				for _, n in { "SellStand", "SellPad" } do
					local old = ring:FindFirstChild(n)
					if old then
						old:Destroy()
					end
				end
				-- the floor's surface right under the stand (the landing ring sits a bit above the glass)
				local p = stand:GetPivot().Position
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Include
				params.FilterDescendantsInstances = { layer }
				local hit = workspace:Raycast(Vector3.new(p.X, floorY + 40, p.Z), Vector3.new(0, -60, 0), params)
				local top = hit and hit.Position.Y or (floorY + 0.15)
				local lift = top - Config.PadTop -- on the ground they stand on the plot pad (PadTop)
				for _, src in { stand, pad } do
					local c = src:Clone()
					c:PivotTo(src:GetPivot() + Vector3.new(0, lift, 0))
					c:SetAttribute("Floor", f.Floor)
					c:SetAttribute("Plot", tonumber(plot.Name:match("%d+")))
					c.Parent = ring
				end
				table.insert(
					out,
					string.format("%s %s: on %s at y %.2f", f.Layer, plot.Name, hit and hit.Instance.Name or "?", top)
				)
			end
		end
	end
	return table.concat(out, "\n")
end

return Tool
