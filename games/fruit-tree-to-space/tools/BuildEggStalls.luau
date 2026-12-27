--!strict
--[[
	BuildEggStalls — re-runnable builder for the EGG STALL on every plot.

	  require(script.Parent.BuildEggStalls).Run()   -- then SAVE the place

	It copies the plot's Sell stand (same LEGO style), puts it at the end of the stall row
	(after Sell, same spacing), recolors the awning green, renames the prompt to "EggPrompt"
	(PetsAndEggs opens the egg window for it) and puts 3 big eggs on the counter.
	Replace it any time with a hand-built stall: keep the model name "EggStall" and a
	ProximityPrompt named "EggPrompt".
]]

local Builder = {}

local RECOLOR = {
	["f5cd30"] = Color3.fromRGB(95, 205, 95), -- yellow awning -> green
	["ffc828"] = Color3.fromRGB(120, 225, 110),
	["d22823"] = Color3.fromRGB(255, 160, 210), -- red bits -> pink
}

local EGG_COLORS = { Color3.fromRGB(150, 230, 110), Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 210, 70) }

local function egg(parent: Instance, cf: CFrame, color: Color3)
	local p = Instance.new("Part")
	p.Name = "Egg"
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(1.8, 1.8, 1.8)
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Scale = Vector3.new(1, 1.3, 1) -- egg-shaped
	mesh.Parent = p
	local spots = Instance.new("Part") -- a white band so it reads as a decorated egg
	spots.Name = "Band"
	spots.Shape = Enum.PartType.Cylinder
	spots.Size = Vector3.new(0.35, 1.95, 1.95)
	spots.CFrame = cf * CFrame.Angles(0, 0, math.pi / 2)
	spots.Color = Color3.new(1, 1, 1)
	spots.Anchored = true
	spots.CanCollide = false
	spots.Parent = p
	p.Parent = parent
end

function Builder.Run()
	for _, plot in workspace.World.Plots:GetChildren() do
		local sell, styles = plot:FindFirstChild("SellStand"), plot:FindFirstChild("StyleStall")
		if sell and styles then
			local old = plot:FindFirstChild("EggStall")
			if old then
				old:Destroy()
			end
			local stall = sell:Clone()
			stall.Name = "EggStall"
			local a, b = sell:GetPivot().Position, styles:GetPivot().Position
			local dir = Vector3.new(a.X - b.X, 0, a.Z - b.Z).Unit
			stall:PivotTo(sell:GetPivot() + dir * 17)
			for _, d in stall:GetDescendants() do
				if d:IsA("BasePart") and RECOLOR[d.Color:ToHex()] then
					d.Color = RECOLOR[d.Color:ToHex()]
				elseif d:IsA("ProximityPrompt") then
					d.Name = "EggPrompt"
					d.ActionText = "Open"
					d.ObjectText = "Egg Stall"
				elseif d:IsA("TextLabel") and d.Text == "Sell" then
					d.Text = "Eggs"
					local g = d:FindFirstChildOfClass("UIGradient")
					if g then
						g.Color = ColorSequence.new(Color3.fromRGB(200, 255, 150), Color3.fromRGB(60, 190, 80))
					end
				end
			end
			-- three eggs on the counter
			local counter = stall:FindFirstChild("Counter")
			if counter then
				local top = counter.CFrame * CFrame.new(0, counter.Size.Y / 2 + 1.2, 0)
				for i, color in EGG_COLORS do
					egg(stall, top * CFrame.new((i - 2) * 2.3, 0, 0), color)
				end
			end
			stall.Parent = plot
		end
	end
	print("[BuildEggStalls] done — remember to save the place")
end

return Builder
