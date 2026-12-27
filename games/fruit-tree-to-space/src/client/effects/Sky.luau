--!strict
--[[
	Animates the background props made by SkyPropService (server).

	Each prop has an anchored invisible "Root" part tagged "SkyProp"; every other part is
	welded to it. We move only Root, locally, every frame. Because the motion is a pure
	function of workspace:GetServerTimeNow(), every player sees the same thing, and
	rebuilding a tree (same seed => same props) doesn't make anything jump.
]]

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "SkyProp"
local MAX_DIST = 1000 -- don't bother animating props further than this from the camera

-- root -> cached attributes (read once: they never change)
local props: { [BasePart]: any } = {}

local function add(root: Instance)
	if not root:IsA("BasePart") then
		return
	end
	local base = root:GetAttribute("BaseCF")
	if typeof(base) ~= "CFrame" then
		return
	end
	props[root] = {
		anim = root:GetAttribute("Anim"),
		base = base,
		center = root:GetAttribute("Center") or base.Position,
		amp = root:GetAttribute("Amp") or 1,
		period = root:GetAttribute("Period") or 5,
		phase = root:GetAttribute("Phase") or 0,
		ang = root:GetAttribute("AngSpeed") or 0,
	}
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(root)
	props[root] = nil
end)
for _, root in CollectionService:GetTagged(TAG) do
	add(root)
end

local function pose(d, t: number): CFrame
	local bob = Vector3.new(0, d.amp * math.sin(t * (2 * math.pi / d.period) + d.phase), 0)
	if d.anim == "Orbit" then
		-- rotate the whole base pose around the tree's vertical axis
		local c = d.center
		local spin = CFrame.new(c.X, 0, c.Z)
			* CFrame.Angles(0, (d.ang * t) % (2 * math.pi), 0)
			* CFrame.new(-c.X, 0, -c.Z)
		-- slight bank into the turn + gentle bob
		return (spin * d.base) * CFrame.Angles(0.12, 0, 0) + bob * 0.5
	elseif d.anim == "Spin" then
		return d.base * CFrame.Angles(0, (d.ang * t) % (2 * math.pi), 0) + bob
	elseif d.anim == "Tumble" then
		local a = (d.ang * t) % (2 * math.pi)
		return d.base * CFrame.Angles(a * 0.5, a, 0) + bob
	end
	-- "Bob": float up and down with a small sway
	return d.base * CFrame.Angles(0, 0, 0.06 * math.sin(t * 0.9 + d.phase)) + bob
end

RunService.RenderStepped:Connect(function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local camPos = camera.CFrame.Position
	local t = workspace:GetServerTimeNow()
	for root, d in props do
		if root.Parent == nil then
			props[root] = nil
		elseif (d.base.Position - camPos).Magnitude < MAX_DIST then
			root.CFrame = pose(d, t)
		end
	end
end)

return nil
