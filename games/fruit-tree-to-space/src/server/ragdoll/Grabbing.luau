--!strict
-- Grabbing, slamming and throwing a dummy.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.SkyTree.Shared.settings)
local RC = Config.Ragdoll

local RagdollState = require(script.Parent.RagdollState)
local Health = require(script.Parent.Health)
local PunchStats = require(script.Parent.PunchStats)
local BodyControl = require(script.Parent.BodyControl)
local FallAndGetUp = require(script.Parent.FallAndGetUp)

local Grabbing = {}

-- ✋ the Hand: grab a dummy (it floats in front of you, your client holds it)
FallAndGetUp.releaseGrab = function(player: Player, throw: boolean?)
	local g = RagdollState.grabs[player]
	if not g then
		return
	end
	RagdollState.grabs[player] = nil
	RagdollState.lastRelease[g.dummy] = { player = player, t = os.clock() } -- (its crash still counts for a few seconds)
	if g.beam then
		g.beam:Destroy()
	end
	if g.ik then
		g.ik:Destroy()
	end
	local point = g.point
	task.delay(0.3, function()
		if point then
			point:Destroy()
		end
	end)
	player:SetAttribute("Grabbing", nil)
	local dummy = g.dummy
	Health.emit("Released", dummy, player, { throw = throw == true })
	local st = RagdollState.active[dummy]
	if st then
		st.grabbedBy = nil
		st.restAt = nil
	end
	if dummy.Parent then
		if throw then
			BodyControl.sfx(dummy, RC.Sfx.Throw, 0.6)
		end
		-- the thrower's computer keeps simulating it for a while: the throw isn't overwritten, and it sees the
		-- landing exactly (a drop from height hurts: "Slam")
		task.delay(RC.Impact and 2.5 or 0.6, function()
			local s2 = RagdollState.active[dummy]
			if dummy.Parent and not (s2 and s2.grabbedBy) then
				BodyControl.setOwner(dummy, nil)
			end
		end)
	end
	RagdollState.remote:FireClient(player, "Released")
end

-- a crash: damage + a bruise where it hit, a hit spark + thud, and the dummy reacts ("Ouch!")
function Grabbing.slam(player: Player, model: Model, part: BasePart, dv: number)
	local IM = RC.Impact
	local dmg = math.clamp((dv - IM.MinDelta * 0.8) * IM.Damage, IM.MinDamage, IM.MaxDamage)
	local strong = dv >= IM.Strong
	Health.bruise(model, part, math.clamp(dmg / 30, 0.15, 0.8))
	RagdollState.fxRemote:FireAllClients("Hit", part.Position, Vector3.new(0, 1, 0), player.UserId, strong)
	BodyControl.sfx(model, RC.Sfx.Thud, strong and 0.9 or 0.6, part)
	Health.emit("Hit", model, player, { part = part.Name, limb = Health.LIMB[part.Name], strong = strong, slam = true })
	Health.damage(model, dmg, player)
	local s = PunchStats.statsOf(player)
	s.slams = (s.slams or 0) + 1
	if s.slams == 1 then
		PunchStats.logEvent(player, "PunchTest_FirstSlam")
	end
end

function Grabbing.grab(player: Player, target: any, partName: any, offset: any)
	if RagdollState.grabs[player] then
		FallAndGetUp.releaseGrab(player, false)
		return
	end
	local char = player.Character
	local root = char and BodyControl.rootOf(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")) :: BasePart?
	if not (root and hum and hand) or BodyControl.isRagdolled(char) then
		return
	end
	if typeof(target) ~= "Instance" or target.Parent ~= RagdollState.dummyFolder then
		return
	end
	local part = typeof(partName) == "string" and target:FindFirstChild(partName) or nil
	if not (part and part:IsA("BasePart")) or part.Name == "HumanoidRootPart" then
		part = BodyControl.torsoOf(target)
	end
	if not part or (part.Position - root.Position).Magnitude > RC.Hand.Range + 4 then
		return
	end
	local st = RagdollState.active[target]
	if st and st.grabbedBy then
		return
	end
	if not st then
		FallAndGetUp.Ragdoll(target, nil)
		st = RagdollState.active[target]
	end
	if not st then
		return
	end
	local off = Vector3.zero
	if typeof(offset) == "Vector3" and offset.X == offset.X and offset.Y == offset.Y and offset.Z == offset.Z then
		local h = part.Size / 2
		off = Vector3.new(
			math.clamp(offset.X, -h.X, h.X),
			math.clamp(offset.Y, -h.Y, h.Y),
			math.clamp(offset.Z, -h.Z, h.Z)
		)
	end
	local point = Instance.new("Attachment")
	point.Name = "GrabPoint"
	point.Position = off
	point.Parent = part
	-- the yellow beam from your hand
	local handAt = hand:FindFirstChild("RightGripAttachment") or hand:FindFirstChildOfClass("Attachment")
	local beam
	if handAt then
		beam = Instance.new("Beam")
		beam.Name = "GrabBeam"
		beam.Attachment0 = handAt :: Attachment
		beam.Attachment1 = point
		beam.Width0 = 0.28
		beam.Width1 = 0.18
		beam.CurveSize0 = 1.6
		beam.CurveSize1 = -0.6
		beam.Segments = 16
		beam.FaceCamera = true
		beam.LightEmission = 0.6
		beam.LightInfluence = 0
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 214, 60), Color3.fromRGB(255, 170, 40))
		beam.Transparency = NumberSequence.new(0.1)
		beam.Parent = hand
	end
	-- your arm points at what you hold
	local ik
	local upper = char:FindFirstChild("RightUpperArm")
	if upper then
		ik = Instance.new("IKControl")
		ik.Name = "GrabIK"
		ik.Type = Enum.IKControlType.Position
		ik.ChainRoot = upper
		ik.EndEffector = hand
		ik.Target = point
		ik.SmoothTime = 0.06
		ik.Weight = 0.95
		ik.Parent = hum
	end
	RagdollState.grabs[player] = { dummy = target, part = part, point = point, beam = beam, ik = ik }
	do
		local s = PunchStats.statsOf(player)
		s.grabs += 1
		if s.grabs == 1 then
			PunchStats.logEvent(player, "PunchTest_FirstGrab")
		end
	end
	st.grabbedBy = player
	st.restAt = nil
	BodyControl.setOwner(target, player) -- the holder's computer simulates it: no lag on the hold
	player:SetAttribute("Grabbing", true)
	Health.emit("Grabbed", target, player)
	BodyControl.sfx(target, RC.Sfx.Grunt, 0.35, target:FindFirstChild("Head") :: BasePart?)
	RagdollState.remote:FireClient(player, "Grabbed", target, point)
end

return Grabbing
