--!strict
-- The level bar.

local LevelBar = {}

-- The level bar: the bar is a rounded box and the fill is a full-width rounded gradient (Inner) seen
-- through the Fill frame, which only clips it to the progress width: the left end follows the
-- outline's corners exactly, the right end of the progress is square. HudController still tweens
-- Fill.Size.
local BAR_RADIUS = 8
function LevelBar.skinLevelBar(root: Instance)
	local bar = root:WaitForChild("Bottom"):WaitForChild("LevelBar") :: Frame
	local fill = bar:WaitForChild("Fill") :: Frame
	local barCorner = bar:FindFirstChildOfClass("UICorner") or Instance.new("UICorner")
	barCorner.CornerRadius = UDim.new(0, BAR_RADIUS)
	barCorner.Parent = bar
	if fill:FindFirstChild("Inner") then
		return
	end
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundColor3 = fill.BackgroundColor3
	inner.BorderSizePixel = 0
	inner.Size = UDim2.new(0, bar.Size.X.Offset, 1, 0)
	inner.ZIndex = fill.ZIndex
	local gradient = fill:FindFirstChildOfClass("UIGradient")
	if gradient then
		gradient.Parent = inner
	end
	local oldCorner = fill:FindFirstChildOfClass("UICorner")
	if oldCorner then
		oldCorner:Destroy()
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, BAR_RADIUS)
	corner.Parent = inner
	fill.BackgroundTransparency = 1
	fill.ClipsDescendants = true
	inner.Parent = fill
end

return LevelBar
