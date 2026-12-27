--!strict
-- Finds the player's plot, tree and nearest fruit.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)

local GuideState = require(script.Parent.GuideState)

local PlotFinder = {}

-- World positions
function PlotFinder.plotCenter(index: number): Vector3
	local a = (index - 1) / Config.MaxPlots * math.pi * 2
	return Vector3.new(math.cos(a), 0, math.sin(a)) * Config.PlotRingRadius
end

function PlotFinder.plotFrame(index: number): CFrame
	return CFrame.lookAt(PlotFinder.plotCenter(index), Vector3.zero) -- -Z = toward the market
end

function PlotFinder.plotIndexAt(pos: Vector3): number?
	for i = 1, Config.MaxPlots do
		local l = PlotFinder.plotFrame(i):PointToObjectSpace(Vector3.new(pos.X, 0, pos.Z))
		if math.abs(l.X) < GuideState.HALF and math.abs(l.Z) < GuideState.HALF then
			return i
		end
	end
	return nil
end

function PlotFinder.myPlotModel(): Model?
	local index = GuideState.attr("PlotIndex")
	return index and workspace.World.Plots:FindFirstChild("Plot" .. index) or nil
end

local function myRuntimePlot(): Model?
	local index = GuideState.attr("PlotIndex")
	local plots = workspace:FindFirstChild("SkyTreePlots")
	return index and plots and plots:FindFirstChild("Plot" .. index) or nil
end

function PlotFinder.nearestFruit(from: Vector3): Vector3?
	local plot = myRuntimePlot()
	if not plot then
		return nil
	end
	local best, bestD
	for _, folderName in { "GroundFruit", "TreeFruit" } do
		local folder = plot:FindFirstChild(folderName)
		for _, f in folder and folder:GetChildren() or {} do
			if f:IsA("BasePart") then
				-- tree fruit counts as "further" so ground fruit is suggested first
				local d = (f.Position - from).Magnitude + (folderName == "TreeFruit" and 200 or 0)
				if not bestD or d < bestD then
					best, bestD = f.Position, d
				end
			end
		end
	end
	return best
end

-- the closest fruit ON your tree (the climbing lesson after the first sell)
function PlotFinder.nearestTreeFruit(from: Vector3): Vector3?
	local plot = myRuntimePlot()
	local folder = plot and plot:FindFirstChild("TreeFruit")
	local best, bestD
	for _, f in folder and folder:GetChildren() or {} do
		if f:IsA("BasePart") then
			local d = (f.Position - from).Magnitude
			if not bestD or d < bestD then
				best, bestD = f.Position, d
			end
		end
	end
	return best
end

return PlotFinder
