--!strict
--[[
	PlantService — a new player's first tree: You START with your Apple Seed already planted on your
	plot (SeedState 2: a sapling). Press E at the sapling -> "Grow!" -> Apple Tree Lv1 with the big
	"Plant" animation (2 -> 3)

	SERVER-SIDE VALIDATION: every step checks the saved SeedState/TreeTier (the client
	can't skip steps), and the plant prompt only works on YOUR plot.
]]

local ProximityPromptService = game:GetService("ProximityPromptService")

local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)
local TreeService = require(script.Parent.TreeService)

local PlantService = {}
PlantService.OnPlanted = nil :: ((Player) -> ())?

local SEED_TOOL = "Apple Seed"
local notify: RemoteEvent

local function say(player: Player, text: string)
	if notify then
		notify:FireClient(player, text)
	end
end

local function removeSeedTool(player: Player)
	for _, container in { player.Backpack, player.Character } do
		local t = container and container:FindFirstChild(SEED_TOOL)
		if t then
			t:Destroy()
		end
	end
end

-- The plant spot on a plot (prompt created by TreeService when a plot has no tree)
local function onPlantPrompt(player: Player, prompt: ProximityPrompt)
	local plot = PlotService.GetPlot(player)
	if not plot or not prompt:IsDescendantOf(plot) then
		say(player, "That's not your plot!")
		return
	end
	if DataService.Get(player, "TreeTier") >= 1 then
		return
	end
	local state = DataService.Get(player, "SeedState")
	if state < 2 then
		-- an old save (seed not planted yet): it's planted now
		DataService.Set(player, "SeedState", 2)
		removeSeedTool(player)
		TreeService.Build(player) -- shows the sapling
		say(player, "🌱 Your seed is planted! Press E again to make it GROW!")
	elseif state == 2 then
		DataService.Set(player, "TreeLevel", 1)
		DataService.Set(player, "TreeTier", 1)
		DataService.Set(player, "SeedState", 3)
		-- step back so the trunk doesn't grow around you (and you get a good view)
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local center = PlotService.GetCenter(plot)
			local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
			local pos = center + toMarket * 42 + Vector3.new(0, 5, 0)
			player.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z)))
		end
		TreeService.Build(player, "Plant", 0)
		-- the tutorial bully comes next (BullyService sets this)
		if PlantService.OnPlanted then
			task.spawn(PlantService.OnPlanted, player)
		end
	end
end

function PlantService.OnCharacterAdded(player: Player)
	-- you start with your seed planted: an old save that never planted (0 = no seed, 1 = seed in
	-- hand) gets its sapling now
	if DataService.Get(player, "TreeTier") < 1 and DataService.Get(player, "SeedState") < 2 then
		DataService.Set(player, "SeedState", 2)
		removeSeedTool(player)
		TreeService.Build(player)
	end
end

-- Tutorial hints the client may mark as "seen" (anything else is ignored)
local HINTS = {
	Grow = true,
	Climb = true,
	Bag = true,
	Style = true,
	FirstSell = true,
	Gear = true,
	AutoPick = true,
	FirstEgg = true,
	Dive = true,
	TreeFruit = true,
	FavPrompt = true,
} -- FavPrompt: ComeBack

function PlantService.Start(remotes: Folder)
	notify = remotes:WaitForChild("Notify")

	local hintSeen = Instance.new("RemoteEvent")
	hintSeen.Name = "HintSeen"
	hintSeen.Parent = remotes
	hintSeen.OnServerEvent:Connect(function(player, hint)
		if typeof(hint) == "string" and HINTS[hint] then
			DataService.ListAdd(player, "SeenHints", hint)
		end
	end)

	ProximityPromptService.PromptTriggered:Connect(function(p, player)
		if p.Name == "PlantPrompt" then
			onPlantPrompt(player, p)
		end
	end)
end

return PlantService
