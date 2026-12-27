--!strict
-- The spot where a tree is planted, with its text.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local PlantSpot = {}

-- New players have no tree: a dirt mound with a prompt (PlantService handles it). seedState: 2 =
-- planted (a sapling shows). Everyone starts there now; 0 / 1 only exist in old saves for a moment
-- before PlantService moves them to 2.
local SPOT_TEXT = {
	[0] = { prompt = "Grow Tree!", hint = "✨ Press E to GROW your tree! ✨" },
	[1] = { prompt = "Grow Tree!", hint = "✨ Press E to GROW your tree! ✨" },
	[2] = { prompt = "Grow Tree!", hint = "✨ Press E to GROW your tree! ✨" },
}
function PlantSpot.buildPlantSpot(plot: Model, seedState: number)
	local center = PlotService.GetCenter(plot)
	local y = Config.PadTop
	local spot = Instance.new("Model")
	spot.Name = "PlantSpot"

	local mound = Instance.new("Part")
	mound.Name = "Mound"
	mound.Shape = Enum.PartType.Cylinder
	mound.Size = Vector3.new(1.4, 16, 16)
	mound.CFrame = CFrame.new(center.X, y + 0.5, center.Z) * CFrame.Angles(0, 0, math.pi / 2)
	mound.Color = Color3.fromRGB(112, 76, 46)
	mound.Anchored = true
	mound.Parent = spot
	local top = mound:Clone()
	top.Name = "Soil"
	top.Size = Vector3.new(1.4, 11, 11)
	top.CFrame = mound.CFrame + Vector3.new(0, 0.6, 0)
	top.Color = Color3.fromRGB(92, 60, 36)
	top.Parent = spot
	for k = 1, 10 do -- ring of pebbles
		local a = k / 10 * math.pi * 2
		local stone = Instance.new("Part")
		stone.Name = "Pebble"
		stone.Anchored = true
		stone.Size = Vector3.new(2, 1.2, 2)
		stone.CFrame = CFrame.new(center.X + math.cos(a) * 8.6, y + 0.6, center.Z + math.sin(a) * 8.6)
			* CFrame.Angles(0, a, 0)
		stone.Color = Color3.fromRGB(160, 160, 168)
		stone.Parent = spot
	end
	if seedState >= 2 then -- the sapling
		local stem = Instance.new("Part")
		stem.Name = "Sapling"
		stem.Anchored = true
		stem.Size = Vector3.new(0.7, 4, 0.7)
		stem.Position = Vector3.new(center.X, y + 3.2, center.Z)
		stem.Color = Color3.fromRGB(110, 75, 45)
		stem.Parent = spot
		for _, side in { -1, 1 } do
			local leaf = Instance.new("Part")
			leaf.Name = "Leaf"
			leaf.Anchored = true
			leaf.Size = Vector3.new(2.2, 0.35, 1.2)
			leaf.CFrame = CFrame.new(center.X + side * 1.1, y + 4.8 + (side > 0 and 0.5 or 0), center.Z)
				* CFrame.Angles(0, 0, math.rad(side * 20))
			leaf.Color = Color3.fromRGB(90, 190, 70)
			leaf.Parent = spot
		end
	end

	local text = SPOT_TEXT[math.clamp(seedState, 0, 2)]
	local promptPart = Instance.new("Part")
	promptPart.Name = "PromptPart"
	promptPart.Anchored = true
	promptPart.CanCollide = false
	promptPart.Transparency = 1
	promptPart.Size = Vector3.new(2, 2, 2)
	promptPart.Position = Vector3.new(center.X, y + 3, center.Z)
	promptPart.Parent = spot
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PlantPrompt"
	prompt.ActionText = text.prompt
	prompt.ObjectText = "Your plot"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = seedState == 2 and 0.6 or 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = promptPart

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(320, 60)
	gui.StudsOffset = Vector3.new(0, 7, 0)
	gui.MaxDistance = 150
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Config.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(190, 255, 140)
	label.TextStrokeTransparency = 0
	label.Text = text.hint
	label.Parent = gui
	-- "Press E" -> "Tap" on phones / "Press X" on Xbox (each client rewrites it: Prompts)
	game:GetService("CollectionService"):AddTag(label, "InputHint")
	gui.Parent = promptPart

	spot.Parent = plot.Tree
end

return PlantSpot
