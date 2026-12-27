--!strict
-- Builds the tree on a plot at the height the player has reached.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local DataService = require(script.Parent.Parent.data.DataService)
local LayerService = require(script.Parent.Parent.world.LayerService)
local TreeLooks = require(script.Parent.TreeLooks)

local TreeParts = require(script.Parent.TreeParts)
local TreeModel = require(script.Parent.TreeModel)
local PlantSpot = require(script.Parent.PlantSpot)

require(script.Parent.PineTree)

local TreeService = {}

-- Build (or rebuild) a player's tree. animType: nil | "Grow" | "Evolve" | "Plant"
function TreeService.Build(player: Player, animType: string?, animDelta: number?)
	local plot = PlotService.GetPlot(player)
	if not plot then
		return
	end
	local tier = DataService.Get(player, "TreeTier")
	plot.Tree:ClearAllChildren()
	plot:SetAttribute("TreeTier", tier)
	plot:SetAttribute("TreeLevel", DataService.Get(player, "TreeLevel") or 1) -- dive pay off someone else's tree
	if tier < 1 then
		-- no tree yet (new player): clear the attributes the climbing/fruit code reads
		plot:SetAttribute("TreeHeight", nil)
		plot:SetAttribute("TrunkBottomY", nil)
		plot:SetAttribute("TrunkRadius", nil)
		plot:SetAttribute("FillTopY", nil)
		plot:SetAttribute("TopClear", nil)
		PlantSpot.buildPlantSpot(plot, DataService.Get(player, "SeedState"))
		LayerService.UpdateCaps(plot)
		return
	end
	tier = math.clamp(tier, 1, Config.MaxTier)
	local level = math.clamp(DataService.Get(player, "TreeLevel"), 1, Config.MaxLevel)
	local center = PlotService.GetCenter(plot)
	local origin = CFrame.new(center.X, Config.PadTop, center.Z)

	local tree = TreeModel.BuildModel(tier, level, origin)
	-- REPLANT 2.0: your tree look (Golden / Crystal / Rainbow) + Replants on the label
	TreeLooks.Apply(tree, DataService.Get(player, "TreeLook"))
	TreeLooks.Stars(tree, DataService.Get(player, "Replants"))
	tree:SetAttribute("AnimType", animType or "")
	tree:SetAttribute("AnimDelta", animDelta or 0)
	tree:SetAttribute("BuiltAt", workspace:GetServerTimeNow()) -- clients only animate fresh builds

	tree.Parent = plot.Tree
	plot:SetAttribute("TreeHeight", tree:GetAttribute("Height"))
	plot:SetAttribute("TrunkBottomY", tree:GetAttribute("TrunkBottomY"))
	plot:SetAttribute("TrunkRadius", tree:GetAttribute("TrunkRadius"))
	plot:SetAttribute("FillTopY", tree:GetAttribute("FillTopY"))
	-- tree fruit spawns below the top's canopy, not hidden in the leaves (FruitService)
	local topDepth = tree:GetAttribute("TopDepth") or 0
	plot:SetAttribute("TopClear", topDepth > 0 and topDepth + 2 or nil)
	LayerService.UpdateCaps(plot) -- open the glass floors this tree now reaches
	-- (players standing on the top are carried up by their own client during the animation)
end

-- Warm the cache so the first build of each tree is fast
function TreeService.Start()
	for _, def in Config.Trees do
		TreeParts.prepare(def.Model)
	end
end

TreeService.BuildModel = TreeModel.BuildModel

return TreeService
