--!strict
-- Doors: interior doors you can click open / shut. Only doors with the Toggle attribute (set by
-- tools/v10_doors: the garage door) — the rest stay folded open so customers can always reach the
-- shelves and the toilet. Doors are built folded open against the wall (tools/v5_2_interior); shut =
-- swung back 180° about the HingePivot attribute. StartClosed doors begin shut garage door. The swing
-- goes through the shop side of the wall.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: no station here
end

local TweenService = game:GetService("TweenService")

local REACH = 12 -- studs from the door to click it
local SWING = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local doors = workspace:WaitForChild("Station"):WaitForChild("Building"):WaitForChild("InteriorDoors")

local function setup(model: Instance)
	local slab = model:FindFirstChild("Door")
	local pivotPos = model:GetAttribute("HingePivot")
	if not slab or typeof(pivotPos) ~= "Vector3" then
		return
	end
	local pivot = CFrame.new(pivotPos)
	local flip = pivot * CFrame.Angles(0, math.pi, 0) * pivot:Inverse()
	-- each part's shut pose relative to the pivot; swing angle 0 = shut, pi = folded open
	local parts: { BasePart } = {}
	local shut: { [BasePart]: CFrame } = {}
	for _, p in slab:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			shut[p] = pivot:Inverse() * (flip * p.CFrame)
		end
	end
	local function pose(a: number)
		for _, p in parts do
			p.CFrame = pivot * CFrame.Angles(0, a, 0) * shut[p]
		end
	end
	local angle = Instance.new("NumberValue")
	angle.Changed:Connect(pose)
	local open = model:GetAttribute("StartClosed") ~= true
	angle.Value = if open then math.pi else 0
	pose(angle.Value)

	local busy = false
	local function toggle()
		if busy then
			return
		end
		busy = true
		open = not open
		local tw = TweenService:Create(angle, SWING, { Value = if open then math.pi else 0 })
		tw.Completed:Connect(function()
			busy = false
		end)
		tw:Play()
	end
	for _, p in parts do
		if p.Name == "Union" or p.Name == "Interactive" then
			local cd = Instance.new("ClickDetector")
			cd.MaxActivationDistance = REACH
			cd.Parent = p
			cd.MouseClick:Connect(toggle)
		end
	end
end

for _, m in doors:GetChildren() do
	if m:GetAttribute("Toggle") then
		setup(m)
	end
end

return nil
