--!strict
--[[
	BuildSellPads (builder tool, run in EDIT mode, then Save the place):
	  loadstring(game.ServerStorage.Tools.BuildSellPads.Source)().Run()

	Puts a yellow LEGO "SELL" pad in front of every Sell stall: each plot's SellStand and the
	Sell stall on the Sky / Space floors. Stepping on a pad sells your basket
	(SellPadService, server). The old "press E to sell" prompts are switched off.
	Re-runnable: old pads are removed first. Deterministic: same result every run.
]]

local CollectionService = game:GetService("CollectionService")

local Build = {}

local YELLOW = Color3.fromRGB(255, 208, 45)
local GOLD = Color3.fromRGB(200, 138, 24)
local INK = Color3.fromRGB(15, 15, 22)
local PAD = 8.6 -- top size (studs)
local GAP = 9 -- pad centre distance in front of the stall's counter

local function part(name: string, size: Vector3, cf: CFrame, color: Color3, parent: Instance): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- groundY = the floor's top; lookAt = where the stall is (the pad's front faces it)
local function buildPad(parent: Instance, at: Vector3, groundY: number, lookAt: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "SellPad"
	-- (turned 90 degrees: a Top-face SurfaceGui reads along the part's X axis, so this way
	-- "SELL" reads the right way up as you walk toward the stall)
	local cf = CFrame.lookAt(Vector3.new(at.X, groundY, at.Z), Vector3.new(lookAt.X, groundY, lookAt.Z))
		* CFrame.Angles(0, math.rad(-90), 0)
	local rim = part("Rim", Vector3.new(PAD + 1.4, 0.5, PAD + 1.4), cf * CFrame.new(0, 0.25, 0), GOLD, m)
	local top = part("Top", Vector3.new(PAD, 0.5, PAD), cf * CFrame.new(0, 0.35, 0), YELLOW, m)
	top.TopSurface = Enum.SurfaceType.Studs -- LEGO studs
	rim.CanQuery = false
	CollectionService:AddTag(top, "SellPad")
	-- "SELL" painted on top, readable while you walk onto it
	local sg = Instance.new("SurfaceGui")
	sg.Name = "Label"
	sg.Face = Enum.NormalId.Top
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	sg.Parent = top
	local icon = Instance.new("TextLabel")
	icon.BackgroundTransparency = 1
	icon.Size = UDim2.fromScale(1, 0.42)
	icon.Position = UDim2.fromScale(0, 0.1)
	icon.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	icon.TextScaled = true
	icon.Text = "💰"
	icon.Parent = sg
	local word = Instance.new("TextLabel")
	word.BackgroundTransparency = 1
	word.Size = UDim2.fromScale(0.9, 0.36)
	word.Position = UDim2.fromScale(0.05, 0.54)
	word.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
	word.TextScaled = true
	word.Text = "SELL"
	word.TextColor3 = Color3.new(1, 1, 1)
	word.Parent = sg
	local st = Instance.new("UIStroke")
	st.Color = INK
	st.Thickness = 6
	st.Parent = word
	m.PrimaryPart = top
	m.Parent = parent
	return m
end

local function groundAt(x: number, z: number, fromY: number, ignore: { Instance }): number?
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local r = workspace:Raycast(Vector3.new(x, fromY + 30, z), Vector3.new(0, -80, 0), params)
	return r and r.Position.Y or nil
end

function Build.Run()
	-- remove old pads
	for _, p in CollectionService:GetTagged("SellPad") do
		local m = p:FindFirstAncestorOfClass("Model")
		if m and m.Name == "SellPad" then
			m:Destroy()
		end
	end
	local made = 0
	-- every plot: in front of its SellStand, toward the plot centre
	for _, plot in workspace.World.Plots:GetChildren() do
		local stand = plot:FindFirstChild("SellStand")
		local prompt = stand and stand:FindFirstChild("SellPrompt", true)
		local center = plot:GetAttribute("Center")
		if prompt and prompt.Parent:IsA("BasePart") and typeof(center) == "Vector3" then
			local counter = prompt.Parent.Position
			local dir = Vector3.new(center.X - counter.X, 0, center.Z - counter.Z).Unit
			local at = counter + dir * GAP
			local y = groundAt(at.X, at.Z, counter.Y, { stand }) or 1
			buildPad(plot, at, y, counter)
			prompt.Enabled = false -- step on the pad instead of pressing E
			made += 1
		end
	end
	-- the Sky / Space floors: in front of the Sell stall, toward the middle of the floor
	for _, layer in workspace.World.Layers:GetChildren() do
		local stall = layer:FindFirstChild("Market") and layer.Market:FindFirstChild("Stall_Sell")
		local prompt = stall and stall:FindFirstChild("StallPrompt", true)
		if prompt and prompt.Parent:IsA("BasePart") then
			local counter = prompt.Parent.Position
			local dir = Vector3.new(-counter.X, 0, -counter.Z).Unit
			local at = counter + dir * GAP
			local y = groundAt(at.X, at.Z, counter.Y, { stall })
			if y then
				buildPad(stall, at, y, counter)
				prompt.Enabled = false
				made += 1
			end
		end
	end
	return made .. " sell pads built"
end

return Build
