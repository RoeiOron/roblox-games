--!strict
-- The training dummies: building, placing and walking them.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)

local Dummies = {}

-- gray dummies
function Dummies.buildTemplate(): Model?
	local ok, model = pcall(function()
		local desc = Instance.new("HumanoidDescription")
		local c = RC.Dummies.Color
		desc.HeadColor = c
		desc.TorsoColor = c
		desc.LeftArmColor = c
		desc.RightArmColor = c
		desc.LeftLegColor = c
		desc.RightLegColor = c
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[Ragdoll] couldn't build the dummy:", model)
		return nil
	end
	model.Name = "Dummy"
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("Decal") and d.Name == "face" then
			d.Transparency = 0.35 -- a faint face: a crash-test dummy, not a person
		end
	end
	local hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.WalkSpeed = RC.Dummies.WalkSpeed
	hum.MaxHealth = 100
	hum.Health = 100
	model:SetAttribute("IsDummy", true)
	local bc = model:FindFirstChildOfClass("BodyColors")
	if bc then
		bc:Destroy() -- (the parts keep their gray; bruises paint part.Color)
	end
	BodyControl.Prepare(model)
	return model
end

local function ringPoint(angle: number): Vector3
	local D = RC.Dummies
	local r = D.RingMin + math.random() * (D.RingMax - D.RingMin)
	return RagdollState.wtCenter + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
end

local WALK_ANIM = "rbxassetid://507777826" -- Roblox's default R15 walk
local IDLE_ANIM = "rbxassetid://507766388" -- Roblox's default R15 idle

function Dummies.spawnDummy(i: number): Model?
	if not RagdollState.template then
		return nil
	end
	local d = RagdollState.template:Clone()
	local angle = (i / RagdollState.DUMMY_COUNT) * math.pi * 2 + math.random() * 0.4
	d:SetAttribute("Angle", angle)
	local p = ringPoint(angle)
	d:PivotTo(CFrame.new(p.X, RagdollState.groundY + 3.2, p.Z) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	d.Parent = RagdollState.dummyFolder
	BodyControl.setOwner(d, nil)
	local hum = d:FindFirstChildOfClass("Humanoid") :: Humanoid
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local walk = Instance.new("Animation")
	walk.AnimationId = WALK_ANIM
	local idle = Instance.new("Animation")
	idle.AnimationId = IDLE_ANIM
	local okW, walkTrack = pcall(animator.LoadAnimation, animator, walk)
	local okI, idleTrack = pcall(animator.LoadAnimation, animator, idle)
	if okI and idleTrack then
		idleTrack.Looped = true
		idleTrack:Play()
		RagdollState.idleTracks[d] = idleTrack
	end
	hum.Running:Connect(function(speed)
		if not (okW and walkTrack) then
			return
		end
		-- (Stage 4, DummyBrain sets "Gait") a hurt leg = a limp, a wrecked one = crawling
		local gait = d:GetAttribute("Gait")
		for _, g in { "Limp", "Crawl", "Hop" } do
			local gt = BodyControl.track(d, g)
			if gt then
				if
					g == gait
					and not BodyControl.isRagdolled(d)
					and not d:GetAttribute("GettingUp")
					and (speed > 0.5 or g == "Crawl")
				then
					if not gt.IsPlaying then
						gt.Looped = true
						gt.Priority = Enum.AnimationPriority.Movement
						gt:Play(0.2)
					end
					gt:AdjustSpeed(speed > 0.5 and 1 or 0)
				elseif gt.IsPlaying then
					gt:Stop(0.2)
				end
			end
		end
		if gait then
			if walkTrack.IsPlaying then
				walkTrack:Stop(0.2)
			end
			return
		end
		if speed > 0.5 and not BodyControl.isRagdolled(d) and not d:GetAttribute("GettingUp") then
			if not walkTrack.IsPlaying then
				walkTrack.Looped = true
				walkTrack:Play(0.2)
			end
		elseif walkTrack.IsPlaying then
			walkTrack:Stop(0.2)
		end
	end)
	-- a player slamming into a dummy knocks it over; a flying dummy thuds where it lands
	local lastBump, lastThud = 0, 0
	for _, part in BodyControl.bodyParts(d) do
		part.Touched:Connect(function(hit)
			if hit:IsDescendantOf(d) then
				return
			end
			if BodyControl.isRagdolled(d) then
				local v = part.AssemblyLinearVelocity.Magnitude
				if v > 16 and os.clock() - lastThud > 0.14 then
					lastThud = os.clock()
					BodyControl.sfx(d, RC.Sfx.Thud, math.clamp(v / 70, 0.2, 0.9), part)
				end
				return
			end
			if os.clock() - lastBump < 0.4 or d:GetAttribute("Boss") then
				return -- (a tree thief isn't knocked over by someone running / falling into him)
			end
			local model = hit:FindFirstAncestorOfClass("Model")
			local plr = model and Players:GetPlayerFromCharacter(model)
			if not plr then
				return
			end
			local v = hit.AssemblyLinearVelocity
			if v.Magnitude >= RC.Dummies.BumpSpeed then
				lastBump = os.clock()
				FallAndGetUp.Ragdoll(d, v * 0.7 + Vector3.new(0, 18, 0), part, hit.Position)
			end
		end)
	end
	return d
end

function Dummies.resetDummies()
	for player in RagdollState.grabs do
		FallAndGetUp.releaseGrab(player, false)
	end
	for _, d in RagdollState.dummies do
		RagdollState.active[d] = nil
		RagdollState.stun[d] = nil
		Health.hurt[d] = nil
		d:Destroy()
	end
	table.clear(RagdollState.dummies)
	for i = 1, RagdollState.DUMMY_COUNT do
		local d = Dummies.spawnDummy(i)
		if d then
			table.insert(RagdollState.dummies, d)
			Health.emit("Spawn", d, nil, i)
		end
	end
	workspace:SetAttribute("DummiesResetAt", workspace:GetServerTimeNow() + RC.Dummies.ResetEvery)
end
Dummies.ResetDummies = Dummies.resetDummies

-- who is near the dummies (on the plaza, not up the World Tree), every 0.5 s
local NEAR = RC.Dummies.RingMax + 25
function Dummies.trackNear(dt: number)
	for _, p in Players:GetPlayers() do
		local root = p.Character and BodyControl.rootOf(p.Character)
		if
			root
			and os.clock() - (PunchStats.spawnedAt[p] or 0) > 10
			and root.Position.Y < RagdollState.groundY + 40
			and Vector3.new(root.Position.X - RagdollState.wtCenter.X, 0, root.Position.Z - RagdollState.wtCenter.Z).Magnitude
				< NEAR
		then
			local s = PunchStats.statsOf(p)
			s.near += dt
			if not s.saw and s.near >= 2 then
				s.saw = true
				PunchStats.logEvent(p, "PunchTest_Saw")
			end
		end
	end
end

function Dummies.wander()
	for _, d in RagdollState.dummies do
		if
			d.Parent
			and not BodyControl.isRagdolled(d)
			and not d:GetAttribute("GettingUp")
			and not d:GetAttribute("BrainBusy")
		then
			local hum = d:FindFirstChildOfClass("Humanoid")
			local root = BodyControl.rootOf(d)
			if hum and root then
				local off = root.Position - RagdollState.wtCenter
				local r = Vector3.new(off.X, 0, off.Z).Magnitude
				if root.Position.Y < RagdollState.groundY - 30 or r > RC.Dummies.RingMax + 60 then
					-- fell off / thrown far away: back to the ring
					local p = ringPoint(d:GetAttribute("Angle") or 0)
					d:PivotTo(CFrame.new(p.X, RagdollState.groundY + 3.2, p.Z))
				elseif (d:GetAttribute("NextMove") or 0) < os.clock() then
					local a = math.atan2(off.Z, off.X) + (math.random() - 0.5) * 1.2
					d:SetAttribute("Angle", a)
					local p = ringPoint(a)
					hum:MoveTo(Vector3.new(p.X, root.Position.Y, p.Z))
					d:SetAttribute("NextMove", os.clock() + 3 + math.random() * 5)
				end
			end
		end
	end
end

return Dummies
