--!strict
-- Builds a tree at a given height.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local SkyPropService = require(script.Parent.Parent.world.SkyPropService)
local TreeTops = require(script.Parent.TreeTops)

local TreeParts = require(script.Parent.TreeParts)
local PineTree = require(script.Parent.PineTree)

local TreeModel = {}

-- Build a tree model at world `origin` (bottom-center of the pond)
function TreeModel.BuildModel(tier: number, level: number, origin: CFrame): Model
	local def = Config.Trees[tier]
	local P = TreeParts.prepare(def.Model)
	local pine = PineTree.isPine(tier)
	-- (a pine has no leafy branches: its rings replace them)
	local function keep(m: Instance): boolean
		return not (pine and m.Name == "Branch")
	end

	local H = Config.TreeHeight(tier, level)
	-- fill = length of band needed between section A and the crown
	local fill = math.max(0, H - (P.trunkHeight - TreeParts.BAND_HEIGHT))
	local fullCopies = math.floor(fill / TreeParts.BAND_HEIGHT)
	local rest = fill - fullCopies * TreeParts.BAND_HEIGHT
	local fillTop = P.bandLo + fill -- template-space y where the crown starts

	local tree = Instance.new("Model")
	tree.Name = "Tree"
	tree:SetAttribute("Tier", tier)
	tree:SetAttribute("Level", level)
	tree:SetAttribute("Height", H)
	tree:SetAttribute("TrunkRadius", P.radius)
	tree:SetAttribute("TrunkBottomY", origin.Y + P.trunkBottom)
	tree:SetAttribute("FillTopY", origin.Y + fillTop)

	-- Static base (pond + roots)
	local base = Instance.new("Model")
	base.Name = "Base"
	base.Parent = tree
	for i, g in P.base do
		local c = g:Clone()
		if i == 2 then
			TreeParts.setDecorGroup(c) -- roots: climbers slide past them
		end
		c.Parent = base
	end

	local column = Instance.new("Model")
	column.Name = "Column"
	column.Parent = tree
	local body = TreeParts.folder("Body", column)
	local bodyTrunk, bodyDecor = TreeParts.folder("Trunk", body), TreeParts.folder("Decor", body)
	local crown = TreeParts.folder("Crown", column)
	local crownTrunk, crownDecor = TreeParts.folder("Trunk", crown), TreeParts.folder("Decor", crown)

	-- A: bottom section
	for _, p in P.aTrunk do
		TreeParts.placeClone(p, 0, bodyTrunk, false)
	end
	for _, m in P.aDecor do
		if keep(m) then
			TreeParts.placeClone(m, 0, bodyDecor, true)
		end
	end

	-- BAND copies
	for c = 0, fullCopies - 1 do
		local lite = c >= TreeParts.FULL_DETAIL_COPIES
		for _, p in (lite and P.liteTrunk or P.bandTrunk) do
			TreeParts.placeClone(p, c * TreeParts.BAND_HEIGHT, bodyTrunk, false)
		end
		for _, m in (lite and P.liteDecor or P.bandDecor) do
			if keep(m) then
				TreeParts.placeClone(m, c * TreeParts.BAND_HEIGHT, bodyDecor, true)
			end
		end
	end
	-- last, partial copy (cut exactly at the fill line)
	if rest > 0.05 then
		local shift = fullCopies * TreeParts.BAND_HEIGHT
		local cut = P.bandLo + rest
		local lite = fullCopies >= TreeParts.FULL_DETAIL_COPIES
		for _, p in (lite and P.liteTrunk or P.bandTrunk) do
			local piece = TreeParts.clipPart(p, -math.huge, cut)
			if piece then
				piece.CFrame += Vector3.new(0, shift, 0)
				piece.Parent = bodyTrunk
			end
		end
		for _, m in (lite and P.liteDecor or P.bandDecor) do
			if TreeParts.pivotY(m) < cut - 3 and keep(m) then
				TreeParts.placeClone(m, shift, bodyDecor, true)
			end
		end
	end

	-- CROWN on top
	local crownShift = fillTop - P.bandHi
	for _, p in P.crownTrunk do
		TreeParts.placeClone(p, crownShift, crownTrunk, false)
	end
	for _, m in P.crownDecor do
		if keep(m) then
			TreeParts.placeClone(m, crownShift, crownDecor, true)
		end
	end

	local topY = P.trunkBottom + H
	if pine then
		PineTree.buildPine(bodyDecor, crown, tier, P.radius, P.trunkBottom, H)
	end

	-- TOP: a finished tree (Config.TreeTops.FromLevel) gets a themed canopy + topper.
	-- It goes in the Crown folder, so it rides up with the crown when the tree grows.
	local topAbove, topDepth = 0, 0
	if level >= Config.TreeTops.FromLevel and not pine then
		local top, above, depth = TreeTops.Build(def.Model, P.radius, topY, origin.Y + topY)
		if top then
			top.Parent = crown
			topAbove, topDepth = above, depth
		end
	end
	tree:SetAttribute("TopDepth", topDepth)

	-- Invisible platform on top so you can stand after climbing
	local stand = Instance.new("Part")
	stand.Name = "TopStand"
	stand.Anchored = true
	stand.Transparency = 1
	stand.Size = Vector3.new(P.radius * 2 + 2, 1, P.radius * 2 + 2)
	stand.Position = Vector3.new(0, topY + 0.5, 0)
	stand.Parent = tree

	-- Label above the tree
	local anchor = Instance.new("Part")
	anchor.Name = "LabelAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanTouch = false
	anchor.CanQuery = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Position = Vector3.new(0, topY + math.max(22, topAbove + 8), 0) -- above the tree top
	anchor.Parent = tree
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(280, 64)
	gui.MaxDistance = 900
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Config.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	-- every viewer sees their OWN units (m or ft): the client rewrites this text from the
	-- attributes below (tag "HeightText", see Units). Metric is just the default.
	local prefix = string.format("%s  ·  Lv %d\n", def.Name, level)
	label.Text = prefix .. Config.FormatHeight(H)
	label:SetAttribute("Prefix", prefix)
	label:SetAttribute("HeightStuds", H)
	CollectionService:AddTag(label, "HeightText")
	label.Parent = gui
	gui.Parent = anchor

	-- Move everything from template space (origin at 0,0,0) to the plot
	tree.WorldPivot = CFrame.new()
	tree:PivotTo(origin)

	-- Background props (birds, balloons, planets...), generated for this height
	local sky = TreeParts.folder("Sky", tree)
	SkyPropService.Generate(sky, def.Model, tier, H, origin.Position)
	return tree
end

return TreeModel
