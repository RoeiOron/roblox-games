--!strict
-- Walks to a fruit and picks it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local remotes = ReplicatedStorage.SkyTree:WaitForChild("Remotes")
local player = Players.LocalPlayer

local ClimbFlag = require(script.Parent.Parent.hud.ClimbFlag)
local ActionBars = require(script.Parent.Parent.hud.ActionBars)
local Messages = require(script.Parent.Parent.hud.Messages)
local GoalTracker = require(script.Parent.Parent.hud.GoalTracker)
local Climbing = require(script.Parent.Climbing)

local AutoPick: any = {}

-- AUTO FETCH (tap a fruit in the tracker). Free for everyone.
--   1) walk to the trunk on the fruit's side (Humanoid:MoveTo)
--   2) grab the trunk, climb up/down + around until the fruit is in reach
--   3) ask the server to pick it up (PickupFruit) -> same checks as pressing E
AutoPick.pickupRemote = remotes:WaitForChild("PickupFruit")
local fetchStarted, lastMoveTo = 0, 0
AutoPick.fetchPickAt, AutoPick.fetchLastAsk = 0, 0 -- at the fruit: since when, and when we last asked the server

GoalTracker.startFetch = function(fruit: BasePart)
	local mystery = fruit.Parent and fruit.Parent:GetAttribute("Mystery") == true -- needs no basket room
	if not mystery and ActionBars.attr("FruitCount") >= ActionBars.attr("BagCapacity") then
		Messages.banner("🧺 Basket full! Sell your fruit first", Color3.fromRGB(255, 140, 110), 32)
		return
	end
	GoalTracker.fetchTarget = fruit
	fetchStarted = os.clock()
	lastMoveTo = 0
	AutoPick.fetchPickAt, AutoPick.fetchLastAsk = 0, 0
end

-- STUDIO TEST HOOK (like DebugMove): player attribute "DebugFetch" = true -> auto fetch the
-- highest fruit on your tree, exactly like tapping its row in the list
if RunService:IsStudio() then
	player:GetAttributeChangedSignal("DebugFetch"):Connect(function()
		if not player:GetAttribute("DebugFetch") then
			return
		end
		player:SetAttribute("DebugFetch", nil)
		local plot = GoalTracker.getPlot()
		local best: BasePart? = nil
		for _, f in plot and plot.TreeFruit:GetChildren() or {} do
			local part = f:IsA("Model") and (f.PrimaryPart or f:FindFirstChildWhichIsA("BasePart")) or f
			if
				part
				and part:IsA("BasePart")
				and f:GetAttribute("Mystery") ~= true
				and (not best or part.Position.Y > best.Position.Y)
			then
				best = part
			end
		end
		if best then
			GoalTracker.startFetch(best)
		end
	end)
end

-- AFK AUTO FARM. The "AFK Farm" chip (AutoFarm) switches it on (local player attribute "AfkOn"):
-- we keep fetching the most valuable fruit on your tree, exactly like tapping it in the list, and sell
-- as soon as the basket is full (QuickSell "Sell": the pass allows it, like Sell Anywhere). ❓ A
-- Mystery Fruit is picked FIRST. (Roblox still disconnects anyone who doesn't touch the game for 20
-- minutes.)
task.spawn(function()
	local quickSell = remotes:WaitForChild("QuickSell", 30)
	local lastSell = 0
	local mysteryTries = setmetatable({}, { __mode = "k" }) -- ❓ give up on one after 3 tries
	while true do
		task.wait(0.5)
		if
			player:GetAttribute("AfkOn") == true
			and player:GetAttribute("Pass_AutoFarm") == true
			and not GoalTracker.fetchTarget
			and os.clock() >= GoalTracker.afkPauseUntil
		then
			local count, cap = ActionBars.attr("FruitCount") or 0, ActionBars.attr("BagCapacity") or 1
			-- MYSTERY FRUIT first: it needs no basket room
			local mysteryPart: BasePart? = nil
			local plotM = GoalTracker.getPlot()
			local fruitsM = plotM and plotM:FindFirstChild("TreeFruit")
			for _, f in fruitsM and fruitsM:GetChildren() or {} do
				if f:GetAttribute("Mystery") == true and (mysteryTries[f] or 0) < 3 then
					local part = f:IsA("Model") and (f.PrimaryPart or f:FindFirstChildWhichIsA("BasePart")) or f
					if part and part:IsA("BasePart") then
						mysteryPart = part
						mysteryTries[f] = (mysteryTries[f] or 0) + 1
						break
					end
				end
			end
			if mysteryPart then
				GoalTracker.startFetch(mysteryPart)
			elseif count > 0 and count >= cap then
				if quickSell and os.clock() - lastSell > 2 then
					lastSell = os.clock()
					quickSell:FireServer("Sell")
				end
			else
				local plot = GoalTracker.getPlot()
				local fruits = plot and plot:FindFirstChild("TreeFruit")
				local best: BasePart? = nil
				local bestValue = -1
				for _, f in fruits and fruits:GetChildren() or {} do
					local part = f:IsA("Model") and (f.PrimaryPart or f:FindFirstChildWhichIsA("BasePart")) or f
					if part and part:IsA("BasePart") and f:GetAttribute("Mystery") ~= true then
						local value = f:GetAttribute("Value") or 0
						if value > bestValue then
							best, bestValue = part, value
						end
					end
				end
				if best then
					GoalTracker.startFetch(best)
				end
			end
		end
	end
end)

GoalTracker.stopFetch = function()
	local had = GoalTracker.fetchTarget ~= nil
	GoalTracker.fetchTarget = nil
	GoalTracker.clearBeam() -- (the line used to stay up after a jump / a 45 s give-up)
	if had then
		GoalTracker.rebuildTracker()
	end -- the row goes back to normal
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum and root and not ClimbFlag.climbing then
		hum:MoveTo(root.Position) -- cancel the walk
	end
end

function AutoPick.fetchValid(): boolean
	local f = GoalTracker.fetchTarget
	local inTree = f ~= nil
		and f.Parent ~= nil
		and (
			f.Parent.Name == "TreeFruit"
			or (f.Parent:IsA("Model") and f.Parent.Parent ~= nil and f.Parent.Parent.Name == "TreeFruit")
		)
	return inTree and os.clock() - fetchStarted < 45
end

-- BIG TREES (the World Tree): where is the real bark at this height + angle? Its bark is wider
-- than TrunkRadius, its root base much wider, and it narrows near the top. Rays toward the
-- trunk axis against its Bark + Roots (not the Limbs); the widest of a few rays around your
-- body, smoothed. 0 = nothing hit (then TrunkRadius is used).
local barkParams = RaycastParams.new()
barkParams.FilterType = Enum.RaycastFilterType.Include
barkParams.RespectCanCollide = true
local barkTree: Instance? = nil
local barkR, barkAt = 0, 0
function AutoPick.barkRadius(tree: Instance, pos: Vector3, outward: Vector3, tangent: Vector3): number
	if barkTree ~= tree then
		barkTree = tree
		local list = {}
		local trunk = tree:FindFirstChild("Trunk")
		for _, d in trunk and trunk:GetDescendants() or {} do
			if d:IsA("BasePart") and d.Name == "Bark" then
				table.insert(list, d)
			end
		end
		local roots = tree:FindFirstChild("Roots")
		if roots then
			table.insert(list, roots)
		end
		barkParams.FilterDescendantsInstances = list
	end
	local c = tree:GetAttribute("Center") or Vector3.zero
	local best = 0
	for _, dy in { -2.4, 0, 2.4 } do
		for _, side in { -1.3, 0, 1.3 } do
			local from = Vector3.new(c.X, pos.Y + dy, c.Z) + outward * 70 + tangent * side
			local hit = workspace:Raycast(from, -outward * 70, barkParams)
			if hit then
				local r = Vector3.new(hit.Position.X - c.X, 0, hit.Position.Z - c.Z).Magnitude
				if r > best then
					best = r
				end
			end
		end
	end
	local t = os.clock()
	if t - barkAt > 0.5 or barkR <= 0 then
		barkR = best -- (re)started climbing: don't ease from an old value
	else
		barkR += (best - barkR) * 0.3
	end
	barkAt = t
	return barkR
end

-- walking part (not climbing yet). Returns true when it handled this frame.
AutoPick.lockMsgAt = 0 -- when we last said "this floor is locked" (climbing)

-- a plot tree's roots stick out up to ~27 studs (trunk radius 11), so walking in they stopped you
-- BEFORE the grab range (radius + 7) at about half the angles: no climb. Now bumping into the roots of
-- the tree you're walking at grabs it too (roots are "TreeDecor": climbers pass through them to the
-- trunk).
local rootsParams = RaycastParams.new()
rootsParams.FilterType = Enum.RaycastFilterType.Include
function AutoPick.againstRoots(plot: Instance, root: BasePart, center: Vector3): boolean
	local holder = plot:FindFirstChild("Tree")
	local roots = holder and holder:FindFirstChild("Roots", true)
	if not roots then
		return false
	end
	local flat = Vector3.new(center.X - root.Position.X, 0, center.Z - root.Position.Z)
	if flat.Magnitude < 0.1 then
		return false
	end
	rootsParams.FilterDescendantsInstances = { roots }
	for _, dy in { -1.5, 0, 1.5 } do
		if workspace:Raycast(root.Position + Vector3.new(0, dy, 0), flat.Unit * 3.5, rootsParams) then
			return true
		end
	end
	return false
end

local fetchStuckSince = 0 -- when the fetch walk stopped moving (see fetchWalk)
function AutoPick.fetchWalk(root: BasePart, hum: Humanoid): boolean
	if not AutoPick.fetchValid() then
		GoalTracker.stopFetch()
		return false
	end
	local plot = GoalTracker.getPlot()
	local c = plot and plot:GetAttribute("Center")
	local r = plot and plot:GetAttribute("TrunkRadius")
	local b = plot and plot:GetAttribute("TrunkBottomY")
	if not (c and r and b) then
		return false
	end
	local fp = (GoalTracker.fetchTarget :: BasePart).Position
	local dir = Vector3.new(fp.X - c.X, 0, fp.Z - c.Z)
	dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(1, 0, 0)
	local toAxis = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z).Magnitude
	if (toAxis < r + 7 or (toAxis < r + 20 and AutoPick.againstRoots(plot, root, c))) and root.Position.Y > b - 3 then
		fetchStuckSince = 0
		Climbing.startClimbing(plot) -- at the trunk: grab it
	else
		if os.clock() - lastMoveTo > 0.4 then
			lastMoveTo = os.clock()
			hum:MoveTo(Vector3.new(c.X, root.Position.Y, c.Z) + dir * (r + 3))
		end
		-- the pond island around every tree is a ~2.7-stud ledge and MoveTo can't step up it: from the
		-- market side the walk stopped at its edge (24 studs out, grab range 18), so tap-a-fruit / AFK never
		-- reached the trunk. Not moving for 0.3 s while walking there = hop.
		local v = root.AssemblyLinearVelocity
		if
			Vector3.new(v.X, 0, v.Z).Magnitude < 2
			and hum.FloorMaterial ~= Enum.Material.Air
			and os.clock() - fetchStarted > 0.3
		then
			if fetchStuckSince == 0 then
				fetchStuckSince = os.clock()
			elseif os.clock() - fetchStuckSince > 0.3 then
				fetchStuckSince = 0
				hum:ChangeState(Enum.HumanoidStateType.Jumping) -- (hum.Jump is overwritten by the controls)
			end
		else
			fetchStuckSince = 0
		end
	end
	return true
end

return AutoPick
