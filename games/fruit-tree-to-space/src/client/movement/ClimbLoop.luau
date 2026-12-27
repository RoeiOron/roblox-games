--!strict
-- Moves the player along the trunk every frame.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local player = Players.LocalPlayer

local HudParts = require(script.Parent.Parent.hud.HudParts)
local ClimbFlag = require(script.Parent.Parent.hud.ClimbFlag)
require(script.Parent.Parent.hud.TopBar)
require(script.Parent.Parent.hud.BigButtons)
local ActionBars = require(script.Parent.Parent.hud.ActionBars)
local Messages = require(script.Parent.Parent.hud.Messages)
local GoalTracker = require(script.Parent.Parent.hud.GoalTracker)
require(script.Parent.Parent.tree.TreeAnimation)
local Climbing = require(script.Parent.Climbing)
local AutoPick = require(script.Parent.AutoPick)

RunService.Heartbeat:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and hum) or hum.Health <= 0 then
		Climbing.stopClimbing()
		Climbing.jumpRequested = false
		return
	end
	-- limp or getting up (Ragdoll): never grab a trunk.
	if character:GetAttribute("Ragdolled") or player:GetAttribute("RagdollBusy") then
		Climbing.stopClimbing()
		Climbing.jumpRequested = false
		return
	end
	local move = Climbing.moveInput(hum)
	local plots = workspace:FindFirstChild("SkyTreePlots")
	if not plots then
		return
	end

	if not ClimbFlag.climbing then
		Climbing.jumpRequested = false
		if GoalTracker.fetchTarget and AutoPick.fetchWalk(root, hum) then
			return
		end
		if move.Magnitude < 0.3 or os.clock() - Climbing.lastStop < 0.6 then
			return
		end
		if player:GetAttribute("DivingNow") then
			return
		end -- mid-dive: never grab a trunk (Dive)
		-- Close to a tree trunk and walking toward it? Then grab it.
		-- (simple geometry instead of raycasts: roots and branches can't get in the way)
		-- Every plot's tree + the World Tree (climbable for the Fruit Rush: RushService gives it
		-- the same attributes, plus GrabRange because its roots keep you further out).
		local trunks = plots:GetChildren()
		local worldTree = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("WorldTree")
		if worldTree and worldTree:GetAttribute("TrunkRadius") then
			table.insert(trunks, worldTree)
		end
		for _, plot in trunks do
			local center = plot:GetAttribute("Center")
			local radius = plot:GetAttribute("TrunkRadius")
			local bottomY = plot:GetAttribute("TrunkBottomY")
			local height = plot:GetAttribute("TreeHeight")
			if center and radius and bottomY and height then
				local toAxis = Vector3.new(center.X - root.Position.X, 0, center.Z - root.Position.Z)
				local dist = toAxis.Magnitude
				local y = root.Position.Y
				local grab = plot:GetAttribute("GrabRange") or 7
				if
					dist > 0.1
					and y > bottomY - 3
					and y < bottomY + height - 3
					and move:Dot(toAxis.Unit) > 0.5
					and (dist < radius + grab or (dist < radius + 20 and AutoPick.againstRoots(plot, root, center)))
				then
					Climbing.startClimbing(plot)
					break
				end
			end
		end
		return
	end

	-- Currently climbing
	local c = Climbing.climbPlot:GetAttribute("Center")
	local radius = Climbing.climbPlot:GetAttribute("TrunkRadius") or 6.5
	local bottomY = Climbing.climbPlot:GetAttribute("TrunkBottomY") or 0
	local topY = bottomY + (Climbing.climbPlot:GetAttribute("TreeHeight") or 0)
	local flat = Vector3.new(root.Position.X - c.X, 0, root.Position.Z - c.Z)
	local outward = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(1, 0, 0)
	local tangent = Vector3.new(0, 1, 0):Cross(outward)
	-- best boots owned (+ Rainbow pass / exclusive Golden Boots), x2 FastClimb pass, x2 timed boost
	local climbBoost = (player:GetAttribute("BoostClimbUntil") or 0) > workspace:GetServerTimeNow()
	local speed = Config.ClimbSpeed(
		ActionBars.attr("ClimbLevel"),
		ActionBars.hasPass("RainbowTrail"),
		ActionBars.hasPass("FastClimb") and ActionBars.attr("FastClimbOff") ~= 1,
		player:GetAttribute("Exclusives"),
		climbBoost,
		ActionBars.attr("Replants")
	) -- (+15% base per Replant)
	-- your own speed limit: Settings > Climb speed, 10-100 %
	speed *= math.clamp(player:GetAttribute("ClimbSpeedPct") or 100, 10, 100) / 100
	-- The World Tree is shared ground (and the Fruit Rush is a race on it): everyone climbs it
	-- at the SAME speed, always (no boots, no passes, no drinks) -> skill wins, not Robux
	local fair = Climbing.climbPlot:GetAttribute("FairClimbSpeed")
	if fair then
		speed = fair
	end
	-- Input is read RELATIVE TO THE CAMERA, exactly like the keys: W/S = up/down,
	-- A/D = around the trunk. Turning the camera never makes you slide sideways.
	local forward, right
	local debugMove = RunService:IsStudio() and player:GetAttribute("DebugMove")
	if typeof(debugMove) == "Vector3" and debugMove.Magnitude > 0 then
		forward = move:Dot(-outward) -- Studio test input (world direction)
		right = move:Dot(-tangent)
	else
		local camCF = workspace.CurrentCamera.CFrame
		local look = Vector3.new(camCF.LookVector.X, 0, camCF.LookVector.Z)
		local side = Vector3.new(camCF.RightVector.X, 0, camCF.RightVector.Z)
		local camForward = look.Magnitude > 0.01 and look.Unit or -outward
		local camRight = side.Magnitude > 0.01 and side.Unit or -tangent
		local fwdIn = move:Dot(camForward) -- +1 = W, -1 = S
		local sideIn = move:Dot(camRight) -- +1 = D, -1 = A
		if math.abs(fwdIn) < 0.3 then
			fwdIn = 0
		end
		if math.abs(sideIn) < 0.5 then
			sideIn = 0
		end -- only a clear A/D moves you around
		forward = fwdIn
		-- D moves you to the right on screen: choose the way around the trunk that matches
		right = sideIn * (camRight:Dot(-tangent) >= 0 and 1 or -1)
	end

	-- AUTO CLIMB (free toggle): goes up by itself; any S/back input still wins
	if ActionBars.autoClimb and forward == 0 then
		forward = 1
	end

	-- AUTO FETCH: steer to the tapped fruit (up/down + around the trunk), then pick it. FAST BOOTS: 1) the
	-- approach now slows down near the fruit instead of flying past it (speed ~ 8 x the distance left,
	-- never more than your climb speed), and 2) at the fruit you HOLD STILL and we ask the server again
	-- every 0.3 s until the fruit is gone (max 2 s). The server sees your character a moment late, so at
	-- high speed the first ask came "from far away" (its 14-stud check) and was refused, and the fetch had
	-- already stopped.
	if GoalTracker.fetchTarget then
		if not AutoPick.fetchValid() then
			GoalTracker.stopFetch()
		else
			local fp = (GoalTracker.fetchTarget :: BasePart).Position
			local dy = fp.Y - root.Position.Y
			local fa = math.atan2(fp.Z - c.Z, fp.X - c.X)
			local ma = math.atan2(root.Position.Z - c.Z, root.Position.X - c.X)
			local d = (fa - ma + math.pi) % (2 * math.pi) - math.pi -- shortest way around
			local arc = d * math.max(flat.Magnitude, 1) -- studs around the trunk
			local sp = math.max(speed, 1)
			forward = math.abs(dy) > 0.6 and math.clamp(dy * 8 / sp, -1, 1) or 0
			right = math.abs(arc) > 0.5 and math.clamp(arc * 8 / (sp * 0.6), -1, 1) or 0 -- +right = bigger angle
			if (fp - root.Position).Magnitude < 6.5 then
				forward, right = 0, 0 -- hold still right here
				local now = os.clock()
				if AutoPick.fetchPickAt == 0 then
					AutoPick.fetchPickAt = now
				end
				if now - AutoPick.fetchLastAsk >= 0.3 then
					AutoPick.fetchLastAsk = now
					AutoPick.pickupRemote:FireServer(GoalTracker.fetchTarget)
				end
				if now - AutoPick.fetchPickAt > 2 then
					GoalTracker.stopFetch() -- still not picked after 2 s (basket full?): stop trying
				end
			end
		end
	end

	-- LOCKED FLOORS: you can't climb into a floor you haven't unlocked, not even on a friend's tall tree
	-- (your own tree never reaches one). The climb stops a bit under it; if you get up there anyway, the
	-- server sends you back down (LayerService). (only on a tree that goes up into that floor; looks ahead
	-- one moment at your climb speed so fast boots stop in time instead of popping up through the floor)
	local nextFloor = Config.Layers[(player:GetAttribute("Layer") or 1) + 1]
	local ceiling = nextFloor and nextFloor.FloorY - 16
	if ceiling and forward > 0 and topY > ceiling and root.Position.Y + speed * 0.08 > ceiling then
		forward = 0
		if os.clock() - AutoPick.lockMsgAt > 4 then
			AutoPick.lockMsgAt = os.clock()
			Messages.banner(
				string.format("🔒 The %s floor opens with tree #%d!", nextFloor.Name, nextFloor.UnlockTier or 0),
				Color3.fromRGB(255, 235, 120),
				36
			)
		end
	end

	-- Big trees (the World Tree) have a wide root base that climbers pass through. Letting go
	-- INSIDE it makes the physics shove you out (sometimes under the floor), so near the bottom
	-- we set you down on the ground just outside the roots instead (ExitRadius / BaseTopY).
	local exitR = Climbing.climbPlot:GetAttribute("ExitRadius")
	local function setDownOutside()
		Climbing.stopClimbing()
		local spot = Vector3.new(c.X, 0, c.Z) + outward * exitR
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		local hit = workspace:Raycast(spot + Vector3.new(0, 40, 0), Vector3.new(0, -80, 0), params)
		local groundY = hit and hit.Position.Y or 0
		local y = groundY + hum.HipHeight + root.Size.Y / 2 + 0.3
		character:PivotTo(
			CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(c.X, y, c.Z) + outward * (exitR + 10))
		)
		root.AssemblyLinearVelocity = Vector3.zero
	end

	if Climbing.jumpRequested then
		Climbing.jumpRequested = false
		if exitR and root.Position.Y < (Climbing.climbPlot:GetAttribute("BaseTopY") or 0) then
			setDownOutside()
		else
			Climbing.stopClimbing(true)
		end
		return
	end
	-- Reached the top: hop onto the top of the trunk
	if root.Position.Y > topY - 1.5 and forward > 0 then
		Climbing.stopClimbing()
		-- Step onto the invisible TopStand (14x14, its top is at topY + 1).
		-- A velocity "hop" wasn't reliable (the feet clipped the edge and you fell),
		-- so we place the character on the stand directly, facing the middle.
		local standTop = topY + 1
		local spot = Vector3.new(c.X, 0, c.Z) + outward * 3
		local rootY = standTop + hum.HipHeight + root.Size.Y / 2 + 0.3
		local pos = Vector3.new(spot.X, rootY, spot.Z)
		character:PivotTo(CFrame.lookAt(pos, Vector3.new(c.X, rootY, c.Z) - outward * 10))
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end
	-- Climbed all the way down: let go (outside the roots on big trees)
	if forward < -0.3 and root.Position.Y < bottomY + 3 then
		if exitR then
			setDownOutside()
		else
			Climbing.stopClimbing()
		end
		return
	end

	local vy = forward * speed
	local vt = -right * speed * 0.6
	local desired = radius + 1.4
	if exitR then
		-- big trees (the World Tree): climb ON the real bark, not through it (its wide root base
		-- at the start used to swallow you)
		local bark = AutoPick.barkRadius(Climbing.climbPlot, root.Position, outward, tangent)
		if bark > 0 then
			desired = bark + 1.5
		end
	end
	local correction = (desired - flat.Magnitude) * (exitR and 14 or 8) -- big trees: follow the flare quickly
	Climbing.linear.VectorVelocity = Vector3.new(0, vy, 0) + tangent * vt + outward * correction
	Climbing.align.CFrame = CFrame.lookAt(Vector3.zero, -outward)
	if Climbing.climbTrack then
		Climbing.climbTrack:AdjustSpeed(math.max(math.abs(forward), math.abs(right)) > 0.1 and speed / 12 or 0)
	end
end)

player.CharacterAdded:Connect(function()
	ClimbFlag.climbing = false
	Climbing.linear = nil
	Climbing.align = nil
	Climbing.climbTrack = nil
	Climbing.climbPlot = nil
end)

HudParts.gui.Parent = player:WaitForChild("PlayerGui")

return nil
