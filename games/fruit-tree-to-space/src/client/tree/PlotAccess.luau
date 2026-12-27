--!strict
--[[
	PlotAccess: YOUR PLACE IS YOURS. The stalls (Boots, Eggs, Styles), the elevator, the
	Sell stand, the helper crate and the fruit on someone else's plot (and on their rings up on the
	Sky / Space floors) don't offer you their prompts. Shared places stay open for everyone: the
	floor markets, the World Tree, the seed altar and the ❤like on every tree. The server refuses
	them as well (LayerService: only your own elevator; SellPadService: only your own SELL pads;
	FruitService / HelperService: only your own fruit + crate). This script just keeps other plots
	from showing you buttons that aren't for you. It only ever switches prompts OFF (other scripts
	decide when your own prompts are on).
]]
local Players = game:GetService("Players")

local player = Players.LocalPlayer

-- prompts that belong to a plot's owner (LikePrompt is NOT here: anyone can like a tree)
local PERSONAL = {
	BootsPrompt = true,
	EggPrompt = true,
	StylePrompt = true,
	ElevatorPrompt = true,
	SellPrompt = true,
	CratePrompt = true,
	PickupPrompt = true,
}

-- Which plot is this on? World.Plots.PlotN, World.Layers.<floor>.Rings.PlotN or SkyTreePlots.PlotN
-- (the same rule as PlotService.IndexOf on the server). nil = a shared place.
local function plotIndexOf(inst: Instance): number?
	local node = inst
	while node and node ~= workspace do
		local parent = node.Parent
		local n = string.match(node.Name, "^Plot(%d+)$")
		if n and parent and (parent.Name == "Plots" or parent.Name == "Rings" or parent.Name == "SkyTreePlots") then
			return tonumber(n)
		end
		node = parent
	end
	return nil
end

-- wait until we know which plot is ours
local myIndex = player:GetAttribute("PlotIndex")
while not myIndex do
	player:GetAttributeChangedSignal("PlotIndex"):Wait()
	myIndex = player:GetAttribute("PlotIndex")
end

local watched: { [ProximityPrompt]: RBXScriptConnection } = {}

local function forget(prompt: ProximityPrompt)
	local c = watched[prompt]
	if c then
		c:Disconnect()
		watched[prompt] = nil
	end
end

local function lock(prompt: ProximityPrompt)
	prompt.Enabled = false
	if watched[prompt] then
		return
	end
	-- the server (or another script) may switch it back on: keep it off for us
	watched[prompt] = prompt:GetPropertyChangedSignal("Enabled"):Connect(function()
		if prompt.Enabled then
			prompt.Enabled = false
		end
	end)
	prompt.AncestryChanged:Connect(function(_, parent)
		if not parent then
			forget(prompt) -- picked, streamed out or destroyed
		end
	end)
end

local function check(d: Instance)
	if d:IsA("ProximityPrompt") and PERSONAL[d.Name] then
		local index = plotIndexOf(d)
		if index and index ~= myIndex then
			lock(d)
		end
	end
end

for _, root in { workspace:WaitForChild("World"), workspace:WaitForChild("SkyTreePlots") } do
	root.DescendantAdded:Connect(check)
	for _, d in root:GetDescendants() do
		check(d)
	end
end

return nil
