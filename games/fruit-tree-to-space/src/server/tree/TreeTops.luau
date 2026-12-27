--!strict
-- Puts the right top on a finished tree.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local CanopyParts = require(script.Parent.CanopyParts)
type Ctx = CanopyParts.Ctx

local CanopyShapes = require(script.Parent.CanopyShapes)

local TreeTops = {}

local function seedOf(name: string): number
	local s = 0
	for i = 1, #name do
		s = (s * 31 + string.byte(name, i)) % 2147483647
	end
	return s
end

-- Build the top of a tree (template space). worldTopY = where the trunk top really is,
-- so we can stay under the next glass floor.
function TreeTops.Build(modelName: string, radius: number, topY: number, worldTopY: number): (Model?, number, number)
	local builder = CanopyShapes.BUILDERS[modelName]
	if not builder then
		return nil, 0, 0
	end
	local room = math.huge -- free height above the trunk top (next floor above it)
	for _, layer in Config.Layers do
		if layer.FloorY > worldTopY - 1 then
			room = math.min(room, layer.FloorY - 1.5 - worldTopY)
		end
	end
	if room < 6 then
		return nil, 0, 0 -- right under a floor: no room for a top
	end

	local top = Instance.new("Model")
	top.Name = "Top"
	local core = CanopyParts.newPart(
		top,
		"TopCore",
		CanopyParts.BLOCK,
		CanopyParts.V(1, 1, 1),
		CFrame.new(0, topY, 0),
		Color3.new(1, 1, 1),
		nil,
		1
	)
	top.PrimaryPart = core
	local canopyF = Instance.new("Folder")
	canopyF.Name = "Canopy"
	canopyF.Parent = top

	local ctx: Ctx = {
		top = top,
		canopyF = canopyF,
		rng = Random.new(seedOf(modelName)),
		T = topY,
		R = radius,
		room = room,
		above = 0,
		depth = 0,
		fadeInner = 0,
		fadeRX = 0,
		fadeRY = 1,
		fadeCY = 0,
		fadeTop = 0,
	}
	builder(ctx)

	top:SetAttribute("FadeInner", ctx.fadeInner)
	top:SetAttribute("FadeRX", ctx.fadeRX)
	top:SetAttribute("FadeRY", ctx.fadeRY)
	top:SetAttribute("FadeCY", ctx.fadeCY)
	top:SetAttribute("FadeTop", ctx.fadeTop)
	CollectionService:AddTag(top, "TreeTop")
	return top, ctx.above, ctx.depth
end

return TreeTops
