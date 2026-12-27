--!strict
--[[
	BuildFloorEggStalls (safe to re-run): the EGG STALLS of Eggs.

	  • Sky + Space: a copy of that floor's Sell stall (with its shopkeeper), turned -120 degrees
	    around the plaza center, named "EggStall" with attribute Floor = 2 / 3. Its prompt becomes
	    "EggPrompt" (PetsAndEggs opens that floor's eggs), the sell bits go (pad, coins, apples),
	    the awning turns pink / purple, the sign says "Sky Eggs" / "Space Eggs", and the floor's
	    3 eggs stand on the counter.
	  • Earth: the 3 plain eggs on every plot's EggStall counter become the real Earth eggs
	    (Sprout, Jungle, Rainbow), and the stall gets Floor = 1.

	Run: loadstring(game.ServerStorage.Tools.BuildFloorEggStalls.Source)().Run()   -- then save
]]

local Tool = {}

local FLOORS = {
	{
		Layer = "Sky",
		Floor = 2,
		Color = Color3.fromRGB(255, 140, 205),
		Label = "Sky Eggs",
		Object = "☁️ Sky Eggs",
		Grad = { Color3.fromRGB(255, 240, 250), Color3.fromRGB(255, 110, 200) },
	},
	{
		Layer = "Space",
		Floor = 3,
		Color = Color3.fromRGB(165, 105, 255),
		Label = "Space Eggs",
		Object = "🚀 Space Eggs",
		Grad = { Color3.fromRGB(235, 225, 255), Color3.fromRGB(150, 90, 255) },
	},
}
local EARTH_EGGS = { "SproutEgg", "JungleEgg", "RainbowEgg" }
local FLOOR_EGGS = { [2] = { "SkyEgg", "StormEgg", "SunEgg" }, [3] = { "MoonEgg", "CometEgg", "GalaxyEgg" } }
local REMOVE = { SellPad = true, Coin = true, Apple = true, FruitCrate = true }

-- a real egg model standing on `cf` (its bottom on cf), `height` studs tall, front toward `front`
local function placeEgg(parent: Instance, key: string, pos: Vector3, front: Vector3, height: number)
	local src = game.ReplicatedStorage.SkyTree.EggModels:FindFirstChild(key)
	if not src then
		warn("[BuildFloorEggStalls] no egg model for", key)
		return
	end
	local m = src:Clone()
	m.Name = "ShowEgg"
	m:SetAttribute("Egg", key)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
		end
	end
	local _, size = m:GetBoundingBox()
	m:ScaleTo(height / size.Y)
	local _, s2 = m:GetBoundingBox()
	local center = pos + Vector3.new(0, s2.Y / 2, 0)
	m:PivotTo(CFrame.lookAt(center, center + Vector3.new(front.X, 0, front.Z)))
	m.Parent = parent
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

function Tool.Run(): string
	local out = {}
	-- floor stalls
	for _, f in FLOORS do
		local layer = workspace.World.Layers:FindFirstChild(f.Layer)
		local market = layer and layer:FindFirstChild("Market")
		local sell = market and market:FindFirstChild("Stall_Sell")
		if sell then
			local old = market:FindFirstChild("EggStall")
			if old then
				old:Destroy()
			end
			local stall = sell:Clone()
			stall.Name = "EggStall"
			stall:SetAttribute("Floor", f.Floor)
			stall:PivotTo(CFrame.Angles(0, math.rad(-120), 0) * sell:GetPivot())
			local keeper = stall:FindFirstChild("Shopkeeper")
			for _, d in stall:GetDescendants() do
				if
					d.Parent
					and REMOVE[d.Name]
					and (d:IsA("BasePart") or d:IsA("Model"))
					and not (keeper and d:IsDescendantOf(keeper))
				then
					d:Destroy()
				end
			end
			for _, d in stall:GetDescendants() do
				if keeper and d:IsDescendantOf(keeper) then
					continue
				end
				if d:IsA("BasePart") and d.Color:ToHex() == "f5cd30" then
					d.Color = f.Color
				elseif d:IsA("ProximityPrompt") then
					-- (the floor's Sell prompt is switched off: selling is on the yellow SELL pad)
					d.Name = "EggPrompt"
					d.Enabled = true
					d.ActionText = "Open"
					d.ObjectText = f.Object
				elseif d:IsA("TextLabel") and d.Text == "Sell Fruit" then
					d.Text = f.Label
					local g = d:FindFirstChildOfClass("UIGradient")
					if g then
						g.Color = ColorSequence.new(f.Grad[1], f.Grad[2])
					end
				end
			end
			-- the floor's 3 eggs on the counter, facing the customers (counter side = front)
			local top = stall:FindFirstChild("CounterTop")
			local counter = stall:FindFirstChild("Counter")
			if top and counter then
				local front = keeper and flat(counter.Position - keeper:GetPivot().Position)
					or flat(counter.CFrame.LookVector)
				front = front.Magnitude > 0.01 and front.Unit or Vector3.new(0, 0, -1)
				local along = top.CFrame.RightVector
				if math.abs(along:Dot(front)) > 0.7 then
					along = top.CFrame.LookVector
				end
				for i, key in FLOOR_EGGS[f.Floor] do
					local pos = top.Position + Vector3.new(0, top.Size.Y / 2, 0) + flat(along).Unit * ((i - 2) * 4.4)
					placeEgg(stall, key, pos, front, 2.8)
				end
			end
			stall.Parent = market
			table.insert(out, string.format("%s EggStall at %s", f.Layer, tostring(stall:GetPivot().Position)))
		end
	end
	-- plot stalls: the real Earth eggs on the counter
	for _, plot in workspace.World.Plots:GetChildren() do
		local stall = plot:FindFirstChild("EggStall")
		if stall then
			stall:SetAttribute("Floor", 1)
			local spots = {}
			for _, d in stall:GetChildren() do
				if d.Name == "Egg" and d:IsA("BasePart") then
					table.insert(spots, d.Position - Vector3.new(0, d.Size.Y / 2, 0))
					d:Destroy()
				elseif d.Name == "ShowEgg" then
					table.insert(
						spots,
						d:GetBoundingBox().Position - Vector3.new(0, select(2, d:GetBoundingBox()).Y / 2, 0)
					)
					d:Destroy()
				end
			end
			local floorPart = stall:FindFirstChild("Floor")
			local counter = stall:FindFirstChild("Counter")
			local front = (counter and floorPart) and flat(counter.Position - floorPart.Position)
				or Vector3.new(0, 0, -1)
			front = front.Magnitude > 0.01 and front.Unit or Vector3.new(0, 0, -1)
			if #spots == 3 then
				-- left to right along the counter
				local right = front:Cross(Vector3.yAxis)
				table.sort(spots, function(a, b)
					return a:Dot(right) < b:Dot(right)
				end)
				for i, key in EARTH_EGGS do
					placeEgg(stall, key, spots[i], front, 2.3)
				end
			end
			table.insert(out, plot.Name .. " eggs: " .. #spots)
		end
	end
	return table.concat(out, "\n")
end

return Tool
