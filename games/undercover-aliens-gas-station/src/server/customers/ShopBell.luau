--!strict
-- ShopBell: the door chime rings when a CUSTOMER (NPC) walks in; the crew never sets it off. Watches
-- customers near the front doorway (Building.DoorFrame, x ±3, front wall at z 0, shop side is z < 0)
-- and rings Markers.DoorInside.DoorBell when someone crosses from outside to inside. Walking out is
-- silent.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if require(ReplicatedStorage.Shared.logic.Mode).get() ~= "Game" then
	return nil -- lobby server: no station here
end

local RunService = game:GetService("RunService")

local HALF_WIDTH = 3.5 -- doorway half width (frame inner edge ±3.0, a little slack for wide customers)
local WALL = 0.6 -- |z| beyond this counts as clearly outside / inside
local NEAR = 8 -- only track people this close to the wall (z)
local GAP = 0.35 -- seconds between two rings, so a group walking in reads as quick dings, not a smear
local TICK = 0.1 -- seconds between checks

local station = workspace:WaitForChild("Station")
local bell = station:WaitForChild("Markers"):WaitForChild("DoorInside"):WaitForChild("DoorBell") :: Sound

local side: { [BasePart]: "in" | "out" } = {}
local lastRing = 0
local acc = 0

local function ring()
	local now = os.clock()
	if now - lastRing < GAP then
		return
	end
	lastRing = now
	-- a fresh copy each time: the ding is 2.3 s long and Play() on a sound that is still playing does
	-- nothing, so two people walking in a second apart would only get one ring
	local ding = bell:Clone()
	ding.Name = "DoorBellRing"
	ding.Parent = bell.Parent
	ding.Ended:Once(function()
		ding:Destroy()
	end)
	ding:Play()
end

local function check(root: BasePart)
	local p = root.Position
	if math.abs(p.X) > HALF_WIDTH + 2 or math.abs(p.Z) > NEAR then
		side[root] = nil -- wandered off: forget, so a teleport inside never rings
		return
	end
	local now: ("in" | "out")? = if p.Z < -WALL then "in" elseif p.Z > WALL then "out" else nil
	if not now then
		return -- standing in the doorway
	end
	if now == "in" and side[root] == "out" and math.abs(p.X) <= HALF_WIDTH then
		ring()
	end
	side[root] = now
end

RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < TICK then
		return
	end
	acc = 0
	local seen: { [BasePart]: boolean } = {}
	local function visit(model: Instance?)
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			seen[root] = true
			check(root)
		end
	end
	local customers = station:FindFirstChild("LiveCustomers")
	if customers then
		for _, m in customers:GetChildren() do
			visit(m)
		end
	end
	for root in side do
		if not seen[root] then
			side[root] = nil
		end
	end
end)

return nil
