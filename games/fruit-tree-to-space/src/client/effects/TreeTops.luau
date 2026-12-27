--!strict
--[[
	TreeTops — client side of the tree tops (built by Main.TreeTops).

	1) SPIN: toppers tagged "TreeTopSpin" (star, crescent moon, galaxy) turn slowly around
	   the vertical axis through their SpinCore (attribute Spin = rad/s). They wait while the
	   tree's grow animation runs (the HUD moves the crown for a few seconds after a
	   build, see the tree's BuiltAt attribute), so the two never fight over the parts.
	2) FADE: when your camera is inside a top's canopy (climbing through it, or the camera
	   swinging into the leaves while you stand on top), that canopy turns see-through for
	   you only (LocalTransparencyModifier), so leaves never block your view.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local SPIN_RANGE = 1000 -- toppers further away than this don't need to turn
local FADE = 0.65 -- how see-through a canopy gets while your camera is inside it

-- 1) SPIN
local spinners: { [Model]: boolean } = {}
local function addSpinner(m: Instance)
	if m:IsA("Model") then
		spinners[m] = true
	end
end
for _, m in CollectionService:GetTagged("TreeTopSpin") do
	addSpinner(m)
end
CollectionService:GetInstanceAddedSignal("TreeTopSpin"):Connect(addSpinner)
CollectionService:GetInstanceRemovedSignal("TreeTopSpin"):Connect(function(m)
	spinners[m] = nil
end)

local function growing(m: Instance): boolean
	local tree = m:FindFirstAncestor("Tree")
	local built = tree and tree:GetAttribute("BuiltAt")
	return typeof(built) == "number" and workspace:GetServerTimeNow() - built < 4.5
end

RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local camPos = cam and cam.CFrame.Position or Vector3.zero
	for m in spinners do
		local core = m.PrimaryPart
		if core and m.Parent and (core.Position - camPos).Magnitude < SPIN_RANGE and not growing(m) then
			local pivot = m:GetPivot()
			local turn = CFrame.Angles(0, (m:GetAttribute("Spin") or 0.4) * dt, 0)
			m:PivotTo(CFrame.new(pivot.Position) * turn * pivot.Rotation)
		end
	end
end)

-- 2) FADE
local tops: { [Model]: { faded: boolean } } = {}
local function addTop(m: Instance)
	if m:IsA("Model") then
		tops[m] = { faded = false }
	end
end
for _, m in CollectionService:GetTagged("TreeTop") do
	addTop(m)
end
CollectionService:GetInstanceAddedSignal("TreeTop"):Connect(addTop)
CollectionService:GetInstanceRemovedSignal("TreeTop"):Connect(function(m)
	tops[m] = nil
end)

local function setFade(m: Model, on: boolean)
	local canopy = m:FindFirstChild("Canopy")
	if not canopy then
		return
	end
	for _, p in canopy:GetDescendants() do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = on and FADE or 0
		end
	end
end

-- Is the camera inside the canopy? (an ellipsoid around the trunk top, cut flat on top,
-- open in the middle where you stand)
local function cameraInside(m: Model, camPos: Vector3): boolean
	local core = m.PrimaryPart
	if not core then
		return false
	end
	local c = core.Position
	local r = Vector2.new(camPos.X - c.X, camPos.Z - c.Z).Magnitude
	local dy = camPos.Y - c.Y
	local rx, ry = m:GetAttribute("FadeRX") or 0, m:GetAttribute("FadeRY") or 1
	if rx <= 0 or r > rx then
		return false
	end
	local cy = m:GetAttribute("FadeCY") or 0
	return (r / rx) ^ 2 + ((dy - cy) / ry) ^ 2 <= 1
		and dy <= (m:GetAttribute("FadeTop") or 0)
		and not (r < (m:GetAttribute("FadeInner") or 0) and dy > -2.5)
end

task.spawn(function()
	while true do
		task.wait(0.12)
		local cam = workspace.CurrentCamera
		if cam then
			local camPos = cam.CFrame.Position
			for m, state in tops do
				if m.Parent then
					local inside = cameraInside(m, camPos)
					if inside ~= state.faded then
						state.faded = inside
						setFade(m, inside)
					end
				end
			end
		end
	end
end)

return nil
