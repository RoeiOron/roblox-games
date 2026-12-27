--!strict
-- The crate on the plot that collects what pets earned.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local DataService = require(script.Parent.Parent.data.DataService)
local PlotService = require(script.Parent.Parent.plots.PlotService)

local PetsState = require(script.Parent.PetsState)

local Crates = {}

-- Crate (one per plot, near the stalls)
local crates: { [Model]: BasePart } = {}

function Crates.crateLabel(plot: Model)
	local crate = crates[plot]
	local owner = PlotService.GetOwner(plot)
	local label = crate and crate:FindFirstChild("Label", true)
	if not label then
		return
	end
	if not owner then
		label.Text = "📦 Helper Crate"
		return
	end
	local v, cap = DataService.Get(owner, "CrateValue"), PetsState.CrateCap(owner)
	if cap <= 0 then
		label.Text = "📦 Helper Crate\nHatch helpers at the Egg stall!"
	else
		label.Text = string.format(
			"📦 $%s / $%s%s",
			Config.Abbrev(v),
			Config.Abbrev(cap),
			v >= cap and "\nFULL! Collect it" or ""
		)
	end
end

local function collect(player: Player, plot: Model)
	if PlotService.GetOwner(plot) ~= player then
		return
	end
	local v = DataService.Get(player, "CrateValue")
	if v <= 0 then
		PetsState.say(player, "📦 The crate is empty. Your helpers are working on it!")
		return
	end
	DataService.Add(player, "Coins", v)
	DataService.Set(player, "CrateValue", 0)
	PetsState.say(player, "📦 +$" .. Config.Abbrev(v) .. " from your helpers!")
	Crates.crateLabel(plot)
end

function Crates.buildCrate(plot: Model)
	-- sits next to the Egg stall: find it in the static plot (Workspace.World.Plots.PlotN)
	local index = plot:GetAttribute("Index")
	local static = workspace.World.Plots:FindFirstChild("Plot" .. index)
	local stall = static and static:FindFirstChild("EggStall")
	local center = PlotService.GetCenter(plot)
	local cf
	if stall then
		local sell = static:FindFirstChild("SellStand")
		local dir = sell and (stall:GetPivot().Position - sell:GetPivot().Position) or Vector3.new(1, 0, 0)
		dir = Vector3.new(dir.X, 0, dir.Z).Unit
		local pos = stall:GetPivot().Position + dir * 14
		cf = CFrame.lookAt(
			Vector3.new(pos.X, Config.PadTop + 2, pos.Z),
			Vector3.new(center.X, Config.PadTop + 2, center.Z)
		)
	else
		cf = CFrame.new(center + Vector3.new(30, Config.PadTop + 2, -30))
	end
	local crate = Instance.new("Part")
	crate.Name = "HelperCrate"
	crate.Size = Vector3.new(5, 4, 5)
	crate.CFrame = cf
	crate.Anchored = true
	crate.Color = Color3.fromRGB(170, 115, 60)
	crate.Material = Enum.Material.WoodPlanks
	crate.Parent = plot
	for _, y in { -1.2, 1.2 } do -- two dark bands
		local band = Instance.new("Part")
		band.Size = Vector3.new(5.15, 0.5, 5.15)
		band.CFrame = cf * CFrame.new(0, y, 0)
		band.Anchored = true
		band.CanCollide = false
		band.Color = Color3.fromRGB(95, 60, 30)
		band.Material = Enum.Material.Wood
		band.Parent = crate
	end
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 56)
	gui.StudsOffset = Vector3.new(0, 4.5, 0)
	gui.MaxDistance = 120
	gui.Parent = crate
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.FontFace = Config.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 235, 170)
	label.TextStrokeTransparency = 0
	label.Text = "📦 Helper Crate"
	label.Parent = gui
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CratePrompt"
	prompt.ActionText = "Collect"
	prompt.ObjectText = "Helper Crate"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = crate
	prompt.Triggered:Connect(function(player)
		collect(player, plot)
	end)
	crates[plot] = crate
end

return Crates
