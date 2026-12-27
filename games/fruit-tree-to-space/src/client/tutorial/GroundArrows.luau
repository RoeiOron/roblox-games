--!strict
-- The path of arrows on the ground, and the marker above the goal.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local GuideState = require(script.Parent.GuideState)
local PlotFinder = require(script.Parent.PlotFinder)

local GroundArrows = {}

-- Floor arrows (client-only parts)
local ARROW_COUNT = 34
local SPACING = 5
local arrowFolder = Instance.new("Folder")
arrowFolder.Name = "GuideArrows"
arrowFolder.Parent = workspace

GroundArrows.ARROW_COLOR = Color3.fromRGB(255, 225, 60)
local arrows = {}
for i = 1, ARROW_COUNT do
	-- a chevron ">" made of two thin bars
	local m = Instance.new("Model")
	local bars = {}
	for _, side in { -1, 1 } do
		local bar = Instance.new("Part")
		bar.Anchored = true
		bar.CanCollide = false
		bar.CanQuery = false
		bar.CanTouch = false
		bar.CastShadow = false
		bar.Material = Enum.Material.Neon
		bar.Color = GroundArrows.ARROW_COLOR
		bar.Size = Vector3.new(0.7, 0.2, 2.6)
		bar.Transparency = 1
		bar.Parent = m
		table.insert(bars, { part = bar, side = side })
	end
	m.Parent = arrowFolder
	arrows[i] = bars
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function floorY(pos: Vector3): number
	rayParams.FilterDescendantsInstances = { arrowFolder, player.Character }
	local hit = workspace:Raycast(pos + Vector3.new(0, 30, 0), Vector3.new(0, -60, 0), rayParams)
	return hit and hit.Position.Y or 0
end

-- Route: go out through your plot's entrance and in through the target plot's entrance
function GroundArrows.route(from: Vector3, to: Vector3): { Vector3 }
	local points = { from }
	local a, b = PlotFinder.plotIndexAt(from), PlotFinder.plotIndexAt(to)
	if a and a ~= b then
		local F = PlotFinder.plotFrame(a)
		table.insert(points, (F * CFrame.new(0, 0, -GuideState.HALF + 10)).Position)
		table.insert(points, (F * CFrame.new(0, 0, -GuideState.HALF - 8)).Position)
	end
	if b and b ~= a then
		local F = PlotFinder.plotFrame(b)
		table.insert(points, (F * CFrame.new(0, 0, -GuideState.HALF - 8)).Position)
		table.insert(points, (F * CFrame.new(0, 0, -GuideState.HALF + 10)).Position)
	end
	-- Never lead through the World Tree: if the last leg passes close to the middle,
	-- walk around the trunk on the ring between the roots and the stalls (r = 38).
	local last = points[#points]
	local function closestToCenter(p0: Vector3, p1: Vector3): number
		local a2, b2 = Vector3.new(p0.X, 0, p0.Z), Vector3.new(p1.X, 0, p1.Z)
		local ab = b2 - a2
		local t = ab.Magnitude > 0 and math.clamp(-a2:Dot(ab) / ab:Dot(ab), 0, 1) or 0
		return (a2 + ab * t).Magnitude
	end
	if closestToCenter(last, to) < 34 then
		local RING = 38
		local a0 = math.atan2(last.Z, last.X)
		local a1 = math.atan2(to.Z, to.X)
		local d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi -- shortest way around
		local steps = math.max(1, math.ceil(math.abs(d) / math.rad(25)))
		for s = 0, steps do
			local a = a0 + d * s / steps
			table.insert(points, Vector3.new(math.cos(a) * RING, 0, math.sin(a) * RING))
		end
	end
	table.insert(points, to)
	return points
end

function GroundArrows.hideArrows()
	for _, bars in arrows do
		for _, bar in bars do
			bar.part.Transparency = 1
		end
	end
end

function GroundArrows.drawArrows(points: { Vector3 }, t: number)
	-- walk along the polyline, dropping a chevron every SPACING studs (scrolling forward)
	local offset = (t * 7) % SPACING + 3
	local seg, segPos = 1, offset
	local placed = 0
	local last = points[#points]
	while placed < ARROW_COUNT and seg < #points do
		local p0, p1 = points[seg], points[seg + 1]
		local flat = Vector3.new(p1.X - p0.X, 0, p1.Z - p0.Z)
		local len = flat.Magnitude
		if segPos > len then
			segPos -= len
			seg += 1
		else
			local dir = flat.Unit
			local p = Vector3.new(p0.X, 0, p0.Z) + dir * segPos
			local remaining = (Vector3.new(last.X, 0, last.Z) - p).Magnitude
			if seg == #points - 1 and remaining < 5 then
				break -- don't draw on top of the target
			end
			placed += 1
			local y = floorY(p) + 0.25
			local base = CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(p.X, y, p.Z) + dir)
			local fade = placed > ARROW_COUNT - 6 and (placed - (ARROW_COUNT - 6)) / 6 or 0
			for _, bar in arrows[placed] do
				-- each bar is rotated ±40° so the two make a chevron pointing forward
				bar.part.CFrame = base * CFrame.Angles(0, math.rad(40 * bar.side), 0) * CFrame.new(0, 0, 0.9)
				bar.part.Transparency = 0.1 + fade * 0.8
			end
			segPos += SPACING
		end
	end
	for i = placed + 1, ARROW_COUNT do
		for _, bar in arrows[i] do
			bar.part.Transparency = 1
		end
	end
end

-- Bouncing marker above the target
GroundArrows.markerPart = Instance.new("Part")
GroundArrows.markerPart.Anchored = true
GroundArrows.markerPart.CanCollide = false
GroundArrows.markerPart.CanQuery = false
GroundArrows.markerPart.CanTouch = false
GroundArrows.markerPart.Transparency = 1
GroundArrows.markerPart.Size = Vector3.new(1, 1, 1)
GroundArrows.markerPart.Parent = arrowFolder
GroundArrows.marker = Instance.new("BillboardGui")
GroundArrows.marker.Size = UDim2.fromOffset(90, 90)
GroundArrows.marker.AlwaysOnTop = true
GroundArrows.marker.Enabled = false
GroundArrows.marker.Parent = GroundArrows.markerPart
local markerText = Instance.new("TextLabel")
markerText.Size = UDim2.fromScale(1, 1)
markerText.BackgroundTransparency = 1
markerText.FontFace = Config.FONT
markerText.TextScaled = true
markerText.TextColor3 = GroundArrows.ARROW_COLOR
markerText.TextStrokeTransparency = 0
markerText.Text = "⬇"
markerText.Parent = GroundArrows.marker

-- Goal text (under the money)
GroundArrows.guideGui = Instance.new("ScreenGui")
GroundArrows.guideGui.Name = "GuideGui"
GroundArrows.guideGui.ResetOnSpawn = false
GroundArrows.guideGui.DisplayOrder = 4 -- above the HUD and the altitude meter (3), below every window (10+)
GroundArrows.guideGui.Parent = player:WaitForChild("PlayerGui")
GroundArrows.goalLabel = Instance.new("TextLabel")
GroundArrows.goalLabel.AnchorPoint = Vector2.new(0.5, 0)
GroundArrows.goalLabel.Position = UDim2.new(0.5, 0, 0, 158) -- under the money + basket
GroundArrows.goalLabel.Size = UDim2.fromOffset(520, 40)
GroundArrows.goalLabel.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
GroundArrows.goalLabel.BackgroundTransparency = 0.25
GroundArrows.goalLabel.FontFace = Config.FONT
GroundArrows.goalLabel.TextSize = 24
GroundArrows.goalLabel.TextColor3 = GroundArrows.ARROW_COLOR
GroundArrows.goalLabel.TextStrokeTransparency = 0.3
GroundArrows.goalLabel.Visible = false
GroundArrows.goalLabel.Parent = GroundArrows.guideGui
do
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = GroundArrows.goalLabel
end

return GroundArrows
