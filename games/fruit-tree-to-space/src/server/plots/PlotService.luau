--!strict
--[[
	PlotService — builds the 6 plots and gives each player one.
	Each plot model has folders: Tree, GroundFruit, TreeFruit, and a SellStand
	with a ProximityPrompt.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local PlotService = {}

local plotsFolder: Folder
local plots = {} -- [index] = Model
local owners = {} -- [index] = Player
PlotService.GroundY = 0

local WOOD = Color3.fromRGB(105, 64, 40)

local function part(
	parent: Instance,
	name: string,
	size: Vector3,
	pos: Vector3,
	color: Color3,
	material: Enum.Material?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.Position = pos
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function buildPlot(index: number, center: Vector3): Model
	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("Index", index)
	plot:SetAttribute("OwnerId", 0)
	plot:SetAttribute("Center", center)

	local s = Config.PlotSize
	-- Ground, fence and entrance are part of Workspace.World.Plots (built once in Studio).
	-- The sign floats above the plot entrance (the side facing the market).
	local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit

	-- Owner sign: sits right on top of the gate's arch (tools/BuildPlotGates: the
	-- keystone's top is ~24 studs up). SizeOffset below lifts the board so its BOTTOM edge is here.
	local signAnchor =
		part(plot, "SignAnchor", Vector3.new(1, 1, 1), center + toMarket * (s / 2 - 2) + Vector3.new(0, 24.6, 0), WOOD)
	signAnchor.Transparency = 1
	signAnchor.CanCollide = false
	local board = Instance.new("BillboardGui")
	board.Name = "OwnerSign"
	board.Size = UDim2.fromOffset(240, 120) -- the owner's face on top, the name under it
	board.SizeOffset = Vector2.new(0, 0.5) -- the board stands ON the anchor (the arch), not around it
	board.AlwaysOnTop = false
	board.MaxDistance = 200
	-- the owner's avatar face (an rbxthumb image loads by itself: no web call). Hidden on empty plots.
	local face = Instance.new("ImageLabel")
	face.Name = "Face"
	face.AnchorPoint = Vector2.new(0.5, 0)
	face.Position = UDim2.fromScale(0.5, 0)
	face.Size = UDim2.fromOffset(66, 66)
	face.BackgroundColor3 = Color3.fromRGB(255, 215, 60)
	face.Visible = false
	face.Parent = board
	local faceCorner = Instance.new("UICorner")
	faceCorner.CornerRadius = UDim.new(0.5, 0)
	faceCorner.Parent = face
	local faceRing = Instance.new("UIStroke")
	faceRing.Color = Color3.new(1, 1, 1)
	faceRing.Thickness = 3
	faceRing.Parent = face
	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.Position = UDim2.fromOffset(0, 70)
	label.Size = UDim2.new(1, 0, 0, 50)
	label.BackgroundTransparency = 1
	label.FontFace = Config.FONT
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = "Empty Plot"
	label.Parent = board
	board.Parent = signAnchor

	for _, folderName in { "Tree", "GroundFruit", "TreeFruit" } do
		local f = Instance.new("Folder")
		f.Name = folderName
		f.Parent = plot
	end

	plot.Parent = plotsFolder
	return plot
end

function PlotService.Start()
	PlotService.GroundY = Config.GroundY

	local old = Workspace:FindFirstChild("SkyTreePlots")
	if old then
		old:Destroy()
	end
	plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "SkyTreePlots"
	plotsFolder.Parent = Workspace

	for i = 1, Config.MaxPlots do
		local angle = (i - 1) / Config.MaxPlots * math.pi * 2
		local center = Vector3.new(
			math.cos(angle) * Config.PlotRingRadius,
			PlotService.GroundY,
			math.sin(angle) * Config.PlotRingRadius
		)
		plots[i] = buildPlot(i, center)
	end
end

function PlotService.GetPlots()
	return plots
end

function PlotService.GetPlot(player: Player): Model?
	local index = player:GetAttribute("PlotIndex")
	return index and plots[index] or nil
end

function PlotService.GetOwner(plot: Model): Player?
	return owners[plot:GetAttribute("Index")]
end

function PlotService.GetCenter(plot: Model): Vector3
	return plot:GetAttribute("Center")
end

function PlotService.Assign(player: Player): Model?
	for i = 1, Config.MaxPlots do
		if not owners[i] then
			owners[i] = player
			local plot = plots[i]
			plot:SetAttribute("OwnerId", player.UserId)
			player:SetAttribute("PlotIndex", i)
			plot.SignAnchor.OwnerSign.Label.Text = player.DisplayName .. "'s Tree"
			local face = plot.SignAnchor.OwnerSign:FindFirstChild("Face")
			if face then
				face.Image = string.format("rbxthumb://type=AvatarHeadShot&id=%d&w=150&h=150", player.UserId)
				face.Visible = true
			end
			return plot
		end
	end
	warn("[PlotService] No free plot for", player.Name)
	return nil
end

function PlotService.Release(player: Player)
	for i, owner in owners do
		if owner == player then
			owners[i] = nil
			local plot = plots[i]
			plot:SetAttribute("OwnerId", 0)
			plot.SignAnchor.OwnerSign.Label.Text = "Empty Plot"
			local face = plot.SignAnchor.OwnerSign:FindFirstChild("Face")
			if face then
				face.Visible = false
				face.Image = ""
			end
			for _, folderName in { "Tree", "GroundFruit", "TreeFruit" } do
				plot[folderName]:ClearAllChildren()
			end
		end
	end
end

-- YOUR PLACE IS YOURS: the elevator, SELL pads, stalls, crate and fruit on a plot (and on that plot's
-- rings up on the floors) are for the plot's owner only.
-- Which plot does this world object belong to? Workspace.World.Plots.PlotN (stalls, elevator,
-- SELL pad), Workspace.World.Layers.<floor>.Rings.PlotN (its ring on a floor) or
-- Workspace.SkyTreePlots.PlotN (tree, fruit, crate). nil = a shared place (markets, World Tree).
function PlotService.IndexOf(inst: Instance): number?
	local p = inst
	while p and p ~= Workspace do
		local n = string.match(p.Name, "^Plot(%d+)$")
		local parent = p.Parent
		if n and parent and (parent.Name == "Plots" or parent.Name == "Rings" or parent.Name == "SkyTreePlots") then
			return tonumber(n)
		end
		p = parent
	end
	return nil
end

-- true = it's on SOMEONE ELSE's place (another plot, owned or empty); shared places never are
function PlotService.IsOthers(player: Player, inst: Instance): boolean
	local index = PlotService.IndexOf(inst)
	return index ~= nil and index ~= player:GetAttribute("PlotIndex")
end

-- Where the player appears on their plot
function PlotService.SpawnCFrame(plot: Model): CFrame
	local center = PlotService.GetCenter(plot)
	local toMarket = (Vector3.new(0, center.Y, 0) - center).Unit
	local pos = center + toMarket * (Config.PlotSize / 2 - 12) + Vector3.new(0, 5, 0)
	return CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z))
end

return PlotService
